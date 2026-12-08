#!/bin/bash

# ==========================================================
# Skrip Setup Lingkungan Lab LKS Cyber Security
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCKER_MODE="ask"

show_help() {
    cat <<EOF
Penggunaan: $0 [OPSI]

Opsi:
  --with-docker   Instal Docker & Docker Compose tanpa konfirmasi
  --skip-docker   Lewati instalasi Docker & Docker Compose
  -h, --help      Tampilkan bantuan ini
EOF
}

for arg in "$@"; do
    case "$arg" in
        --with-docker)
            DOCKER_MODE="yes"
            ;;
        --skip-docker)
            DOCKER_MODE="no"
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}[ERROR] Opsi tidak dikenal: $arg${NC}"
            show_help
            exit 1
            ;;
    esac
done

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   SETUP LINGKUNGAN LAB - LKS CYBER SECURITY (ARSINTEK)   ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

# Pastikan berjalan di sistem berbasis Debian/Ubuntu/Kali (apt-get)
if ! command -v apt-get >/dev/null 2>&1; then
    echo -e "${RED}[ERROR] Skrip ini hanya mendukung Linux berbasis Debian/Ubuntu/Kali (apt-get).${NC}"
    exit 1
fi

# Tentukan hak akses sudo & user target sebenarnya
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=""
else
    if ! command -v sudo >/dev/null 2>&1; then
        echo -e "${RED}[ERROR] Perintah 'sudo' tidak ditemukan. Jalankan skrip sebagai root.${NC}"
        exit 1
    fi
    SUDO="sudo"
fi

TARGET_USER="${SUDO_USER:-$(whoami)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f6 || true)"
TARGET_HOME="${TARGET_HOME:-$HOME}"

echo -e "${YELLOW}[INFO] User Target : ${NC}$TARGET_USER"
echo -e "${YELLOW}[INFO] Home Dir    : ${NC}$TARGET_HOME"
echo ""

# 1. Update Daftar Paket
echo -e "${YELLOW}[1] Memperbarui daftar paket repositori (apt update)...${NC}"
$SUDO apt-get update
echo ""

# 2. Instalasi Perkakas Wajib (Core Tools LKS)
echo -e "${YELLOW}[2] Menginstal perkakas wajib (Core Tools LKS)...${NC}"
CORE_PACKAGES=(
    "git"
    "nmap"
    "python3"
    "python3-pip"
    "openssl"
    "binutils"
    "curl"
    "libimage-exiftool-perl"
    "binwalk"
)

$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "${CORE_PACKAGES[@]}"
echo -e "    [${GREEN}OK${NC}] Perkakas wajib selesai dipasang."
echo ""

# 3. Instalasi Opsional Docker & Docker Compose (Modul 3 Web Exploitation)
echo -e "${YELLOW}[3] Setup Docker & Docker Compose (Opsional - Modul 3 Web):${NC}"
INSTALL_DOCKER="no"

if command -v docker >/dev/null 2>&1; then
    echo -e "    [${GREEN}OK${NC}] Docker sudah terinstal ($(docker --version 2>/dev/null || echo 'versi tidak diketahui'))."
    INSTALL_DOCKER="configured"
else
    if [ "$DOCKER_MODE" = "yes" ]; then
        INSTALL_DOCKER="yes"
    elif [ "$DOCKER_MODE" = "no" ]; then
        INSTALL_DOCKER="no"
    elif [ -t 0 ]; then
        read -r -p "    Instal Docker & Docker Compose sekarang? [y/N]: " ANSWER || ANSWER=""
        case "$ANSWER" in
            [yY]|[yY][eE][sS])
                INSTALL_DOCKER="yes"
                ;;
            *)
                INSTALL_DOCKER="no"
                ;;
        esac
    else
        INSTALL_DOCKER="no"
    fi
fi

