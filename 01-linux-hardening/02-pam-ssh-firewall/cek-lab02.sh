#!/bin/bash

# ==========================================================
# Skrip Audit & Penilaian Lab 02: PAM, Sudoers, SSH, & UFW
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -uo pipefail
export PATH="$PATH:/usr/sbin:/sbin"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-hardening-02"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-lab02"
SSHD_CONF="${LAB_DIR}/ssh/sshd_lab.conf"
PWQ_CONF="${LAB_DIR}/pam/pwquality_lab.conf"
SCORE=0
MAX_SCORE=100

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   AUDIT LAB 02 - PAM, SUDOERS, SSH, & FIREWALL (LKS)     ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
fi

if [ ! -d "$LAB_DIR" ]; then
    echo -e "${RED}[ERROR] Direktori lab ${LAB_DIR} tidak ditemukan.${NC}"
    echo -e "Jalankan dulu: ${CYAN}./01-linux-hardening/02-pam-ssh-firewall/setup-lab02.sh${NC}"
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

# ==========================================================
# KATEGORI 1: PAM, AKUN, & SUDOERS (35 Poin)
# ==========================================================
echo -e "${YELLOW}[Kategori 1] Manajemen Akun, Sudoers, & PAM (35 Poin):${NC}"

# 1.1 Akun guest tidak terpakai dihapus atau dikunci + nologin (10 Poin)
if ! id lks_guest >/dev/null 2>&1; then
    pass_item "1.1" 10 "Akun tidak terpakai 'lks_guest' sudah dihapus."
else
    GUEST_SHELL="$(getent passwd lks_guest | cut -d: -f7)"
    GUEST_LOCK="$($SUDO passwd -S lks_guest 2>/dev/null | awk '{print $2}' || echo '')"
    if [[ "$GUEST_SHELL" == *"nologin"* || "$GUEST_SHELL" == *"false"* ]] && [[ "$GUEST_LOCK" == "L" || "$GUEST_LOCK" == "LK" ]]; then
        pass_item "1.1" 10 "Akun 'lks_guest' berhasil dikunci & shell dinonaktifkan (${GUEST_SHELL})."
    else
        fail_item "1.1" 10 "Akun 'lks_guest' masih aktif (shell=${GUEST_SHELL}, status=${GUEST_LOCK})." \
            "Jalankan: sudo usermod -s /usr/sbin/nologin lks_guest && sudo passwd -l lks_guest (atau sudo userdel lks_guest)"
    fi
fi

# 1.2 Audit Sudoers: valid visudo -c, hapus NOPASSWD: ALL, pertahankan lks_ops (10 Poin)
if $SUDO visudo -c >/dev/null 2>&1 && [ -f "$SUDOERS_DROPIN" ]; then
    HAS_NOPASSWD="$($SUDO grep -E '^[[:space:]]*[^#].*NOPASSWD' "$SUDOERS_DROPIN" || true)"
    HAS_OPS="$($SUDO grep -E '^[[:space:]]*lks_ops[[:space:]]+ALL=' "$SUDOERS_DROPIN" || true)"
    if [ -z "$HAS_NOPASSWD" ] && [ -n "$HAS_OPS" ]; then
        pass_item "1.2" 10 "Sudoers valid (visudo -c), NOPASSWD berbahaya dihapus, least-privilege lks_ops terjaga."
    else
        fail_item "1.2" 10 "Aturan /etc/sudoers.d/99-lks-lab02 belum sesuai least privilege." \
            "Edit dengan: sudo visudo -f ${SUDOERS_DROPIN} (hapus baris lks_intern NOPASSWD, biarkan baris lks_ops)"
    fi
else
    fail_item "1.2" 10 "File sudoers lab hilang atau sintaks visudo tidak valid." \
        "Periksa dengan: sudo visudo -c"
fi

