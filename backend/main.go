package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"os/exec"
	"strings"
	"sync"
	"time"
)

type AppState struct {
	mu           sync.RWMutex
	torCmd       *exec.Cmd
	connected    bool
	torSocksPort string
	torCtrlPort  string
	apiPort      string
}

var state = &AppState{
	torSocksPort: "9050",
	torCtrlPort:  "9051",
	apiPort:      "7070",
}

type APIResponse struct {
	Success bool        `json:"success"`
	Data    interface{} `json:"data,omitempty"`
	Error   string      `json:"error,omitempty"`
}

type StatusData struct {
	Connected   bool   `json:"connected"`
	TorRunning  bool   `json:"tor_running"`
	TorIP       string `json:"tor_ip,omitempty"`
	Country     string `json:"country,omitempty"`
	CountryCode string `json:"country_code,omitempty"`
	City        string `json:"city,omitempty"`
	Region      string `json:"region,omitempty"`
	ISP         string `json:"isp,omitempty"`
	Anonymized  bool   `json:"anonymized"`
}

func main() {
	if p := os.Getenv("API_PORT"); p != "" { state.apiPort = p }
	if p := os.Getenv("TOR_SOCKS_PORT"); p != "" { state.torSocksPort = p }
	if p := os.Getenv("TOR_CTRL_PORT"); p != "" { state.torCtrlPort = p }

	mux := http.NewServeMux()
	mux.HandleFunc("/health", handleHealth)
	mux.HandleFunc("/api/status", handleStatus)
	mux.HandleFunc("/api/connect", handleConnect)
	mux.HandleFunc("/api/disconnect", handleDisconnect)
	mux.HandleFunc("/api/newidentity", handleNewIdentity)

	srv := &http.Server{
		Addr:         ":" + state.apiPort,
		Handler:      cors(mux),
		ReadTimeout:  30 * time.Second,
		WriteTimeout: 30 * time.Second,
		IdleTimeout:  60 * time.Second,
	}
	log.Printf("GhostVPN backend on :%s", state.apiPort)
	log.Fatal(srv.ListenAndServe())
}

func cors(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		if r.Method == "OPTIONS" { w.WriteHeader(204); return }
		next.ServeHTTP(w, r)
	})
}

func respond(w http.ResponseWriter, code int, v APIResponse) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	json.NewEncoder(w).Encode(v)
}

func handleHealth(w http.ResponseWriter, r *http.Request) {
	respond(w, 200, APIResponse{Success: true, Data: map[string]string{"status": "ok", "version": "1.0.0"}})
}

func handleStatus(w http.ResponseWriter, r *http.Request) {
	state.mu.RLock()
	connected := state.connected
	state.mu.RUnlock()
	torRunning := isTorRunning()
	data := StatusData{Connected: connected && torRunning, TorRunning: torRunning, Anonymized: connected && torRunning}
	if torRunning {
		if info, err := fetchIPViaTor(); err == nil {
			data.TorIP = info["query"]
			data.Country = info["country"]
			data.CountryCode = info["countryCode"]
			data.City = info["city"]
			data.Region = info["regionName"]
			data.ISP = info["isp"]
		}
	}
	respond(w, 200, APIResponse{Success: true, Data: data})
}

func handleConnect(w http.ResponseWriter, r *http.Request) {
	if r.Method != "POST" { respond(w, 405, APIResponse{Error: "method not allowed"}); return }
	state.mu.Lock()
	defer state.mu.Unlock()
	if state.connected && isTorRunning() { respond(w, 200, APIResponse{Success: true, Data: "already connected"}); return }
	if err := startTor(); err != nil {
		respond(w, 500, APIResponse{Error: fmt.Sprintf("failed to start Tor: %v — install: apt install tor", err)})
		return
	}
	state.connected = true
	info, _ := fetchIPViaTor()
	respond(w, 200, APIResponse{Success: true, Data: map[string]interface{}{
		"message": "Connected through Tor", "tor_ip": info["query"],
		"country": info["country"], "city": info["city"], "anonymized": true,
	}})
}

