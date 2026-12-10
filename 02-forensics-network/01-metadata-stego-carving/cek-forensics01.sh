#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 2 (Lab 01): Metadata, Stego, Carving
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
    "bb8449be8b5a0e85d264e20b1fd9d3bf183d73460d55bb2201a232bf81d529ee"
    "6fbbb62a9e9530fd1106212b0a006fc638df3386a0a766f1e784fe4ed72c2dda"
    "917630ab0d22e8f7353fcaca6ad8d44fa42eb49e8d878d83ce131fe684107c33"
    "6a07831bd3b577e9304ef91dbfb918d830415e4099b757ca73234e524f12f18b"
    "214969eac24b6921682c090d523819e321b77cedb3271ba83a3b2010e9a3b3db"
)

TITLES=(
    "Tantangan 1 - Metadata EXIF (bukti-01-identitas.jpg)"
    "Tantangan 2 - Strings & Base64 (bukti-02-poster.png)"
    "Tantangan 3 - File Carving ZIP (bukti-03-arsip.png)"
    "Tantangan 4 - Magic Bytes Ekstensi Palsu (bukti-04-catatan.txt)"
    "Tantangan 5 - Steganography LSB Piksel (bukti-05-rahasia.png)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG MODUL 2 - LAB 01 (FORENSICS DASAR)     ${NC}"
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
            echo -e "  -> [${RED}SALAH  0/20${NC}] Flag belum tepat, periksa kembali analisis Anda."
        fi
        echo ""
    done
fi

echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "TOTAL SKOR LAB 01 (FORENSICS) : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 5 tantangan Metadata, Stego, & File Carving tuntas!${NC}"
elif [ "$SCORE" -ge 60 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan memecahkan tantangan yang tersisa.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan di README.md dan ulangi investigasi berkas di folder challenges/.${NC}"
fi
echo ""
