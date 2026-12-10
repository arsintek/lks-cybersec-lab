#!/bin/bash

# ==========================================================
# Skrip Setup Lab Modul 1 (02): PAM, Sudoers, SSH, & Firewall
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

LAB_DIR="/opt/lks-hardening-02"
SUDOERS_DROPIN="/etc/sudoers.d/99-lks-lab02"
SYSTEMD_UNIT="/etc/systemd/system/lks-lab02-ssh.service"
UFW_BACKUP_DIR="/var/backups/lks-lab02-ufw-state"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   SETUP LAB 02 - PAM, SUDOERS, SSH, & FIREWALL (LKS)     ${NC}"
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

HAS_SYSTEMD=0
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    HAS_SYSTEMD=1
fi

# 1. Bersihkan sisa lab sebelumnya agar idempoten
echo -e "${YELLOW}[1] Menyiapkan sandbox aman di ${LAB_DIR}...${NC}"
if [ "$HAS_SYSTEMD" -eq 1 ] && [ -f "$SYSTEMD_UNIT" ]; then
    $SUDO systemctl stop lks-lab02-ssh.service >/dev/null 2>&1 || true
    $SUDO systemctl disable lks-lab02-ssh.service >/dev/null 2>&1 || true
fi
$SUDO pkill -f "${LAB_DIR}/ssh/sshd_lab.conf" >/dev/null 2>&1 || true
$SUDO rm -rf "$LAB_DIR"
$SUDO mkdir -p "$LAB_DIR/ssh" "$LAB_DIR/pam" "$LAB_DIR/audit" "$LAB_DIR/bin"
$SUDO chmod 755 "$LAB_DIR" "$LAB_DIR/ssh" "$LAB_DIR/pam" "$LAB_DIR/audit" "$LAB_DIR/bin"
echo -e "    [${GREEN}OK${NC}] Struktur direktori sandbox siap."

# 2. Misi 1: Akun, PAM, Account Policy, & Sudoers (Rubrik 1.1, 1.2, 1.4)
echo -e "${YELLOW}[2] Menyiapkan skenario Akun, PAM, & Sudoers...${NC}"

if ! id lks_ops >/dev/null 2>&1; then
    $SUDO useradd -m -s /bin/bash -c "Operator Resmi Lab 02" lks_ops
fi
echo "lks_ops:LksOpsLab2026!" | $SUDO chpasswd
$SUDO chage -M 99999 -W 0 lks_ops

if ! id lks_intern >/dev/null 2>&1; then
    $SUDO useradd -m -s /bin/bash -c "Magang Lab 02" lks_intern
fi
$SUDO passwd -l lks_intern >/dev/null 2>&1 || true

if id lks_guest >/dev/null 2>&1; then
    $SUDO usermod -s /bin/bash lks_guest >/dev/null 2>&1 || true
else
    $SUDO useradd -M -s /bin/bash -c "Akun Guest Tidak Terpakai" lks_guest
fi
echo "lks_guest:GuestSementaraLab02!" | $SUDO chpasswd

$SUDO tee "$SUDOERS_DROPIN" >/dev/null <<'EOF'
# ==========================================================
# Konfigurasi Sudoers Lab 02 (Drop-in aman untuk latihan LKS)
# [AUDIT SUDOERS - FLAG 1] ARSINTEK{sudoers_nopasswd_bahaya_terdeteksi}
# ==========================================================
# TUGAS:
# 1. Hapus baris NOPASSWD: ALL milik lks_intern yang berbahaya!
# 2. PERTAHANKAN aturan least-privilege milik lks_ops di bawah ini.
# 3. Selalu cek sintaks dengan: sudo visudo -c
# ==========================================================

lks_intern ALL=(ALL:ALL) NOPASSWD: ALL
lks_ops ALL=(ALL) /usr/bin/systemctl status lks-lab02-ssh, /usr/bin/ss
EOF
$SUDO chmod 440 "$SUDOERS_DROPIN"
$SUDO chown root:root "$SUDOERS_DROPIN"

$SUDO tee "$LAB_DIR/pam/pwquality_lab.conf" >/dev/null <<'EOF'
# Simulasi konfigurasi PAM pwquality (/etc/security/pwquality.conf)
# Target Hardening Rubrik 1.4:
#   minlen  >= 12  (panjang minimal password 12 karakter)
#   dcredit = -1   (wajib minimal 1 angka)
#   ucredit = -1   (wajib minimal 1 huruf besar)
#
# Perbaiki nilai lemah di bawah ini menggunakan nano:
minlen = 6
dcredit = 0
ucredit = 0
EOF
$SUDO chmod 644 "$LAB_DIR/pam/pwquality_lab.conf"

