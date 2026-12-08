#!/bin/bash

# ==========================================================
# Skrip Setup Lab Modul 1: Administrasi Linux CLI
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LAB_DIR="/opt/lks-cli-lab"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   SETUP LAB MODUL 1 - ADMINISTRASI LINUX CLI (ARSINTEK)  ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

# Tentukan hak akses sudo/root
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    if ! command -v sudo >/dev/null 2>&1; then
        echo -e "${RED}[ERROR] Perintah 'sudo' tidak ditemukan. Jalankan sebagai root.${NC}"
        exit 1
    fi
    SUDO="sudo"
fi

# 1. Bersihkan sisa lab sebelumnya agar selalu fresh (idempoten)
echo -e "${YELLOW}[1] Menyiapkan ruang sandbox di ${LAB_DIR}...${NC}"
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-web-svc" >/dev/null 2>&1 || true
$SUDO pkill -f "${LAB_DIR}/bin/[l]ks-backdoor" >/dev/null 2>&1 || true
$SUDO rm -rf "$LAB_DIR"

$SUDO mkdir -p \
    "$LAB_DIR/arsip/2025/public" \
    "$LAB_DIR/arsip/2025/backup" \
    "$LAB_DIR/arsip/2026/public" \
    "$LAB_DIR/arsip/2026/internal" \
    "$LAB_DIR/arsip/2027/public" \
    "$LAB_DIR/config" \
    "$LAB_DIR/webapp" \
    "$LAB_DIR/logs" \
    "$LAB_DIR/bin"

$SUDO chmod 755 "$LAB_DIR" "$LAB_DIR/config" "$LAB_DIR/logs" "$LAB_DIR/bin"
echo -e "    [${GREEN}OK${NC}] Struktur direktori sandbox dibuat."

# 2. Misi 1: File Navigasi & Hidden File (Flag 1)
echo -e "${YELLOW}[2] Membuat skenario Misi 1 (Navigasi & Pencarian File)...${NC}"
$SUDO tee "$LAB_DIR/arsip/2025/public/readme.txt" >/dev/null <<'EOF'
Arsip publik tahun 2025.
Tidak ada data sensitif di direktori ini.
EOF

$SUDO tee "$LAB_DIR/arsip/2026/public/jadwal.txt" >/dev/null <<'EOF'
Jadwal maintenance server mingguan: setiap Minggu pukul 02:00 WIB.
Catatan: file konfigurasi sensitif disimpan tersembunyi di folder internal.
EOF

$SUDO tee "$LAB_DIR/arsip/2027/public/info.txt" >/dev/null <<'EOF'
Selamat datang di Lab Administrasi Linux CLI LKS Cyber Security.
Gunakan perintah ls -la atau find untuk menelusuri seluruh berkas.
EOF

$SUDO tee "$LAB_DIR/arsip/2026/internal/.catatan_rahasia" >/dev/null <<'EOF'
[RAHASIA INTERNAL - MISI 1]
Bagus! Anda berhasil menemukan berkas tersembunyi menggunakan Linux CLI.
FLAG 1: ARSINTEK{navigasi_hidden_file_terbongkar}
EOF

$SUDO chmod 644 "$LAB_DIR/arsip/2026/internal/.catatan_rahasia"
echo -e "    [${GREEN}OK${NC}] Berkas arsip & hidden file siap."

# 3. Misi 2: Manajemen User & Group (Flag 2)
echo -e "${YELLOW}[3] Membuat skenario Misi 2 (User & Group)...${NC}"
if ! getent group lks_tim >/dev/null 2>&1; then
    $SUDO groupadd lks_tim
fi

if id lks_admin >/dev/null 2>&1; then
    # Pastikan lks_admin belum masuk grup lks_tim saat awal lab
    $SUDO gpasswd -d lks_admin lks_tim >/dev/null 2>&1 || true
else
    $SUDO useradd -m -s /bin/bash -c "Admin Lab LKS" lks_admin
fi

if id lks_rogue >/dev/null 2>&1; then
    $SUDO userdel -r lks_rogue >/dev/null 2>&1 || true
