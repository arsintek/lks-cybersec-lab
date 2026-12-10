#!/bin/bash

# ==========================================================
# Skrip Setup Lab Modul 1 (03): Services, Logs, & Misconfig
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
echo -e "${CYAN}   SETUP LAB 03 - EXPOSED SERVICES, LOGS, & MISCONFIG     ${NC}"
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

if ! command -v python3 >/dev/null 2>&1; then
    echo -e "${RED}[ERROR] python3 dibutuhkan untuk layanan simulasi lab.${NC}"
    exit 1
fi

HAS_SYSTEMD=0
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    HAS_SYSTEMD=1
fi

# 1. Bersihkan sisa lab sebelumnya agar idempoten
echo -e "${YELLOW}[1] Menyiapkan ruang sandbox di ${LAB_DIR}...${NC}"
for svc in lks-lab03-web lks-lab03-telnet lks-lab03-backdoor; do
    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        $SUDO systemctl stop "${svc}.service" >/dev/null 2>&1 || true
        $SUDO systemctl disable "${svc}.service" >/dev/null 2>&1 || true
        $SUDO rm -f "/etc/systemd/system/${svc}.service"
    fi
done
$SUDO pkill -f "${LAB_DIR}/bin/svc_" >/dev/null 2>&1 || true
$SUDO pkill -f "http.server 8088" >/dev/null 2>&1 || true
$SUDO rm -rf "$LAB_DIR" "$CRON_ROGUE" "$TMP_DROPPER"

$SUDO mkdir -p "$LAB_DIR/bin" "$LAB_DIR/www" "$LAB_DIR/logs" "$LAB_DIR/scripts"
$SUDO chmod 755 "$LAB_DIR" "$LAB_DIR/bin" "$LAB_DIR/www" "$LAB_DIR/logs" "$LAB_DIR/scripts"
echo -e "    [${GREEN}OK${NC}] Direktori sandbox siap."

# 2. Misi 1: Exposed Services & Production Web Service (Rubrik 3.1 & 3.3)
echo -e "${YELLOW}[2] Menjalankan layanan simulasi (1 Web Sah + 2 Exposed Services)...${NC}"

$SUDO tee "$LAB_DIR/www/index.html" >/dev/null <<'EOF'
<!DOCTYPE html>
<html lang="id">
<head><meta charset="utf-8"><title>Portal Produksi Lab 03 LKS</title></head>
<body>
  <h1>Layanan Web Produksi Aktif (Port 8088)</h1>
  <p>Status: OK - Jangan mematikan layanan ini saat hardening (Prinsip Availability).</p>
</body>
</html>
EOF

# Simulasi Telnet Listener (hanya bind 127.0.0.1:2323 - aman, tidak ekspos ke LAN)
$SUDO tee "$LAB_DIR/bin/svc_telnet_sim.py" >/dev/null <<'EOF'
#!/usr/bin/env python3
import socket

BANNER = (
    b"=== SIMULASI TELNET SERVER TIDAK TERENKRIPSI (PORT 2323) ===\r\n"
    b"Peringatan: Layanan ini berbahaya dan harus di-stop & di-disable!\r\n"
    b"FLAG 1: ARSINTEK{exposed_service_telnet_dimatikan}\r\n"
)

srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", 2323))
srv.listen(5)
while True:
    conn, _ = srv.accept()
    try:
        conn.sendall(BANNER)
    except OSError:
        pass
    finally:
        conn.close()
EOF

# Simulasi Backdoor Listener (hanya bind 127.0.0.1:4444 - aman, read-only banner)
$SUDO tee "$LAB_DIR/bin/svc_backdoor_sim.py" >/dev/null <<'EOF'
#!/usr/bin/env python3
import socket

BANNER = (
    b"[SIMULASI BACKDOOR LISTENER - PORT 4444]\r\n"
    b"Proses ini mensimulasikan listener mencurigakan (Rubrik 3.1).\r\n"
    b"Segera hentikan dan nonaktifkan layanan lks-lab03-backdoor!\r\n"
)

srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", 4444))
srv.listen(5)
while True:
    conn, _ = srv.accept()
    try:
        conn.sendall(BANNER)
    except OSError:
        pass
    finally:
        conn.close()
EOF

$SUDO chmod 755 "$LAB_DIR/bin/svc_telnet_sim.py" "$LAB_DIR/bin/svc_backdoor_sim.py"

if [ "$HAS_SYSTEMD" -eq 1 ]; then
    $SUDO tee /etc/systemd/system/lks-lab03-web.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 03 Legitimate Production Web Service (Port 8088)
After=network.target

[Service]
Type=simple
WorkingDirectory=${LAB_DIR}/www
ExecStart=/usr/bin/python3 -m http.server 8088 --bind 127.0.0.1
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO tee /etc/systemd/system/lks-lab03-telnet.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 03 Simulated Risky Telnet Service (Port 2323)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_telnet_sim.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO tee /etc/systemd/system/lks-lab03-backdoor.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 03 Simulated Rogue Backdoor Listener (Port 4444)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_backdoor_sim.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO systemctl daemon-reload
    $SUDO systemctl enable --now lks-lab03-web.service >/dev/null 2>&1
    $SUDO systemctl enable --now lks-lab03-telnet.service >/dev/null 2>&1
    $SUDO systemctl enable --now lks-lab03-backdoor.service >/dev/null 2>&1
    echo -e "    [${GREEN}OK${NC}] 3 unit systemd aktif: lks-lab03-web (8088), lks-lab03-telnet (2323), lks-lab03-backdoor (4444)."
else
    $SUDO bash -c "nohup /usr/bin/python3 -m http.server 8088 --bind 127.0.0.1 --directory '${LAB_DIR}/www' </dev/null >/dev/null 2>&1 &"
    $SUDO bash -c "nohup /usr/bin/python3 '${LAB_DIR}/bin/svc_telnet_sim.py' </dev/null >/dev/null 2>&1 &"
    $SUDO bash -c "nohup /usr/bin/python3 '${LAB_DIR}/bin/svc_backdoor_sim.py' </dev/null >/dev/null 2>&1 &"
    echo -e "    [${GREEN}OK${NC}] 3 layanan simulasi aktif (mode non-systemd): port 8088, 2323, 4444."
fi

# 3. Misi 2: Cronjob Mencurigakan (Rubrik 3.2)
echo -e "${YELLOW}[3] Membuat skenario Cronjob Ilegal (Rubrik 3.2)...${NC}"
$SUDO tee "$LAB_DIR/scripts/beacon_sim.sh" >/dev/null <<EOF
#!/bin/bash
# Simulasi skrip beacon cronjob (aman, hanya menulis baris log lokal)
echo "\$(date '+%F %T') [SIMULASI] rogue-cron heartbeat" >> "${LAB_DIR}/logs/beacon.log"
EOF
$SUDO chmod 755 "$LAB_DIR/scripts/beacon_sim.sh"

$SUDO tee "$CRON_ROGUE" >/dev/null <<EOF
# [AUDIT CRONJOB - FLAG 2] ARSINTEK{cronjob_backdoor_dibersihkan}
# Tugas: hapus berkas /etc/cron.d/lks-lab03-rogue agar persistensi ilegal hilang.
*/5 * * * * root ${LAB_DIR}/scripts/beacon_sim.sh >/dev/null 2>&1
EOF
$SUDO chmod 644 "$CRON_ROGUE"
echo -e "    [${GREEN}OK${NC}] Cronjob simulasi dibuat di ${CRON_ROGUE}."

# 4. Misi 3: Common Linux Misconfigurations — SUID & /tmp dropper (Rubrik 5.2)
echo -e "${YELLOW}[4] Membuat skenario Misconfiguration (SUID aman & skrip /tmp)...${NC}"
TRUE_BIN="$(command -v true || echo /bin/true)"
$SUDO cp "$TRUE_BIN" "$LAB_DIR/bin/lks-suid-sim"
$SUDO chown root:root "$LAB_DIR/bin/lks-suid-sim"
$SUDO chmod 4755 "$LAB_DIR/bin/lks-suid-sim"

