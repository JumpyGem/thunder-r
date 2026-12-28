package main

import (
	"bytes"
	_ "embed"
	"image/jpeg"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"sync"
	"syscall"
	"time"
	"unsafe"
)

var (
	user32   = syscall.NewLazyDLL("user32.dll")
	gdi32    = syscall.NewLazyDLL("gdi32.dll")
	kernel32 = syscall.NewLazyDLL("kernel32.dll")

	pInvalidate = user32.NewProc("InvalidateRect")
	pPost       = user32.NewProc("PostMessageW")
	pDefProc    = user32.NewProc("DefWindowProcW")
	pFillRect   = user32.NewProc("FillRect")
	pDrawText   = user32.NewProc("DrawTextW")
	pBrush      = gdi32.NewProc("CreateSolidBrush")
	pDelete     = gdi32.NewProc("DeleteObject")
	pSelect     = gdi32.NewProc("SelectObject")
	pTextColor  = gdi32.NewProc("SetTextColor")
)

const (
	wmDestroy, wmPaint, wmClose, wmErase, wmClick = 2, 15, 16, 20, 0x0202
	wide, high                                    = 760, 420
	ink, gold, soft, dark, line                   = 0x0D0B0A, 0x3A9CD8, 0xE4E8EA, 0x2C2826, 0x463F3A // blue, green, red
)

type rect struct{ L, T, R, B int32 }
type wndClass struct {
	Size, Style                        uint32
	Proc                               uintptr
	ClsExtra, WndExtra                 int32
	Instance, Icon, Cursor, Background uintptr
	Menu, Name                         *uint16
	IconSm                             uintptr
}
type paint struct {
	DC       uintptr
	Erase    int32
	R        rect
	Restore  int32
	Inc      int32
	Reserved [32]byte
}
type message struct {
	Wnd     uintptr
	Msg     uint32
	W, L    uintptr
	Time    uint32
	X, Y    int32
	Private uint32
}

//go:embed back.jpg
var backJPG []byte

// The storm behind everything (drawn by tools/launcher_art), as rows of blue, green, red, spare.
var back []byte
var backW, backH int

func loadBack() {
	m, err := jpeg.Decode(bytes.NewReader(backJPG))
	if err != nil {
		return // plain dark window instead
	}
	b := m.Bounds()
	p := make([]byte, 0, b.Dx()*b.Dy()*4)
	for y := b.Min.Y; y < b.Max.Y; y++ {
		for x := b.Min.X; x < b.Max.X; x++ {
			r, g, l, _ := m.At(x, y).RGBA()
			p = append(p, byte(l>>8), byte(g>>8), byte(r>>8), 0)
		}
	}
	back, backW, backH = p, b.Dx(), b.Dy()
}

type bitmapInfo struct {
	Size             uint32
	Width, Height    int32
	Planes, Bits     uint16
	Compression, Len uint32
	XPer, YPer       int32
	Used, Important  uint32
}

func drawBack(dc uintptr) {
	fill(dc, 0, 0, wide, high, ink)
	if back == nil {
		return
	}
	i := bitmapInfo{Width: int32(backW), Height: -int32(backH), Planes: 1, Bits: 32} // a minus height means top row first
	i.Size = uint32(unsafe.Sizeof(i))
	gdi32.NewProc("SetStretchBltMode").Call(dc, 4) // smooth
	gdi32.NewProc("StretchDIBits").Call(dc, 0, 0, uintptr(px(wide)), uintptr(px(high)), 0, 0, uintptr(backW), uintptr(backH), uintptr(unsafe.Pointer(&back[0])), uintptr(unsafe.Pointer(&i)), 0, 0xCC0020)
}

var (
	mu     sync.Mutex
	text   = "Checking for updates"
	part   = -1.0
	stuck  bool // waiting for a click
	canRun bool
	wnd    uintptr
	scale  = 1.0
	dir    string
	fonts  [3]uintptr
)

func u(s string) *uint16 { p, _ := syscall.UTF16PtrFromString(s); return p }
func px(n int) int32     { return int32(float64(n) * scale) }

