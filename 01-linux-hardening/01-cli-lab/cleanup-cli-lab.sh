#!/bin/bash

# ==========================================================
# Skrip Pembersihan (Cleanup) Lab Modul 1: Administrasi CLI
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-cli-lab"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   CLEANUP LAB MODUL 1 - ADMINISTRASI LINUX CLI           ${NC}"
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

echo -e "${YELLOW}[1] Menghentikan seluruh proses simulasi lab...${NC}"
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-web-svc" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-backdoor" >/dev/null 2>&1 || true
echo -e "    [${GREEN}OK${NC}] Proses simulasi dihentikan."

echo -e "${YELLOW}[2] Menghapus akun & grup latihan (lks_rogue, lks_admin, lks_tim)...${NC}"
if id lks_rogue >/dev/null 2>&1; then
    $SUDO userdel -r lks_rogue >/dev/null 2>&1 || $SUDO userdel lks_rogue >/dev/null 2>&1 || true
fi
if id lks_admin >/dev/null 2>&1; then
    $SUDO userdel -r lks_admin >/dev/null 2>&1 || $SUDO userdel lks_admin >/dev/null 2>&1 || true
fi
if getent group lks_tim >/dev/null 2>&1; then
    $SUDO groupdel lks_tim >/dev/null 2>&1 || true
fi
echo -e "    [${GREEN}OK${NC}] User & grup latihan dibersihkan."

echo -e "${YELLOW}[3] Menghapus direktori sandbox ${LAB_DIR}...${NC}"
$SUDO rm -rf "$LAB_DIR"
echo -e "    [${GREEN}OK${NC}] Direktori lab dihapus."
echo ""

echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}CLEANUP SELESAI! VM Kali Linux kembali bersih.${NC}"
echo -e "Untuk mengulang latihan dari awal, jalankan:"
echo -e "  ${CYAN}./01-linux-hardening/01-cli-lab/setup-cli-lab.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
