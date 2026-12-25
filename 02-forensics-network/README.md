# 🔍 Modul 2: Digital Forensics & Analisis Jaringan (Bobot 20%)

Modul 2 adalah bagian dari pilar **Blue Team** dengan format **Jeopardy-Style CTF** (bobot **20%**, umumnya 4–5 soal level *Easy–Medium* pada hari-H LKS Cyber Security).

Peserta berlatih menganalisis artefak berkas asli (gambar JPEG/PNG, berkas tersembunyi, tangkapan paket jaringan `PCAP`, dan log server) menggunakan perkakas standar forensik di Kali Linux tanpa perlu mengonfigurasi server tambahan.

---

## 📂 Daftar Lab Praktik Modul 2 (Selaras Silabus Sesi 5–7)

| Lab | Folder | Fokus Materi & Kisi-Kisi | Perkakas Utama |
| :---: | :--- | :--- | :--- |
| **01** | [`01-metadata-stego-carving/`](./01-metadata-stego-carving/README.md) | Analisis metadata EXIF/PNG, `strings`, *magic bytes*, *file carving*, & steganography LSB dasar | `file`, `exiftool`, `strings`, `binwalk`, `foremost`, `python3` |
| **02** | [`02-pcap-log-forensics/`](./02-pcap-log-forensics/README.md) | *Network forensics* pada berkas `PCAP` (FTP, HTTP, DNS exfiltration) & *log forensics* web/autentikasi | `wireshark`, `tshark`, `grep`, `awk`, `sort`, `uniq` |
| **03** | [`03-file-forensics/`](./03-file-forensics/README.md) | Latihan *file forensics* Pertemuan 5 (*triage* 5 langkah, `steghide`, *carving*, & Mini-CTF F-01 s.d. F-04 via generator Python) | `file`, `exiftool`, `strings`, `binwalk`, `foremost`, `steghide`, `zsteg` |
| **04** | [`pertemuan-6/`](./pertemuan-6/README.md) | Latihan **Network & Log Forensics Pertemuan 6**: Lab 1 Wireshark HTTP/Export Objects, Lab 2A/2B `auth.log` & `access.log`, serta Mini-CTF N-01 s.d. N-04 (FTP, DNS exfil Base64, SSH breach, web attack) | `wireshark`, `tshark`, `grep`, `awk`, `sort`, `uniq`, `base64`, `unzip` |

---

## 🧭 Alur Kerja Standar Investigasi Forensik (Checklist Cepat)

Saat menerima berkas bukti forensik pada lomba CTF, biasakan menjalankan urutan pengecekan cepat berikut (maksimal 2 menit pertama):

1. **Identifikasi tipe berkas asli (jangan percaya ekstensi!):**
   ```bash
   file nama_berkas
   xxd nama_berkas | head -n 5
   ```
2. **Periksa metadata & teks terbaca:**
   ```bash
   exiftool nama_berkas
   strings -n 6 nama_berkas | grep -iE "ARSINTEK|flag|pass|secret"
   ```
3. **Deteksi & ekstrak berkas sisipan (*file carving*) atau steganografi:**
   ```bash
   binwalk nama_berkas
   binwalk -e nama_berkas
   # Steganografi: steghide (JPEG/WAV) atau zsteg (PNG/BMP)
   ```
4. **Analisis lalu lintas jaringan (`PCAP`/`PCAPNG`):**
   - Buka di **Wireshark**, cek *Statistics → Protocol Hierarchy* & *Conversations*.
   - Gunakan *Display Filter* dasar: `http`, `ftp`, `dns`, `tcp.contains "ARSINTEK"`.
   - Klik kanan paket mencurigakan → **Follow → TCP Stream**.
5. **Analisis berkas log (`.log`):**
   - Saring IP penyerang terbanyak, status error `401/403/404`, pola injeksi, atau aktivitas `sudo`/`Accepted password` dengan `grep`, `awk`, `sort`, `uniq -c`.

> **Referensi:** [Resources & Cheat Sheet Forensik](../resources/README.md)
