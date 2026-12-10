#!/bin/bash

# ==========================================================
# Skrip Setup Lab Modul 1 (04): Simulasi Full Hardening LKS
# Mencakup 16 Indikator Rubrik Juri (Skala 0-100 Poin)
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
echo -e "${CYAN}   SETUP LAB 04 - SIMULASI FULL LINUX HARDENING (LKS)     ${NC}"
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

# 1. Bersihkan sisa simulasi sebelumnya agar idempoten
echo -e "${YELLOW}[1] Menyiapkan sandbox simulasi penuh di ${LAB_DIR}...${NC}"
for svc in lks-sim04-ssh lks-sim04-web lks-sim04-telnet lks-sim04-ftp; do
    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        $SUDO systemctl stop "${svc}.service" >/dev/null 2>&1 || true
        $SUDO systemctl disable "${svc}.service" >/dev/null 2>&1 || true
        $SUDO rm -f "/etc/systemd/system/${svc}.service"
    fi
done
$SUDO pkill -f "${LAB_DIR}/ssh/sshd_sim.conf" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-sim04-rev" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/svc_sim04_" >/dev/null 2>&1 || true
$SUDO pkill -f "http.server 8094" >/dev/null 2>&1 || true
$SUDO rm -rf "$LAB_DIR" "$SUDOERS_DROPIN" "$CRON_ROGUE" "$TMP_SHELL"

$SUDO mkdir -p \
    "$LAB_DIR/etc" \
    "$LAB_DIR/var/www" \
    "$LAB_DIR/ssh" \
    "$LAB_DIR/bin" \
    "$LAB_DIR/logs" \
    "$LAB_DIR/scripts"
$SUDO chmod 755 "$LAB_DIR" "$LAB_DIR/etc" "$LAB_DIR/var" "$LAB_DIR/ssh" "$LAB_DIR/bin" "$LAB_DIR/logs" "$LAB_DIR/scripts"
echo -e "    [${GREEN}OK${NC}] Struktur direktori sandbox siap."

# 2. KATEGORI 1: Akun, Grup, Sudoers, Permission, & Account Policy (25 Poin)
echo -e "${YELLOW}[2] Menyiapkan celah Kategori 1 (Akun, Sudoers, Permission, Policy)...${NC}"
if ! getent group lks_sim_grp >/dev/null 2>&1; then
    $SUDO groupadd lks_sim_grp
fi

if ! id lks_sim_admin >/dev/null 2>&1; then
    $SUDO useradd -m -s /bin/bash -G lks_sim_grp -c "Admin Produksi Simulasi 04" lks_sim_admin
else
    $SUDO usermod -aG lks_sim_grp -s /bin/bash lks_sim_admin
fi
echo "lks_sim_admin:SimAdmin2026!" | $SUDO chpasswd
$SUDO chage -M 99999 -W 0 lks_sim_admin

if ! id lks_sim_staff >/dev/null 2>&1; then
    $SUDO useradd -m -s /bin/bash -c "Staff Simulasi 04" lks_sim_staff
fi
$SUDO passwd -l lks_sim_staff >/dev/null 2>&1 || true

if id lks_sim_backdoor >/dev/null 2>&1; then
    $SUDO usermod -s /bin/bash lks_sim_backdoor >/dev/null 2>&1 || true
else
    $SUDO useradd -M -s /bin/bash -c "Rogue Backdoor User - Hapus!" lks_sim_backdoor
fi
echo "lks_sim_backdoor:BackdoorTemp2026!" | $SUDO chpasswd

if id lks_sim_weak >/dev/null 2>&1; then
    $SUDO usermod -s /bin/bash lks_sim_weak >/dev/null 2>&1 || true
else
    $SUDO useradd -M -s /bin/bash -c "Akun Password Lemah - Kunci!" lks_sim_weak
fi
echo "lks_sim_weak:123456" | $SUDO chpasswd

# Sudoers drop-in bermasalah
$SUDO tee "$SUDOERS_DROPIN" >/dev/null <<'EOF'
# Konfigurasi sudoers Simulasi Full Hardening Lab 04 (Rubrik 1.2)
# Hapus hak NOPASSWD: ALL milik lks_sim_staff, pertahankan aturan aman lks_sim_admin!
lks_sim_staff ALL=(ALL:ALL) NOPASSWD: ALL
lks_sim_admin ALL=(ALL) /usr/bin/systemctl status lks-sim04-web, /usr/bin/systemctl status lks-sim04-ssh
EOF
$SUDO chmod 440 "$SUDOERS_DROPIN"
$SUDO chown root:root "$SUDOERS_DROPIN"

