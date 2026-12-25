#!/bin/bash

# ==========================================================
# Skrip Verifikasi Flag Modul 2 (Pertemuan 6):
# Network & Log Forensics — Lab 1 + Mini-CTF N-01 s.d. N-04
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
    "03cc630fbf37d5ad56590cc0a8cfba0d4e5cf0a40889b02a6f782760902eb900"
    "714cb59ef453df3642d6b4e9166ad1f91283e092245546b912f65d856fb0ddb2"
    "d6731c34afe4b2e756c1d6d30d91f69ae91e72bdbb6f60518216ec8024a731e3"
    "a4626c82ef126cd978eb4b49b59567f843de82c803ebdca05656840faaa32a2b"
    "715b1bddbccf24a02369dac46ecb70735b202e2259b4cefe48a2a2dece07fa59"
)

TITLES=(
    "Lab 1  - HTTP POST & Export Objects (capture_insiden.pcapng)"
    "N-01   - FTP Cleartext & Follow Stream (N01_ftp_leak.pcapng)"
    "N-02   - DNS Exfiltration Base64 (N02_dns_exfil.pcapng)"
    "N-03   - SSH Brute-Force & Accepted Login (N03_ssh_breach.log)"
    "N-04   - Directory Traversal & SQLi 200 OK (N04_web_attack.log)"
)

sha256_str() {
    printf '%s' "$1" | sha256sum | awk '{print $1}'
}

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   VERIFIKASI FLAG PERTEMUAN 6 - NETWORK & LOG FORENSICS ${NC}"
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
echo -e "TOTAL SKOR PERTEMUAN 6 (NETWORK & LOG): ${CYAN}${SCORE} / ${MAX_SCORE}${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
if [ "$SCORE" -eq "$MAX_SCORE" ]; then
    echo -e "${GREEN}SEMPURNA! Semua 5 tantangan Network & Log Forensics berhasil dipecahkan!${NC}"
elif [ "$SCORE" -ge 60 ]; then
    echo -e "${YELLOW}BAGUS! Lanjutkan memecahkan tantangan yang tersisa.${NC}"
else
    echo -e "${YELLOW}Gunakan panduan Wireshark/tshark & grep di README.md lalu coba kembali.${NC}"
fi
echo ""
