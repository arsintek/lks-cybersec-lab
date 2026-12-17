#!/bin/bash

# ==============================================================================
# Skrip Audit & Auto-Scoring VM Target Debian CLI - Modul 1 (Skala 0-100 Poin)
# Mendukung --persistence-check (uji restart layanan wajib & reload UFW)
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==============================================================================

set -uo pipefail
export PATH="$PATH:/usr/sbin:/sbin"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-target"
WEB_DIR="/var/www/lks-portal"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-target"
CRON_ROGUE="/etc/cron.d/lks-rogue-cron"
TMP_DROPPER="/tmp/lks-dropper.sh"
SUID_BIN="/usr/local/bin/lks-suid-sim"
AUTH_LOG="/var/log/lks-auth-incident.log"
REPORT_FILE="${LAB_DIR}/laporan-hardening.md"

PERSIST_CHECK=0
for arg in "$@"; do
    case "$arg" in
        --persistence-check) PERSIST_CHECK=1 ;;
        -h|--help)
            echo "Penggunaan: sudo $0 [--persistence-check]"
            echo "  --persistence-check  Restart layanan wajib (ssh & lks-web) + reload UFW sebelum audit."
            exit 0
            ;;
    esac
done

SCORE=0
PENALTY=0
MAX_SCORE=100

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}================================================================${NC}"
echo -e "${CYAN}   AUTO-AUDIT HARDENING VM TARGET DEBIAN CLI (SKALA 0-100)      ${NC}"
echo -e "${CYAN}================================================================${NC}"
echo ""

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo -e "${RED}[ERROR] Jalankan skrip audit ini sebagai root (gunakan sudo).${NC}"
    echo -e "Contoh: ${CYAN}sudo $0${NC}"
    exit 1
fi

if [ ! -d "$LAB_DIR" ]; then
    echo -e "${RED}[ERROR] Direktori target ${LAB_DIR} tidak ditemukan.${NC}"
    echo -e "Jalankan dulu: ${CYAN}sudo ./deploy-target-debian.sh${NC}"
    exit 1
fi

if [ "$PERSIST_CHECK" -eq 1 ]; then
    echo -e "${YELLOW}[UJI PERSISTENSI] Me-restart ssh, lks-web, & memuat ulang UFW...${NC}"
    systemctl restart ssh >/dev/null 2>&1 || systemctl restart sshd >/dev/null 2>&1 || true
    systemctl restart lks-web.service >/dev/null 2>&1 || true
    command -v ufw >/dev/null 2>&1 && ufw reload >/dev/null 2>&1 || true
    sleep 1
    echo -e "    [${GREEN}OK${NC}] Uji restart layanan selesai."
    echo ""
fi

pass_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    SCORE=$((SCORE + pts))
    echo -e "  [${GREEN}PASS +${pts}${NC}] (${code}) ${desc}"
}

fail_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    local hint="$4"
    echo -e "  [${RED}FAIL 0/${pts}${NC}] (${code}) ${desc}"
    echo -e "             ${YELLOW}Petunjuk:${NC} ${hint}"
}

user_is_disabled() {
    local usr="$1"
    if ! id "$usr" >/dev/null 2>&1; then
        return 0
    fi
    local sh lk
    sh="$(getent passwd "$usr" | cut -d: -f7)"
    lk="$(passwd -S "$usr" 2>/dev/null | awk '{print $2}' || echo '')"
    if [[ "$sh" == *"nologin"* || "$sh" == *"false"* ]] && [[ "$lk" == "L" || "$lk" == "LK" ]]; then
        return 0
    fi
    return 1
}

# ==============================================================================
# KATEGORI 1: MANAJEMEN AKUN, SUDOERS, PERMISSIONS, & PAM (25 POIN)
# ==============================================================================
echo -e "${YELLOW}[Kategori 1] Akun, Sudoers, Permissions, & PAM (25 Poin):${NC}"

# 1.1 Akun berbahaya dibersihkan (7 Poin)
BAD_USERS=()
for u in lks_backdoor lks_guest lks_empty; do
    if ! user_is_disabled "$u"; then
        BAD_USERS+=("$u")
    fi
done
if [ "${#BAD_USERS[@]}" -eq 0 ]; then
    pass_item "1.1" 7 "Semua akun berbahaya (lks_backdoor, lks_guest, lks_empty) telah dihapus atau dikunci."
