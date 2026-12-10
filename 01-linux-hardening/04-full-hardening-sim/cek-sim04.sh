#!/bin/bash

# ==========================================================
# Skrip Audit Juri Lab 04: 16 Indikator Rubrik LKS (100 Poin)
# Mendukung --persistence-check (simulasi uji restart/reboot)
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

LAB_DIR="/opt/lks-hardening-04"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-sim04"
SSHD_CONF="${LAB_DIR}/ssh/sshd_sim.conf"
CRON_ROGUE="/etc/cron.d/lks-sim04-cron"
TMP_SHELL="/tmp/lks-sim04-shell.sh"
REPORT_FILE="${LAB_DIR}/laporan-hardening.md"

PERSIST_CHECK=0
for arg in "$@"; do
    case "$arg" in
        --persistence-check) PERSIST_CHECK=1 ;;
        -h|--help)
            echo "Penggunaan: $0 [--persistence-check]"
            echo "  --persistence-check  Restart layanan wajib sebelum audit untuk menguji persistensi."
            exit 0
            ;;
    esac
done

SCORE=0
PENALTY=0
MAX_SCORE=100

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   BLIND AUDIT RUBRIK JURI LKS - LAB 04 (16 INDIKATOR)    ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
fi

if [ ! -d "$LAB_DIR" ]; then
    echo -e "${RED}[ERROR] Direktori lab ${LAB_DIR} tidak ditemukan.${NC}"
    echo -e "Jalankan dulu: ${CYAN}./01-linux-hardening/04-full-hardening-sim/setup-sim04.sh${NC}"
    exit 1
fi

HAS_SYSTEMD=0
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    HAS_SYSTEMD=1
fi

if [ "$PERSIST_CHECK" -eq 1 ]; then
    echo -e "${YELLOW}[UJI PERSISTENSI] Me-restart layanan wajib & memuat ulang UFW...${NC}"
    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        $SUDO systemctl restart lks-sim04-ssh.service >/dev/null 2>&1 || true
        $SUDO systemctl restart lks-sim04-web.service >/dev/null 2>&1 || true
        if command -v ufw >/dev/null 2>&1; then
            $SUDO ufw reload >/dev/null 2>&1 || true
        fi
    fi
    sleep 1
    echo -e "    [${GREEN}OK${NC}] Uji restart layanan selesai."
    echo ""
fi

pass_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    SCORE=$((SCORE + pts))
    echo -e "  [${GREEN}P  +${pts}${NC}] (${code}) ${desc}"
}

fail_item() {
    local code="$1"
    local pts="$2"
    local desc="$3"
    local hint="$4"
    echo -e "  [${RED}T  0/${pts}${NC}] (${code}) ${desc}"
    echo -e "           ${YELLOW}Petunjuk:${NC} ${hint}"
}

# ==========================================================
# KATEGORI 1: MANAJEMEN AKUN, HAK AKSES, & PAM (25 POIN)
# ==========================================================
echo -e "${YELLOW}[Kategori 1] Manajemen Akun, Hak Akses, & PAM (25 Poin):${NC}"

# 1.1 Penghapusan/penguncian akun ilegal lks_sim_backdoor (7 Poin)
if ! id lks_sim_backdoor >/dev/null 2>&1; then
    pass_item "1.1" 7 "Akun backdoor 'lks_sim_backdoor' berhasil dihapus."
else
    BD_SH="$(getent passwd lks_sim_backdoor | cut -d: -f7)"
    BD_LK="$($SUDO passwd -S lks_sim_backdoor 2>/dev/null | awk '{print $2}' || echo '')"
    if [[ "$BD_SH" == *"nologin"* || "$BD_SH" == *"false"* ]] && [[ "$BD_LK" == "L" || "$BD_LK" == "LK" ]]; then
        pass_item "1.1" 7 "Akun backdoor 'lks_sim_backdoor' terkunci & shell nonaktif."
    else
        fail_item "1.1" 7 "Akun backdoor 'lks_sim_backdoor' masih aktif." \
            "Jalankan: sudo userdel lks_sim_backdoor (atau kunci & ubah shell ke /usr/sbin/nologin)"
    fi
fi

