// Thunder R launcher: fetches the newest version of the game, then starts it.
package main

import (
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// Where releases live. The build can point this somewhere else for testing.
var base = "https://github.com/JumpyGem/thunder-r/releases"

const manifestName = "manifest.json"
const maxFile = 1 << 30

type File struct {
	Name     string `json:"name"`     // what it is called on this computer
	Asset    string `json:"asset"`    // what it is called in the release; packed with gzip if it ends in .gz
	Size     int64  `json:"size"`     // unpacked
	Download int64  `json:"download"` // as downloaded
	SHA256   string `json:"sha256"`   // of the unpacked file
}

type Manifest struct {
	Version  string `json:"version"`
	Tag      string `json:"tag"`
	Files    []File `json:"files"`
	Launcher File   `json:"launcher"`
}

type Progress func(text string, part float64) // part below 0: no bar

var errInUse = errors.New("Thunder R is already running. Close it, then try again.")
var client = &http.Client{Transport: &http.Transport{Proxy: http.ProxyFromEnvironment, TLSHandshakeTimeout: 15 * time.Second, ResponseHeaderTimeout: 30 * time.Second}}

var pause = 1500 * time.Millisecond

// A short hiccup in the connection is no reason to give up, so it asks up to four times.
func get(url string) (*http.Response, error) {
	r, err := client.Get(url)
	for try := 1; try < 4 && (err != nil || r.StatusCode >= 500); try++ {
		if err == nil {
			r.Body.Close()
		}
		time.Sleep(pause * time.Duration(try))
		r, err = client.Get(url)
	}
	if err != nil {
		return nil, errors.New("Could not reach the download page. Check your internet.")
	}
	if r.StatusCode != 200 {
		r.Body.Close()
		return nil, fmt.Errorf("The download page answered with an error (%d).", r.StatusCode)
	}
	return r, nil
}

func fetchManifest() (*Manifest, error) {
	r, err := get(base + "/latest/download/" + manifestName)
	if err != nil {
		return nil, err
	}
	defer r.Body.Close()
	var m Manifest
	if err := json.NewDecoder(io.LimitReader(r.Body, 1<<20)).Decode(&m); err != nil {
		return nil, errors.New("The update list could not be read.")
	}
	for _, f := range append(m.Files, m.Launcher) {
		if !plain(f.Name) || !plain(f.Asset) || f.Size <= 0 || f.Size > maxFile || len(f.SHA256) != 64 {
			return nil, errors.New("The update list is not valid.")
		}
	}
	if !plain(m.Tag) || len(m.Files) == 0 {
		return nil, errors.New("The update list is not valid.")
	}
	return &m, nil
}

// A bare file name, so an update can never write outside the game's folder.
func plain(s string) bool {
	return s != "" && s != "." && s != ".." && !strings.ContainsAny(s, `/\:`)
}

func hashOf(path string) string {
	f, err := os.Open(path)
	if err != nil {
		return ""
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return ""
	}
	return hex.EncodeToString(h.Sum(nil))
}

type counter struct {
	r    io.Reader
	tick func(int)
}

func (c counter) Read(b []byte) (int, error) { n, err := c.r.Read(b); c.tick(n); return n, err }

// Downloads one file next to where it belongs and checks it, without touching the old one.
func download(m *Manifest, f File, to string, tick func(int)) error {
	r, err := get(base + "/download/" + m.Tag + "/" + f.Asset)
	if err != nil {
		return err
	}
	defer r.Body.Close()
	var in io.Reader = counter{r.Body, tick}
	if strings.HasSuffix(f.Asset, ".gz") {
		z, err := gzip.NewReader(in)
		if err != nil {
			return errors.New("The download was damaged. Try again.")
		}
		defer z.Close()
		in = z
	}
	out, err := os.Create(to)
	if err != nil {
		return fmt.Errorf("Could not save the update: %v", err)
	}
	h := sha256.New()
	n, err := io.Copy(io.MultiWriter(out, h), io.LimitReader(in, f.Size+1))
	if e := out.Close(); err == nil {
		err = e
	}
	if err != nil {
		os.Remove(to)
		return errors.New("The download stopped halfway. Try again.")
	}
	if n != f.Size || hex.EncodeToString(h.Sum(nil)) != f.SHA256 {
		os.Remove(to)
		return errors.New("The download was damaged. Try again.")
	}
	return nil
}

// Brings dir up to date. Everything is downloaded and checked before anything is replaced.
func update(dir string, m *Manifest, show Progress) error {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	var need []File
	var total, done int64
	for _, f := range m.Files {
		if hashOf(filepath.Join(dir, f.Name)) != f.SHA256 {
			need = append(need, f)
			total += f.Download
		}
	}
	last := time.Time{}
	for _, f := range need {
		err := download(m, f, filepath.Join(dir, f.Name+".new"), func(n int) {
			done += int64(n)
			if time.Since(last) > 60*time.Millisecond {
				last = time.Now()
				show(fmt.Sprintf("Downloading version %s   %.1f of %.1f MB", m.Version, float64(done)/1e6, float64(total)/1e6), float64(done)/float64(max(total, 1)))
			}
		})
		if err != nil {
			return err
		}
	}
	if len(need) > 0 {
		show("Installing", 1)
	}
	// Move the old files aside first. If one will not move, put them all back so old and new never mix.
	moved := 0
	undo := func() {
		for _, f := range need[:moved] {
			p := filepath.Join(dir, f.Name)
			os.Remove(p)
			os.Rename(p+".old", p)
		}
	}
	for _, f := range need {
		p := filepath.Join(dir, f.Name)
		os.Remove(p + ".old")
		if err := os.Rename(p, p+".old"); err != nil && !os.IsNotExist(err) {
			undo()
			return errInUse
		}
		moved++
		if err := os.Rename(p+".new", p); err != nil {
			undo()
			return fmt.Errorf("Could not install the update: %v", err)
		}
	}
	for _, f := range need {
		os.Remove(filepath.Join(dir, f.Name) + ".old")
	}
	return nil
}

// Replaces this launcher for next time. A running program can be renamed but not overwritten.
func updateSelf(m *Manifest) error {
	me, err := os.Executable()
	if err != nil {
		return err
	}
	os.Remove(me + ".old")
	if hashOf(me) == m.Launcher.SHA256 {
		return nil
	}
	if err := download(m, m.Launcher, me+".new", func(int) {}); err != nil {
		return err
	}
	if err := os.Rename(me, me+".old"); err != nil {
		os.Remove(me + ".new")
		return err
	}
	if err := os.Rename(me+".new", me); err != nil {
		os.Rename(me+".old", me)
		return err
	}
	return nil
}

func installed(dir string) bool {
	for _, n := range []string{"ThunderR.exe", "ThunderR.pck"} {
		if _, err := os.Stat(filepath.Join(dir, n)); err != nil {
			return false
		}
	}
	return true
}
