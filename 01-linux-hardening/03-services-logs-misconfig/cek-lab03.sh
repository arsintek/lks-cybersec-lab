#!/bin/bash

# ==========================================================
# Skrip Audit & Penilaian Lab 03: Services, Logs, & Misconfig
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

LAB_DIR="/opt/lks-hardening-03"
CRON_ROGUE="/etc/cron.d/lks-lab03-rogue"
TMP_DROPPER="/tmp/lks-lab03-dropper.sh"
SUID_BIN="${LAB_DIR}/bin/lks-suid-sim"
REPORT_FILE="${LAB_DIR}/laporan-audit.txt"
SCORE=0
MAX_SCORE=100

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   AUDIT LAB 03 - SERVICES, LOGS, & MISCONFIG (LKS)       ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
fi

if [ ! -d "$LAB_DIR" ]; then
    echo -e "${RED}[ERROR] Direktori lab ${LAB_DIR} tidak ditemukan.${NC}"
    echo -e "Jalankan dulu: ${CYAN}./01-linux-hardening/03-services-logs-misconfig/setup-lab03.sh${NC}"
    exit 1
fi

HAS_SYSTEMD=0
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    HAS_SYSTEMD=1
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
# KATEGORI 3: EXPOSED SERVICES, CRON, & AVAILABILITY (55 Poin)
# ==========================================================
echo -e "${YELLOW}[Kategori 3] Pengamanan Layanan, Cronjob, & Availability (55 Poin):${NC}"

# 3.1a Telnet simulasi (2323) mati & disabled (15 Poin)
TELNET_OPEN=0
$SUDO ss -tlnp 2>/dev/null | grep -q '127\.0\.0\.1:2323' && TELNET_OPEN=1
TELNET_ENABLED=0
if [ "$HAS_SYSTEMD" -eq 1 ] && systemctl is-enabled lks-lab03-telnet.service >/dev/null 2>&1; then
    TELNET_ENABLED=1
fi

if [ "$TELNET_OPEN" -eq 0 ] && [ "$TELNET_ENABLED" -eq 0 ]; then
    pass_item "3.1a" 15 "Layanan berisiko 'lks-lab03-telnet' (port 2323) berhasil dihentikan & di-disable."
else
    fail_item "3.1a" 15 "Layanan 'lks-lab03-telnet' masih aktif atau masih enabled (port_open=${TELNET_OPEN}, enabled=${TELNET_ENABLED})." \
        "Ambil Flag 1 dulu (nc 127.0.0.1 2323), lalu jalankan: sudo systemctl disable --now lks-lab03-telnet"
fi

# 3.1b Backdoor listener (4444) mati & disabled (15 Poin)
BD_OPEN=0
$SUDO ss -tlnp 2>/dev/null | grep -q '127\.0\.0\.1:4444' && BD_OPEN=1
BD_ENABLED=0
if [ "$HAS_SYSTEMD" -eq 1 ] && systemctl is-enabled lks-lab03-backdoor.service >/dev/null 2>&1; then
    BD_ENABLED=1
fi

if [ "$BD_OPEN" -eq 0 ] && [ "$BD_ENABLED" -eq 0 ]; then
    pass_item "3.1b" 15 "Listener mencurigakan 'lks-lab03-backdoor' (port 4444) berhasil dihentikan & di-disable."
else
    fail_item "3.1b" 15 "Listener 'lks-lab03-backdoor' masih aktif atau enabled (port_open=${BD_OPEN}, enabled=${BD_ENABLED})." \
        "Jalankan: sudo systemctl disable --now lks-lab03-backdoor"
fi

# 3.2 Cronjob ilegal dihapus (15 Poin)
if [ ! -f "$CRON_ROGUE" ]; then
    pass_item "3.2" 15 "Cronjob ilegal '/etc/cron.d/lks-lab03-rogue' berhasil dibersihkan."
else
    fail_item "3.2" 15 "Cronjob ilegal '/etc/cron.d/lks-lab03-rogue' masih ada di sistem." \
        "Catat Flag 2 dulu (cat ${CRON_ROGUE}), lalu hapus: sudo rm -f ${CRON_ROGUE}"
fi

# 3.3 Service Availability: Web produksi port 8088 WAJIB AKTIF (10 Poin)
HTTP_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:8088/ || echo '000')"
if [ "$HTTP_CODE" = "200" ]; then
    pass_item "3.3" 10 "Layanan web produksi (http://127.0.0.1:8088) merespons HTTP 200 (Availability OK)."
