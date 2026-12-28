package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func pack(b []byte) []byte {
	var o bytes.Buffer
	z := gzip.NewWriter(&o)
	z.Write(b)
	z.Close()
	return o.Bytes()
}

func serve(t *testing.T, tag, exe, pck string) (*Manifest, map[string]int, map[string][]byte) {
	files := map[string][]byte{"ThunderR.exe.gz": pack([]byte(exe)), "ThunderR.pck": []byte(pck), "Launcher.exe": []byte("launcher")}
	mk := func(name, asset, body string) File {
		s := sha256.Sum256([]byte(body))
		return File{name, asset, int64(len(body)), int64(len(files[asset])), hex.EncodeToString(s[:])}
	}
	m := &Manifest{Version: tag, Tag: tag, Files: []File{mk("ThunderR.exe", "ThunderR.exe.gz", exe), mk("ThunderR.pck", "ThunderR.pck", pck)}, Launcher: mk("Launcher.exe", "Launcher.exe", "launcher")}
	hits := map[string]int{}
	s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		n := filepath.Base(r.URL.Path)
		hits[n]++
		if r.URL.Path == "/latest/download/manifest.json" {
			json.NewEncoder(w).Encode(m)
		} else if b, ok := files[n]; ok && r.URL.Path == "/download/"+tag+"/"+n {
			w.Write(b)
		} else {
			http.NotFound(w, r)
		}
	}))
	t.Cleanup(s.Close)
	base = s.URL
	return m, hits, files
}

func read(p string) string  { b, _ := os.ReadFile(p); return string(b) }
func quiet(string, float64) {}

func TestInstallThenUpdateOnlyWhatChanged(t *testing.T) {
	dir := t.TempDir()
	serve(t, "v1", "engine", "game one")
	m, err := fetchManifest()
	if err != nil || update(dir, m, quiet) != nil || !installed(dir) || read(dir+"/ThunderR.exe") != "engine" {
		t.Fatal("first install", err)
	}
	_, hits, _ := serve(t, "v2", "engine", "game two")
	m, _ = fetchManifest()
	if err := update(dir, m, quiet); err != nil || read(dir+"/ThunderR.pck") != "game two" {
		t.Fatal("update", err)
	}
	if hits["ThunderR.exe.gz"] != 0 {
		t.Fatal("the engine was downloaded again")
	}
	l, _ := os.ReadDir(dir)
	if len(l) != 2 {
		t.Fatal("left files behind", l)
	}
}

func TestDamagedDownloadKeepsOldGame(t *testing.T) {
	dir := t.TempDir()
	m, _, _ := serve(t, "v1", "engine", "game one")
	update(dir, m, quiet)
	m, _, files := serve(t, "v2", "engine 2", "game two")
	files["ThunderR.pck"] = []byte("gibberish")
	if update(dir, m, quiet) == nil {
		t.Fatal("damage was accepted")
	}
	if read(dir+"/ThunderR.exe") != "engine" || read(dir+"/ThunderR.pck") != "game one" {
		t.Fatal("old game was changed")
	}
}

func TestRefusesPathsOutsideTheFolder(t *testing.T) {
	m, _, _ := serve(t, "v1", "engine", "game")
	for _, bad := range []string{"../x.exe", `..\x.exe`, "C:x", "", ".."} {
		m.Files[0].Name = bad
		if _, err := fetchManifest(); err == nil {
			t.Fatal("accepted ", bad)
		}
	}
}

func TestTriesAgainAfterAHiccup(t *testing.T) {
	pause = time.Millisecond
	m, _, _ := serve(t, "v1", "engine", "game")
	n := 0
	s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if n++; n < 3 {
			w.WriteHeader(503)
			return
		}
		json.NewEncoder(w).Encode(m)
	}))
	defer s.Close()
	base = s.URL
	if _, err := fetchManifest(); err != nil || n != 3 {
		t.Fatal(n, err)
	}
}

func TestOffline(t *testing.T) {
	pause = time.Millisecond
	base = "http://127.0.0.1:1"
	if _, err := fetchManifest(); err == nil || !strings.Contains(err.Error(), "internet") {
		t.Fatal(err)
	}
}