# Berkas kritis dengan permission tidak aman (Rubrik 1.3)
$SUDO tee "$LAB_DIR/etc/shadow_sim" >/dev/null <<'EOF'
# Target: permission 640, owner root:lks_sim_grp
lks_sim_admin:$y$simulasiHashAman04:20400:0:90:7:::
EOF

$SUDO tee "$LAB_DIR/etc/id_rsa_sim" >/dev/null <<'EOF'
-----BEGIN SIMULATED OPENSSH PRIVATE KEY-----
KUNCI-SIMULASI-LAB-04-TARGET-CHMOD-600-OWNER-lks_sim_admin:lks_sim_grp
-----END SIMULATED OPENSSH PRIVATE KEY-----
EOF

$SUDO tee "$LAB_DIR/var/www/index.html" >/dev/null <<'EOF'
<!DOCTYPE html>
<html lang="id">
<head><meta charset="utf-8"><title>Portal Produksi Simulasi LKS 2027</title></head>
<body>
  <h1>Server Produksi Simulasi Hardening LKS (Port 8094)</h1>
  <p>Layanan wajib tetap aktif (HTTP 200) selama dan setelah proses hardening.</p>
</body>
</html>
EOF

$SUDO tee "$LAB_DIR/var/www/upload_test.txt" >/dev/null <<'EOF'
File web dengan permission 777 (world-writable) — perbaiki ke 644 dan direktori www ke 755!
EOF

$SUDO chown root:root "$LAB_DIR/etc/shadow_sim" "$LAB_DIR/etc/id_rsa_sim"
$SUDO chmod 666 "$LAB_DIR/etc/shadow_sim"
$SUDO chmod 777 "$LAB_DIR/etc/id_rsa_sim"
$SUDO chmod 777 "$LAB_DIR/var/www"
$SUDO chmod 644 "$LAB_DIR/var/www/index.html"
$SUDO chmod 777 "$LAB_DIR/var/www/upload_test.txt"
echo -e "    [${GREEN}OK${NC}] Celah Kategori 1 siap."

# 3. KATEGORI 2: SSH Simulasi pada 127.0.0.1:2244 (20 Poin)
echo -e "${YELLOW}[3] Menyiapkan celah Kategori 2 (SSH 127.0.0.1:2244)...${NC}"
SSHD_BIN="$(command -v sshd || true)"

$SUDO tee "$LAB_DIR/ssh/sshd_sim.conf" >/dev/null <<EOF
# Konfigurasi SSH Simulasi Lab 04 (Terisolasi di 127.0.0.1:2244)
Port 2244
ListenAddress 127.0.0.1
PidFile ${LAB_DIR}/ssh/sshd_sim.pid
HostKey ${LAB_DIR}/ssh/ssh_host_ed25519_key
UsePAM no
PasswordAuthentication yes

# --- PERBAIKI KONFIGURASI TIDAK AMAN DI BAWAH (RUBRIK 2.1 & 2.2) ---
PermitRootLogin yes
PermitEmptyPasswords yes
MaxAuthTries 12
# AllowUsers lks_sim_admin
EOF
$SUDO chmod 644 "$LAB_DIR/ssh/sshd_sim.conf"

$SUDO tee "$LAB_DIR/bin/restart-sim-ssh.sh" >/dev/null <<EOF
#!/bin/bash
set -euo pipefail
export PATH="\$PATH:/usr/sbin:/sbin"
SSHD_BIN="\$(command -v sshd || true)"
if [ -z "\$SSHD_BIN" ]; then
    echo "[ERROR] sshd tidak ditemukan."
    exit 1
fi
"\$SSHD_BIN" -t -f "${LAB_DIR}/ssh/sshd_sim.conf"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ] && [ -f /etc/systemd/system/lks-sim04-ssh.service ]; then
    systemctl restart lks-sim04-ssh.service
    systemctl is-active lks-sim04-ssh.service
else
    pkill -f "${LAB_DIR}/ssh/sshd_sim.conf" >/dev/null 2>&1 || true
    sleep 1
    "\$SSHD_BIN" -f "${LAB_DIR}/ssh/sshd_sim.conf"
    echo "active (standalone)"
fi
EOF
$SUDO chmod 755 "$LAB_DIR/bin/restart-sim-ssh.sh"

if [ -n "$SSHD_BIN" ]; then
    $SUDO mkdir -p /run/sshd
    $SUDO ssh-keygen -q -t ed25519 -N "" -f "$LAB_DIR/ssh/ssh_host_ed25519_key"
    $SUDO chmod 600 "$LAB_DIR/ssh/ssh_host_ed25519_key"

    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        $SUDO tee /etc/systemd/system/lks-sim04-ssh.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 04 Full Hardening Sim SSH Service (127.0.0.1:2244)
After=network.target

