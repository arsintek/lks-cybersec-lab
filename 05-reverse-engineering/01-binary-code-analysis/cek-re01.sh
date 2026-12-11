#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 5 (Lab 01): Binary & Code RE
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
    "ace872f6c0270f26bc19e87b3c331eb4f909d4e19a0ad97787fd1c190523ca63"
    "98aba8f5ca253983f4b760c9528a0d68d85b99aea4654ac8543825a1634492ca"
    "d6279aee3722a28309f45c9bb2f3c19c92d71a6dada06bce69ab40d0e9aed619"
    "0e08de9bca274ea4c373789f3d66b4b72a41f31223186d12b3e159fd67145002"
)

TITLES=(
    "Tantangan 1 - ELF Strings & PIN (chall-01-vault)"
    "Tantangan 2 - Paper RE Python Trace (chall-02-trace.py)"
    "Tantangan 3 - Analisis Kode C XOR (chall-03-logic)"
    "Tantangan 4 - Disassembly objdump/nm (chall-04-checker)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG MODUL 5 - LAB 01 (REVERSE ENGINEERING) ${NC}"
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
echo -e "TOTAL SKOR LAB 01 (RE DASAR)  : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 4 tantangan Reverse Engineering Dasar tuntas!${NC}"
elif [ "$SCORE" -ge 50 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan memecahkan tantangan yang tersisa.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan strings, trace Python/C, & objdump di README.md lalu coba lagi.${NC}"
fi
echo ""
