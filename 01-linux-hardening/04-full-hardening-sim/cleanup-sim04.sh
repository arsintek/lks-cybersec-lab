#!/bin/bash

# ==========================================================
# Skrip Pembersihan (Cleanup) Lab 04: Simulasi Full Hardening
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

LAB_DIR="/opt/lks-hardening-04"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-sim04"
CRON_ROGUE="/etc/cron.d/lks-sim04-cron"
TMP_SHELL="/tmp/lks-sim04-shell.sh"
UFW_BACKUP_DIR="/var/backups/lks-sim04-ufw-state"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   CLEANUP LAB 04 - SIMULASI FULL LINUX HARDENING         ${NC}"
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

echo -e "${YELLOW}[1] Menghentikan & menghapus layanan simulasi Lab 04...${NC}"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    for svc in lks-sim04-ssh lks-sim04-web lks-sim04-telnet lks-sim04-ftp; do
        $SUDO systemctl stop "${svc}.service" >/dev/null 2>&1 || true
        $SUDO systemctl disable "${svc}.service" >/dev/null 2>&1 || true
        $SUDO rm -f "/etc/systemd/system/${svc}.service"
    done
    $SUDO systemctl daemon-reload >/dev/null 2>&1 || true
fi
$SUDO pkill -f "${LAB_DIR}/ssh/sshd_sim.conf" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-sim04-rev" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/svc_sim04_" >/dev/null 2>&1 || true
$SUDO pkill -f "http.server 8094" >/dev/null 2>&1 || true
echo -e "    [${GREEN}OK${NC}] Seluruh layanan & proses simulasi dibersihkan."

echo -e "${YELLOW}[2] Menghapus sudoers drop-in, cronjob, /tmp, akun & grup dummy...${NC}"
$SUDO rm -f "$SUDOERS_DROPIN" "$CRON_ROGUE" "$TMP_SHELL"
for u in lks_sim_backdoor lks_sim_weak lks_sim_staff lks_sim_admin; do
    if id "$u" >/dev/null 2>&1; then
        $SUDO userdel -r "$u" >/dev/null 2>&1 || $SUDO userdel "$u" >/dev/null 2>&1 || true
    fi
done
if getent group lks_sim_grp >/dev/null 2>&1; then
    $SUDO groupdel lks_sim_grp >/dev/null 2>&1 || true
fi
echo -e "    [${GREEN}OK${NC}] Akun, grup, sudoers, cron, & /tmp dibersihkan."

echo -e "${YELLOW}[3] Mengembalikan konfigurasi UFW ke kondisi sebelum Lab 04...${NC}"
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
    echo -e "    [${CYAN}INFO${NC}] Tidak ada backup UFW Lab 04 yang perlu dipulihkan."
fi

echo -e "${YELLOW}[4] Menghapus direktori sandbox ${LAB_DIR}...${NC}"
$SUDO rm -rf "$LAB_DIR"
echo -e "    [${GREEN}OK${NC}] Direktori sandbox dihapus."
echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}CLEANUP LAB 04 SELESAI! VM Kali Linux kembali bersih.${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