fi
$SUDO useradd -M -s /bin/bash -c "Backdoor Account - ARSINTEK{audit_user_passwd_sukses}" lks_rogue
$SUDO passwd -l lks_rogue >/dev/null 2>&1 || true

echo -e "    [${GREEN}OK${NC}] Grup 'lks_tim', user 'lks_admin', dan akun ilegal 'lks_rogue' siap."

# 4. Misi 3: File Permissions & World-Writable Misconfiguration (Flag 3)
echo -e "${YELLOW}[4] Membuat skenario Misi 3 (File Permissions: chmod & chown)...${NC}"
$SUDO tee "$LAB_DIR/config/kunci_ssh_sim.key" >/dev/null <<'EOF'
-----BEGIN SIMULATED PRIVATE KEY-----
INI-HANYA-SIMULASI-KUNCI-SSH-UNTUK-LATIHAN-CHMOD-600
-----END SIMULATED PRIVATE KEY-----
EOF

$SUDO tee "$LAB_DIR/config/shadow_sim.conf" >/dev/null <<'EOF'
# Simulasi berkas kredensial sensitif (target permission: 640, owner: root:lks_tim)
lks_admin:$y$simulasi_hash_aman:20400:0:99999:7:::
EOF

$SUDO tee "$LAB_DIR/webapp/index.html" >/dev/null <<'EOF'
<!DOCTYPE html>
<html>
<head><title>Portal Lab LKS</title></head>
<body><h1>Portal Web Simulasi LKS Cyber Security</h1></body>
</html>
EOF

$SUDO tee "$LAB_DIR/webapp/config_bocor.txt" >/dev/null <<'EOF'
[MISCONFIGURATION TERDETEKSI - MISI 3]
Berkas ini semula memiliki permission 777 (world-writable) yang berbahaya!
Jangan lupa perbaiki permission direktori webapp (755) dan berkas ini agar tidak world-writable.
FLAG 3: ARSINTEK{world_writable_ditemukan_chmod_aman}
EOF

# Sengaja beri permission tidak aman untuk diperbaiki peserta
$SUDO chown root:root "$LAB_DIR/config/kunci_ssh_sim.key" "$LAB_DIR/config/shadow_sim.conf"
$SUDO chmod 777 "$LAB_DIR/config/kunci_ssh_sim.key"
$SUDO chmod 666 "$LAB_DIR/config/shadow_sim.conf"
$SUDO chmod 777 "$LAB_DIR/webapp"
$SUDO chmod 644 "$LAB_DIR/webapp/index.html"
$SUDO chmod 777 "$LAB_DIR/webapp/config_bocor.txt"
echo -e "    [${GREEN}OK${NC}] Berkas dengan permission bermasalah (777/666) siap diaudit."

# 5. Misi 4: Log Simulasi untuk grep & pipe (Flag 4)
echo -e "${YELLOW}[5] Membuat skenario Misi 4 (Log Simulasi untuk grep & pipe)...${NC}"
AUTH_LOG="$LAB_DIR/logs/auth-sim.log"
ACCESS_LOG="$LAB_DIR/logs/access-sim.log"

$SUDO bash -c "cat > '$AUTH_LOG'" <<'EOF'
Dec  8 08:01:12 srv-lks sshd[1001]: Accepted password for lks_admin from 192.168.56.10 port 51204 ssh2
Dec  8 08:03:45 srv-lks sshd[1014]: Failed password for invalid user guest from 192.168.56.21 port 49110 ssh2
Dec  8 08:04:01 srv-lks sshd[1018]: Failed password for invalid user admin from 192.168.56.34 port 49201 ssh2
Dec  8 08:05:19 srv-lks sshd[1022]: Failed password for root from 172.16.0.15 port 49312 ssh2
EOF