[Service]
Type=simple
ExecStartPre=${SSHD_BIN} -t -f ${LAB_DIR}/ssh/sshd_sim.conf
ExecStart=${SSHD_BIN} -D -f ${LAB_DIR}/ssh/sshd_sim.conf
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
        $SUDO systemctl daemon-reload
        $SUDO systemctl enable --now lks-sim04-ssh.service >/dev/null 2>&1
    else
        $SUDO "$SSHD_BIN" -f "$LAB_DIR/ssh/sshd_sim.conf"
    fi
    echo -e "    [${GREEN}OK${NC}] SSH simulasi aktif di 127.0.0.1:2244."
else
    echo -e "    [${YELLOW}WARN${NC}] 'openssh-server' belum terinstal (sudo apt install -y openssh-server)."
fi

# 4. KATEGORI 3: Exposed Services, Cronjob, Proses, & Web Produksi (20 Poin)
echo -e "${YELLOW}[4] Menyiapkan celah Kategori 3 (Services, Cron, Proses, & Web)...${NC}"
$SUDO tee "$LAB_DIR/bin/svc_sim04_telnet.py" >/dev/null <<'EOF'
#!/usr/bin/env python3
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", 2344))
s.listen(5)
while True:
    c, _ = s.accept()
    try:
        c.sendall(b"SIMULASI TELNET RENTAN (PORT 2344) - STOP & DISABLE!\r\n")
    except OSError:
        pass
    finally:
        c.close()
EOF

$SUDO tee "$LAB_DIR/bin/svc_sim04_ftp.py" >/dev/null <<'EOF'
#!/usr/bin/env python3
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", 2144))
s.listen(5)
while True:
    c, _ = s.accept()
    try:
        c.sendall(b"220 SIMULASI FTP ANONIM RENTAN (PORT 2144) - STOP & DISABLE!\r\n")
    except OSError:
        pass
    finally:
        c.close()
EOF

$SUDO tee "$LAB_DIR/bin/lks-sim04-rev" >/dev/null <<'EOF'
#!/bin/bash
# Simulasi proses backdoor mencurigakan (Rubrik 3.2 - HARUS DIHENTIKAN!)
while true; do
    sleep 60
done
EOF

$SUDO chmod 755 "$LAB_DIR/bin/svc_sim04_telnet.py" "$LAB_DIR/bin/svc_sim04_ftp.py" "$LAB_DIR/bin/lks-sim04-rev"

if [ "$HAS_SYSTEMD" -eq 1 ]; then
    $SUDO tee /etc/systemd/system/lks-sim04-web.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 04 Production Web Service (Port 8094 - WAJIB AKTIF)
After=network.target

[Service]
Type=simple
WorkingDirectory=${LAB_DIR}/var/www
ExecStart=/usr/bin/python3 -m http.server 8094 --bind 127.0.0.1
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO tee /etc/systemd/system/lks-sim04-telnet.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 04 Risky Telnet Service (Port 2344)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_sim04_telnet.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO tee /etc/systemd/system/lks-sim04-ftp.service >/dev/null <<EOF
[Unit]
Description=LKS Lab 04 Risky Anonymous FTP Service (Port 2144)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_sim04_ftp.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

    $SUDO systemctl daemon-reload
    $SUDO systemctl enable --now lks-sim04-web.service >/dev/null 2>&1
    $SUDO systemctl enable --now lks-sim04-telnet.service >/dev/null 2>&1
    $SUDO systemctl enable --now lks-sim04-ftp.service >/dev/null 2>&1
else
    $SUDO bash -c "nohup /usr/bin/python3 -m http.server 8094 --bind 127.0.0.1 --directory '${LAB_DIR}/var/www' </dev/null >/dev/null 2>&1 &"
    $SUDO bash -c "nohup /usr/bin/python3 '${LAB_DIR}/bin/svc_sim04_telnet.py' </dev/null >/dev/null 2>&1 &"
    $SUDO bash -c "nohup /usr/bin/python3 '${LAB_DIR}/bin/svc_sim04_ftp.py' </dev/null >/dev/null 2>&1 &"
fi

$SUDO bash -c "nohup '${LAB_DIR}/bin/lks-sim04-rev' </dev/null >/dev/null 2>&1 &"

$SUDO tee "$LAB_DIR/scripts/sim04_cron_job.sh" >/dev/null <<EOF
#!/bin/bash
echo "\$(date '+%F %T') rogue-sim04-cron" >> "${LAB_DIR}/logs/cron-sim.log"
EOF
$SUDO chmod 755 "$LAB_DIR/scripts/sim04_cron_job.sh"

$SUDO tee "$CRON_ROGUE" >/dev/null <<EOF
# Cronjob ilegal Simulasi Lab 04 (Rubrik 3.2 - Hapus file ini!)
*/5 * * * * root ${LAB_DIR}/scripts/sim04_cron_job.sh >/dev/null 2>&1
EOF
$SUDO chmod 644 "$CRON_ROGUE"
echo -e "    [${GREEN}OK${NC}] Web sah (8094), Telnet (2344), FTP (2144), proses rogue, & cron ilegal aktif."