# 1.2 Audit hak akses sudo & NOPASSWD (7 Poin)
if $SUDO visudo -c >/dev/null 2>&1 && [ -f "$SUDOERS_DROPIN" ]; then
    BAD_SUDO="$($SUDO grep -E '^[[:space:]]*[^#].*NOPASSWD' "$SUDOERS_DROPIN" || true)"
    GOOD_SUDO="$($SUDO grep -E '^[[:space:]]*lks_sim_admin[[:space:]]+ALL=' "$SUDOERS_DROPIN" || true)"
    if [ -z "$BAD_SUDO" ] && [ -n "$GOOD_SUDO" ]; then
        pass_item "1.2" 7 "Sudoers valid (visudo -c), NOPASSWD dihapus, least-privilege lks_sim_admin terjaga."
    else
        fail_item "1.2" 7 "Aturan sudoers ${SUDOERS_DROPIN} masih mengandung NOPASSWD atau aturan admin hilang." \
            "Edit: sudo visudo -f ${SUDOERS_DROPIN}"
    fi
else
    fail_item "1.2" 7 "Sudoers tidak valid atau ${SUDOERS_DROPIN} hilang." "Cek: sudo visudo -c"
fi

# 1.3 Perbaikan permission berkas kritis (6 Poin)
SH_STAT="$(stat -c '%a %U:%G' "${LAB_DIR}/etc/shadow_sim" 2>/dev/null || echo 'missing')"
KEY_STAT="$(stat -c '%a %U:%G' "${LAB_DIR}/etc/id_rsa_sim" 2>/dev/null || echo 'missing')"
WWW_PERM="$(stat -c '%a' "${LAB_DIR}/var/www" 2>/dev/null || echo 'missing')"
WWW_WW="$(find "${LAB_DIR}/var/www" -perm -0002 2>/dev/null || true)"
if { [ "$SH_STAT" = "640 root:lks_sim_grp" ] || [ "$SH_STAT" = "600 root:lks_sim_grp" ]; } \
   && [ "$KEY_STAT" = "600 lks_sim_admin:lks_sim_grp" ] \
   && [ "$WWW_PERM" = "755" ] && [ -z "$WWW_WW" ]; then
    pass_item "1.3" 6 "Permission berkas kritis (shadow_sim, id_rsa_sim, var/www) sesuai prinsip Least Privilege."
else
    fail_item "1.3" 6 "Permission belum sesuai (shadow='${SH_STAT}', key='${KEY_STAT}', www='${WWW_PERM}')." \
        "Target: shadow_sim=640 root:lks_sim_grp, id_rsa_sim=600 lks_sim_admin:lks_sim_grp, var/www=755 & bebas world-writable"
fi

# 1.4 Kebijakan kata sandi & akun (5 Poin)
ADM_MAX="$($SUDO chage -l lks_sim_admin 2>/dev/null | awk -F: '/Maximum number of days/ {gsub(/ /,"",$2); print $2}' || echo '99999')"
ADM_WARN="$($SUDO chage -l lks_sim_admin 2>/dev/null | awk -F: '/warning/ {gsub(/ /,"",$2); print $2}' || echo '0')"
WEAK_OK=0
if ! id lks_sim_weak >/dev/null 2>&1; then
    WEAK_OK=1
else
    WEAK_LK="$($SUDO passwd -S lks_sim_weak 2>/dev/null | awk '{print $2}' || echo '')"
    [[ "$WEAK_LK" == "L" || "$WEAK_LK" == "LK" ]] && WEAK_OK=1
fi
if [[ "$ADM_MAX" =~ ^[0-9]+$ ]] && [ "$ADM_MAX" -gt 0 ] && [ "$ADM_MAX" -le 90 ] \
   && [[ "$ADM_WARN" =~ ^[0-9]+$ ]] && [ "$ADM_WARN" -ge 7 ] && [ "$WEAK_OK" -eq 1 ]; then
    pass_item "1.4" 5 "Account policy 'lks_sim_admin' (max=${ADM_MAX}d, warn=${ADM_WARN}d) & akun lemah 'lks_sim_weak' diamankan."
else
    fail_item "1.4" 5 "Kebijakan akun belum tuntas (admin max=${ADM_MAX}, warn=${ADM_WARN}; weak_locked=${WEAK_OK})." \
        "Jalankan: sudo chage -M 90 -W 7 lks_sim_admin && sudo passwd -l lks_sim_weak"
fi
echo ""

# ==========================================================
# KATEGORI 2: PENGAMANAN SSH & AKSES JARAK JAUH (20 POIN)
# ==========================================================
echo -e "${YELLOW}[Kategori 2] Pengamanan SSH & Akses Jarak Jauh (20 Poin):${NC}"

SSHD_BIN="$(command -v sshd || true)"
SSH_UP=0
if [ -z "$SSHD_BIN" ]; then
    fail_item "2.1" 6 "openssh-server belum terinstal." "sudo apt install -y openssh-server"
    fail_item "2.2" 7 "openssh-server belum terinstal." "sudo apt install -y openssh-server"
    fail_item "2.3" 7 "openssh-server belum terinstal." "sudo apt install -y openssh-server"
