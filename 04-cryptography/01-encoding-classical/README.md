# 🔐 Modul 4 — Lab 01: Encoding & Classical Ciphers

Lab ini merupakan materi **Sesi 11 (Modul 4: Cryptography Dasar — Bobot 15%)** dengan format **Jeopardy-Style CTF**. Seluruh 5 tantangan sudah siap dikerjakan di folder `challenges/` menggunakan **Python 3**, **CyberChef**, atau **dCode**.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Konversi *Encoding* Berlapis:** membedakan *encoding* (Base64, Base32, Hex, ASCII) dari enkripsi dan mendekode rantai *encoding* secara bertahap.
2. **Sandi Substitusi Klasik:** memecahkan **Caesar Cipher**, **Vigenere Cipher**, dan **Atbash Cipher** menggunakan analisis pola maupun skrip Python/CyberChef.
3. **Operasi Bitwise XOR:** memahami sifat simetris XOR (`A ^ K ^ K = A`) dan melakukan *single-byte XOR brute-force* (0–255).

---

## 📂 Daftar Tantangan (`challenges/`)

```bash
cd 04-cryptography/01-encoding-classical
ls -la challenges/
```

| No | Berkas Tantangan | Jenis Sandi / *Encoding* | Perkakas Disarankan |
| :-: | :--- | :--- | :--- |
| **1** | `challenges/chall-01-multi-encode.txt` | Multi-layer *Encoding* (Base64 → Base32 → Hex) | `base64 -d`, `base32 -d`, `xxd -r -p`, CyberChef |
| **2** | `challenges/chall-02-caesar.txt` | Caesar Cipher (pergeseran 1–25) | CyberChef (*ROT13* ubah *Amount*), dCode, Python |
| **3** | `challenges/chall-03-vigenere.txt` | Vigenere Cipher (kunci di petunjuk soal) | CyberChef (*Vigenère Decode*), dCode, Python |
| **4** | `challenges/chall-04-atbash.txt` | Atbash Cipher (`A↔Z`, `B↔Y`, ...) | CyberChef (*Atbash Cipher*), dCode, Python |
| **5** | `challenges/chall-05-xor.txt` | Single-Byte XOR (Hex) | CyberChef (*XOR Brute Force*), Python 3 |

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Dekode Multi-Layer di Terminal (Tantangan 1)
Baca isi `challenges/chall-01-multi-encode.txt`, lalu uji *pipeline* dekode berurutan:
```bash
grep -v '^#' challenges/chall-01-multi-encode.txt | tr -d ' \n' | base64 -d | base32 -d | xxd -r -p; echo
```
*(Bandingkan juga hasilnya dengan menyusun 3 resep di **CyberChef**: `From Base64` → `From Base32` → `From Hex`.)*

### 2. Caesar, Vigenere, & Atbash (Tantangan 2–4)
Baca petunjuk pada masing-masing berkas tantangan:
```bash
cat challenges/chall-02-caesar.txt
cat challenges/chall-03-vigenere.txt
cat challenges/chall-04-atbash.txt
```
Contoh skrip cepat Python 3 untuk menguji semua pergeseran Caesar (1–25):
```bash
python3 - <<'EOF'
ct = open("challenges/chall-02-caesar.txt").read().splitlines()[-1].strip()
for s in range(1, 26):
    dec = "".join(
        chr((ord(c)-65-s)%26+65) if "A"<=c<="Z" else
        chr((ord(c)-97-s)%26+97) if "a"<=c<="z" else c
        for c in ct
    )
    if dec.startswith("ARSINTEK{"):
        print(f"Shift={s}: {dec}")
EOF
```

### 3. Single-Byte XOR Brute-Force dengan Python 3 (Tantangan 5)
Karena kunci hanya 1 byte (`0x00` sampai `0xFF`, total 256 kemungkinan), kita dapat mencoba semuanya kurang dari 1 detik:
```bash
python3 - <<'EOF'
hx = open("challenges/chall-05-xor.txt").read().splitlines()[-1].strip()
raw = bytes.fromhex(hx)
for key in range(256):
    dec = bytes(b ^ key for b in raw)
    if b"ARSINTEK{" in dec:
        print(f"Key=0x{key:02x}: {dec.decode()}")
EOF
```

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 60 Menit)

Simpan seluruh **5 Flag** berformat `ARSINTEK{...}` ke dalam berkas:
```bash
~/lks-workspace/flags/modul4-lab01.txt
```

Verifikasi jawaban Anda (validasi hash SHA-256):
```bash
chmod +x ./cek-crypto01.sh
./cek-crypto01.sh ~/lks-workspace/flags/modul4-lab01.txt
# atau mode interaktif:
./cek-crypto01.sh
```