$SUDO tee "$LAB_DIR/audit/shadow_audit.txt" >/dev/null <<'EOF'
root:$y$j9T$simulasiHashRootAman001:20400:0:99999:7:::
lks_ops:$y$j9T$simulasiHashOpsAman002:20400:0:99999:7:::
lks_backup::20400:0:99999:7::: # FLAG2=ARSINTEK{password_kosong_wajib_dikunci}
lks_intern:!$y$j9T$simulasiHashLocked003:20400:0:99999:7:::
EOF
$SUDO chmod 644 "$LAB_DIR/audit/shadow_audit.txt"
echo -e "    [${GREEN}OK${NC}] User dummy, /etc/sudoers.d/99-lks-lab02, PAM, & berkas audit siap."

# 3. Misi 2: Pengamanan SSH terisolasi di 127.0.0.1:2222 (Rubrik 2.1, 2.2, 2.3)
echo -e "${YELLOW}[3] Menyiapkan layanan SSH Lab terisolasi (127.0.0.1:2222)...${NC}"
SSHD_BIN="$(command -v sshd || true)"

$SUDO tee "$LAB_DIR/ssh/sshd_lab.conf" >/dev/null <<EOF
# ==========================================================
# Konfigurasi SSH Lab 02 (Terisolasi di localhost port 2222)
# Aman: tidak menyentuh /etc/ssh/sshd_config asli VM Kali!
# [AUDIT SSH - FLAG 3] ARSINTEK{sshd_config_permitroot_harus_no}
# ==========================================================
Port 2222
ListenAddress 127.0.0.1
PidFile ${LAB_DIR}/ssh/sshd_lab.pid
HostKey ${LAB_DIR}/ssh/ssh_host_ed25519_key
UsePAM no
PasswordAuthentication yes

# --- BAGIAN BERMASALAH (PERBAIKI SESUAI RUBRIK 2.1 & 2.2) ---
PermitRootLogin yes
PermitEmptyPasswords yes
MaxAuthTries 10
# AllowUsers lks_ops
EOF
$SUDO chmod 644 "$LAB_DIR/ssh/sshd_lab.conf"

$SUDO tee "$LAB_DIR/bin/restart-lab-ssh.sh" >/dev/null <<EOF
#!/bin/bash
set -euo pipefail
export PATH="\$PATH:/usr/sbin:/sbin"
SSHD_BIN="\$(command -v sshd || true)"
if [ -z "\$SSHD_BIN" ]; then
    echo "[ERROR] sshd tidak ditemukan. Instal openssh-server terlebih dahulu."
    exit 1
fi
"\$SSHD_BIN" -t -f "${LAB_DIR}/ssh/sshd_lab.conf"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ] && [ -f "${SYSTEMD_UNIT}" ]; then
    systemctl restart lks-lab02-ssh.service
    systemctl is-active lks-lab02-ssh.service
else
    pkill -f "${LAB_DIR}/ssh/sshd_lab.conf" >/dev/null 2>&1 || true
    sleep 1
    "\$SSHD_BIN" -f "${LAB_DIR}/ssh/sshd_lab.conf"
    echo "active (standalone)"
fi
EOF
$SUDO chmod 755 "$LAB_DIR/bin/restart-lab-ssh.sh"

if [ -n "$SSHD_BIN" ]; then
    $SUDO mkdir -p /run/sshd
    $SUDO ssh-keygen -q -t ed25519 -N "" -f "$LAB_DIR/ssh/ssh_host_ed25519_key"
    $SUDO chmod 600 "$LAB_DIR/ssh/ssh_host_ed25519_key"

    if [ "$HAS_SYSTEMD" -eq 1 ]; then
        $SUDO tee "$SYSTEMD_UNIT" >/dev/null <<EOF
[Unit]
Description=LKS Cyber Security Lab 02 Isolated SSH Service
After=network.target