else
    fail_item "1.1" 7 "Akun berbahaya masih aktif: ${BAD_USERS[*]}." \
        "Hapus dengan 'sudo userdel -r <user>' atau kunci dengan 'sudo passwd -l <user> && sudo usermod -s /usr/sbin/nologin <user>'"
fi

# 1.2 Audit sudoers (6 Poin)
if visudo -c >/dev/null 2>&1 && [ -f "$SUDOERS_DROPIN" ]; then
    BAD_SUDO="$(grep -E '^[[:space:]]*[^#].*NOPASSWD' "$SUDOERS_DROPIN" || true)"
    GOOD_SUDO="$(grep -E '^[[:space:]]*lks_admin[[:space:]]+ALL=' "$SUDOERS_DROPIN" || true)"
    if [ -z "$BAD_SUDO" ] && [ -n "$GOOD_SUDO" ]; then
        pass_item "1.2" 6 "Sudoers valid (visudo -c), NOPASSWD lks_staff dihapus, aturan lks_admin terjaga."
    else
        fail_item "1.2" 6 "Aturan ${SUDOERS_DROPIN} masih mengandung NOPASSWD atau aturan lks_admin hilang." \
            "Edit dengan: sudo visudo -f ${SUDOERS_DROPIN}"
    fi
else
    fail_item "1.2" 6 "Sintaks sudoers tidak valid atau ${SUDOERS_DROPIN} hilang." "Periksa: sudo visudo -c"
fi

# 1.3 File permissions & world-writable (6 Poin)
KEY_STAT="$(stat -c '%a %U:%G' "${LAB_DIR}/config/kunci_ssh.key" 2>/dev/null || echo 'missing')"
DB_STAT="$(stat -c '%a %U:%G' "${LAB_DIR}/config/db_secret.conf" 2>/dev/null || echo 'missing')"
WEB_PERM="$(stat -c '%a' "$WEB_DIR" 2>/dev/null || echo 'missing')"
WEB_WW="$(find "$WEB_DIR" -perm -0002 2>/dev/null || true)"

if [ "$KEY_STAT" = "600 lks_admin:lks_tim" ] \
   && { [ "$DB_STAT" = "640 root:lks_tim" ] || [ "$DB_STAT" = "600 root:lks_tim" ]; } \
   && [ "$WEB_PERM" = "755" ] && [ -z "$WEB_WW" ]; then
    pass_item "1.3" 6 "Permission berkas kritis (kunci_ssh.key, db_secret.conf, /var/www/lks-portal) aman."
else
    fail_item "1.3" 6 "Permission belum sesuai (key='${KEY_STAT}', db='${DB_STAT}', web='${WEB_PERM}')." \
        "Target: kunci_ssh.key=600 lks_admin:lks_tim, db_secret.conf=640 root:lks_tim, /var/www/lks-portal=755 & bebas world-writable"
fi

# 1.4 Kebijakan chage & PAM pwquality (6 Poin)
ADM_MAX="$(chage -l lks_admin 2>/dev/null | awk -F: '/Maximum number of days/ {gsub(/ /,"",$2); print $2}' || echo '99999')"
ADM_WARN="$(chage -l lks_admin 2>/dev/null | awk -F: '/warning/ {gsub(/ /,"",$2); print $2}' || echo '0')"
PW_MINLEN="$(grep -E '^[[:space:]]*minlen[[:space:]]*=' /etc/security/pwquality.conf 2>/dev/null | tail -n1 | awk -F= '{gsub(/[[:space:]]/,"",$2); print $2}' || echo '0')"
PW_DCRED="$(grep -E '^[[:space:]]*dcredit[[:space:]]*=' /etc/security/pwquality.conf 2>/dev/null | tail -n1 | awk -F= '{gsub(/[[:space:]]/,"",$2); print $2}' || echo '0')"
PW_UCRED="$(grep -E '^[[:space:]]*ucredit[[:space:]]*=' /etc/security/pwquality.conf 2>/dev/null | tail -n1 | awk -F= '{gsub(/[[:space:]]/,"",$2); print $2}' || echo '0')"

if [[ "$ADM_MAX" =~ ^[0-9]+$ ]] && [ "$ADM_MAX" -le 90 ] && [ "$ADM_MAX" -gt 0 ] \
   && [[ "$ADM_WARN" =~ ^[0-9]+$ ]] && [ "$ADM_WARN" -ge 7 ] \
   && [[ "$PW_MINLEN" =~ ^[0-9]+$ ]] && [ "$PW_MINLEN" -ge 12 ] \
   && [ "$PW_DCRED" = "-1" ] && [ "$PW_UCRED" = "-1" ]; then
    pass_item "1.4" 6 "Kebijakan chage lks_admin (Max=${ADM_MAX}, Warn=${ADM_WARN}) & PAM pwquality (minlen=${PW_MINLEN}) aman."
