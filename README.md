# lks-cybersec-lab

# 🛡️ LKS Cyber Security Starter Lab

Repositori materi praktik dan *starter lab* untuk persiapan **Lomba Kompetensi Siswa (LKS) SMK Bidang Teknologi Keamanan Siber (Cyber Security)** tingkat Kabupaten hingga Provinsi.

Disusun oleh **Agung Ribowo, S.Kom., M.Kom.** — *PT Arsindo Solusi Teknologi (Arsintek)*.

---

## 📂 Struktur Repositori & Peta Kisi-Kisi

Materi di dalam repositori ini dibagi sesuai 5 pilar kompetensi inti LKS Cyber Security dan akan diperbarui secara bertahap menjelang tiap sesi pelatihan:

| Folder | Modul / Kategori | Fokus Praktik |
| :--- | :--- | :--- |
| `00-onboarding/` | **Persiapan & Git Dasar** | Cek kesiapan lingkungan VM Kali Linux & praktik eksekusi skrip |
| `01-linux-hardening/` | **Linux & Infrastructure Hardening (30%)** | Administrasi CLI, PAM, SSH, Firewall (UFW/iptables), & Logging |
| `02-forensics-network/` | **Digital Forensics & Network (20%)** | Metadata (`exiftool`), Steganography, File Carving, & PCAP (`Wireshark`) |
| `03-web-exploitation/` | **Web Exploitation (20%)** | Mini Web Lab (Docker): IDOR, SQLi, XSS, Command Injection, LFI, & Upload |
| `04-cryptography/` | **Cryptography (15%)** | Encoding, Classical Ciphers, Hashing, OpenSSL, & RSA Dasar |
| `05-reverse-engineering/` | **Reverse Engineering & Enumerasi (15%)** | Analisis biner ELF/C/Python sederhana (`strings`) & pemindaian `Nmap` |
| `resources/` | **Referensi & Cheat Sheet** | Ringkasan perintah Linux, Wireshark, Nmap, & tautan latihan mandiri |

---

## 💻 Prasyarat Lingkungan Kerja

Pastikan perangkat latihan Anda telah menyiapkan komponen berikut:
* **Laptop:** RAM minimal 4 GB (disarankan 8 GB).
* **Virtualisasi:** VirtualBox / VMware dengan VM **Kali Linux** siap pakai.
* **Perkakas Dasar:** `git`, `nmap`, `wireshark`, `python3`, `openssl`, `exiftool`, `binwalk`, dan Burp Suite Community Edition.
* **Opsional (Modul Web):** Docker & Docker Compose untuk menjalankan lab web lokal.

---

## 🚀 Cara Menggunakan Repositori Ini

### 1. Unduh Repositori (Pertama Kali)
Buka terminal di Kali Linux, lalu jalankan:
```bash
git clone [https://github.com/arsintek/lks-cybersec-lab.git](https://github.com/arsintek/lks-cybersec-lab.git)
cd lks-cybersec-lab
