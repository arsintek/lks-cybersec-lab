# 🔐 Modul 4 — Lab 02: Hashing, OpenSSL, & Kelemahan Dasar RSA

Lab ini merupakan materi **Sesi 12 (Modul 4: Cryptography Dasar — Bobot 15%)** yang mencakup identifikasi & audit *weak hash* (MD5/SHA-256), enkripsi/dekripsi simetris menggunakan **OpenSSL**, serta analisis dua kelemahan klasik **RSA** (modulus kecil & eksponen publik kecil `e = 3`).

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Konsep *Hashing* & Integritas Berkas:** membedakan panjang hash (MD5 32 hex, SHA-1 40 hex, SHA-256 64 hex), mengaudit kata sandi lemah dengan *dictionary lookup*, serta memverifikasi integritas berkas (`sha256sum -c`).
2. **Enkripsi Simetris dengan OpenSSL:** mendekripsi berkas AES-256-CBC (PBKDF2) melalui baris perintah `openssl`.
3. **Kelemahan Dasar RSA:**
   - **Modulus kecil (`n = p × q`):** memfaktorkan `n` untuk menghitung `φ(n) = (p-1)(q-1)` dan kunci privat `d = e⁻¹ mod φ(n)`.
   - **Eksponen kecil (`e = 3`) tanpa padding:** mengambil akar pangkat tiga bulat saat `m³ < n`.

---

## 📂 Daftar Tantangan (`challenges/`)

```bash
cd 04-cryptography/02-hashing-openssl-rsa
ls -la challenges/
```

| No | Berkas Tantangan | Topik Kisi-Kisi | Perkakas Utama |
| :-: | :--- | :--- | :--- |
| **1** | `challenges/chall-01-weak-hash.txt` + `wordlist-mini.txt` | Identifikasi MD5 & *Dictionary Audit* | `python3` (`hashlib`), CrackStation |
| **2** | `challenges/checksums.sha256` + `dokumen-rilis-*.txt` | Verifikasi Integritas Berkas SHA-256 | `sha256sum -c` |
| **3** | `challenges/chall-03-aes-openssl.enc` + `catatan-passphrase.txt` | Dekripsi AES-256-CBC via OpenSSL | `openssl` |
| **4** | `challenges/chall-04-rsa-small-n.txt` | RSA Modulus Kecil (Faktorisasi `n`) | `python3` |
| **5** | `challenges/chall-05-rsa-small-e.txt` | RSA Eksponen Kecil (`e = 3`, Akar Kubik) | `python3` |

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Audit *Weak Hash* MD5 (Tantangan 1)
Periksa isi `challenges/chall-01-weak-hash.txt`, lalu cocokkan `TARGET_HASH` terhadap `challenges/wordlist-mini.txt`:
```bash
python3 - <<'EOF'
import hashlib

target = [l.split("=")[1].strip() for l in open("challenges/chall-01-weak-hash.txt") if l.startswith("TARGET_HASH=")][0]
for word in open("challenges/wordlist-mini.txt"):
    w = word.strip()
    if hashlib.md5(w.encode()).hexdigest() == target:
        print(f"Password ditemukan: {w}")
        print(f"Flag 1: ARSINTEK{{md5_{w}}}")
EOF
```

### 2. Verifikasi Integritas Berkas dengan `sha256sum` (Tantangan 2)
Jalankan verifikasi checksum resmi di dalam folder `challenges/`:
```bash
(cd challenges && sha256sum -c checksums.sha256)
```
Baca hanya berkas yang berstatus **`OK`** untuk mendapatkan **Flag 2**!

### 3. Dekripsi AES-256-CBC dengan OpenSSL (Tantangan 3)
Baca `challenges/catatan-passphrase.txt`, lalu dekripsi `challenges/chall-03-aes-openssl.enc`:
```bash
cat challenges/catatan-passphrase.txt
openssl enc -aes-256-cbc -pbkdf2 -d -in challenges/chall-03-aes-openssl.enc -out ~/lks-workspace/loot/hasil-aes.txt
cat ~/lks-workspace/loot/hasil-aes.txt
```

### 4. Dekripsi RSA Modulus Kecil (Tantangan 4)
Lihat nilai `n`, `e`, dan `c_blocks` pada `challenges/chall-04-rsa-small-n.txt`. Karena `n` hanya 9 digit, kita bisa memfaktorkannya dalam hitungan milidetik:
```bash
python3 - <<'EOF'
import math

ns = {}
exec(open("challenges/chall-04-rsa-small-n.txt").read(), ns)
n, e, c_blocks = ns["n"], ns["e"], ns["c_blocks"]

# 1. Faktorkan n menjadi p dan q
p = next(i for i in range(2, math.isqrt(n) + 1) if n % i == 0)
q = n // p
phi = (p - 1) * (q - 1)
d = pow(e, -1, phi)

# 2. Dekripsi setiap blok 3-byte
plain = b""
for c in c_blocks:
    m = pow(c, d, n)
    plain += m.to_bytes((m.bit_length() + 7) // 8, "big")
print(f"p={p}, q={q}")
print("Flag 4:", plain.decode())
EOF
```

### 5. Dekripsi RSA Eksponen Kecil `e = 3` (Tantangan 5)
Pada `challenges/chall-05-rsa-small-e.txt`, nilai `n` sangat besar (1024-bit) sehingga tidak bisa difaktorkan dengan *loop* biasa — **namun** karena `e = 3` dan pesan pendek (`m³ < n`), cukup ambil akar pangkat tiga bulat dari `c` menggunakan *binary search*:
```bash
python3 - <<'EOF'
ns = {}
exec(open("challenges/chall-05-rsa-small-e.txt").read(), ns)
c = ns["c"]

lo, hi = 0, 1 << ((c.bit_length() + 2) // 3 + 1)
while lo < hi:
    mid = (lo + hi) // 2
    if mid ** 3 < c:
        lo = mid + 1
    else:
        hi = mid

assert lo ** 3 == c
print("Flag 5:", lo.to_bytes((lo.bit_length() + 7) // 8, "big").decode())
EOF
```

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 60 Menit)

Simpan seluruh **5 Flag** berformat `ARSINTEK{...}` ke dalam berkas:
```bash
~/lks-workspace/flags/modul4-lab02.txt
```

Lalu verifikasi jawaban Anda:
```bash
chmod +x ./cek-crypto02.sh
./cek-crypto02.sh ~/lks-workspace/flags/modul4-lab02.txt
# atau mode interaktif:
./cek-crypto02.sh
```
