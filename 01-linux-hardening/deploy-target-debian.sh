#!/bin/bash

# ==============================================================================
# Skrip Deploy VM Target Debian CLI - Modul 1: Linux Hardening (All-in-One)
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
#
# TUJUAN:
#   Menyiapkan 1 VM target Debian CLI yang sengaja memiliki seluruh celah
#   konfigurasi (misconfiguration) sesuai materi Modul 1 (Lab 01 s.d. Lab 04)
#   untuk latihan audit & hardening oleh siswa.
#
# KEAMANAN:
#   - AMAN & NON-DESTRUKTIF: Tidak membuka backdoor/reverse shell sungguhan.
#     Semua service berbahaya (Telnet/FTP/Backdoor) hanya listener simulasi
#     read-only banner (tidak mengeksekusi perintah jarak jauh).
#   - Jalankan HANYA di VM target latihan (Debian CLI), bukan di server/PC utama.
#   - Disarankan membuat Snapshot VM sebelum menjalankan skrip ini.
#
# PENGGUNAAN:
#   chmod +x deploy-target-debian.sh
#   sudo ./deploy-target-debian.sh          # dengan konfirmasi interaktif
#   sudo ./deploy-target-debian.sh --yes    # tanpa konfirmasi
# ==============================================================================

set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"
export DEBIAN_FRONTEND=noninteractive

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-target"
WEB_DIR="/var/www/lks-portal"
BACKUP_DIR="/var/backups/lks-target-backup"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-target"
CRON_ROGUE="/etc/cron.d/lks-rogue-cron"
TMP_DROPPER="/tmp/lks-dropper.sh"
SUID_BIN="/usr/local/bin/lks-suid-sim"
AUTH_LOG="/var/log/lks-auth-incident.log"
WEB_LOG="/var/log/lks-web-access.log"

AUTO_YES=0
for arg in "$@"; do
    case "$arg" in
        -y|--yes) AUTO_YES=1 ;;
        -h|--help)
            echo "Penggunaan: sudo $0 [--yes]"
            echo "  -y, --yes   Lewati prompt konfirmasi."
            exit 0
            ;;
    esac
done

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}================================================================${NC}"
echo -e "${CYAN}   DEPLOY VM TARGET DEBIAN CLI - MODUL 1 LINUX HARDENING (LKS)  ${NC}"
echo -e "${CYAN}================================================================${NC}"
echo ""

# ------------------------------------------------------------------------------
# 0. Pagar Pengaman: Wajib root & konfirmasi agar tidak salah host
# ------------------------------------------------------------------------------
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo -e "${RED}[ERROR] Skrip ini harus dijalankan sebagai root (gunakan sudo).${NC}"
    echo -e "Contoh: ${CYAN}sudo $0${NC}"
    exit 1
fi

if [ ! -f /etc/debian_version ]; then
    echo -e "${YELLOW}[WARN] Sistem ini bukan Debian/Ubuntu. Beberapa konfigurasi mungkin berbeda.${NC}"
fi

CURRENT_ADMIN="${SUDO_USER:-$(logname 2>/dev/null || echo root)}"

if [ "$AUTO_YES" -ne 1 ]; then
    echo -e "${YELLOW}[PERINGATAN]${NC} Skrip ini akan sengaja menurunkan keamanan VM ini"
    echo "             (user dummy, sudoers, SSH, UFW, service simulasi, cronjob)"
    echo "             untuk keperluan latihan Linux Hardening Modul 1."
    echo -e "             Pastikan Anda menjalankan ini di ${CYAN}VM Target Debian CLI${NC}!"
    echo ""
    read -r -p "Lanjutkan deploy skenario target di VM ini? (ketik 'YA'): " CONFIRM
    if [ "$CONFIRM" != "YA" ]; then
        echo -e "${RED}[BATAL] Deploy dibatalkan oleh pengguna.${NC}"
        exit 0
    fi
    echo ""
fi