# Tambahkan traffic log acak + pola serangan brute-force dari 10.13.37.99
$SUDO bash -s "$AUTH_LOG" <<'EOF'
AUTH_LOG="$1"
for i in $(seq 1 25); do
    printf 'Dec  8 08:%02d:%02d srv-lks sshd[%d]: Failed password for root from 10.13.37.99 port %d ssh2\n' $((10 + i / 2)) $(( (i * 7) % 60 )) $((1100 + i)) $((52000 + i)) >> "$AUTH_LOG"
    if [ $((i % 5)) -eq 0 ]; then
        printf 'Dec  8 08:%02d:11 srv-lks sshd[%d]: Failed password for invalid user test from 192.168.56.21 port %d ssh2\n' $((10 + i / 2)) $((1200 + i)) $((53000 + i)) >> "$AUTH_LOG"
        printf 'Dec  8 08:%02d:33 srv-lks sshd[%d]: Accepted password for lks_admin from 192.168.56.10 port %d ssh2\n' $((10 + i / 2)) $((1300 + i)) $((54000 + i)) >> "$AUTH_LOG"
    fi
    if [ "$i" -eq 14 ]; then
        echo 'Dec  8 08:17:44 srv-lks audit[4042]: ALERT brute-force anomaly from 10.13.37.99 token=ARSINTEK{grep_pipe_log_forensics_jago}' >> "$AUTH_LOG"
    fi
done
EOF

$SUDO bash -s "$ACCESS_LOG" <<'EOF'
ACCESS_LOG="$1"
: > "$ACCESS_LOG"
for i in $(seq 1 20); do
    printf '192.168.56.10 - - [08/Dec/2026:08:%02d:10 +0700] "GET /index.html HTTP/1.1" 200 1024\n' $((10 + i)) >> "$ACCESS_LOG"
    if [ $((i % 3)) -eq 0 ]; then
        printf '10.13.37.99 - - [08/Dec/2026:08:%02d:22 +0700] "GET /admin.php HTTP/1.1" 404 512\n' $((10 + i)) >> "$ACCESS_LOG"
    fi
    if [ $((i % 4)) -eq 0 ]; then
        printf '10.13.37.99 - - [08/Dec/2026:08:%02d:45 +0700] "POST /login HTTP/1.1" 401 384\n' $((10 + i)) >> "$ACCESS_LOG"
    fi
done
EOF

$SUDO chmod 644 "$AUTH_LOG" "$ACCESS_LOG"
echo -e "    [${GREEN}OK${NC}] Log simulasi dibuat di ${LAB_DIR}/logs/."

# 6. Misi 5: Simulasi Manajemen Proses (1 Layanan Sah + 1 Proses Mencurigakan)
echo -e "${YELLOW}[6] Menjalankan simulasi proses (Misi 5 - Proses & Availability)...${NC}"
$SUDO tee "$LAB_DIR/bin/lks-web-svc" >/dev/null <<'EOF'
#!/bin/bash
# Simulasi layanan web produksi (WAJIB TETAP AKTIF - jangan di-kill!)
while true; do
    sleep 60
done
EOF

$SUDO tee "$LAB_DIR/bin/lks-backdoor" >/dev/null <<'EOF'
#!/bin/bash
# Simulasi proses backdoor mencurigakan (HARUS DIHENTIKAN dengan kill/pkill!)
while true; do
    sleep 60
done
EOF

$SUDO chmod 755 "$LAB_DIR/bin/lks-web-svc" "$LAB_DIR/bin/lks-backdoor"

# Jalankan kedua proses di background tanpa menahan terminal
$SUDO bash -c "nohup '${LAB_DIR}/bin/lks-web-svc' </dev/null >/dev/null 2>&1 &"
$SUDO bash -c "nohup '${LAB_DIR}/bin/lks-backdoor' </dev/null >/dev/null 2>&1 &"
sleep 1

echo -e "    [${GREEN}OK${NC}] Proses simulasi berjalan (cek dengan: ps aux | grep lks-)."
echo ""

# Ringkasan Akhir
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}LAB MODUL 1 (CLI) SIAP DIGUNAKAN!${NC}"
echo -e "Lokasi sandbox : ${CYAN}${LAB_DIR}${NC}"
echo -e "Panduan lab    : ${CYAN}01-linux-hardening/01-cli-lab/README.md${NC}"
echo -e "Audit nilai    : ${CYAN}./01-linux-hardening/01-cli-lab/cek-cli-lab.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