$SUDO tee "$TMP_DROPPER" >/dev/null <<'EOF'
#!/bin/bash
# [MISCONFIGURATION TERDETEKSI - FLAG 3]
# Skrip mencurigakan di direktori /tmp yang harus dibersihkan (Rubrik 5.2).
# FLAG 3: ARSINTEK{tmp_dropper_dan_suid_terdeteksi}
echo "Ini hanya skrip simulasi latihan audit /tmp LKS Cyber Security."
EOF
$SUDO chmod 755 "$TMP_DROPPER"
echo -e "    [${GREEN}OK${NC}] Binary SUID simulasi (${LAB_DIR}/bin/lks-suid-sim) & ${TMP_DROPPER} siap diaudit."

# 5. Misi 4: Standalone Logs untuk Analisis Insiden (Rubrik 5.1)
echo -e "${YELLOW}[5] Membuat berkas Standalone Logs di ${LAB_DIR}/logs/...${NC}"
$SUDO tee "$LAB_DIR/logs/auth-incident.log" >/dev/null <<'EOF'
Dec 15 07:45:10 srv-lks sshd[2101]: Accepted publickey for lks_ops from 192.168.56.10 port 50112 ssh2
Dec 15 07:48:02 srv-lks sshd[2140]: Failed password for root from 198.51.100.77 port 44120 ssh2
Dec 15 07:48:05 srv-lks sshd[2142]: Failed password for root from 198.51.100.77 port 44125 ssh2
Dec 15 07:48:09 srv-lks sshd[2145]: Failed password for invalid user admin from 198.51.100.77 port 44131 ssh2
Dec 15 07:50:19 srv-lks sshd[2188]: Accepted password for lks_guest from 198.51.100.77 port 44199 ssh2
Dec 15 07:51:04 srv-lks sudo: lks_guest : TTY=pts/1 ; PWD=/tmp ; USER=root ; COMMAND=/bin/sh -c "/tmp/lks-lab03-dropper.sh # FLAG4=ARSINTEK{standalone_log_anomali_terungkap}"
Dec 15 07:52:30 srv-lks CRON[2210]: (root) CMD (/opt/lks-hardening-03/scripts/beacon_sim.sh)
EOF

$SUDO tee "$LAB_DIR/logs/nginx-access.log" >/dev/null <<'EOF'
192.168.56.10 - - [15/Dec/2026:07:40:01 +0700] "GET / HTTP/1.1" 200 412 "-" "Mozilla/5.0"
192.168.56.10 - - [15/Dec/2026:07:41:15 +0700] "GET /status HTTP/1.1" 200 128 "-" "curl/8.5.0"
198.51.100.77 - - [15/Dec/2026:07:47:10 +0700] "GET /../../etc/passwd HTTP/1.1" 400 150 "-" "python-requests/2.31"
198.51.100.77 - - [15/Dec/2026:07:47:22 +0700] "GET /login?user=admin'%20OR%20'1'='1 HTTP/1.1" 403 180 "-" "sqlmap/1.8"
198.51.100.77 - - [15/Dec/2026:07:47:55 +0700] "GET /backup.zip HTTP/1.1" 404 162 "-" "gobuster/3.6"
EOF
$SUDO chmod 644 "$LAB_DIR/logs/auth-incident.log" "$LAB_DIR/logs/nginx-access.log"
echo -e "    [${GREEN}OK${NC}] Standalone logs (auth-incident.log & nginx-access.log) siap dianalisis."

echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}LAB 03 (SERVICES, LOGS, & MISCONFIGURATIONS) SIAP!${NC}"
echo -e "Lokasi sandbox : ${CYAN}${LAB_DIR}${NC}"
echo -e "Panduan lab    : ${CYAN}01-linux-hardening/03-services-logs-misconfig/README.md${NC}"
echo -e "Audit nilai    : ${CYAN}./01-linux-hardening/03-services-logs-misconfig/cek-lab03.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
