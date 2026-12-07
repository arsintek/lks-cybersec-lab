---

### 2. File `00-onboarding/cek-kesiapan.sh`

Skrip ini dirancang ringan, aman, dan ramah pemula. Selain mengecek *tools* wajib di Kali Linux peserta, di bagian akhir ada **mini-flag pemanasan** agar siswa langsung merasakan sensasi CTF sejak Hari-1.

```bash
#!/bin/bash

# ==========================================================
# Skrip Cek Kesiapan Lingkungan Lab LKS Cyber Security
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

clear
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   CEK KESIAPAN LAB - LKS CYBER SECURITY (ARSINTEK)       ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

# 1. Informasi Sistem Dasar
echo -e "${YELLOW}[1] Informasi Sistem:${NC}"
echo "    User Aktif : $(whoami)"
echo "    Hostname   : $(hostname)"
echo "    OS         : $(grep -E '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '\"' || uname -s)"
echo "    IP Lokal   : $(hostname -I 2>/dev/null | awk '{print $1}')"
echo ""

# 2. Pengecekan Tools Wajib LKS
echo -e "${YELLOW}[2] Pengecekan Perkakas Wajib (Core Tools):${NC}"

TOOLS=("git" "nmap" "python3" "openssl" "strings" "curl" "exiftool" "binwalk")
MISSING=0

for tool in "${TOOLS[@]}"; do
    if command -v "$tool" &> /dev/null; then
        echo -e "    [${GREEN}OK${NC}] $tool tersedia"
    else
        echo -e "    [${RED}MISSING${NC}] $tool belum terinstal"
        MISSING=$((MISSING + 1))
    fi
done
echo ""

# 3. Pengecekan Tools Tambahan (Opsional untuk Modul Web)
echo -e "${YELLOW}[3] Pengecekan Perkakas Tambahan (Opsional):${NC}"
if command -v docker &> /dev/null; then
    echo -e "    [${GREEN}OK${NC}] docker tersedia"
else
    echo -e "    [${YELLOW}INFO${NC}] docker belum terinstal (opsional, baru dipakai di Modul 3 Web)"
fi
echo ""

# 4. Ringkasan & Flag Pemanasan
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ $MISSING -eq 0 ]; then
    echo -e "${GREEN}SELAMAT! Semua perkakas wajib sudah siap digunakan.${NC}"
else
    echo -e "${YELLOW}PERHATIAN: Ada $MISSING perkakas wajib yang belum terinstal.${NC}"
    echo -e "Jalankan: ${CYAN}sudo apt update && sudo apt install -y git nmap python3 openssl binutils curl libimage-exiftool-perl binwalk${NC}"
fi
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
echo -e "Misi Onboarding Selesai! Ini flag pemanasan pertama Anda:"
echo -e "${GREEN}FLAG: ARSINTEK{siap_tempur_lks_cybersec_2027}${NC}"
echo ""