func show(t string, p float64) {
	mu.Lock()
	text, part = t, p
	mu.Unlock()
	pInvalidate.Call(wnd, 0, 0)
}

func play() {
	c := exec.Command(filepath.Join(dir, "ThunderR.exe"))
	c.Dir = dir
	if err := c.Start(); err != nil {
		fail("Thunder R would not start: " + err.Error())
		return
	}
	time.Sleep(1200 * time.Millisecond)
	pPost.Call(wnd, wmClose, 0, 0)
}

func fail(t string) {
	os.MkdirAll(dir, 0o755)
	os.WriteFile(filepath.Join(dir, "launcher.log"), []byte(time.Now().Format("2006-01-02 15:04:05 ")+t+"\r\n"), 0o644) // helps to find out what went wrong
	mu.Lock()
	stuck, canRun = true, installed(dir)
	mu.Unlock()
	show(t, -1)
}

func run() {
	mu.Lock()
	stuck = false
	mu.Unlock()
	show("Checking for updates", -1)
	m, err := fetchManifest()
	if err == nil {
		err = update(dir, m, show)
	}
	if err != nil {
		fail(err.Error())
		return
	}
	updateSelf(m) // not worth stopping for: it tries again next time
	show("Starting Thunder R "+m.Version, 1)
	play()
}

func fill(dc uintptr, l, t, r, b int, c uintptr) {
	q := rect{px(l), px(t), px(r), px(b)}
	h, _, _ := pBrush.Call(c)
	pFillRect.Call(dc, uintptr(unsafe.Pointer(&q)), h)
	pDelete.Call(h)
}

func write(dc uintptr, s string, font int, c uintptr, l, t, r, b int, how uintptr) {
	q := rect{px(l), px(t), px(r), px(b)}
	pSelect.Call(dc, fonts[font])
	pTextColor.Call(dc, c)
	pDrawText.Call(dc, uintptr(unsafe.Pointer(u(s))), ^uintptr(0), uintptr(unsafe.Pointer(&q)), how)
}

func draw(dc uintptr) {
	mu.Lock()
	t, p, s, can := text, part, stuck, canRun
	mu.Unlock()
	const middle, left, wrap = 1 | 4 | 32, 4 | 32, 16
	drawBack(dc)
	write(dc, "THUNDER R", 0, ink, 38, 30, wide, 102, left) // shadow
	write(dc, "THUNDER R", 0, soft, 36, 28, wide, 100, left)
	fill(dc, 38, 104, 98, 107, gold)
	if s {
		write(dc, t, 1, soft, 36, 298, wide-36, 350, wrap)
	} else {
		write(dc, t, 1, soft, 36, 350, wide-36, 380, left)
	}
	if p >= 0 {
		fill(dc, 36, 388, wide-36, 392, dark)
		fill(dc, 36, 388, 36+int(float64(wide-72)*min(p, 1)), 392, gold)
	}
	if s {
		fill(dc, 36, 358, 206, 400, line)
		write(dc, "Try again", 2, soft, 36, 358, 206, 400, middle)
		if can {
			fill(dc, 220, 358, 440, 400, gold)
			write(dc, "Play without updating", 2, ink, 220, 358, 440, 400, middle)
		}
	}
}