else
    SSHD_T="$($SUDO "$SSHD_BIN" -T -f "$SSHD_CONF" 2>/dev/null || true)"
    ROOT_L="$(echo "$SSHD_T" | awk '/^permitrootlogin / {print $2; exit}')"
    EMPTY_P="$(echo "$SSHD_T" | awk '/^permitemptypasswords / {print $2; exit}')"
    MAX_T="$(echo "$SSHD_T" | awk '/^maxauthtries / {print $2; exit}')"
    ALLOW_U="$(echo "$SSHD_T" | awk '/^allowusers / {$1=""; print $0}' | xargs || true)"

    if [ "$ROOT_L" = "no" ] || [ "$ROOT_L" = "prohibit-password" ]; then
        pass_item "2.1" 6 "PermitRootLogin aman (${ROOT_L})."
    else
        fail_item "2.1" 6 "PermitRootLogin belum aman (${ROOT_L:-?})." "Set PermitRootLogin no di ${SSHD_CONF}"
    fi

    if [ "$EMPTY_P" = "no" ] && [[ "$MAX_T" =~ ^[0-9]+$ ]] && [ "$MAX_T" -le 4 ] && echo " $ALLOW_U " | grep -qw "lks_sim_admin"; then
        pass_item "2.2" 7 "Autentikasi SSH diperkeras (EmptyPass=no, MaxAuthTries=${MAX_T}, AllowUsers=${ALLOW_U})."
    else
        fail_item "2.2" 7 "Autentikasi SSH belum lengkap (EmptyPass=${EMPTY_P:-?}, MaxAuthTries=${MAX_T:-?}, AllowUsers='${ALLOW_U}')." \
            "Set PermitEmptyPasswords no, MaxAuthTries 3, AllowUsers lks_sim_admin di ${SSHD_CONF}"
    fi

    SYNTAX_OK=0
    $SUDO "$SSHD_BIN" -t -f "$SSHD_CONF" >/dev/null 2>&1 && SYNTAX_OK=1
    $SUDO ss -tlnp 2>/dev/null | grep -q '127\.0\.0\.1:2244' && SSH_UP=1
    if [ "$SYNTAX_OK" -eq 1 ] && [ "$SSH_UP" -eq 1 ]; then
        pass_item "2.3" 7 "Sintaks SSH valid (sshd -t) & layanan SSH aktif di 127.0.0.1:2244 (Availability OK)."
    else
        fail_item "2.3" 7 "Layanan SSH simulasi tidak valid atau MATI (syntax=${SYNTAX_OK}, port_2244=${SSH_UP})." \
            "Uji: sudo sshd -t -f ${SSHD_CONF} lalu restart: sudo ${LAB_DIR}/bin/restart-sim-ssh.sh"
        PENALTY=$((PENALTY + 10))
        echo -e "           ${RED}[PENALTI AVAILABILITY -10]${NC} Layanan SSH wajib tidak aktif!"
    fi
fi
echo ""

# ==========================================================
# KATEGORI 3: PENGAMANAN LAYANAN & EXPOSED SERVICES (20 POIN)
# ==========================================================
echo -e "${YELLOW}[Kategori 3] Pengamanan Layanan & Exposed Services (20 Poin):${NC}"

# 3.1 Telnet (2344) & FTP (2144) dimatikan & disabled (8 Poin)
RISKY_UP=0
$SUDO ss -tlnp 2>/dev/null | grep -qE '127\.0\.0\.1:(2344|2144)' && RISKY_UP=1
RISKY_EN=0
if [ "$HAS_SYSTEMD" -eq 1 ]; then
    systemctl is-enabled lks-sim04-telnet.service >/dev/null 2>&1 && RISKY_EN=1
    systemctl is-enabled lks-sim04-ftp.service >/dev/null 2>&1 && RISKY_EN=1
fi
if [ "$RISKY_UP" -eq 0 ] && [ "$RISKY_EN" -eq 0 ]; then
    pass_item "3.1" 8 "Layanan berisiko (Telnet 2344 & FTP 2144) berhasil dihentikan & di-disable."
else
    fail_item "3.1" 8 "Layanan berisiko masih aktif atau enabled (port_open=${RISKY_UP}, enabled=${RISKY_EN})." \
        "Jalankan: sudo systemctl disable --now lks-sim04-telnet lks-sim04-ftp"
fi