func handleDisconnect(w http.ResponseWriter, r *http.Request) {
	if r.Method != "POST" { respond(w, 405, APIResponse{Error: "method not allowed"}); return }
	state.mu.Lock()
	defer state.mu.Unlock()
	stopTor()
	state.connected = false
	respond(w, 200, APIResponse{Success: true, Data: "disconnected"})
}

func handleNewIdentity(w http.ResponseWriter, r *http.Request) {
	if r.Method != "POST" { respond(w, 405, APIResponse{Error: "method not allowed"}); return }
	if err := sendTorNewNym(); err != nil {
		log.Printf("NEWNYM failed (%v) — restarting Tor", err)
		state.mu.Lock()
		stopTor()
		time.Sleep(500 * time.Millisecond)
		startTor()
		state.mu.Unlock()
	}
	time.Sleep(3 * time.Second)
	info, _ := fetchIPViaTor()
	respond(w, 200, APIResponse{Success: true, Data: map[string]interface{}{
		"message": "New Tor circuit established", "tor_ip": info["query"], "country": info["country"],
	}})
}

func startTor() error {
	if isTorRunning() { log.Println("Tor already running"); return nil }
	torrc := fmt.Sprintf("SocksPort %s\nControlPort %s\nDataDirectory /tmp/ghostvpn-tor-data\nLog notice stdout\nCookieAuthentication 0\nHashedControlPassword \"\"\n", state.torSocksPort, state.torCtrlPort)
	os.MkdirAll("/tmp/ghostvpn-tor-data", 0700)
	if err := os.WriteFile("/tmp/ghostvpn-torrc", []byte(torrc), 0600); err != nil {
		return fmt.Errorf("write torrc: %w", err)
	}
	cmd := exec.Command("tor", "-f", "/tmp/ghostvpn-torrc")
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	if err := cmd.Start(); err != nil {
		return fmt.Errorf("tor binary not found (%w) — install: sudo apt install tor", err)
	}
	state.torCmd = cmd
	log.Println("Waiting for Tor bootstrap...")
	for i := 0; i < 40; i++ {
		time.Sleep(1 * time.Second)
		if isTorRunning() { log.Printf("Tor ready after %ds", i+1); return nil }
	}
	return fmt.Errorf("tor bootstrap timed out")
}

func stopTor() {
	if state.torCmd != nil && state.torCmd.Process != nil {
		state.torCmd.Process.Kill()
		state.torCmd.Wait()
		state.torCmd = nil
	}
	exec.Command("pkill", "-f", "ghostvpn-torrc").Run()
}

func isTorRunning() bool {
	conn, err := net.DialTimeout("tcp", "127.0.0.1:"+state.torSocksPort, 2*time.Second)
	if err != nil { return false }
	conn.Close()
	return true
}

func sendTorNewNym() error {
	conn, err := net.DialTimeout("tcp", "127.0.0.1:"+state.torCtrlPort, 3*time.Second)
	if err != nil { return err }
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(5 * time.Second))
	fmt.Fprintf(conn, "AUTHENTICATE \"\"\r\n")
	buf := make([]byte, 256)
	n, _ := conn.Read(buf)
	if !strings.HasPrefix(string(buf[:n]), "250") { return fmt.Errorf("auth failed") }
	fmt.Fprintf(conn, "SIGNAL NEWNYM\r\n")
	n, _ = conn.Read(buf)
	if !strings.HasPrefix(string(buf[:n]), "250") { return fmt.Errorf("NEWNYM failed") }
	return nil
}

func fetchIPViaTor() (map[string]string, error) {
	out, err := exec.Command("curl",
		"--socks5-hostname", "127.0.0.1:"+state.torSocksPort,
		"--silent", "--max-time", "15",
		"http://ip-api.com/json",
	).Output()
	if err != nil {
		out, err = exec.Command("curl", "--silent", "--max-time", "8", "http://ip-api.com/json").Output()
		if err != nil { return map[string]string{"query": "unknown"}, err }
	}
	var raw map[string]interface{}
	if err := json.Unmarshal(out, &raw); err != nil { return map[string]string{"query": "unknown"}, err }
	result := make(map[string]string, len(raw))
	for k, v := range raw { result[k] = fmt.Sprintf("%v", v) }
	return result, nil
}
