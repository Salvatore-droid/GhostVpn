# GhostVPN — Self-Hosted Tor Anonymizer

A Flutter mobile app + Go backend that routes your traffic through the Tor network,
masking your real IP and appearing to be in a different country/continent.

## Architecture

```
[Your Phone/Laptop]
       │
       │  HTTP API calls
       ▼
[GhostVPN Backend (Go)]  ← runs on your Linux machine or any server
       │
       │  SOCKS5 (port 9050)
       ▼
[Tor Daemon]
       │
       │  Encrypted through 3 relays worldwide
       ▼
[Tor Exit Node]  ← your apparent IP/location
       │
       ▼
[Internet]
```

## Requirements

- A **Linux machine** (laptop, desktop, or VPS) to run the backend
- Tor installed (`apt install tor` on Ubuntu/Debian)
- Go 1.21+ (auto-installed by setup script)
- Android phone with Flutter app installed OR Linux desktop

## Quick Start

### 1. Set up the backend

```bash
# Clone/unzip the project, then:
cd ghostvpn
chmod +x scripts/install.sh scripts/ghostvpn.sh
./scripts/install.sh
```

This will:
- Install Tor and Go if not present
- Build the GhostVPN backend binary
- Start it as a systemd service (or background process)
- Print your backend URL

### 2. Mobile App (Android)

Option A — Build yourself:
```bash
cd flutter_app
flutter pub get
flutter build apk --release
# APK at: build/app/outputs/flutter-apk/app-release.apk
# Copy to phone and install
```

Option B — Run on device directly:
```bash
flutter run
```

Open the app → Settings → enter your backend URL (e.g. `http://192.168.1.10:7070`) → Save → Test

### 3. Linux Desktop (command line)

```bash
# Make sure backend is running, then:
./scripts/ghostvpn.sh connect
./scripts/ghostvpn.sh status
./scripts/ghostvpn.sh newid        # Get new IP/country
./scripts/ghostvpn.sh disconnect
```

With remote backend:
```bash
GHOSTVPN_URL=http://your-server-ip:7070 ./scripts/ghostvpn.sh connect
```

### 4. Docker Deployment (easiest for VPS)

```bash
docker-compose up -d
```

Access at: `http://your-vps-ip:7070`

## API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | /health | Health check |
| GET | /api/status | Connection status + current Tor IP |
| POST | /api/connect | Start Tor and connect |
| POST | /api/disconnect | Stop Tor |
| POST | /api/newidentity | Get new Tor circuit (new IP/country) |

## How Tor Anonymization Works

1. **Entry Guard** — your traffic enters Tor encrypted
2. **Middle Relay** — re-encrypted, forwarded
3. **Exit Node** — decrypted and sent to destination
4. Destination sees **only the exit node's IP**, not yours
5. Exit nodes are in countries worldwide (US, EU, Asia, etc.)

`New Identity` forces a new circuit = new exit node = new apparent country.

## Flutter App Features

- **Connect/Disconnect** — animated power button
- **Real IP display** — shows your actual IP and location
- **Masked IP display** — shows your Tor exit IP and country
- **New Identity** — one tap to change your apparent location
- **Connection stats** — uptime, protocol, relay count
- **Logs** — real-time connection log
- **Settings** — configure backend URL, auto-connect

## Building for Linux Desktop

```bash
cd flutter_app
flutter config --enable-linux-desktop
flutter build linux
# Binary at: build/linux/x64/release/bundle/ghostvpn
```

## Notes

- The Tor network is **free forever** — no payments, no accounts
- First connection may take 20-40 seconds (Tor bootstrap)
- Traffic routed **through the app/backend only** — for full-device routing,
  set your system proxy to `socks5://backend-host:9050`
- Backend must be reachable from your phone (same WiFi, or public VPS)

## System Proxy (Full Device Routing on Linux)

To route ALL device traffic through Tor:
```bash
# Install torsocks
sudo apt install torsocks

# Route specific app
torsocks firefox

# Or set system SOCKS5 proxy to: 127.0.0.1:9050
# (Network Settings → Manual Proxy → SOCKS Host)
```

## Troubleshooting

**"Cannot reach backend"**
- Make sure backend is running: `sudo systemctl status ghostvpn`
- Check firewall: `sudo ufw allow 7070`
- On same network? Use local IP. Remote? Use VPS public IP.

**"Failed to start Tor"**
- Install Tor: `sudo apt install tor`
- Check Tor: `tor --version`

**Slow connection**
- Normal — Tor routes through 3 relays worldwide
- Use `newidentity` to get a faster circuit
