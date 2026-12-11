#!/bin/bash

# ==========================================================
# Skrip Pembersihan (Cleanup) Lab Modul 5 (02): Nmap Lab
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

STATE_DIR="/tmp/lks-nmap-lab"
PID_FILE="${STATE_DIR}/lab.pid"

echo -e "${YELLOW}[*] Menghentikan layanan simulasi Lab Nmap Enumeration...${NC}"
if [ -f "$PID_FILE" ]; then
    PID="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$PID" ]; then
        kill "$PID" >/dev/null 2>&1 || true
    fi
fi
pkill -f "${STATE_DIR}/mock_services.py" >/dev/null 2>&1 || true
rm -rf "$STATE_DIR"
echo -e "${GREEN}[OK] Seluruh layanan simulasi Nmap telah dihentikan dan dibersihkan.${NC}"
