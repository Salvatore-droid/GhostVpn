#!/bin/bash
set -e

echo "╔══════════════════════════════════════╗"
echo "║        GhostVPN Backend Setup        ║"
echo "╚══════════════════════════════════════╝"
echo ""

# ── Check OS ──────────────────────────────────────────────────────────────────
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    PKG_MGR=""
    if command -v apt-get &>/dev/null; then PKG_MGR="apt-get";
    elif command -v dnf &>/dev/null; then PKG_MGR="dnf";
    elif command -v yum &>/dev/null; then PKG_MGR="yum"; fi
elif [[ "$OSTYPE" == "darwin"* ]]; then
    PKG_MGR="brew"
else
    echo "Unsupported OS. Run on Linux or macOS."
    exit 1
fi

# ── Install Tor ───────────────────────────────────────────────────────────────
echo "▶ Checking Tor..."
if ! command -v tor &>/dev/null; then
    echo "  Installing Tor..."
    if [[ "$PKG_MGR" == "apt-get" ]]; then
        sudo apt-get update -qq
        sudo apt-get install -y tor curl
    elif [[ "$PKG_MGR" == "brew" ]]; then
        brew install tor curl
    elif [[ "$PKG_MGR" == "dnf" || "$PKG_MGR" == "yum" ]]; then
        sudo $PKG_MGR install -y tor curl
    fi
    echo "  ✓ Tor installed"
else
    echo "  ✓ Tor already installed: $(tor --version | head -1)"
fi

# ── Install Go ────────────────────────────────────────────────────────────────
echo "▶ Checking Go..."
if ! command -v go &>/dev/null; then
    echo "  Installing Go 1.22..."
    GO_VERSION="1.22.2"
    ARCH=$(uname -m)
    if [[ "$ARCH" == "x86_64" ]]; then GOARCH="amd64";
    elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then GOARCH="arm64";
    else GOARCH="amd64"; fi

    if [[ "$OSTYPE" == "darwin"* ]]; then
        GOOS="darwin"
    else
        GOOS="linux"
    fi

    GO_TAR="go${GO_VERSION}.${GOOS}-${GOARCH}.tar.gz"
    curl -fsSL "https://go.dev/dl/${GO_TAR}" -o /tmp/${GO_TAR}
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf /tmp/${GO_TAR}
    export PATH=$PATH:/usr/local/go/bin
    echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc
    echo "  ✓ Go installed"
else
    echo "  ✓ Go already installed: $(go version)"
fi

export PATH=$PATH:/usr/local/go/bin

# ── Build backend ─────────────────────────────────────────────────────────────
echo "▶ Building GhostVPN backend..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../backend"

go mod tidy
go build -o ghostvpn-server .
echo "  ✓ Backend built: ghostvpn-server"

# ── Create systemd service (Linux only) ───────────────────────────────────────
if [[ "$OSTYPE" == "linux-gnu"* ]] && command -v systemctl &>/dev/null; then
    echo "▶ Setting up systemd service..."
    BINARY_PATH="$(pwd)/ghostvpn-server"
    cat > /tmp/ghostvpn.service <<EOF
[Unit]
Description=GhostVPN Backend
After=network.target

[Service]
Type=simple
ExecStart=${BINARY_PATH}
Environment=API_PORT=7070
Environment=TOR_SOCKS_PORT=9050
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    sudo mv /tmp/ghostvpn.service /etc/systemd/system/ghostvpn.service
    sudo systemctl daemon-reload
    sudo systemctl enable ghostvpn
    sudo systemctl start ghostvpn
    echo "  ✓ Service started (systemd)"
    echo "  Use: sudo systemctl status ghostvpn"
else
    echo "▶ Starting backend manually..."
    API_PORT=7070 nohup ./ghostvpn-server > /tmp/ghostvpn.log 2>&1 &
    echo $! > /tmp/ghostvpn.pid
    echo "  ✓ Backend started (PID: $(cat /tmp/ghostvpn.pid))"
    echo "  Logs: tail -f /tmp/ghostvpn.log"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════╗"
echo "║           Setup Complete!            ║"
echo "╚══════════════════════════════════════╝"
echo ""
IP=$(curl -s --max-time 5 ifconfig.me 2>/dev/null || hostname -I | awk '{print $1}')
echo "  Backend URL: http://${IP}:7070"
echo "  Health check: curl http://${IP}:7070/health"
echo ""
echo "  ▶ Open the Flutter app, go to Settings,"
echo "    enter:  http://${IP}:7070"
echo "    then connect!"
echo ""
