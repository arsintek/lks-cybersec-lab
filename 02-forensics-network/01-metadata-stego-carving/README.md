# 🔍 Modul 2 — Lab 01: Metadata, Steganography Dasar, & File Carving

Lab ini merupakan materi **Sesi 6 (Modul 2: Digital Forensics & Analisis Jaringan — Bobot 20%)** dengan format **Jeopardy-Style CTF**. Seluruh berkas bukti forensik sudah tersedia siap pakai di folder `challenges/`.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Identifikasi Tipe Berkas (*Magic Bytes*):** memverifikasi tipe file asli menggunakan `file` dan `xxd` tanpa tertipu ekstensi palsu.
2. **Analisis Metadata:** membaca informasi EXIF pada gambar JPEG dan *chunk* metadata PNG menggunakan `exiftool`.
3. **Ekstraksi String & *Encoding*:** menemukan teks tersembunyi (*trailing data*) dengan `strings` dan mendekode Base64.
4. ***File Carving* Dasar:** mendeteksi dan mengekstrak berkas arsip (ZIP) yang disisipkan di dalam gambar menggunakan `binwalk -e` atau `foremost`.
5. **Steganography LSB Dasar:** memahami penyisipan bit pesan pada *Least Significant Bit* (LSB) piksel gambar PNG dan mengekstraknya dengan `zsteg` atau skrip Python 3 ringan.

---

## 📂 Daftar Berkas Bukti (`challenges/`)

Pastikan Anda berada di folder `02-forensics-network/01-metadata-stego-carving`:

```bash
cd 02-forensics-network/01-metadata-stego-carving
ls -la challenges/
```

| No | Berkas Bukti | Kategori Teknik | Perkakas Utama |
| :-: | :--- | :--- | :--- |
| **1** | `challenges/bukti-01-identitas.jpg` | Analisis Metadata EXIF | `exiftool`, `file` |
| **2** | `challenges/bukti-02-poster.png` | PNG Chunk, `strings`, & Base64 | `exiftool`, `strings`, `base64 -d` |
| **3** | `challenges/bukti-03-arsip.png` | *File Carving* (ZIP di dalam PNG) | `binwalk -e`, `foremost`, `unzip` |
| **4** | `challenges/bukti-04-catatan.txt` | *Magic Bytes* & Ekstensi Palsu | `file`, `xxd`, `unzip` |
| **5** | `challenges/bukti-05-rahasia.png` | Steganography LSB Piksel RGB | `python3` (atau `zsteg`) |

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Cek Tipe Berkas Asli & Metadata (`file` & `exiftool`)
Jalankan perintah dasar forensik pada seluruh isi folder `challenges/`:
```bash
file challenges/*
exiftool challenges/bukti-01-identitas.jpg
```
Perhatikan output `file challenges/*` — adakah berkas berekstensi `.txt` yang sebenarnya bukan berkas teks biasa? Dan periksa kolom `Image Description` pada `bukti-01-identitas.jpg`.

### 2. Ekstraksi String & Decode Base64
Periksa metadata dan string pada `bukti-02-poster.png`:
```bash
exiftool challenges/bukti-02-poster.png
strings challenges/bukti-02-poster.png | tail -n 10
```
Jika Anda menemukan string Base64, dekode langsung di terminal:
```bash
echo "<TEKS_BASE64>" | base64 -d; echo
```

### 3. *File Carving* dengan `binwalk`
Periksa apakah ada berkas lain yang menempel setelah akhir gambar PNG (`IEND`) pada `bukti-03-arsip.png`:
```bash
binwalk challenges/bukti-03-arsip.png
```
Ekstrak ke folder sementara di workspace Anda agar folder repositori tetap bersih:
```bash
mkdir -p ~/lks-workspace/loot/lab01-carving
binwalk -e -C ~/lks-workspace/loot/lab01-carving challenges/bukti-03-arsip.png
find ~/lks-workspace/loot/lab01-carving -type f
```

### 4. Analisis *Magic Bytes* (Ekstensi Palsu)
Periksa *header* 16 byte pertama dari `bukti-04-catatan.txt`:
```bash
file challenges/bukti-04-catatan.txt
xxd challenges/bukti-04-catatan.txt | head -n 3
```
Header `50 4b 03 04` (`PK..`) adalah ciri khas arsip **ZIP**. Salin lalu ekstrak ke workspace Anda:
```bash
mkdir -p ~/lks-workspace/loot/lab01-magic
cp challenges/bukti-04-catatan.txt ~/lks-workspace/loot/lab01-magic/asli.zip
unzip -o ~/lks-workspace/loot/lab01-magic/asli.zip -d ~/lks-workspace/loot/lab01-magic/
cat ~/lks-workspace/loot/lab01-magic/pesan_asli.txt
```

### 5. Konsep & Ekstraksi Steganography LSB (Tantangan 5)
Pada gambar PNG `bukti-05-rahasia.png`, baca komentar petunjuknya terlebih dahulu dengan `exiftool challenges/bukti-05-rahasia.png`.

Konsep **LSB (*Least Significant Bit*)**: setiap saluran warna piksel RGB (nilai 0–255) menyimpan 1 bit pesan pada bit paling kanan (`byte & 1`) sehingga perubahan warna tidak terlihat oleh mata manusia.

Anda dapat mengekstraknya menggunakan `zsteg challenges/bukti-05-rahasia.png` (jika terpasang) **atau** menjalankan skrip Python 3 murni berikut (tanpa library tambahan) untuk membaca bit LSB dari data piksel `IDAT`:

```bash
python3 - <<'EOF'
import struct, zlib

data = open("challenges/bukti-05-rahasia.png", "rb").read()
pos, width, idat = 8, 0, bytearray()
while pos < len(data):
    length, ctype = struct.unpack(">I4s", data[pos:pos+8])
    chunk = data[pos+8:pos+8+length]
    pos += 12 + length
    if ctype == b"IHDR":
        width = struct.unpack(">I", chunk[:4])[0]
    elif ctype == b"IDAT":
        idat += chunk

raw = zlib.decompress(bytes(idat))
row_len = 1 + width * 3
rgb = bytearray()
for i in range(0, len(raw), row_len):
    rgb += raw[i+1:i+row_len]

bits = [b & 1 for b in rgb]
chars = []
for i in range(0, len(bits) - 7, 8):
    val = int("".join(str(b) for b in bits[i:i+8]), 2)
    if val == 0:
        break
    chars.append(chr(val))
print("".join(chars))
EOF
```

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 60 Menit)

Simpan seluruh **5 Flag** berformat `ARSINTEK{...}` yang Anda temukan ke dalam berkas:
```bash
~/lks-workspace/flags/modul2-lab01.txt
```

Lalu verifikasi jawaban Anda dengan skrip auto-checker (memvalidasi hash SHA-256 tanpa membocorkan kunci jawaban):

```bash
chmod +x ./cek-forensics01.sh

# Cara 1: Cek otomatis dari file catatan flag Anda
./cek-forensics01.sh ~/lks-workspace/flags/modul2-lab01.txt

# Cara 2: Input interaktif satu per satu di terminal
./cek-forensics01.sh
```
