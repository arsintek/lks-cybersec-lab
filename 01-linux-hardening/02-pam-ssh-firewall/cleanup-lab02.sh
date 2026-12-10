#!/bin/bash

# ==========================================================
# Skrip Pembersihan (Cleanup) Lab 02: PAM, Sudoers, SSH, UFW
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

LAB_DIR="/opt/lks-hardening-02"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-lab02"
SYSTEMD_UNIT="/etc/systemd/system/lks-lab02-ssh.service"
UFW_BACKUP_DIR="/var/backups/lks-lab02-ufw-state"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   CLEANUP LAB 02 - PAM, SUDOERS, SSH, & FIREWALL         ${NC}"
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

echo -e "${YELLOW}[1] Menghentikan & menghapus layanan SSH Lab 02...${NC}"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    $SUDO systemctl stop lks-lab02-ssh.service >/dev/null 2>&1 || true
    $SUDO systemctl disable lks-lab02-ssh.service >/dev/null 2>&1 || true
    $SUDO rm -f "$SYSTEMD_UNIT"
    $SUDO systemctl daemon-reload >/dev/null 2>&1 || true
fi
$SUDO pkill -f "${LAB_DIR}/ssh/sshd_lab.conf" >/dev/null 2>&1 || true
echo -e "    [${GREEN}OK${NC}] Layanan SSH Lab 02 dibersihkan."

echo -e "${YELLOW}[2] Menghapus drop-in sudoers & akun dummy Lab 02...${NC}"
$SUDO rm -f "$SUDOERS_DROPIN"
for u in lks_guest lks_intern lks_ops; do
    if id "$u" >/dev/null 2>&1; then
        $SUDO userdel -r "$u" >/dev/null 2>&1 || $SUDO userdel "$u" >/dev/null 2>&1 || true
    fi
done
echo -e "    [${GREEN}OK${NC}] Sudoers drop-in dan akun dummy dibersihkan."

echo -e "${YELLOW}[3] Mengembalikan konfigurasi UFW ke kondisi sebelum lab...${NC}"
if command -v ufw >/dev/null 2>&1 && [ -d "$UFW_BACKUP_DIR" ]; then
    $SUDO ufw --force disable >/dev/null 2>&1 || true
    [ -f "$UFW_BACKUP_DIR/user.rules" ] && $SUDO cp -p "$UFW_BACKUP_DIR/user.rules" /etc/ufw/user.rules
    [ -f "$UFW_BACKUP_DIR/user6.rules" ] && $SUDO cp -p "$UFW_BACKUP_DIR/user6.rules" /etc/ufw/user6.rules
    [ -f "$UFW_BACKUP_DIR/ufw" ] && $SUDO cp -p "$UFW_BACKUP_DIR/ufw" /etc/default/ufw
    [ -f "$UFW_BACKUP_DIR/ufw.conf" ] && $SUDO cp -p "$UFW_BACKUP_DIR/ufw.conf" /etc/ufw/ufw.conf
    if [ -f "$UFW_BACKUP_DIR/was_active" ] && [ "$(cat "$UFW_BACKUP_DIR/was_active")" = "active" ]; then
        $SUDO ufw --force enable >/dev/null 2>&1 || true
        echo -e "    [${GREEN}OK${NC}] UFW dikembalikan ke status semula (active)."
    else
        $SUDO ufw --force disable >/dev/null 2>&1 || true
        echo -e "    [${GREEN}OK${NC}] UFW dikembalikan ke status semula (inactive)."
    fi
    $SUDO rm -rf "$UFW_BACKUP_DIR"
else
    echo -e "    [${CYAN}INFO${NC}] Tidak ada backup UFW Lab 02 yang perlu dipulihkan."
fi

echo -e "${YELLOW}[4] Menghapus direktori sandbox ${LAB_DIR}...${NC}"
$SUDO rm -rf "$LAB_DIR"
echo -e "    [${GREEN}OK${NC}] Sandbox dihapus."
echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}CLEANUP LAB 02 SELESAI! VM Kali Linux kembali bersih.${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