# 1.4a Account Policy lks_ops via chage (8 Poin)
MAX_DAYS="$($SUDO chage -l lks_ops 2>/dev/null | awk -F: '/Maximum number of days/ {gsub(/ /,"",$2); print $2}' || echo '99999')"
WARN_DAYS="$($SUDO chage -l lks_ops 2>/dev/null | awk -F: '/warning/ {gsub(/ /,"",$2); print $2}' || echo '0')"
if [[ "$MAX_DAYS" =~ ^[0-9]+$ ]] && [ "$MAX_DAYS" -gt 0 ] && [ "$MAX_DAYS" -le 90 ] && [[ "$WARN_DAYS" =~ ^[0-9]+$ ]] && [ "$WARN_DAYS" -ge 7 ]; then
    pass_item "1.4a" 8 "Kebijakan akun 'lks_ops' aman (max=${MAX_DAYS} hari, warning=${WARN_DAYS} hari)."
else
    fail_item "1.4a" 8 "Kebijakan password 'lks_ops' belum diperketat (max=${MAX_DAYS}, warn=${WARN_DAYS})." \
        "Jalankan: sudo chage -M 90 -W 7 lks_ops (cek: sudo chage -l lks_ops)"
fi

# 1.4b PAM pwquality_lab.conf (7 Poin)
MINLEN="$(grep -E '^[[:space:]]*minlen[[:space:]]*=' "$PWQ_CONF" 2>/dev/null | tail -n1 | awk -F= '{gsub(/ /,"",$2); print $2}' || echo '0')"
DCREDIT="$(grep -E '^[[:space:]]*dcredit[[:space:]]*=' "$PWQ_CONF" 2>/dev/null | tail -n1 | awk -F= '{gsub(/ /,"",$2); print $2}' || echo '0')"
UCREDIT="$(grep -E '^[[:space:]]*ucredit[[:space:]]*=' "$PWQ_CONF" 2>/dev/null | tail -n1 | awk -F= '{gsub(/ /,"",$2); print $2}' || echo '0')"
if [[ "$MINLEN" =~ ^[0-9]+$ ]] && [ "$MINLEN" -ge 12 ] && [ "$DCREDIT" = "-1" ] && [ "$UCREDIT" = "-1" ]; then
    pass_item "1.4b" 7 "Kebijakan PAM pwquality_lab.conf aman (minlen=${MINLEN}, dcredit=-1, ucredit=-1)."
else
    fail_item "1.4b" 7 "Kebijakan PAM di ${PWQ_CONF} belum sesuai (minlen=${MINLEN}, dcredit=${DCREDIT}, ucredit=${UCREDIT})." \
        "Edit dengan sudo nano ${PWQ_CONF} -> set minlen = 12, dcredit = -1, ucredit = -1"
fi
echo ""

# ==========================================================
# KATEGORI 2: PENGAMANAN SSH (35 Poin)
# ==========================================================
echo -e "${YELLOW}[Kategori 2] Pengamanan SSH & Akses Jarak Jauh (35 Poin):${NC}"

SSHD_BIN="$(command -v sshd || true)"
if [ -z "$SSHD_BIN" ]; then
    fail_item "2.1" 10 "Binary sshd belum terinstal (openssh-server)." "Jalankan: sudo apt update && sudo apt install -y openssh-server"
    fail_item "2.2" 15 "Tidak dapat memeriksa parameter sshd -T." "Instal openssh-server lalu jalankan ulang setup-lab02.sh"
    fail_item "2.3" 10 "Layanan SSH lab tidak tersedia." "Instal openssh-server lalu jalankan ulang setup-lab02.sh"
