# 🛡️ LKS Cyber Security Starter Lab

Repositori materi praktik dan *starter lab* untuk persiapan **Lomba Kompetensi Siswa (LKS) SMK Bidang Teknologi Keamanan Siber (Cyber Security)** tingkat Kabupaten hingga Provinsi.

Disusun oleh **Agung Ribowo, S.Kom., M.Kom.** — *PT Arsindo Solusi Teknologi (Arsintek)*.

---

## 📂 Struktur Repositori & Peta 5 Pilar Kisi-Kisi

Seluruh 5 pilar kompetensi inti LKS Cyber Security sudah tersedia secara modular sesuai silabus pelatihan:

| Folder | Modul / Kategori | Fokus Praktik & Sub-Lab |
| :--- | :--- | :--- |
| [`00-onboarding/`](./00-onboarding/) | **Persiapan & Git Dasar** | `setup-lab.sh` & `cek-kesiapan.sh` (cek VM Kali Linux & perkakas wajib) |
| [`01-linux-hardening/`](./01-linux-hardening/README.md) | **Linux & Infrastructure Hardening (30%)** | Lab 01 CLI, Lab 02 PAM/Sudoers/SSH/UFW, Lab 03 Services/Logs/Misconfig, Lab 04 Full Hardening (16 Indikator Rubrik Juri) |
| [`02-forensics-network/`](./02-forensics-network/README.md) | **Digital Forensics & Network (20%)** | Lab 01 Metadata/Stego/File Carving (`exiftool`, `binwalk`, LSB), Lab 02 PCAP Wireshark + Log Forensics, Lab 03 File Forensics Pertemuan 5 (`steghide`, generator Python), & Lab 04 Network & Log Forensics Pertemuan 6 (Wireshark/tshark HTTP/FTP/DNS + `grep`/`awk`, Mini-CTF N-01 s.d. N-04) |
| [`03-web-exploitation/`](./03-web-exploitation/README.md) | **Web Security & OWASP Lab (20%)** | Docker Compose (`127.0.0.1`): Lab 01 OWASP Juice Shop (IDOR/BAC/Auth), Lab 02 DVWA (SQLi/XSS/Cmd), Lab 03 DVWA (LFI/Upload), Lab 04 Mini Web Lab Sesi 9 (SQLi SQLite/XSS/Cmd, 1 container ringan) |
| [`04-cryptography/`](./04-cryptography/README.md) | **Cryptography Dasar (15%)** | Lab 01 Encoding & Classical Ciphers (Caesar, Vigenere, Atbash, XOR) & Lab 02 Hashing, OpenSSL AES, & RSA Dasar |
| [`05-reverse-engineering/`](./05-reverse-engineering/README.md) | **Reverse Engineering & Enumerasi (15%)** | Lab 01 Biner ELF/C/Python (`strings`, *Paper RE*, `objdump`) & Lab 02 Service Enumeration (`Nmap`) |
| [`resources/`](./resources/README.md) | **Referensi & Cheat Sheet** | [Cheat Sheet Perintah Linux.pdf](./resources/Cheat%20Sheet%20Perintah%20Linux.pdf), daftar platform latihan mandiri, & perintah cepat 5 modul |

---

## 💻 Prasyarat Lingkungan Kerja

Pastikan perangkat latihan Anda telah menyiapkan komponen berikut:
* **Laptop:** RAM minimal 4 GB (disarankan 8 GB).
* **Virtualisasi:** VirtualBox / VMware dengan VM **Kali Linux** siap pakai.
* **Perkakas Dasar:** `git`, `nmap`, `wireshark`, `python3`, `openssl`, `exiftool`, `binwalk`, dan Burp Suite Community Edition.
* **Opsional (Modul 3 Web):** Docker & Docker Compose untuk menjalankan lab web lokal (`./00-onboarding/setup-lab.sh --with-docker`).

---

## 🚀 Cara Menggunakan Repositori Ini

### 1. Unduh Repositori (Pertama Kali)
Buka terminal di Kali Linux, lalu jalankan:
```bash
git clone https://github.com/arsintek/lks-cybersec-lab.git
cd lks-cybersec-lab
```

### 2. Jalankan Setup & Cek Kesiapan (Onboarding)
```bash
chmod +x 00-onboarding/*.sh
./00-onboarding/setup-lab.sh
./00-onboarding/cek-kesiapan.sh
```

### 3. Ambil Pembaruan Materi Sebelum Sesi Dimulai
Setiap kali ada pembaruan lab dari mentor, jalankan di dalam folder `lks-cybersec-lab`:
```bash
git pull origin main
```

---

## ⚠️ Aturan & Etika Keamanan Siber (OpSec)

* Seluruh skrip, berkas latihan, dan teknik di dalam repositori ini **hanya digunakan untuk tujuan edukasi dan latihan di lingkungan lokal/terisolasi (`127.0.0.1`)**.
* **Dilarang keras** menguji teknik pemindaian atau eksploitasi pada sistem, jaringan, atau situs web milik pihak lain tanpa izin tertulis.
* Jangan mengunggah kunci privat (*SSH Key*), token kredensial, atau bocoran *flag* lomba resmi yang sedang berlangsung ke repositori publik.