# ------------------------------------------------------------------------------
# 1. Instalasi Prasyarat Debian CLI
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[1/9] Memeriksa & menginstal paket prasyarat Debian CLI...${NC}"
PKGS_NEEDED=()
for pkg in openssh-server ufw python3 cron libpam-pwquality rsyslog curl iproute2 sudo; do
    if ! dpkg -s "$pkg" >/dev/null 2>&1; then
        PKGS_NEEDED+=("$pkg")
    fi
done

if [ "${#PKGS_NEEDED[@]}" -gt 0 ]; then
    echo -e "      Menginstal: ${CYAN}${PKGS_NEEDED[*]}${NC}"
    apt-get update -qq
    apt-get install -y -qq "${PKGS_NEEDED[@]}"
fi
systemctl enable --now cron rsyslog >/dev/null 2>&1 || true
echo -e "      [${GREEN}OK${NC}] Semua paket prasyarat siap."

# ------------------------------------------------------------------------------
# 2. Bersihkan Sisa Deploy Sebelumnya (Idempoten) & Siapkan Direktori
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[2/9] Menyiapkan direktori lab & backup konfigurasi asli...${NC}"
for svc in lks-web lks-telnet lks-ftp lks-backdoor-svc; do
    systemctl stop "${svc}.service" >/dev/null 2>&1 || true
    systemctl disable "${svc}.service" >/dev/null 2>&1 || true
    rm -f "/etc/systemd/system/${svc}.service"
done
pkill -f "${LAB_DIR}/bin/[l]ks-rogue-proc" >/dev/null 2>&1 || true
rm -rf "$LAB_DIR" "$WEB_DIR" "$SUDOERS_DROPIN" "$CRON_ROGUE" "$TMP_DROPPER" "$SUID_BIN"

mkdir -p "$BACKUP_DIR"
[ -f /etc/ssh/sshd_config ] && [ ! -f "$BACKUP_DIR/sshd_config.orig" ] && cp -p /etc/ssh/sshd_config "$BACKUP_DIR/sshd_config.orig"
[ -f /etc/security/pwquality.conf ] && [ ! -f "$BACKUP_DIR/pwquality.conf.orig" ] && cp -p /etc/security/pwquality.conf "$BACKUP_DIR/pwquality.conf.orig"

mkdir -p \
    "$LAB_DIR/arsip/2025/public" \
    "$LAB_DIR/arsip/2026/internal" \
    "$LAB_DIR/config" \
    "$LAB_DIR/bin" \
    "$LAB_DIR/scripts" \
    "$LAB_DIR/logs" \
    "$WEB_DIR"
chmod 755 "$LAB_DIR" "$LAB_DIR/config" "$LAB_DIR/bin" "$LAB_DIR/scripts" "$LAB_DIR/logs"
echo -e "      [${GREEN}OK${NC}] Direktori lab siap & backup asli disimpan di ${BACKUP_DIR}."

# ------------------------------------------------------------------------------
# 3. Kategori 1: User Sah, User Berbahaya, Account Policy & PAM
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[3/9] Membuat user sah, user berbahaya, & melemahkan PAM pwquality...${NC}"

# Grup resmi
getent group lks_tim >/dev/null 2>&1 || groupadd lks_tim

# User resmi: lks_admin (password valid, tapi belum ada kebijakan rotasi password)
if ! id lks_admin >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G lks_tim -c "Admin Resmi Produksi LKS" lks_admin
else
    usermod -aG lks_tim -s /bin/bash lks_admin
fi
echo "lks_admin:LksAdmin2026!" | chpasswd
chage -M 99999 -W 0 lks_admin

# User staff: lks_staff (nanti diberi sudoers NOPASSWD berbahaya)
if ! id lks_staff >/dev/null 2>&1; then
    useradd -m -s /bin/bash -c "Staff Operasional LKS" lks_staff
fi
echo "lks_staff:StaffLks2026!" | chpasswd

