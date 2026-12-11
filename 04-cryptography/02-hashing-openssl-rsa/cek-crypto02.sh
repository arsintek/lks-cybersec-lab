#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 4 (Lab 02): Hashing, OpenSSL, RSA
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
    "f3b874239ee0aa27e84be9fb6154a457153f5dd2f2190471c6bd8949b3e5198c"
    "633b9cc85262aa579553f39d41d392e106ce85278b09421223bf5774771066af"
    "06b19c43d0aff914f28dd6b27d39f6db78738abe1088997233c77a4ce009b5da"
    "108b6936465f2b4532126936df7bfdcab56b25cf8ee6439d98c1c352c2be75ef"
    "5be233187f34c179ed6e626a2bc9ac46c46b9e2ea96368ff03fb51565a8eeb02"
)

TITLES=(
    "Tantangan 1 - Audit Weak Hash MD5 (chall-01-weak-hash.txt)"
    "Tantangan 2 - Integritas Berkas SHA-256 (checksums.sha256)"
    "Tantangan 3 - Dekripsi OpenSSL AES-256-CBC (chall-03-aes-openssl.enc)"
    "Tantangan 4 - RSA Modulus Kecil (chall-04-rsa-small-n.txt)"
    "Tantangan 5 - RSA Eksponen Kecil e=3 (chall-05-rsa-small-e.txt)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG MODUL 4 - LAB 02 (HASH, OPENSSL, RSA)  ${NC}"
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
echo -e "TOTAL SKOR LAB 02 (CRYPTO)    : ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 5 tantangan Hashing, OpenSSL, & RSA tuntas!${NC}"
elif [ "$SCORE" -ge 60 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan memecahkan tantangan yang tersisa.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan di README.md lalu coba kembali.${NC}"
fi
echo ""
