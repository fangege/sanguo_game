// Optional local preview for the exported static game. No external listener.
package main

import (
	"fmt"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

func main() {
	const addr = "127.0.0.1:18413"
	exe, err := os.Executable()
	if err != nil {
		panic(err)
	}
	root := filepath.Join(filepath.Dir(exe), "web")
	if _, err := os.Stat(filepath.Join(root, "index.html")); err != nil {
		fmt.Println("Please extract the entire ZIP first.")
		time.Sleep(6 * time.Second)
		return
	}
	ln, err := net.Listen("tcp4", addr)
	if err != nil {
		fmt.Println("Port busy. Close the other launcher and retry.")
		time.Sleep(6 * time.Second)
		return
	}
	url := "http://" + addr + "/"
	fmt.Println(url, " Keep this window open. Close it to stop.")
	if runtime.GOOS == "windows" {
		go exec.Command("rundll32.exe", "url.dll,FileProtocolHandler", url).Run()
	}
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		name := strings.TrimPrefix(r.URL.Path, "/")
		if name == "" {
			name = "index.html"
		}
		if r.Host != addr || (r.Method != "GET" && r.Method != "HEAD") || !strings.HasPrefix(name, "index.") || strings.ContainsAny(name, "/\\:") {
			http.NotFound(w, r)
			return
		}
		w.Header().Set("Cache-Control", "no-cache")
		if strings.HasSuffix(name, ".wasm") {
			w.Header().Set("Content-Type", "application/wasm")
		}
		if strings.HasSuffix(name, ".js") {
			w.Header().Set("Content-Type", "text/javascript")
		}
		http.ServeFile(w, r, filepath.Join(root, name))
	})
	server := http.Server{Handler: handler, ReadHeaderTimeout: 5 * time.Second}
	if err := server.Serve(ln); err != nil {
		fmt.Println(err)
	}
}
