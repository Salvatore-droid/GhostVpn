#!/bin/bash
# GhostVPN Linux Client
# Usage: ./ghostvpn.sh [connect|disconnect|status|newid]

BACKEND="${GHOSTVPN_URL:-http://localhost:7070}"
CMD="${1:-status}"

GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BOLD}"
echo "  ██████╗ ██╗  ██╗ ██████╗ ███████╗████████╗"
echo "  ██╔════╝██║  ██║██╔═══██╗██╔════╝╚══██╔══╝"
echo "  ██║ ███╗███████║██║   ██║███████╗   ██║   "
echo "  ██║  ██║██╔══██║██║   ██║╚════██║   ██║   "
echo "  ╚██████╔╝██║  ██║╚██████╔╝███████║   ██║   "
echo "   ╚═════╝ ╚═╝  ╚═╝ ╚═════╝ ╚══════╝   ╚═╝   "
echo "               VPN  v1.0.0${NC}"
echo ""

check_deps() {
    if ! command -v curl &>/dev/null; then
        echo -e "${RED}✗ curl not found. Install: apt install curl${NC}"
        exit 1
    fi
}

api() {
    local method="$1"
    local path="$2"
    curl -s -X "$method" "${BACKEND}${path}" \
        -H "Content-Type: application/json" \
        --max-time 60
}

do_status() {
    echo -e "${CYAN}▶ Checking status...${NC}"
    local res
    res=$(api GET /api/status 2>/dev/null)
    if [[ $? -ne 0 || -z "$res" ]]; then
        echo -e "${RED}✗ Cannot reach backend at ${BACKEND}${NC}"
        echo -e "  Run: ${YELLOW}./scripts/install.sh${NC} to set up the backend"
        exit 1
    fi

    local connected tor_ip country city
    connected=$(echo "$res" | grep -o '"connected":[^,}]*' | cut -d: -f2 | tr -d ' ')
    tor_ip=$(echo "$res" | grep -o '"tor_ip":"[^"]*"' | cut -d'"' -f4)
    country=$(echo "$res" | grep -o '"country":"[^"]*"' | cut -d'"' -f4)
    city=$(echo "$res" | grep -o '"city":"[^"]*"' | cut -d'"' -f4)

    if [[ "$connected" == "true" ]]; then
        echo -e "${GREEN}● CONNECTED — Identity Masked${NC}"
        echo -e "  Tor Exit IP : ${BOLD}${tor_ip}${NC}"
        echo -e "  Location    : ${country}, ${city}"
    else
        echo -e "${RED}○ DISCONNECTED — Identity Exposed${NC}"
    fi
}

do_connect() {
    echo -e "${CYAN}▶ Connecting through Tor...${NC}"
    echo -e "  (May take 10-40 seconds for Tor to bootstrap)"
    local res
    res=$(api POST /api/connect 2>/dev/null)
    if [[ $? -ne 0 || -z "$res" ]]; then
        echo -e "${RED}✗ Backend unreachable at ${BACKEND}${NC}"
        exit 1
    fi

    local success
    success=$(echo "$res" | grep -o '"success":[^,}]*' | cut -d: -f2 | tr -d ' ')
    if [[ "$success" == "true" ]]; then
        echo -e "${GREEN}✓ Connected!${NC}"
        local tor_ip country city
        tor_ip=$(echo "$res" | grep -o '"tor_ip":"[^"]*"' | cut -d'"' -f4)
        country=$(echo "$res" | grep -o '"country":"[^"]*"' | cut -d'"' -f4)
        city=$(echo "$res" | grep -o '"city":"[^"]*"' | cut -d'"' -f4)
        echo -e "  Masked IP   : ${BOLD}${tor_ip}${NC}"
        echo -e "  Appears as  : ${country}, ${city}"
        echo ""
        echo -e "  ${CYAN}Your real location is now hidden.${NC}"
    else
        local err
        err=$(echo "$res" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
        echo -e "${RED}✗ Connection failed: ${err}${NC}"
        echo -e "  Make sure Tor is installed: ${YELLOW}apt install tor${NC}"
    fi
}

do_disconnect() {
    echo -e "${CYAN}▶ Disconnecting...${NC}"
    local res
    res=$(api POST /api/disconnect 2>/dev/null)
    echo -e "${GREEN}✓ Disconnected. Identity restored.${NC}"
}

do_newidentity() {
    echo -e "${CYAN}▶ Requesting new Tor identity...${NC}"
    local res
    res=$(api POST /api/newidentity 2>/dev/null)
    local tor_ip country
    tor_ip=$(echo "$res" | grep -o '"tor_ip":"[^"]*"' | cut -d'"' -f4)
    country=$(echo "$res" | grep -o '"country":"[^"]*"' | cut -d'"' -f4)
    echo -e "${GREEN}✓ New identity! Now appearing as: ${tor_ip} (${country})${NC}"
}

check_deps

case "$CMD" in
    connect)    do_connect ;;
    disconnect) do_disconnect ;;
    status)     do_status ;;
    newid|newidentity) do_newidentity ;;
    *)
        echo "Usage: $0 [connect|disconnect|status|newid]"
        echo ""
        echo "  GHOSTVPN_URL=http://your-server:7070 $0 connect"
        ;;
esac