# 3.2 Pembersihan proses & cronjob mencurigakan (7 Poin)
REV_UP=0
pgrep -f "${LAB_DIR}/bin/[l]ks-sim04-rev" >/dev/null 2>&1 && REV_UP=1
if [ ! -f "$CRON_ROGUE" ] && [ "$REV_UP" -eq 0 ]; then
    pass_item "3.2" 7 "Cronjob ilegal (${CRON_ROGUE}) & proses 'lks-sim04-rev' berhasil dibersihkan."
else
    fail_item "3.2" 7 "Masih ada cronjob ilegal atau proses mencurigakan (cron_exists=$( [ -f "$CRON_ROGUE" ] && echo 1 || echo 0 ), rev_running=${REV_UP})." \
        "Jalankan: sudo rm -f ${CRON_ROGUE} && sudo pkill -f lks-sim04-rev"
fi

# 3.3 Ketersediaan Layanan Produksi Web port 8094 (5 Poin + Penalti Availability)
WEB_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:8094/ || echo '000')"
if [ "$WEB_CODE" = "200" ]; then
    pass_item "3.3" 5 "Layanan produksi web (http://127.0.0.1:8094) merespons HTTP 200 (Availability OK)."
else
    fail_item "3.3" 5 "Layanan produksi web MATI (HTTP=${WEB_CODE})!" \
        "Hidupkan kembali: sudo systemctl start lks-sim04-web"
    PENALTY=$((PENALTY + 10))
    echo -e "           ${RED}[PENALTI AVAILABILITY -10]${NC} Layanan produksi wajib tidak boleh dimatikan!"
fi
echo ""

# ==========================================================
# KATEGORI 4: KONFIGURASI HOST FIREWALL — UFW (20 POIN)
# ==========================================================
echo -e "${YELLOW}[Kategori 4] Konfigurasi Host Firewall — UFW (20 Poin):${NC}"

if ! command -v ufw >/dev/null 2>&1; then
    fail_item "4.1" 7 "UFW belum terinstal." "sudo apt install -y ufw"
    fail_item "4.2" 8 "UFW belum terinstal." "sudo apt install -y ufw"
    fail_item "4.3" 5 "UFW belum terinstal." "sudo apt install -y ufw"
else
    UFW_V="$($SUDO ufw status verbose 2>/dev/null || true)"
    UFW_ACT=0
    echo "$UFW_V" | grep -qi "Status: active" && UFW_ACT=1

    # 4.1 Default deny incoming (7 Poin)
    if [ "$UFW_ACT" -eq 1 ] && echo "$UFW_V" | grep -qi "deny (incoming)"; then
        pass_item "4.1" 7 "Kebijakan UFW 'default deny (incoming)' aktif."
    else
        fail_item "4.1" 7 "UFW belum aktif atau kebijakan incoming bukan deny." \
            "Jalankan: sudo ufw default deny incoming && sudo ufw default allow outgoing && sudo ufw enable"
    fi

    # 4.2 Allowlist port spesifik (8 Poin)
    P22="$(echo "$UFW_V" | grep -E '^22(/tcp)?[[:space:]]+ALLOW IN' || true)"
    P2244="$(echo "$UFW_V" | grep -E '^2244(/tcp)?[[:space:]]+ALLOW IN' || true)"
    P8094="$(echo "$UFW_V" | grep -E '^8094(/tcp)?[[:space:]]+ALLOW IN' || true)"
    PBAD="$(echo "$UFW_V" | grep -E '^(2344|2144)(/tcp)?[[:space:]]+ALLOW IN' || true)"
    PANY="$(echo "$UFW_V" | grep -E '^Anywhere[[:space:]]+ALLOW IN[[:space:]]+Anywhere' || true)"
    if [ "$UFW_ACT" -eq 1 ] && [ -n "$P22" ] && [ -n "$P2244" ] && [ -n "$P8094" ] && [ -z "$PBAD" ] && [ -z "$PANY" ]; then
        pass_item "4.2" 8 "Allowlist UFW tepat (22/tcp, 2244/tcp, 8094/tcp; port 2344/2144 & ALLOW ANY bersih)."
    else
        fail_item "4.2" 8 "Aturan port UFW belum sesuai allowlist (wajib: 22, 2244, 8094; hapus: 2344, 2144)." \
            "Cek: sudo ufw status numbered -> hapus 2344/tcp & 2144/tcp, izinkan 22/tcp, 2244/tcp, 8094/tcp"
    fi

    # 4.3 Persistensi aturan firewall (5 Poin)
    UFW_PER=0
    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        systemctl is-enabled ufw >/dev/null 2>&1 && [ "$UFW_ACT" -eq 1 ] && UFW_PER=1
    else
        grep -qi '^ENABLED=yes' /etc/ufw/ufw.conf 2>/dev/null && [ "$UFW_ACT" -eq 1 ] && UFW_PER=1
    fi
    if [ "$UFW_PER" -eq 1 ]; then
        pass_item "4.3" 5 "Persistensi aturan firewall UFW aktif (enabled pasca-reboot)."
    else
        fail_item "4.3" 5 "UFW belum enabled untuk persistensi pasca-reboot." \
            "Jalankan: sudo systemctl enable ufw && sudo ufw enable"
    fi