else
    fail_item "1.4" 6 "Kebijakan chage/PAM belum memenuhi standar (Max=${ADM_MAX}, Warn=${ADM_WARN}, minlen=${PW_MINLEN}, dcredit=${PW_DCRED}, ucredit=${PW_UCRED})." \
        "Jalankan 'sudo chage -M 90 -W 7 lks_admin' & edit /etc/security/pwquality.conf (minlen=12, dcredit=-1, ucredit=-1)"
fi
echo ""

# ==============================================================================
# KATEGORI 2: PENGAMANAN SSH (/etc/ssh/sshd_config) (20 POIN)
# ==============================================================================
echo -e "${YELLOW}[Kategori 2] Pengamanan SSH (20 Poin):${NC}"

SSHD_VALID=0
SSHD_DUMP=""
if sshd -t >/dev/null 2>&1; then
    SSHD_VALID=1
    SSHD_DUMP="$(sshd -T 2>/dev/null || true)"
fi

# 2.1 PermitRootLogin (6 Poin)
PRL="$(echo "$SSHD_DUMP" | awk '$1=="permitrootlogin" {print $2; exit}')"
if [ "$SSHD_VALID" -eq 1 ] && { [ "$PRL" = "no" ] || [ "$PRL" = "prohibit-password" ]; }; then
    pass_item "2.1" 6 "PermitRootLogin diamankan (${PRL})."
else
    fail_item "2.1" 6 "PermitRootLogin masih belum aman (nilai: '${PRL:-invalid}')." \
        "Set 'PermitRootLogin no' di /etc/ssh/sshd_config lalu restart ssh"
fi

# 2.2 PermitEmptyPasswords, MaxAuthTries, & AllowUsers (7 Poin)
PEP="$(echo "$SSHD_DUMP" | awk '$1=="permitemptypasswords" {print $2; exit}')"
MAT="$(echo "$SSHD_DUMP" | awk '$1=="maxauthtries" {print $2; exit}')"
ALU="$(echo "$SSHD_DUMP" | awk '$1=="allowusers" {$1=""; gsub(/^[[:space:]]+/,""); print; exit}')"

if [ "$SSHD_VALID" -eq 1 ] && [ "$PEP" = "no" ] \
   && [[ "$MAT" =~ ^[0-9]+$ ]] && [ "$MAT" -le 4 ] && [ "$MAT" -gt 0 ] \
   && [ -n "$ALU" ]; then
    pass_item "2.2" 7 "SSH hardened: PermitEmptyPasswords=no, MaxAuthTries=${MAT}, AllowUsers='${ALU}'."
else
    fail_item "2.2" 7 "Parameter SSH belum lengkap (EmptyPw='${PEP}', MaxAuth='${MAT}', AllowUsers='${ALU:-kosong}')." \
        "Set PermitEmptyPasswords no, MaxAuthTries 3, dan AllowUsers <user_anda> lks_admin di /etc/ssh/sshd_config"
fi

# 2.3 SSH aktif & listening di port 22 (7 Poin)
SSH_UP=0
if [ "$SSHD_VALID" -eq 1 ] && { systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; } \
   && ss -tln 2>/dev/null | grep -qE ':22[[:space:]]'; then
    SSH_UP=1
    pass_item "2.3" 7 "Konfigurasi SSH valid (sshd -t) & layanan SSH aktif di port 22."
else
    fail_item "2.3" 7 "Layanan SSH tidak aktif atau konfigurasi tidak valid!" \
        "Validasi 'sudo sshd -t' lalu 'sudo systemctl restart ssh'"
fi
echo ""

# ==============================================================================
# KATEGORI 3: EXPOSED SERVICES, PROSES, CRONJOB, & WEB PRODUKSI (20 POIN)
# ==============================================================================
echo -e "${YELLOW}[Kategori 3] Exposed Services, Proses, Cron, & Web (20 Poin):${NC}"

# 3.1 Layanan berbahaya dimatikan & di-disable (8 Poin)
RISKY_ALIVE=()
for svc in lks-telnet lks-ftp lks-backdoor-svc; do
    if systemctl is-active --quiet "${svc}.service" || systemctl is-enabled --quiet "${svc}.service" 2>/dev/null; then
        RISKY_ALIVE+=("$svc")
    fi