if [ "$INSTALL_DOCKER" = "yes" ]; then
    if apt-cache show docker-compose-plugin >/dev/null 2>&1; then
        DOCKER_PACKAGES=("docker.io" "docker-compose-plugin")
    else
        DOCKER_PACKAGES=("docker.io" "docker-compose")
    fi

    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "${DOCKER_PACKAGES[@]}"

    if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
        $SUDO systemctl enable --now docker
    else
        echo -e "    [${YELLOW}INFO${NC}] systemd tidak aktif; jalankan service Docker secara manual bila diperlukan."
    fi

    if getent group docker >/dev/null 2>&1 && ! id -nG "$TARGET_USER" | grep -qw docker; then
        $SUDO usermod -aG docker "$TARGET_USER"
        echo -e "    [${YELLOW}INFO${NC}] User '$TARGET_USER' ditambahkan ke grup 'docker'."
        echo -e "    [${YELLOW}INFO${NC}] Logout lalu login ulang (atau jalankan: ${CYAN}newgrp docker${NC}) agar perubahan aktif."
    fi
    echo -e "    [${GREEN}OK${NC}] Docker berhasil dipasang."
elif [ "$INSTALL_DOCKER" = "no" ]; then
    echo -e "    [${YELLOW}SKIP${NC}] Instalasi Docker dilewati. Jalankan ulang dengan ${CYAN}--with-docker${NC} jika nanti dibutuhkan."
fi
echo ""

# 4. Persiapan Workspace Praktik & Izin Eksekusi Skrip
echo -e "${YELLOW}[4] Menyiapkan direktori kerja praktik & izin skrip...${NC}"
WORKSPACE_DIR="$TARGET_HOME/lks-workspace"
mkdir -p "$WORKSPACE_DIR/notes" "$WORKSPACE_DIR/loot" "$WORKSPACE_DIR/flags"

if [ "${EUID:-$(id -u)}" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
    chown -R "$TARGET_USER:$TARGET_USER" "$WORKSPACE_DIR"
fi
echo -e "    [${GREEN}OK${NC}] Workspace siap di: $WORKSPACE_DIR"

if [ -f "$SCRIPT_DIR/cek-kesiapan.sh" ]; then
    chmod +x "$SCRIPT_DIR/cek-kesiapan.sh" "$SCRIPT_DIR/setup-lab.sh" 2>/dev/null || true
    echo -e "    [${GREEN}OK${NC}] Izin eksekusi (+x) diterapkan pada skrip onboarding."
fi
echo ""

# 5. Pengecekan Konfigurasi Git Dasar
echo -e "${YELLOW}[5] Pengecekan konfigurasi Git dasar:${NC}"
if [ "${EUID:-$(id -u)}" -eq 0 ] && [ "$TARGET_USER" != "root" ] && command -v sudo >/dev/null 2>&1; then
    GIT_NAME="$(sudo -u "$TARGET_USER" -H git config --global user.name 2>/dev/null || true)"
    GIT_EMAIL="$(sudo -u "$TARGET_USER" -H git config --global user.email 2>/dev/null || true)"
else
    GIT_NAME="$(git config --global user.name 2>/dev/null || true)"
    GIT_EMAIL="$(git config --global user.email 2>/dev/null || true)"
fi

if [ -n "$GIT_NAME" ] && [ -n "$GIT_EMAIL" ]; then
    echo -e "    [${GREEN}OK${NC}] Git terkonfigurasi sebagai: $GIT_NAME <$GIT_EMAIL>"
else
    echo -e "    [${YELLOW}INFO${NC}] Identitas Git global belum diatur. Anda bisa mengaturnya dengan:"
    echo -e "           ${CYAN}git config --global user.name \"Nama Anda\"${NC}"
    echo -e "           ${CYAN}git config --global user.email \"email@contoh.com\"${NC}"
fi
echo ""

# Ringkasan Akhir
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}SETUP LAB SELESAI!${NC}"
echo -e "Langkah berikutnya, jalankan verifikasi kesiapan lab:"
echo -e "  ${CYAN}./00-onboarding/cek-kesiapan.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
