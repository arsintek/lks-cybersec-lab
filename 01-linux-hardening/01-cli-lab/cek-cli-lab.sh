#!/bin/bash

# ==========================================================
# Skrip Audit & Penilaian Lab Modul 1: Administrasi Linux CLI
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -uo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-cli-lab"
SCORE=0
MAX_SCORE=100

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   AUDIT LAB MODUL 1 - LINUX CLI (ALA RUBRIK JURI LKS)    ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if [ ! -d "$LAB_DIR" ]; then
    echo -e "${RED}[ERROR] Direktori lab ${LAB_DIR} tidak ditemukan.${NC}"
    echo -e "Jalankan terlebih dahulu: ${CYAN}./01-linux-hardening/01-cli-lab/setup-cli-lab.sh${NC}"
    exit 1
fi

pass_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    SCORE=$((SCORE + pts))
    echo -e "  [${GREEN}LULUS +${pts}${NC}] (${code}) ${desc}"
}

fail_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    local hint="$4"
    echo -e "  [${RED}GAGAL  0/${pts}${NC}] (${code}) ${desc}"
    echo -e "                ${YELLOW}Petunjuk:${NC} ${hint}"
}

# 1. Manajemen Akun & Grup (Rubrik 1.1 & 1.2) — 30 Poin
echo -e "${YELLOW}[Kategori 1] Manajemen Akun & Grup (30 Poin):${NC}"

if ! id lks_rogue >/dev/null 2>&1; then
    pass_item "1.1" 15 "Akun ilegal 'lks_rogue' berhasil dihapus."
else
    fail_item "1.1" 15 "Akun ilegal 'lks_rogue' masih ada di sistem." \
        "Ambil Flag 2 dulu dari /etc/passwd, lalu hapus dengan: sudo userdel lks_rogue"
fi

if id -nG lks_admin 2>/dev/null | grep -qw "lks_tim"; then
    pass_item "1.2" 15 "User 'lks_admin' sudah tergabung dalam grup 'lks_tim'."
else
    fail_item "1.2" 15 "User 'lks_admin' belum tergabung dalam grup 'lks_tim'." \
        "Jalankan: sudo usermod -aG lks_tim lks_admin (cek: getent group lks_tim)"
fi
echo ""

# 2. File Permissions & Ownership (Rubrik 1.3 & 5.2) — 40 Poin
echo -e "${YELLOW}[Kategori 2] File Permissions & Kepemilikan (40 Poin):${NC}"

KEY_FILE="${LAB_DIR}/config/kunci_ssh_sim.key"
KEY_STAT="$(stat -c '%a %U:%G' "$KEY_FILE" 2>/dev/null || echo 'missing')"
if [ "$KEY_STAT" = "600 lks_admin:lks_tim" ]; then
    pass_item "1.3a" 15 "kunci_ssh_sim.key aman (600, lks_admin:lks_tim)."
else
    fail_item "1.3a" 15 "kunci_ssh_sim.key belum sesuai (saat ini: ${KEY_STAT})." \
        "Target: 600 & lks_admin:lks_tim (gunakan chmod & chown)"
fi

SHADOW_FILE="${LAB_DIR}/config/shadow_sim.conf"
SHADOW_STAT="$(stat -c '%a %U:%G' "$SHADOW_FILE" 2>/dev/null || echo 'missing')"
if [ "$SHADOW_STAT" = "640 root:lks_tim" ]; then
    pass_item "1.3b" 10 "shadow_sim.conf aman (640, root:lks_tim)."
else
    fail_item "1.3b" 10 "shadow_sim.conf belum sesuai (saat ini: ${SHADOW_STAT})." \
        "Target: 640 & root:lks_tim (gunakan chmod & chown)"
fi

WEB_DIR="${LAB_DIR}/webapp"
WEB_PERM="$(stat -c '%a' "$WEB_DIR" 2>/dev/null || echo 'missing')"
WW_FOUND="$(find "$WEB_DIR" -perm -0002 2>/dev/null || true)"
if [ "$WEB_PERM" = "755" ] && [ -z "$WW_FOUND" ]; then
    pass_item "1.3c" 15 "Direktori webapp (755) & seluruh isinya bebas world-writable."
else
    fail_item "1.3c" 15 "Masih ada permission world-writable atau direktori webapp bukan 755 (saat ini: ${WEB_PERM})." \
        "Cek dengan: find ${WEB_DIR} -perm -0002 -ls, lalu perbaiki dengan chmod"
fi
echo ""

# 3. Manajemen Proses & Ketersediaan Layanan (Rubrik 3.2 & 3.3) — 20 Poin
echo -e "${YELLOW}[Kategori 3] Manajemen Proses & Availability (20 Poin):${NC}"

if ! pgrep -f "${LAB_DIR}/bin/[l]ks-backdoor" >/dev/null 2>&1; then
    pass_item "3.2" 10 "Proses mencurigakan 'lks-backdoor' berhasil dihentikan."
else
    fail_item "3.2" 10 "Proses mencurigakan 'lks-backdoor' masih berjalan." \
        "Cari PID dengan 'ps aux | grep lks-', lalu hentikan: sudo kill <PID>"
fi

if pgrep -f "${LAB_DIR}/bin/[l]ks-web-svc" >/dev/null 2>&1; then
    pass_item "3.3" 10 "Layanan sah 'lks-web-svc' tetap aktif berjalan (Availability OK)."
else
    fail_item "3.3" 10 "Layanan sah 'lks-web-svc' MATI! (Pelanggaran Availability)" \
        "Di LKS, mematikan layanan sah kena penalti. Hidupkan kembali: sudo nohup ${LAB_DIR}/bin/lks-web-svc </dev/null >/dev/null 2>&1 &"
fi
echo ""

# 4. Manajemen Paket (Kisi-Kisi A) — 10 Poin
echo -e "${YELLOW}[Kategori 4] Manajemen Paket Linux (10 Poin):${NC}"

if command -v tree >/dev/null 2>&1; then
    pass_item "A.1" 10 "Paket 'tree' sudah terinstal dan siap digunakan."
else
    fail_item "A.1" 10 "Paket 'tree' belum terinstal." \
        "Instal dengan: sudo apt update && sudo apt install -y tree"
fi
echo ""

# Ringkasan Skor & Flag 5
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR AUDIT LAB CLI : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"

if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Seluruh indikator audit CLI & Hardening dasar terpenuhi.${NC}"
    echo -e "${GREEN}FLAG 5: ARSINTEK{hardening_cli_lks_sempurna_100}${NC}"
elif [ "$SCORE" -ge 70 ]; then
    echo -e "${YELLOW}BAGUS! Sedikit lagi sempurna — cek item yang masih GAGAL di atas.${NC}"
else
    echo -e "${YELLOW}Masih ada beberapa item yang perlu diperbaiki. Ikuti petunjuk di atas lalu jalankan ulang skrip ini.${NC}"
fi
echo ""
