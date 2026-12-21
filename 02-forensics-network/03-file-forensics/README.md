# 🔍 Modul 2 — Lab 03: File Forensics (Pertemuan 5 — Metadata, Steganography, & File Carving)

Lab ini merupakan materi latihan tambahan **Pertemuan 5 (Modul 2: Digital Forensics & Analisis Jaringan — Bobot 20%)** dengan format **Jeopardy-Style CTF**. Pada sesi ini, Anda akan berlatih memeriksa berkas mencurigakan menggunakan pendekatan sistematis (*triage*) untuk menemukan informasi tersembunyi tanpa menebak-nebak.

> **Catatan Mentor (Pembuatan Artefak):** Berkas latihan pada lab ini dihasilkan oleh [`generate_lab_pertemuan5.py`](./generate_lab_pertemuan5.py). Ganti nilai placeholder di bagian `SECRETS` (format flag repo: `ARSINTEK{...}`), lalu jalankan skrip dari root repositori:
> ```bash
> python3 02-forensics-network/03-file-forensics/generate_lab_pertemuan5.py
> ```
> Hasilnya akan dibuat di folder `02-forensics-network/03-file-forensics/` (`lab-01-metadata/`, `lab-02-strings-steg/`, `lab-03-carving/`, dan `mini-ctf/`).

---

## 🎯 Target Kompetensi & Persiapan Perkakas di Kali Linux

Pastikan seluruh perkakas forensik dasar sudah terpasang di terminal Kali Linux Anda sebelum memulai lab:

```bash
sudo apt update && sudo apt install -y libimage-exiftool-perl binwalk foremost steghide
```

> **Catatan:** Utilitas `file`, `strings`, `grep`, `base64`, `xxd`, dan `unzip` umumnya sudah tersedia secara bawaan di Kali Linux.

---

## 2. Alur *Triage* 5 Langkah

Saat menghadapi berkas soal forensik, biasakan mengikuti urutan pemeriksaan berikut dari yang paling cepat dan ringan:

1. **`file <nama_berkas>`** — Cek identitas asli berkas berdasarkan *magic bytes* (bukan dari ekstensinya).
2. **`exiftool <nama_berkas>`** — Periksa informasi metadata (komentar, penulis, tanggal, perangkat).
3. **`strings <nama_berkas>`** — Ekstrak teks ASCII yang dapat dibaca (gabungkan dengan `grep` atau dekode `base64 -d` bila perlu).
4. **`binwalk` / `foremost`** — Pindai dan ekstrak berkas lain yang menempel atau disisipkan di dalam berkas induk (*file carving*).
5. **`steghide` / `zsteg`** — Ekstrak pesan tersembunyi di dalam piksel gambar (gunakan `steghide` untuk JPEG/WAV, dan `zsteg` untuk PNG/BMP).

> **Tips Kebersihan Ruang Kerja:** Salin berkas ke folder kerja sementara (misalnya `~/lks-workspace/loot/lab03-file-forensics/`) sebelum mengekstrak file atau mengubah ekstensi agar berkas soal asli di repositori tetap bersih.

---

## 3. Struktur Folder & Misi Praktik Terpandu (Hands-On Lab)

### A. `lab-01-metadata/` — Identifikasi *Magic Bytes* & Metadata
* **`dokumen_rahasia.pdf`**  
  **Misi:** Berkas ini berekstensi `.pdf`, tetapi benarkah isinya dokumen PDF? Periksa tipe berkas sebenarnya menggunakan perintah `file` (atau lihat *header* heksadesimalnya dengan `xxd dokumen_rahasia.pdf | head`).
* **`foto_bukti.jpg`**  
  **Misi:** Periksa metadata gambar ini dengan `exiftool` untuk menemukan sebuah **`Passphrase`** tersembunyi. Simpan *passphrase* ini karena akan digunakan pada Lab 2 dan Mini-CTF.

### B. `lab-02-strings-steg/` — Ekstraksi Teks & Steganografi Dasar
* **`binary_log.bin`**  
  **Misi:** Berkas biner ini berisi data acak dan satu baris token rahasia berawalan `DEBUG_TOKEN=`. Gunakan `strings` dan `grep` untuk menemukannya, lalu dekode nilainya menggunakan `base64 -d`.
* **`pesan_gambar.jpg`**  
  **Misi:** Gambar JPEG ini menyimpan pesan tersembunyi. Gunakan *passphrase* yang Anda peroleh dari `lab-01-metadata/foto_bukti.jpg` untuk mengekstrak isinya menggunakan `steghide extract -sf pesan_gambar.jpg`.

### C. `lab-03-carving/` — Teknik *File Carving*
* **`arsip_gambar.jpg`**  
  **Misi:** Terdapat arsip tersembunyi yang ditempelkan di belakang penanda akhir (*EOF*) gambar ini. Pindai dan ekstrak arsip tersebut menggunakan `binwalk -e` atau `foremost`, lalu baca isi berkas `catatan_tersembunyi.txt`.

---

## 4. Tantangan Mandiri: Mini-CTF (`mini-ctf/`)

Kerjakan 4 misi mandiri berikut dengan menerapkan alur *triage* 5 langkah. Catat setiap *flag* yang berhasil ditemukan beserta perintah yang Anda gunakan.

| Kode Misi | Berkas Target | Petunjuk Skenario |
| :--- | :--- | :--- |
| **F-01** | `F01_metadata_bocor.jpg` | **Metadata Bocor:** Periksa informasi tambahan yang ditinggalkan pembuat berkas di dalam metadata gambar. |
| **F-02** | `F02_ekstensi_palsu.txt` | **Ekstensi Palsu:** Berkas ini menyamar sebagai file teks biasa. Identifikasi format aslinya dan ekstrak isinya untuk membaca `flag_f02.txt`. |
| **F-03** | `F03_rahasia_piksel.jpg` | **Rahasia di Piksel:** Ada pesan tersembunyi di balik piksel gambar JPEG ini. Gunakan perkakas steganografi yang tepat dan *passphrase* dari Lab 1. |
| **F-04** | `F04_file_dalam_file.png` | **File dalam File:** Sebuah arsip disisipkan ke dalam berkas gambar PNG ini. Lakukan *carving* untuk menemukan dan membaca `flag_f04.txt`. |

---

## 5. Target Evaluasi & Dokumentasi

Setelah menyelesaikan seluruh lab dan Mini-CTF:
1. Pastikan Anda memahami **alasan** pemilihan setiap perkakas (kapan memakai `exiftool`, `strings`, `binwalk`, atau `steghide`).
2. Simpan temuan flag berformat `ARSINTEK{...}` dan buat catatan singkat (*Mini Write-Up*) yang merangkum perintah yang Anda jalankan dari masing-masing tantangan **F-01** hingga **F-04**.

> **Navigasi:** [Kembali ke Modul 2](../README.md) • [Beranda Repositori](../../README.md)