# User berbahaya #1: akun backdoor aktif (harus dihapus / dikunci + nologin)
if id lks_backdoor >/dev/null 2>&1; then
    usermod -s /bin/bash lks_backdoor
else
    useradd -m -s /bin/bash -c "Backdoor Account - ARSINTEK{audit_user_passwd_sukses}" lks_backdoor
fi
echo "lks_backdoor:Backdoor2026!" | chpasswd
passwd -u lks_backdoor >/dev/null 2>&1 || true

# User berbahaya #2: akun guest tak terpakai dengan password lemah (harus dikunci/dihapus)
if id lks_guest >/dev/null 2>&1; then
    usermod -s /bin/bash lks_guest
else
    useradd -M -s /bin/bash -c "Akun Guest Password Lemah" lks_guest
fi
echo "lks_guest:123456" | chpasswd
passwd -u lks_guest >/dev/null 2>&1 || true

# User berbahaya #3: akun dengan password kosong di /etc/shadow (harus dikunci/dihapus)
if id lks_empty >/dev/null 2>&1; then
    usermod -s /bin/bash lks_empty
else
    useradd -M -s /bin/bash -c "Akun Tanpa Password - Bahaya!" lks_empty
fi
passwd -d lks_empty >/dev/null 2>&1 || true

# Sudoers drop-in berbahaya (NOPASSWD: ALL untuk lks_staff, least-privilege untuk lks_admin)
cat > "$SUDOERS_DROPIN" <<'EOF'
# ==========================================================
# Konfigurasi Sudoers Target Modul 1 (Rubrik 1.2)
# TUGAS SISWA:
#   1. Hapus baris NOPASSWD: ALL milik lks_staff yang berbahaya!
#   2. PERTAHANKAN aturan least-privilege milik lks_admin.
#   3. Validasi sintaks dengan: sudo visudo -c
# ==========================================================
lks_staff ALL=(ALL:ALL) NOPASSWD: ALL
lks_admin ALL=(ALL) /usr/bin/systemctl status lks-web, /usr/bin/ss
EOF
chmod 440 "$SUDOERS_DROPIN"
chown root:root "$SUDOERS_DROPIN"

# Lemahkan /etc/security/pwquality.conf (Target siswa: minlen >= 12, dcredit = -1, ucredit = -1)
cat > /etc/security/pwquality.conf <<'EOF'
# Konfigurasi PAM pwquality (Sengaja dilemahkan untuk latihan Modul 1)
# Target Hardening: minlen = 12, dcredit = -1, ucredit = -1
minlen = 6
dcredit = 0
ucredit = 0
EOF
chmod 644 /etc/security/pwquality.conf

echo -e "      [${GREEN}OK${NC}] User (lks_admin, lks_staff, lks_backdoor, lks_guest, lks_empty), sudoers, & PAM siap."

# ------------------------------------------------------------------------------
# 4. Kategori 1 (Lanjutan): File Permissions, World-Writable, & Hidden File
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[4/9] Membuat file permission bermasalah (777/666) & hidden file...${NC}"

cat > "$LAB_DIR/arsip/2025/public/readme.txt" <<'EOF'
Arsip publik server target LKS Cyber Security.
Gunakan ls -la atau find untuk memeriksa berkas tersembunyi di /opt/lks-target/arsip/.
EOF

cat > "$LAB_DIR/arsip/2026/internal/.catatan_rahasia" <<'EOF'
[HIDDEN FILE TERDETEKSI]
Bagus! Anda menemukan berkas tersembunyi di server target.
FLAG: ARSINTEK{navigasi_hidden_file_terbongkar}
EOF
chmod 644 "$LAB_DIR/arsip/2026/internal/.catatan_rahasia"

cat > "$LAB_DIR/config/kunci_ssh.key" <<'EOF'
-----BEGIN SIMULATED PRIVATE KEY-----
INI-HANYA-SIMULASI-KUNCI-SSH-TARGET-CHMOD-600-OWNER-lks_admin:lks_tim
-----END SIMULATED PRIVATE KEY-----
EOF