func proc(h uintptr, msg uint32, w, l uintptr) uintptr {
	switch msg {
	case wmErase:
		return 1
	case wmPaint: // drawn off screen first, so it does not flicker
		var ps paint
		dc, _, _ := user32.NewProc("BeginPaint").Call(h, uintptr(unsafe.Pointer(&ps)))
		mem, _, _ := gdi32.NewProc("CreateCompatibleDC").Call(dc)
		bmp, _, _ := gdi32.NewProc("CreateCompatibleBitmap").Call(dc, uintptr(px(wide)), uintptr(px(high)))
		old, _, _ := pSelect.Call(mem, bmp)
		gdi32.NewProc("SetBkMode").Call(mem, 1)
		draw(mem)
		gdi32.NewProc("BitBlt").Call(dc, 0, 0, uintptr(px(wide)), uintptr(px(high)), mem, 0, 0, 0xCC0020)
		pSelect.Call(mem, old)
		pDelete.Call(bmp)
		gdi32.NewProc("DeleteDC").Call(mem)
		user32.NewProc("EndPaint").Call(h, uintptr(unsafe.Pointer(&ps)))
		return 0
	case wmClick:
		x, y := int32(int16(l)), int32(int16(l>>16))
		mu.Lock()
		s, can := stuck, canRun
		if s && y >= px(358) && y < px(400) {
			if x >= px(36) && x < px(206) {
				stuck = false
				go run()
			} else if can && x >= px(220) && x < px(440) {
				stuck = false
				go play()
			}
		}
		mu.Unlock()
		return 0
	case wmDestroy:
		user32.NewProc("PostQuitMessage").Call(0)
		return 0
	}
	r, _, _ := pDefProc.Call(h, uintptr(msg), w, l)
	return r
}

func main() {
	runtime.LockOSThread()
	// Only one launcher at a time, so two cannot install over each other.
	if _, _, e := kernel32.NewProc("CreateMutexW").Call(0, 0, uintptr(unsafe.Pointer(u("ThunderRLauncher")))); e == syscall.ERROR_ALREADY_EXISTS {
		return
	}
	dir = filepath.Join(os.Getenv("LOCALAPPDATA"), "ThunderR")
	user32.NewProc("SetProcessDPIAware").Call()
	loadBack()
	if p := user32.NewProc("GetDpiForSystem"); p.Find() == nil {
		d, _, _ := p.Call()
		scale = float64(d) / 96
	}
	for i, f := range [][2]int{{60, 700}, {18, 400}, {17, 600}} {
		fonts[i], _, _ = gdi32.NewProc("CreateFontW").Call(uintptr(-px(f[0])), 0, 0, 0, uintptr(f[1]), 0, 0, 0, 1, 0, 0, 5, 0, uintptr(unsafe.Pointer(u([]string{"Bahnschrift", "Segoe UI", "Segoe UI"}[i]))))
	}
	inst, _, _ := kernel32.NewProc("GetModuleHandleW").Call(0)
	icon, _, _ := user32.NewProc("LoadIconW").Call(inst, 1)
	cursor, _, _ := user32.NewProc("LoadCursorW").Call(0, 32512)
	c := wndClass{Proc: syscall.NewCallback(proc), Instance: inst, Icon: icon, IconSm: icon, Cursor: cursor, Name: u("ThunderRLauncher")}
	c.Size = uint32(unsafe.Sizeof(c))
	user32.NewProc("RegisterClassExW").Call(uintptr(unsafe.Pointer(&c)))
	const style = 0x00CA0000 // title bar, close and minimise
	r := rect{0, 0, px(wide), px(high)}
	user32.NewProc("AdjustWindowRect").Call(uintptr(unsafe.Pointer(&r)), style, 0)
	w, h := r.R-r.L, r.B-r.T
	metric := user32.NewProc("GetSystemMetrics")
	sw, _, _ := metric.Call(0)
	sh, _, _ := metric.Call(1)
	wnd, _, _ = user32.NewProc("CreateWindowExW").Call(0, uintptr(unsafe.Pointer(c.Name)), uintptr(unsafe.Pointer(u("Thunder R"))), style, uintptr((int32(sw)-w)/2), uintptr((int32(sh)-h)/2), uintptr(w), uintptr(h), 0, 0, inst, 0)
	user32.NewProc("ShowWindow").Call(wnd, 1)
	go run()
	var m message
	for {
		if ok, _, _ := user32.NewProc("GetMessageW").Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0); int32(ok) <= 0 {
			return
		}
		user32.NewProc("TranslateMessage").Call(uintptr(unsafe.Pointer(&m)))
		user32.NewProc("DispatchMessageW").Call(uintptr(unsafe.Pointer(&m)))
	}
}