else
    SSHD_T="$($SUDO "$SSHD_BIN" -T -f "$SSHD_CONF" 2>/dev/null || true)"

    # 2.1 PermitRootLogin (10 Poin)
    ROOT_LOGIN="$(echo "$SSHD_T" | awk '/^permitrootlogin / {print $2; exit}')"
    if [ "$ROOT_LOGIN" = "no" ] || [ "$ROOT_LOGIN" = "prohibit-password" ]; then
        pass_item "2.1" 10 "SSH PermitRootLogin aman (${ROOT_LOGIN})."
    else
        fail_item "2.1" 10 "SSH PermitRootLogin belum aman (saat ini: ${ROOT_LOGIN:-unknown})." \
            "Edit ${SSHD_CONF} -> set 'PermitRootLogin no'"
    fi

    # 2.2 PermitEmptyPasswords, MaxAuthTries <= 4, AllowUsers lks_ops (15 Poin)
    EMPTY_PW="$(echo "$SSHD_T" | awk '/^permitemptypasswords / {print $2; exit}')"
    MAX_TRIES="$(echo "$SSHD_T" | awk '/^maxauthtries / {print $2; exit}')"
    ALLOW_USERS="$(echo "$SSHD_T" | awk '/^allowusers / {$1=""; print $0}' | xargs || true)"
    if [ "$EMPTY_PW" = "no" ] && [[ "$MAX_TRIES" =~ ^[0-9]+$ ]] && [ "$MAX_TRIES" -le 4 ] && echo " $ALLOW_USERS " | grep -qw "lks_ops"; then
        pass_item "2.2" 15 "Autentikasi SSH aman (EmptyPass=no, MaxAuthTries=${MAX_TRIES}, AllowUsers=${ALLOW_USERS})."
    else
        fail_item "2.2" 15 "Autentikasi SSH belum lengkap (EmptyPass=${EMPTY_PW:-?}, MaxAuthTries=${MAX_TRIES:-?}, AllowUsers='${ALLOW_USERS}')." \
            "Set PermitEmptyPasswords no, MaxAuthTries 3, dan AllowUsers lks_ops di ${SSHD_CONF}"
    fi

    # 2.3 Validitas sintaks & Availability port 127.0.0.1:2222 (10 Poin)
    SYNTAX_OK=0
    $SUDO "$SSHD_BIN" -t -f "$SSHD_CONF" >/dev/null 2>&1 && SYNTAX_OK=1
    PORT_UP=0
    if $SUDO ss -tlnp 2>/dev/null | grep -q '127\.0\.0\.1:2222'; then
        PORT_UP=1
    fi
    if [ "$SYNTAX_OK" -eq 1 ] && [ "$PORT_UP" -eq 1 ]; then
        pass_item "2.3" 10 "Sintaks SSH valid (sshd -t) & layanan aktif di 127.0.0.1:2222 (Availability OK)."
    else
        fail_item "2.3" 10 "Validitas/ketersediaan SSH lab bermasalah (syntax=${SYNTAX_OK}, listening_2222=${PORT_UP})." \
            "Uji sintaks: sudo sshd -t -f ${SSHD_CONF} lalu restart: sudo ${LAB_DIR}/bin/restart-lab-ssh.sh"
    fi
fi
echo ""

# ==========================================================
# KATEGORI 4: HOST FIREWALL — UFW (30 Poin)
# ==========================================================
echo -e "${YELLOW}[Kategori 4] Konfigurasi Host Firewall — UFW (30 Poin):${NC}"

if ! command -v ufw >/dev/null 2>&1; then
    fail_item "4.1" 10 "UFW belum terinstal." "Instal: sudo apt update && sudo apt install -y ufw"
    fail_item "4.2" 12 "Aturan allowlist UFW belum bisa diaudit." "Instal ufw lalu konfigurasi port 22, 2222, 8080"
    fail_item "4.3" 8 "Persistensi UFW belum bisa diaudit." "Instal dan aktifkan ufw (sudo ufw enable)"