fi
echo ""

# ==========================================================
# KATEGORI 5: LOGGING, MONITORING, & MISCONFIGURATIONS (15 POIN)
# ==========================================================
echo -e "${YELLOW}[Kategori 5] Logging, Monitoring, & Misconfigurations (15 Poin):${NC}"

# 5.1 Keaktifan layanan logging (5 Poin)
LOG_OK=0
if [ "$HAS_SYSTEMD" -eq 1 ]; then
    (systemctl is-active systemd-journald >/dev/null 2>&1 || systemctl is-active rsyslog >/dev/null 2>&1) && LOG_OK=1
else
    LOG_OK=1
fi
if [ "$LOG_OK" -eq 1 ] && [ -s "${LAB_DIR}/logs/auth-sim.log" ]; then
    pass_item "5.1" 5 "Layanan logging aktif & bukti log insiden terjaga utuh."
else
    fail_item "5.1" 5 "Layanan logging tidak aktif atau bukti log hilang." \
        "Cek: systemctl is-active systemd-journald rsyslog"
fi

# 5.2 Remediasi misconfiguration SUID & /tmp (5 Poin)
SUID_BAD="$(find "${LAB_DIR}/bin" -perm -4000 -type f 2>/dev/null || true)"
if [ -z "$SUID_BAD" ] && [ ! -e "$TMP_SHELL" ]; then
    pass_item "5.2" 5 "Bit SUID berbahaya dicabut & skrip ilegal '${TMP_SHELL}' dibersihkan."
else
    fail_item "5.2" 5 "Masih ada bit SUID atau skrip ilegal di /tmp." \
        "Jalankan: sudo chmod u-s ${LAB_DIR}/bin/lks-sim-suid && sudo rm -f ${TMP_SHELL}"
fi

# 5.3 Dokumentasi singkat / laporan perubahan (5 Poin)
REP_LINES=0
if [ -f "$REPORT_FILE" ]; then
    REP_LINES="$(grep -Ev '^[[:space:]]*(#|$)' "$REPORT_FILE" 2>/dev/null | wc -l | tr -d ' ')"
fi
if [ "$REP_LINES" -ge 5 ]; then
    pass_item "5.3" 5 "Laporan hardening lengkap tersedia di ${REPORT_FILE} (${REP_LINES} baris)."
else
    fail_item "5.3" 5 "Laporan ${REPORT_FILE} belum dibuat atau kurang dari 5 poin (${REP_LINES} baris)." \
        "Tulis minimal 5 poin perbaikan yang dilakukan ke ${REPORT_FILE}"
fi
echo ""

# Hitung Skor Akhir dengan Penalti Availability
FINAL_SCORE=$((SCORE - PENALTY))
if [ "$FINAL_SCORE" -lt 0 ]; then
    FINAL_SCORE=0
fi

echo -e "${CYAN}==========================================================${NC}"
echo -e "SKOR MENTAH RUBRIK (16 ITEM) : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "PENALTI AVAILABILITY         : ${RED}-${PENALTY}${NC}"
echo -e "NILAI AKHIR SIMULASI LAB 04  : ${CYAN}${FINAL_SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}==========================================================${NC}"

if [ "$FINAL_SCORE" -eq "$MAX_SCORE" ] && [ "$PENALTY" -eq 0 ]; then
    echo -e "${GREEN}LUAR BIASA! 16/16 Indikator Rubrik Juri LKS Terpenuhi (100/100)!${NC}"
    echo -e "${GREEN}CAPSTONE FLAG: ARSINTEK{lks_hardening_rubrik_juri_100_persen}${NC}"
elif [ "$FINAL_SCORE" -ge 80 ]; then
    echo -e "${YELLOW}SANGAT BAIK! Cek item tersisa dan uji ulang dengan --persistence-check.${NC}"
else
    echo -e "${YELLOW}Terus berlatih! Perbaiki seluruh indikator [T] di atas sesuai petunjuk.${NC}"
fi
echo ""