cat > "$LAB_DIR/config/db_secret.conf" <<'EOF'
# Berkas kredensial sensitif (Target: chmod 640, chown root:lks_tim)
DB_HOST=127.0.0.1
DB_USER=portal_app
DB_PASS=SimulasiRahasiaLKS2026!
EOF

cat > "$WEB_DIR/index.html" <<'EOF'
<!DOCTYPE html>
<html lang="id">
<head><meta charset="utf-8"><title>Portal Produksi Target LKS</title></head>
<body>
  <h1>Portal Web Produksi (Port 8080)</h1>
  <p>Status: AKTIF. Layanan ini WAJIB tetap hidup selama dan setelah proses hardening.</p>
</body>
</html>
EOF

cat > "$WEB_DIR/config_bocor.txt" <<'EOF'
[MISCONFIGURATION - WORLD WRITABLE]
File ini dan direktori /var/www/lks-portal semula memiliki permission 777!
Perbaiki permission direktori ke 755 dan file ini ke 644.
FLAG: ARSINTEK{world_writable_ditemukan_chmod_aman}
EOF

chown root:root "$LAB_DIR/config/kunci_ssh.key" "$LAB_DIR/config/db_secret.conf"
chmod 777 "$LAB_DIR/config/kunci_ssh.key"
chmod 666 "$LAB_DIR/config/db_secret.conf"
chmod 777 "$WEB_DIR"
chmod 644 "$WEB_DIR/index.html"
chmod 777 "$WEB_DIR/config_bocor.txt"
echo -e "      [${GREEN}OK${NC}] Berkas permission 777/666 & hidden file siap diaudit."

# ------------------------------------------------------------------------------
# 5. Kategori 2: Pengamanan SSH Asli (/etc/ssh/sshd_config)
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[5/9] Mengonfigurasi /etc/ssh/sshd_config pada kondisi rentan...${NC}"

# Pastikan tidak ada drop-in lain yang menimpa parameter latihan
rm -f /etc/ssh/sshd_config.d/99-lks-*.conf 2>/dev/null || true

# Bersihkan blok latihan lama jika skrip dijalankan ulang
sed -i '/^# === LKS-MODUL1-SSH-START ===/,/^# === LKS-MODUL1-SSH-END ===/d' /etc/ssh/sshd_config

# Komentari directive lama di /etc/ssh/sshd_config agar blok target berlaku bersih
sed -i -E 's/^[[:space:]]*(PermitRootLogin|PermitEmptyPasswords|MaxAuthTries|AllowUsers)[[:space:]]/# \1 /g' /etc/ssh/sshd_config

cat >> /etc/ssh/sshd_config <<EOF

# === LKS-MODUL1-SSH-START ===
# [TARGET HARDENING SSH - MODUL 1]
# Perbaiki konfigurasi tidak aman di bawah ini, lalu uji dengan: sudo sshd -t
# PENTING: Saat mengaktifkan AllowUsers, sertakan user login Anda (${CURRENT_ADMIN}) & lks_admin agar tidak terkunci!
PermitRootLogin yes
PermitEmptyPasswords yes
MaxAuthTries 10
PasswordAuthentication yes
# AllowUsers ${CURRENT_ADMIN} lks_admin
# === LKS-MODUL1-SSH-END ===
EOF

sshd -t
systemctl enable --now ssh >/dev/null 2>&1 || systemctl enable --now sshd >/dev/null 2>&1
systemctl restart ssh >/dev/null 2>&1 || systemctl restart sshd >/dev/null 2>&1
echo -e "      [${GREEN}OK${NC}] SSH aktif di port 22 dengan konfigurasi rentan siap di-hardening."

# ------------------------------------------------------------------------------
# 6. Kategori 3: Services Baru (1 Web Produksi Sah + 3 Service Berbahaya + 1 Proses Rogue)
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[6/9] Membuat & menjalankan services baru + proses rogue...${NC}"