else
    UFW_VERBOSE="$($SUDO ufw status verbose 2>/dev/null || true)"
    UFW_ACTIVE=0
    echo "$UFW_VERBOSE" | grep -qi "Status: active" && UFW_ACTIVE=1

    # 4.1 Default deny incoming (10 Poin)
    if [ "$UFW_ACTIVE" -eq 1 ] && echo "$UFW_VERBOSE" | grep -qi "deny (incoming)"; then
        pass_item "4.1" 10 "UFW aktif dengan kebijakan 'default deny (incoming)'."
    else
        fail_item "4.1" 10 "UFW belum aktif atau default incoming bukan deny." \
            "Jalankan: sudo ufw default deny incoming && sudo ufw default allow outgoing && sudo ufw enable"
    fi

    # 4.2 Allowlist port wajib (22/tcp, 2222/tcp, 8080/tcp) & tidak ada 23/tcp (12 Poin)
    HAS_22="$(echo "$UFW_VERBOSE" | grep -E '^22(/tcp)?[[:space:]]+ALLOW IN' || true)"
    HAS_2222="$(echo "$UFW_VERBOSE" | grep -E '^2222(/tcp)?[[:space:]]+ALLOW IN' || true)"
    HAS_8080="$(echo "$UFW_VERBOSE" | grep -E '^8080(/tcp)?[[:space:]]+ALLOW IN' || true)"
    HAS_23="$(echo "$UFW_VERBOSE" | grep -E '^23(/tcp)?[[:space:]]+ALLOW IN' || true)"
    HAS_ANY="$(echo "$UFW_VERBOSE" | grep -E '^Anywhere[[:space:]]+ALLOW IN[[:space:]]+Anywhere' || true)"

    if [ "$UFW_ACTIVE" -eq 1 ] && [ -n "$HAS_22" ] && [ -n "$HAS_2222" ] && [ -n "$HAS_8080" ] && [ -z "$HAS_23" ] && [ -z "$HAS_ANY" ]; then
        pass_item "4.2" 12 "Allowlist UFW tepat (22/tcp, 2222/tcp, 8080/tcp diizinkan; 23/tcp & ALLOW ANY dibersihkan)."
    else
        fail_item "4.2" 12 "Aturan port UFW belum sesuai allowlist (22/2222/8080 wajib ALLOW; 23/tcp harus dihapus)." \
            "Cek: sudo ufw status numbered -> hapus 23/tcp, lalu sudo ufw allow 22/tcp && sudo ufw allow 2222/tcp && sudo ufw allow 8080/tcp"
    fi

    # 4.3 Persistensi UFW (8 Poin)
    UFW_PERSIST=0
    if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
        if systemctl is-enabled ufw >/dev/null 2>&1 && [ "$UFW_ACTIVE" -eq 1 ]; then
            UFW_PERSIST=1
        fi
    else
        if grep -qi '^ENABLED=yes' /etc/ufw/ufw.conf 2>/dev/null && [ "$UFW_ACTIVE" -eq 1 ]; then
            UFW_PERSIST=1
        fi
    fi

    if [ "$UFW_PERSIST" -eq 1 ]; then
        pass_item "4.3" 8 "Aturan firewall UFW persisten pasca-reboot (enabled & active)."
    else
        fail_item "4.3" 8 "Firewall UFW belum persisten (belum enabled di systemd / ufw.conf)." \
            "Jalankan: sudo systemctl enable ufw && sudo ufw enable"
    fi
fi
echo ""

# Ringkasan Skor & Flag 5
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR AUDIT LAB 02  : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"

if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! PAM, Sudoers, SSH, dan Host Firewall telah diamankan.${NC}"
    echo -e "${GREEN}FLAG 5: ARSINTEK{hardening_pam_ssh_ufw_sempurna_100}${NC}"
elif [ "$SCORE" -ge 70 ]; then
    echo -e "${YELLOW}BAGUS! Perbaiki item yang masih GAGAL di atas lalu jalankan ulang audit.${NC}"
else
    echo -e "${YELLOW}Masih ada beberapa celah keamanan. Ikuti petunjuk tiap item di atas.${NC}"
fi
echo ""