[Service]
Type=simple
ExecStartPre=${SSHD_BIN} -t -f ${LAB_DIR}/ssh/sshd_lab.conf
ExecStart=${SSHD_BIN} -D -f ${LAB_DIR}/ssh/sshd_lab.conf
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
        $SUDO systemctl daemon-reload
        $SUDO systemctl enable --now lks-lab02-ssh.service >/dev/null 2>&1
        echo -e "    [${GREEN}OK${NC}] Service 'lks-lab02-ssh' aktif di 127.0.0.1:2222 (systemd)."
    else
        $SUDO "$SSHD_BIN" -f "$LAB_DIR/ssh/sshd_lab.conf"
        echo -e "    [${GREEN}OK${NC}] Daemon sshd lab aktif di 127.0.0.1:2222 (non-systemd)."
    fi
else
    echo -e "    [${YELLOW}WARN${NC}] Paket 'openssh-server' (sshd) belum terinstal."
    echo -e "           Jalankan: ${CYAN}sudo apt update && sudo apt install -y openssh-server${NC}"
    echo -e "           Lalu jalankan ulang skrip setup ini agar layanan SSH lab berjalan."
fi

# 4. Misi 3: Host Firewall UFW dengan backup otomatis (Rubrik 4.1, 4.2, 4.3)
echo -e "${YELLOW}[4] Menyiapkan skenario Host Firewall (UFW)...${NC}"
$SUDO tee "$LAB_DIR/audit/firewall_audit.log" >/dev/null <<'EOF'
# Simulasi hasil audit firewall server target (ufw status numbered)
Status: active

     To                         Action      From
     --                         ------      ----
[ 1] 22/tcp                     ALLOW IN    Anywhere
[ 2] 23/tcp                     ALLOW IN    Anywhere    # TELNET BERBAHAYA!
[ 3] Anywhere                   ALLOW IN    Anywhere    # ALLOW ANY! FLAG4=ARSINTEK{ufw_default_deny_allowlist_aman}
[ 4] 8080/tcp                   ALLOW IN    Anywhere
EOF
$SUDO chmod 644 "$LAB_DIR/audit/firewall_audit.log"

if command -v ufw >/dev/null 2>&1; then
    # Simpan backup state UFW asli hanya jika belum pernah dibackup
    if [ ! -d "$UFW_BACKUP_DIR" ]; then
        $SUDO mkdir -p "$UFW_BACKUP_DIR"
        if $SUDO ufw status 2>/dev/null | grep -qi "Status: active"; then
            echo "active" | $SUDO tee "$UFW_BACKUP_DIR/was_active" >/dev/null
        else
            echo "inactive" | $SUDO tee "$UFW_BACKUP_DIR/was_active" >/dev/null
        fi
        for f in /etc/ufw/user.rules /etc/ufw/user6.rules /etc/default/ufw /etc/ufw/ufw.conf; do
            if [ -f "$f" ]; then
                $SUDO cp -p "$f" "$UFW_BACKUP_DIR/"
            fi
        done
        echo -e "    [${GREEN}OK${NC}] Backup konfigurasi UFW asli disimpan di ${UFW_BACKUP_DIR}."
    else
        echo -e "    [${CYAN}INFO${NC}] Backup UFW asli sudah ada di ${UFW_BACKUP_DIR} (tetap dijaga)."
    fi

    # Atur kondisi awal latihan: UFW belum aktif + ada aturan berbahaya 23/tcp (Telnet)
    $SUDO ufw --force reset >/dev/null 2>&1 || true
    $SUDO ufw default allow incoming >/dev/null 2>&1 || true
    $SUDO ufw default allow outgoing >/dev/null 2>&1 || true
    $SUDO ufw allow 23/tcp comment 'lks-lab02-telnet-berbahaya' >/dev/null 2>&1 || true
    $SUDO ufw --force disable >/dev/null 2>&1 || true
    echo -e "    [${GREEN}OK${NC}] Kondisi awal UFW disiapkan (inactive + aturan berbahaya 23/tcp)."
else
    echo -e "    [${YELLOW}WARN${NC}] Paket 'ufw' belum terinstal di VM ini."
    echo -e "           Instal dulu: ${CYAN}sudo apt update && sudo apt install -y ufw${NC}"
    echo -e "           Lalu jalankan ulang skrip setup ini."
fi

echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}LAB 02 (PAM, SUDOERS, SSH, & FIREWALL) SIAP!${NC}"
echo -e "Lokasi sandbox : ${CYAN}${LAB_DIR}${NC}"
echo -e "Panduan lab    : ${CYAN}01-linux-hardening/02-pam-ssh-firewall/README.md${NC}"
echo -e "Audit nilai    : ${CYAN}./01-linux-hardening/02-pam-ssh-firewall/cek-lab02.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