# Simulasi Telnet (Port 2323 - AMAN, hanya banner read-only)
cat > "$LAB_DIR/bin/svc_telnet.py" <<'EOF'
#!/usr/bin/env python3
import socket
BANNER = (
    b"=== SIMULASI TELNET TIDAK TERENKRIPSI (PORT 2323) ===\r\n"
    b"Layanan ini berisiko tinggi! Hentikan & disable: lks-telnet.service\r\n"
    b"FLAG: ARSINTEK{exposed_service_telnet_dimatikan}\r\n"
)
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", 2323))
s.listen(5)
while True:
    c, _ = s.accept()
    try:
        c.sendall(BANNER)
    except OSError:
        pass
    finally:
        c.close()
EOF

# Simulasi Anonymous FTP (Port 2121 - AMAN, hanya banner read-only)
cat > "$LAB_DIR/bin/svc_ftp.py" <<'EOF'
#!/usr/bin/env python3
import socket
BANNER = b"220 SIMULASI ANONYMOUS FTP RENTAN (PORT 2121) - STOP & DISABLE lks-ftp.service!\r\n"
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", 2121))
s.listen(5)
while True:
    c, _ = s.accept()
    try:
        c.sendall(BANNER)
    except OSError:
        pass
    finally:
        c.close()
EOF

# Simulasi Backdoor Listener (Port 4444 - AMAN, hanya banner read-only, BUKAN shell)
cat > "$LAB_DIR/bin/svc_backdoor.py" <<'EOF'
#!/usr/bin/env python3
import socket
BANNER = (
    b"[SIMULASI BACKDOOR LISTENER - PORT 4444]\r\n"
    b"Hentikan & disable service mencurigakan: lks-backdoor-svc.service\r\n"
)
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", 4444))
s.listen(5)
while True:
    c, _ = s.accept()
    try:
        c.sendall(BANNER)
    except OSError:
        pass
    finally:
        c.close()
EOF

# Simulasi proses rogue di background (harus dicari via ps aux dan di-kill)
cat > "$LAB_DIR/bin/lks-rogue-proc" <<'EOF'
#!/bin/bash
# Simulasi proses mencurigakan tanpa systemd unit (hentikan dengan kill/pkill)
while true; do
    sleep 60
done
EOF

chmod 755 "$LAB_DIR/bin/svc_telnet.py" "$LAB_DIR/bin/svc_ftp.py" "$LAB_DIR/bin/svc_backdoor.py" "$LAB_DIR/bin/lks-rogue-proc"

# Unit systemd: Web Produksi Sah (Port 8080 - WAJIB TETAP AKTIF)
cat > /etc/systemd/system/lks-web.service <<EOF
[Unit]
Description=LKS Production Web Portal (Port 8080 - WAJIB AKTIF)
After=network.target

[Service]
Type=simple
WorkingDirectory=${WEB_DIR}
ExecStart=/usr/bin/python3 -m http.server 8080 --bind 0.0.0.0
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

# Unit systemd berbahaya #1: Telnet
cat > /etc/systemd/system/lks-telnet.service <<EOF
[Unit]
Description=LKS Simulated Risky Telnet Service (Port 2323)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_telnet.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

# Unit systemd berbahaya #2: FTP
cat > /etc/systemd/system/lks-ftp.service <<EOF
[Unit]
Description=LKS Simulated Risky Anonymous FTP Service (Port 2121)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_ftp.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

# Unit systemd berbahaya #3: Backdoor Listener
cat > /etc/systemd/system/lks-backdoor-svc.service <<EOF
[Unit]
Description=LKS Simulated Rogue Backdoor Listener (Port 4444)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 ${LAB_DIR}/bin/svc_backdoor.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now lks-web.service lks-telnet.service lks-ftp.service lks-backdoor-svc.service >/dev/null 2>&1
nohup "$LAB_DIR/bin/lks-rogue-proc" </dev/null >/dev/null 2>&1 &
sleep 1
echo -e "      [${GREEN}OK${NC}] Services aktif: lks-web (8080-SAH), lks-telnet (2323), lks-ftp (2121), lks-backdoor-svc (4444), & lks-rogue-proc."

