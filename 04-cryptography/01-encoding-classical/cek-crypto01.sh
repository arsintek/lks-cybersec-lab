#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 4 (Lab 01): Encoding & Classical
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
    "081b2f3d7a8671cf20e5d2ff848e2101e9dd87091c5f7cbb87760311754c03ba"
    "e3fe39c12f4b71795c11917645d3124d60afdfde40369eea887980a2eb0087dc"
    "2bdccb5a9bdf395294aefac65e89974550f77287127704fe298804fe3e7c4f99"
    "a2d48c55f43f7e45965bab0d8db6cfdbaf4a2824059bdb9de3bdc1b62e58bbca"
    "a0f1f413bcd4c3c6a9b0f0ade6ec8da50638960556861dab698130b8603b16c0"
)

TITLES=(
    "Tantangan 1 - Multi-Layer Encoding (chall-01-multi-encode.txt)"
    "Tantangan 2 - Caesar Cipher (chall-02-caesar.txt)"
    "Tantangan 3 - Vigenere Cipher (chall-03-vigenere.txt)"
    "Tantangan 4 - Atbash Cipher (chall-04-atbash.txt)"
    "Tantangan 5 - Single-Byte XOR (chall-05-xor.txt)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG MODUL 4 - LAB 01 (ENCODING & CLASSICAL)${NC}"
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
            SCORE=$((SCORE + 20))
            echo -e "  [${GREEN}BENAR +20${NC}] ${TITLES[$i]}"
        else
            echo -e "  [${RED}BELUM  0/20${NC}] ${TITLES[$i]}"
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
            SCORE=$((SCORE + 20))
            echo -e "  -> [${GREEN}BENAR +20${NC}] Flag valid!"
        elif [ -z "$INPUT_FLAG" ]; then
            echo -e "  -> [${YELLOW}SKIP   0/20${NC}] Dilewati."
        else
            echo -e "  -> [${RED}SALAH  0/20${NC}] Flag belum tepat."
        fi
        echo ""
    done
fi

echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR LAB 01 (CRYPTO)    : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 5 tantangan Encoding & Classical Ciphers tuntas!${NC}"
elif [ "$SCORE" -ge 60 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan memecahkan tantangan yang tersisa.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan di README.md atau CyberChef lalu coba kembali.${NC}"
fi
echo ""