# 5. KATEGORI 4: Host Firewall UFW dengan backup otomatis (20 Poin)
echo -e "${YELLOW}[5] Menyiapkan celah Kategori 4 (Host Firewall UFW)...${NC}"
if command -v ufw >/dev/null 2>&1; then
    if [ ! -d "$UFW_BACKUP_DIR" ]; then
        $SUDO mkdir -p "$UFW_BACKUP_DIR"
        if $SUDO ufw status 2>/dev/null | grep -qi "Status: active"; then
            echo "active" | $SUDO tee "$UFW_BACKUP_DIR/was_active" >/dev/null
        else
            echo "inactive" | $SUDO tee "$UFW_BACKUP_DIR/was_active" >/dev/null
        fi
        for f in /etc/ufw/user.rules /etc/ufw/user6.rules /etc/default/ufw /etc/ufw/ufw.conf; do
            [ -f "$f" ] && $SUDO cp -p "$f" "$UFW_BACKUP_DIR/"
        done
        echo -e "    [${GREEN}OK${NC}] Backup UFW asli tersimpan di ${UFW_BACKUP_DIR}."
    fi

    $SUDO ufw --force reset >/dev/null 2>&1 || true
    $SUDO ufw default allow incoming >/dev/null 2>&1 || true
    $SUDO ufw default allow outgoing >/dev/null 2>&1 || true
    $SUDO ufw allow 2344/tcp comment 'lks-sim04-telnet-rentan' >/dev/null 2>&1 || true
    $SUDO ufw allow 2144/tcp comment 'lks-sim04-ftp-rentan' >/dev/null 2>&1 || true
    $SUDO ufw --force disable >/dev/null 2>&1 || true
    echo -e "    [${GREEN}OK${NC}] UFW disiapkan pada kondisi rentan (inactive + port 2344 & 2144 terbuka)."
else
    echo -e "    [${YELLOW}WARN${NC}] 'ufw' belum terinstal (sudo apt install -y ufw)."
fi

# 6. KATEGORI 5: Logging, SUID, /tmp dropper, & Template Laporan (15 Poin)
echo -e "${YELLOW}[6] Menyiapkan celah Kategori 5 (Logs, SUID, /tmp)...${NC}"
TRUE_BIN="$(command -v true || echo /bin/true)"
$SUDO cp "$TRUE_BIN" "$LAB_DIR/bin/lks-sim-suid"
$SUDO chown root:root "$LAB_DIR/bin/lks-sim-suid"
$SUDO chmod 4755 "$LAB_DIR/bin/lks-sim-suid"

$SUDO tee "$TMP_SHELL" >/dev/null <<'EOF'
#!/bin/bash
# Skrip mencurigakan di /tmp (Simulasi Rubrik 5.2 - Segera hapus!)
echo "Simulasi payload ilegal di /tmp"
EOF
$SUDO chmod 755 "$TMP_SHELL"

$SUDO tee "$LAB_DIR/logs/auth-sim.log" >/dev/null <<'EOF'
Dec 17 08:01:05 srv-sim04 sshd[3001]: Failed password for root from 203.0.113.55 port 55101 ssh2
Dec 17 08:01:08 srv-sim04 sshd[3004]: Failed password for lks_sim_weak from 203.0.113.55 port 55109 ssh2
Dec 17 08:01:12 srv-sim04 sshd[3008]: Accepted password for lks_sim_backdoor from 203.0.113.55 port 55115 ssh2
Dec 17 08:02:01 srv-sim04 sudo: lks_sim_staff : TTY=pts/0 ; PWD=/tmp ; USER=root ; COMMAND=/bin/sh /tmp/lks-sim04-shell.sh
EOF
$SUDO chmod 644 "$LAB_DIR/logs/auth-sim.log"
echo -e "    [${GREEN}OK${NC}] Celah Kategori 5 siap."

echo ""
echo -e "${CYAN}==========================================================${NC}"
echo -e "${GREEN}SIMULASI FULL HARDENING LAB 04 SIAP DIKERJAKAN!${NC}"
echo -e "Lokasi sandbox : ${CYAN}${LAB_DIR}${NC}"
echo -e "Panduan soal   : ${CYAN}01-linux-hardening/04-full-hardening-sim/README.md${NC}"
echo -e "Audit Juri     : ${CYAN}./01-linux-hardening/04-full-hardening-sim/cek-sim04.sh${NC}"
echo -e "Uji Persistensi: ${CYAN}./01-linux-hardening/04-full-hardening-sim/cek-sim04.sh --persistence-check${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""
