#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 5 (Lab 02): Nmap Enumeration
# Memvalidasi flag dengan SHA-256 (tanpa menyimpan plaintext flag)
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -uo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

HASHES=(
    "7753b8550f7967fca573cd6a088a7cb60403cd0ef7845e6b46c2249157576f09"
    "e0745c27c39b3fa76cf2e1fe6ffa6d3b0e6d8c6153b17da258a2b02f366c9c44"
    "6e71cb58f5b3afaa7021b46170d96f11be2e705aeb067ad0eec7deed8f64ae58"
    "873d5df5d5c6c3350f944a57e8508c9cf1d390a1b2d9dad8f25b6d2238007ff2"
)

TITLES=(
    "Tantangan 1 - Banner FTP Enumeration (Port 18021)"
    "Tantangan 2 - Versi SSH Banner Enumeration (Port 18022)"
    "Tantangan 3 - HTTP Enumeration & robots.txt (Port 18080)"
    "Tantangan 4 - High-Port Hidden Service Banner (Port 19999)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG MODUL 5 - LAB 02 (NMAP ENUMERATION)    ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

SCORE=0
MAX_SCORE=100

if [ $# -ge 1 ]; then
    FLAG_FILE="$1"
    if [ ! -f "$FLAG_FILE" ]; then
        echo -e "${RED}[ERROR] Berkas flag tidak ditemukan: ${FLAG_FILE}${NC}"
        exit 1
    fi
    echo -e "${YELLOW}[INFO] Memeriksa flag dari berkas: ${CYAN}${FLAG_FILE}${NC}"
    echo ""

    FOUND_HASHES=()
    while IFS= read -r token; do
        token="$(printf '%s' "$token" | tr -d '\r')"
        [ -n "$token" ] && FOUND_HASHES+=("$(sha256_str "$token")")
    done < <(grep -oE 'ARSINTEK\{[^}]+\}' "$FLAG_FILE" 2>/dev/null | sort -u || true)

    for i in "${!HASHES[@]}"; do
        matched=0
        for h in "${FOUND_HASHES[@]:-}"; do
            if [ "$h" = "${HASHES[$i]}" ]; then
                matched=1
                break
            fi
        done
        if [ "$matched" -eq 1 ]; then
            SCORE=$((SCORE + 25))
            echo -e "  [${GREEN}BENAR +25${NC}] ${TITLES[$i]}"
        else
            echo -e "  [${RED}BELUM  0/25${NC}] ${TITLES[$i]}"
        fi
    done
else
    echo -e "${YELLOW}[MODE INTERAKTIF] Masukkan flag (format ARSINTEK{...}), atau tekan Enter untuk melewati:${NC}"
    echo ""
    for i in "${!HASHES[@]}"; do
        echo -e "${CYAN}${TITLES[$i]}${NC}"
        read -r -p "  Flag $((i + 1)): " INPUT_FLAG || INPUT_FLAG=""
        INPUT_FLAG="$(printf '%s' "$INPUT_FLAG" | tr -d '\r' | xargs)"
        if [ -n "$INPUT_FLAG" ] && [ "$(sha256_str "$INPUT_FLAG")" = "${HASHES[$i]}" ]; then
            SCORE=$((SCORE + 25))
            echo -e "  -> [${GREEN}BENAR +25${NC}] Flag valid!"
        elif [ -z "$INPUT_FLAG" ]; then
            echo -e "  -> [${YELLOW}SKIP   0/25${NC}] Dilewati."
        else
            echo -e "  -> [${RED}SALAH  0/25${NC}] Flag belum tepat."
        fi
        echo ""
    done
fi

echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR LAB 02 (NMAP ENUM) : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 4 target Service Level Enumeration berhasil dipetakan!${NC}"
elif [ "$SCORE" -ge 50 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan mengenumerasi layanan yang belum ditemukan.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan nmap -sV -sC, curl, & nc di README.md lalu coba lagi.${NC}"
fi
echo ""