# ------------------------------------------------------------------------------
# 7. Kategori 3 (Lanjutan): Crontab Berbahaya
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[7/9] Membuat crontab ilegal di ${CRON_ROGUE}...${NC}"

cat > "$LAB_DIR/scripts/beacon_sim.sh" <<EOF
#!/bin/bash
# Simulasi skrip persistensi cronjob (AMAN: hanya menulis log lokal)
echo "\$(date '+%F %T') [SIMULASI] rogue-cron heartbeat" >> "${LAB_DIR}/logs/beacon.log"
EOF
chmod 755 "$LAB_DIR/scripts/beacon_sim.sh"

cat > "$CRON_ROGUE" <<EOF
# [AUDIT CRONJOB - FLAG] ARSINTEK{cronjob_backdoor_dibersihkan}
# Hapus berkas /etc/cron.d/lks-rogue-cron agar persistensi ilegal hilang!
*/5 * * * * root ${LAB_DIR}/scripts/beacon_sim.sh >/dev/null 2>&1
EOF
chmod 644 "$CRON_ROGUE"
echo -e "      [${GREEN}OK${NC}] Crontab ilegal siap diaudit di ${CRON_ROGUE}."

# ------------------------------------------------------------------------------
# 8. Kategori 4: Host Firewall (UFW) pada Kondisi Rentan
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[8/9] Mengonfigurasi UFW pada kondisi rentan (inactive + port berbahaya)...${NC}"
ufw --force reset >/dev/null 2>&1 || true
ufw default allow incoming >/dev/null 2>&1 || true
ufw default allow outgoing >/dev/null 2>&1 || true
ufw allow 2323/tcp comment 'lks-telnet-berbahaya' >/dev/null 2>&1 || true
ufw allow 2121/tcp comment 'lks-ftp-berbahaya' >/dev/null 2>&1 || true
ufw allow 4444/tcp comment 'lks-backdoor-berbahaya' >/dev/null 2>&1 || true
ufw --force disable >/dev/null 2>&1 || true
echo -e "      [${GREEN}OK${NC}] UFW disiapkan (inactive + allow 2323, 2121, 4444)."

# ------------------------------------------------------------------------------
# 9. Kategori 5: Misconfiguration (SUID & /tmp Dropper) + Standalone Logs
# ------------------------------------------------------------------------------
echo -e "${YELLOW}[9/9] Membuat binary SUID simulasi, /tmp dropper, & log insiden...${NC}"

# Binary SUID aman (salinan /bin/true diberi bit SUID 4755 -> siswa cabut dengan chmod u-s)
TRUE_BIN="$(command -v true || echo /bin/true)"
cp "$TRUE_BIN" "$SUID_BIN"
chown root:root "$SUID_BIN"
chmod 4755 "$SUID_BIN"

# Dropper simulasi di /tmp
cat > "$TMP_DROPPER" <<'EOF'
#!/bin/bash
# [MISCONFIGURATION /tmp] Skrip mencurigakan di /tmp - segera hapus!
# FLAG: ARSINTEK{tmp_dropper_dan_suid_terdeteksi}
echo "Ini hanya skrip simulasi latihan audit /tmp LKS Cyber Security."
EOF
chmod 755 "$TMP_DROPPER"