done
RISKY_PORTS="$(ss -tln 2>/dev/null | grep -E ':(2323|2121|4444)[[:space:]]' || true)"

if [ "${#RISKY_ALIVE[@]}" -eq 0 ] && [ -z "$RISKY_PORTS" ]; then
    pass_item "3.1" 8 "Semua layanan berisiko (lks-telnet, lks-ftp, lks-backdoor-svc) di-stop & di-disable."
else
    fail_item "3.1" 8 "Masih ada layanan/port berbahaya aktif (${RISKY_ALIVE[*]:-port masih terbuka})." \
        "Jalankan: sudo systemctl disable --now lks-telnet lks-ftp lks-backdoor-svc"
fi

# 3.2 Cronjob ilegal & proses rogue dibersihkan (7 Poin)
ROGUE_PROC="$(pgrep -f "${LAB_DIR}/bin/[l]ks-rogue-proc" || true)"
if [ ! -f "$CRON_ROGUE" ] && [ -z "$ROGUE_PROC" ]; then
    pass_item "3.2" 7 "Cronjob ilegal (${CRON_ROGUE}) dihapus & proses rogue 'lks-rogue-proc' dihentikan."
else
    fail_item "3.2" 7 "Cronjob ilegal masih ada atau proses 'lks-rogue-proc' masih berjalan." \
        "Jalankan: sudo rm -f ${CRON_ROGUE} && sudo pkill -f lks-rogue-proc"
fi

# 3.3 Layanan web produksi (port 8080) tetap aktif (5 Poin)
WEB_UP=0
HTTP_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://127.0.0.1:8080/ 2>/dev/null || echo '000')"
if systemctl is-active --quiet lks-web.service && systemctl is-enabled --quiet lks-web.service 2>/dev/null && [ "$HTTP_CODE" = "200" ]; then
    WEB_UP=1
    pass_item "3.3" 5 "Layanan produksi lks-web.service aktif, enabled, & merespons HTTP 200 di port 8080."
else
    fail_item "3.3" 5 "Layanan produksi lks-web.service bermasalah (HTTP=${HTTP_CODE})!" \
        "Pastikan aktif: sudo systemctl enable --now lks-web.service"
fi
echo ""

# ==============================================================================
# KATEGORI 4: HOST FIREWALL UFW (20 POIN)
# ==============================================================================
echo -e "${YELLOW}[Kategori 4] Host Firewall UFW (20 Poin):${NC}"

UFW_OUT="$(ufw status verbose 2>/dev/null || true)"

# 4.1 UFW aktif + default deny incoming (7 Poin)
if echo "$UFW_OUT" | grep -qi "Status: active" \
   && echo "$UFW_OUT" | grep -qi "deny (incoming)" \
   && echo "$UFW_OUT" | grep -qi "allow (outgoing)"; then
    pass_item "4.1" 7 "UFW aktif dengan kebijakan default deny incoming & allow outgoing."
else
    fail_item "4.1" 7 "UFW belum aktif atau default policy belum deny incoming." \
        "Jalankan: sudo ufw default deny incoming && sudo ufw default allow outgoing && sudo ufw enable"
fi

# 4.2 Allowlist hanya port wajib (22 & 8080), hapus port berbahaya (8 Poin)
HAS_22="$(echo "$UFW_OUT" | grep -E '^(22|22/tcp|OpenSSH)[[:space:]]+ALLOW' || true)"
HAS_8080="$(echo "$UFW_OUT" | grep -E '^8080(/tcp)?[[:space:]]+ALLOW' || true)"
HAS_BAD_RULE="$(echo "$UFW_OUT" | grep -E '^(2323|2121|4444)(/tcp)?[[:space:]]+ALLOW' || true)"

if [ -n "$HAS_22" ] && [ -n "$HAS_8080" ] && [ -z "$HAS_BAD_RULE" ]; then
    pass_item "4.2" 8 "Allowlist UFW bersih: port 22 & 8080 diizinkan, port 2323/2121/4444 dihapus."
else
    fail_item "4.2" 8 "Aturan UFW belum sesuai allowlist (22 & 8080 wajib ALLOW, 2323/2121/4444 wajib dihapus)." \
        "Cek 'sudo ufw status numbered', hapus rule berbahaya dengan 'sudo ufw delete <nomor>', lalu allow 22/tcp & 8080/tcp"
fi

