#!/bin/bash

# ==========================================================
# Skrip Pembersihan (Cleanup) Lab 03: Services, Logs, Misconfig
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-hardening-03"
CRON_ROGUE="/etc/cron.d/lks-lab03-rogue"
TMP_DROPPER="/tmp/lks-lab03-dropper.sh"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   CLEANUP LAB 03 - SERVICES, LOGS, & MISCONFIGURATIONS   ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    if ! command -v sudo >/dev/null 2>&1; then
        echo -e "${RED}[ERROR] Perintah 'sudo' tidak ditemukan. Jalankan sebagai root.${NC}"
        exit 1
    fi
    SUDO="sudo"
fi

echo -e "${YELLOW}[1] Menghentikan & menghapus layanan simulasi Lab 03...${NC}"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    for svc in lks-lab03-web lks-lab03-telnet lks-lab03-backdoor; do
        $SUDO systemctl stop "${svc}.service" >/dev/null 2>&1 || true
        $SUDO systemctl disable "${svc}.service" >/dev/null 2>&1 || true
        $SUDO rm -f "/etc/systemd/system/${svc}.service"
    done
    $SUDO systemctl daemon-reload >/dev/null 2>&1 || true
fi
$SUDO pkill -f "${LAB_DIR}/bin/svc_" >/dev/null 2>&1 || true
$SUDO pkill -f "http.server 8088" >/dev/null 2>&1 || true
echo -e "    [${GREEN}OK${NC}] Layanan simulasi dihentikan dan unit systemd dihapus."

echo -e "${YELLOW}[2] Menghapus cronjob ilegal, berkas /tmp, dan sandbox ${LAB_DIR}...${NC}"
$SUDO rm -f "$CRON_ROGUE" "$TMP_DROPPER"
$SUDO rm -rf "$LAB_DIR"
echo -e "    [${GREEN}OK${NC}] Seluruh artefak Lab 03 dibersihkan."
echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}CLEANUP LAB 03 SELESAI! VM Kali Linux kembali bersih.${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