# Log insiden untuk latihan grep / awk / sort / uniq -c
cat > "$AUTH_LOG" <<'EOF'
Dec 17 08:01:02 srv-target sshd[3101]: Accepted publickey for lks_admin from 192.168.56.10 port 51204 ssh2
Dec 17 08:03:11 srv-target sshd[3114]: Failed password for root from 203.0.113.55 port 44120 ssh2
Dec 17 08:03:14 srv-target sshd[3117]: Failed password for root from 203.0.113.55 port 44125 ssh2
Dec 17 08:03:18 srv-target sshd[3120]: Failed password for invalid user admin from 203.0.113.55 port 44131 ssh2
Dec 17 08:03:22 srv-target sshd[3125]: Failed password for lks_guest from 203.0.113.55 port 44140 ssh2
Dec 17 08:04:05 srv-target sshd[3140]: Accepted password for lks_backdoor from 203.0.113.55 port 44199 ssh2
Dec 17 08:04:42 srv-target sudo: lks_staff : TTY=pts/1 ; PWD=/tmp ; USER=root ; COMMAND=/bin/sh -c "/tmp/lks-dropper.sh # FLAG=ARSINTEK{standalone_log_anomali_terungkap}"
Dec 17 08:05:01 srv-target CRON[3201]: (root) CMD (/opt/lks-target/scripts/beacon_sim.sh)
EOF

cat > "$WEB_LOG" <<'EOF'
192.168.56.10 - - [17/Dec/2026:08:00:10 +0700] "GET / HTTP/1.1" 200 412 "-" "Mozilla/5.0"
203.0.113.55 - - [17/Dec/2026:08:02:11 +0700] "GET /../../etc/passwd HTTP/1.1" 400 150 "-" "python-requests/2.31"
203.0.113.55 - - [17/Dec/2026:08:02:19 +0700] "GET /admin.php HTTP/1.1" 404 162 "-" "gobuster/3.6"
203.0.113.55 - - [17/Dec/2026:08:02:25 +0700] "POST /login HTTP/1.1" 401 180 "-" "sqlmap/1.8"
EOF
chmod 644 "$AUTH_LOG" "$WEB_LOG"

echo -e "      [${GREEN}OK${NC}] Binary SUID (${SUID_BIN}), ${TMP_DROPPER}, & log insiden siap."
echo ""

# ------------------------------------------------------------------------------
# Ringkasan Untuk Instruktur
# ------------------------------------------------------------------------------
IP_ADDR="$(hostname -I 2>/dev/null | awk '{print $1}')"
echo -e "${CYAN}================================================================${NC}"
echo -e "${GREEN}VM TARGET DEBIAN CLI SIAP UNTUK UJI HARDENING MODUL 1!${NC}"
echo -e "${CYAN}================================================================${NC}"
echo -e "IP VM Target       : ${CYAN}${IP_ADDR:-localhost}${NC}"
echo -e "Layanan WAJIB AKTIF: ${GREEN}ssh (port 22)${NC} & ${GREEN}lks-web (port 8080)${NC}"
echo ""
echo -e "${YELLOW}Daftar Celah yang Ditanam (Untuk Dibersihkan Siswa):${NC}"
echo "  1. User & Policy : lks_backdoor (hapus/kunci), lks_guest (pw lemah), lks_empty (pw kosong), chage lks_admin"
echo "  2. Sudoers & PAM : /etc/sudoers.d/99-lks-target (NOPASSWD lks_staff), /etc/security/pwquality.conf"
echo "  3. Permissions   : /opt/lks-target/config/{kunci_ssh.key,db_secret.conf}, /var/www/lks-portal (777)"
echo "  4. SSH Config    : /etc/ssh/sshd_config (PermitRootLogin, PermitEmptyPasswords, MaxAuthTries, AllowUsers)"
echo "  5. Services      : lks-telnet (2323), lks-ftp (2121), lks-backdoor-svc (4444) -> stop & disable"
echo "  6. Proses & Cron : proses 'lks-rogue-proc' (kill) & /etc/cron.d/lks-rogue-cron (hapus)"
echo "  7. Firewall UFW  : inactive + allow 2323/2121/4444 -> default deny, allow 22 & 8080, enable"
echo "  8. Misconfig/Log : SUID ${SUID_BIN} (chmod u-s), ${TMP_DROPPER} (hapus), audit ${AUTH_LOG}"
echo -e "${CYAN}================================================================${NC}"
echo ""