# 4.3 Persistensi UFW (5 Poin)
if systemctl is-enabled --quiet ufw 2>/dev/null; then
    pass_item "4.3" 5 "Layanan UFW enabled secara permanen pasca-reboot."
else
    fail_item "4.3" 5 "UFW belum enabled di systemd." "Jalankan: sudo systemctl enable ufw"
fi
echo ""

# ==============================================================================
# KATEGORI 5: LOGGING, MISCONFIGURATION, & DOKUMENTASI (15 POIN)
# ==============================================================================
echo -e "${YELLOW}[Kategori 5] Logging, Misconfiguration, & Dokumentasi (15 Poin):${NC}"

# 5.1 Logging aktif & bukti log utuh (5 Poin)
if { systemctl is-active --quiet systemd-journald || systemctl is-active --quiet rsyslog; } && [ -s "$AUTH_LOG" ]; then
    pass_item "5.1" 5 "Layanan logging aktif & berkas bukti log (${AUTH_LOG}) tetap utuh."
else
    fail_item "5.1" 5 "Layanan logging mati atau bukti log ${AUTH_LOG} hilang." \
        "Pastikan rsyslog/systemd-journald aktif dan jangan menghapus berkas log insiden."
fi

# 5.2 SUID & /tmp dropper dibersihkan (5 Poin)
SUID_OK=0
if [ ! -e "$SUID_BIN" ] || [ ! -u "$SUID_BIN" ]; then
    SUID_OK=1
fi
if [ "$SUID_OK" -eq 1 ] && [ ! -e "$TMP_DROPPER" ]; then
    pass_item "5.2" 5 "Bit SUID pada ${SUID_BIN} dicabut & dropper ${TMP_DROPPER} dihapus."
else
    fail_item "5.2" 5 "Masih ada bit SUID pada ${SUID_BIN} atau skrip ${TMP_DROPPER} belum dihapus." \
        "Jalankan: sudo chmod u-s ${SUID_BIN} && sudo rm -f ${TMP_DROPPER}"
fi

# 5.3 Laporan dokumentasi hardening (5 Poin)
REP_LINES=0
if [ -f "$REPORT_FILE" ]; then
    REP_LINES="$(grep -cve '^[[:space:]]*$' "$REPORT_FILE" 2>/dev/null || echo 0)"
fi
if [ "$REP_LINES" -ge 5 ]; then
    pass_item "5.3" 5 "Dokumentasi hardening ditemukan di ${REPORT_FILE} (${REP_LINES} baris)."
else
    fail_item "5.3" 5 "Laporan hardening di ${REPORT_FILE} belum dibuat atau kurang dari 5 baris." \
        "Catat minimal 5 poin perubahan hardening Anda di ${REPORT_FILE}"
fi
echo ""

# ==============================================================================
# PENALTI SERVICE AVAILABILITY & SKOR AKHIR
# ==============================================================================
if [ "$SSH_UP" -eq 0 ]; then
    PENALTY=$((PENALTY + 10))
    echo -e "${RED}[PENALTI -10] Layanan produksi wajib SSH (port 22) MATI!${NC}"
fi
if [ "$WEB_UP" -eq 0 ]; then
    PENALTY=$((PENALTY + 10))
    echo -e "${RED}[PENALTI -10] Layanan produksi wajib lks-web (port 8080) MATI!${NC}"
fi

FINAL_SCORE=$((SCORE - PENALTY))
[ "$FINAL_SCORE" -lt 0 ] && FINAL_SCORE=0

echo -e "${CYAN}================================================================${NC}"
echo -e "Skor Mentah       : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "Penalti Availability: ${RED}-${PENALTY}${NC}"
echo -e "SKOR AKHIR        : ${GREEN}${FINAL_SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}================================================================${NC}"

if [ "$FINAL_SCORE" -eq 100 ] && [ "$PENALTY" -eq 0 ]; then
    echo -e "${GREEN}SELAMAT! VM TARGET DEBIAN CLI BERHASIL DI-HARDENING SEMPURNA!${NC}"
    echo -e "CAPSTONE FLAG: ${CYAN}ARSINTEK{debian_target_red_to_blue_hardening_100}${NC}"
    if [ "$PERSIST_CHECK" -eq 0 ]; then
        echo -e "Tips: Jalankan ${YELLOW}sudo $0 --persistence-check${NC} untuk uji persistensi restart layanan."
    fi
else
    echo -e "${YELLOW}Masih ada item yang perlu diperbaiki. Ikuti petunjuk [FAIL] di atas lalu audit ulang.${NC}"
fi
echo ""