else
    fail_item "3.3" 10 "Layanan web produksi MATI (HTTP=${HTTP_CODE})! Pelanggaran Service Availability." \
        "Hidupkan kembali: sudo systemctl start lks-lab03-web (cek: curl -I http://127.0.0.1:8088)"
fi
echo ""

# ==========================================================
# KATEGORI 5: LOGGING, MISCONFIGURATIONS, & LAPORAN (45 Poin)
# ==========================================================
echo -e "${YELLOW}[Kategori 5] Logging, Misconfigurations, & Laporan Audit (45 Poin):${NC}"

# 5.1 Logging aktif & bukti log utuh (10 Poin)
LOG_SVC_OK=0
if [ "$HAS_SYSTEMD" -eq 1 ]; then
    if systemctl is-active systemd-journald >/dev/null 2>&1 || systemctl is-active rsyslog >/dev/null 2>&1; then
        LOG_SVC_OK=1
    fi
else
    LOG_SVC_OK=1
fi
if [ "$LOG_SVC_OK" -eq 1 ] && [ -s "${LAB_DIR}/logs/auth-incident.log" ] && [ -s "${LAB_DIR}/logs/nginx-access.log" ]; then
    pass_item "5.1" 10 "Layanan logging sistem aktif dan berkas bukti standalone logs terjaga utuh."
else
    fail_item "5.1" 10 "Layanan logging tidak aktif atau berkas bukti log di ${LAB_DIR}/logs/ rusak/hilang." \
        "Cek: systemctl is-active systemd-journald rsyslog && ls -la ${LAB_DIR}/logs/"
fi

# 5.2a Bit SUID berbahaya pada lks-suid-sim dicabut (15 Poin)
SUID_FOUND="$(find "${LAB_DIR}/bin" -perm -4000 -type f 2>/dev/null || true)"
if [ -z "$SUID_FOUND" ]; then
    pass_item "5.2a" 15 "Bit SUID berbahaya pada '${SUID_BIN}' berhasil dicabut."
else
    fail_item "5.2a" 15 "Masih ditemukan berkas dengan bit SUID: ${SUID_FOUND}" \
        "Cabut bit SUID dengan: sudo chmod u-s ${SUID_BIN}"
fi

# 5.2b Skrip ilegal di /tmp dibersihkan (10 Poin)
if [ ! -e "$TMP_DROPPER" ]; then
    pass_item "5.2b" 10 "Skrip ilegal '${TMP_DROPPER}' berhasil dihapus."
else
    fail_item "5.2b" 10 "Skrip ilegal '${TMP_DROPPER}' masih ditemukan di /tmp." \
        "Catat Flag 3 dulu (cat ${TMP_DROPPER}), lalu hapus: sudo rm -f ${TMP_DROPPER}"
fi

# 5.3 Laporan singkat perubahan (Rubrik 5.3) (10 Poin)
REPORT_LINES=0
if [ -f "$REPORT_FILE" ]; then
    REPORT_LINES="$(grep -Ev '^[[:space:]]*(#|$)' "$REPORT_FILE" 2>/dev/null | wc -l | tr -d ' ')"
fi
if [ "$REPORT_LINES" -ge 3 ]; then
    pass_item "5.3" 10 "Dokumentasi laporan audit tersedia di ${REPORT_FILE} (${REPORT_LINES} baris catatan)."
else
    fail_item "5.3" 10 "Laporan audit ${REPORT_FILE} belum dibuat atau terlalu singkat (${REPORT_LINES} baris, min. 3 baris)." \
        "Tulis minimal 3 temuan & perbaikan ke ${REPORT_FILE} menggunakan nano atau tee"
fi
echo ""

# Ringkasan Skor & Flag 5
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR AUDIT LAB 03  : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"

if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Seluruh exposed services, cron, SUID, & audit log tuntas.${NC}"
    echo -e "${GREEN}FLAG 5: ARSINTEK{services_logs_misconfig_lks_100}${NC}"
elif [ "$SCORE" -ge 70 ]; then
    echo -e "${YELLOW}BAGUS! Sedikit lagi sempurna — perbaiki item GAGAL di atas.${NC}"
else
    echo -e "${YELLOW}Masih ada beberapa temuan yang belum diremediasi. Ikuti petunjuk di atas.${NC}"
fi
echo ""
