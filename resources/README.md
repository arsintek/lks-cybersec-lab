# 📚 Referensi, Cheat Sheet, & Tautan Latihan Mandiri (Resources)

Folder ini berisi kumpulan platform latihan mandiri, perkakas daring (*online tools*), referensi *chall dump*, serta ringkasan perintah cepat untuk mendukung persiapan **LKS SMK Bidang Teknologi Keamanan Siber (Cyber Security)** selaras 5 pilar kisi-kisi.

> **PDF Siap Cetak:** [Cheat Sheet Perintah Linux.pdf](./Cheat%20Sheet%20Perintah%20Linux.pdf)

---

## 🎯 1. Platform Latihan Mandiri (Wajib Coba)

Urutan di bawah ini disusun dari level paling dasar hingga simulasi CTF:

| Platform | Tautan | Fokus Kompetensi | Target Modul |
| :--- | :--- | :--- | :--- |
| **OverTheWire: Bandit** | [overthewire.org/wargames/bandit](https://overthewire.org/wargames/bandit/) | Penguasaan terminal Linux (CLI), *file permissions*, SSH, *pipe*, & `grep` (Level 0–15 wajib) | Modul 1 (Linux) |
| **PicoCTF (picoGym)** | [play.picoctf.org](https://play.picoctf.org/) | Latihan soal *Jeopardy-Style CTF* ramah pemula (Forensics, Web, Crypto, Reverse Engineering) | Modul 2, 3, 4, & 5 |
| **TryHackMe** | [tryhackme.com](https://tryhackme.com/) | Jalur belajar terstruktur (*Pre-Security* & *Linux Fundamentals*) berbasis lab interaktif | Modul 1–3 |
| **Microsoft Security-101 (ID)** | [microsoft.github.io/Security-101](https://microsoft.github.io/Security-101/#/translations/id/README) | Fondasi konsep keamanan siber berbahasa Indonesia (ramah dibaca dari HP) | Semua Modul |
| **Chall Dump LKS Tulungagung 2026** | [github.com/LKSTA/LKSDIKMEN-Cybersecurity-2026](https://github.com/LKSTA/LKSDIKMEN-Cybersecurity-2026) | Referensi arsip soal resmi LKS DIKMEN Cybersecurity tingkat Kabupaten | Semua Modul |

---

## 🛠️ 2. Perkakas Daring (*Online Tools*)

Sangat membantu saat menganalisis soal Kriptografi, *Encoding*, dan Forensik (termasuk latihan mandiri dari HP Android):

* **CyberChef** — [gchq.github.io/CyberChef](https://gchq.github.io/CyberChef/)  
  *The Cyber Swiss Army Knife.* Wajib dikuasai untuk *decoding* (Base64, Base32, Hex, URL, ROT13), operasi XOR, ekstraksi teks, hingga analisis *header* berkas.
* **dCode** — [dcode.fr](https://www.dcode.fr/en)  
  Referensi cepat untuk identifikasi dan pemecahan sandi klasik (*Caesar, Vigenere, Atbash, Affine, Substitution*).
* **CrackStation** — [crackstation.net](https://crackstation.net/)  
  Pemeriksaan cepat *hash* standar (MD5, SHA-1, SHA-256) berbasis *lookup table*.

---

## ⚡ 3. Cheat Sheet Perintah Cepat (Kali Linux)

### A. Navigasi, Administrasi, & Hardening Linux (Modul 1)
```bash
# Navigasi & pencarian
ls -la                                  # Lihat semua file termasuk yang tersembunyi (.)
find /path -perm -0002 -ls              # Cari file/folder world-writable (berbahaya)
find / -perm -4000 -type f 2>/dev/null  # Audit bit SUID di sistem
grep -rn "ALERT" /var/log/              # Cari pola teks di berkas log

# User, Sudoers, & Account Policy
cat /etc/passwd | grep -v nologin       # Daftar akun dengan shell aktif
sudo visudo -c                          # Validasi sintaks /etc/sudoers & /etc/sudoers.d/*
sudo chage -l <username>                # Cek kebijakan masa berlaku password akun

# SSH, Layanan, & Firewall
sudo sshd -t                            # Validasi sintaks konfigurasi SSH sebelum restart
sudo sshd -T | grep -i permitrootlogin  # Cek konfigurasi SSH efektif yang berjalan
sudo ss -tulpn                          # Cek port dan layanan aktif yang sedang listening
sudo ufw status verbose                 # Cek kebijakan default dan aturan firewall UFW
sudo ufw status numbered                # Lihat nomor aturan UFW (untuk menghapus aturan)
journalctl -u ssh -n 30                 # Baca log layanan via systemd-journald
```

### B. Digital Forensics & Analisis Jaringan (Modul 2)
```bash
file nama_file                          # Cek tipe file asli (bukan sekadar ekstensi)
strings nama_file | grep -i "ARSINTEK"  # Ekstrak teks yang terbaca dari file biner/gambar
exiftool gambar.jpg                     # Lihat metadata tersembunyi pada gambar/dokumen
binwalk -e gambar.png                   # Deteksi dan ekstrak file sisipan (file carving)
tshark -r capture.pcap -Y "http"        # Filter cepat paket HTTP pada file PCAP
```

### C. Pengujian Aplikasi Web (Modul 3)
```bash
curl -i http://localhost:8080/          # Lihat HTTP response header & body
curl -b "session=nilai" http://target/  # Kirim cookie kustom saat uji kontrol akses/IDOR
docker compose up -d                    # Jalankan mini web lab lokal di background
docker compose down                     # Hentikan dan bersihkan container lab
```

### D. Kriptografi Dasar & OpenSSL (Modul 4)
```bash
echo "VGVzdA==" | base64 -d                                  # Decode Base64 di terminal
echo "48656c6c6f" | xxd -r -p                                # Decode Hex ke teks ASCII
sha256sum nama_file                                          # Hitung hash SHA-256 berkas
openssl enc -aes-256-cbc -pbkdf2 -d -in enc.bin -out out.txt # Dekripsi AES via OpenSSL
```

### E. Reverse Engineering & Enumerasi (Modul 5)
```bash
file binary_target                      # Cek arsitektur & tipe ELF/PE
strings -n 6 binary_target              # Ekstrak string minimal 6 karakter
nmap -sV -sC <IP_TARGET>                # Pindai port, versi layanan, & skrip default
nmap -p- --min-rate 1000 <IP_TARGET>    # Pindai seluruh 65535 port TCP dengan cepat
```

---

## 📌 Tips Belajar Mandiri & Persiapan Hari-H

1. **Biasakan mencatat (*Write-Up*):** Setiap kali berhasil menyelesaikan lab atau soal di Bandit/PicoCTF, catat alur *Langkah → Perintah → Hasil* dalam format Markdown di `~/lks-workspace/notes/`.
2. **Latih refleks editor `nano`:** Saat *hardening*, simpan berkas dengan `Ctrl+O` → `Enter`, keluar dengan `Ctrl+X`, dan **selalu validasi konfigurasi** (`visudo -c`, `sshd -t`) sebelum restart layanan.
3. **Prinsip *Service Availability*:** Jangan pernah mematikan layanan produksi yang diwajibkan soal atau memblokir seluruh akses hanya demi mengamankan server.
4. **Jangan buru-buru membaca kunci jawaban:** Eksplorasi minimal 20–30 menit terlebih dahulu; jika buntu, gunakan petunjuk (*hint*) sedikit demi sedikit.
