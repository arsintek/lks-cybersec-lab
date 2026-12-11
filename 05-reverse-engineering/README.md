# ⚙️ Modul 5: Reverse Engineering & Service Enumeration (Bobot 15%)

Modul 5 adalah kategori **Jeopardy-Style CTF** (bobot **15%**, umumnya 3 soal level *Easy–Medium* pada hari-H LKS Cyber Security) yang menggabungkan **analisis biner/kode sumber sederhana** (ELF, C, Python) dengan **Service Level Enumeration** menggunakan **Nmap**.

---

## 📂 Daftar Lab Praktik Modul 5 (Selaras Silabus Sesi 13)

| Lab | Folder | Fokus Materi & Kisi-Kisi | Perkakas Utama |
| :---: | :--- | :--- | :--- |
| **01** | [`01-binary-code-analysis/`](./01-binary-code-analysis/README.md) | Analisis biner ELF (`file`, `strings`, `objdump`), *Paper Reverse Engineering* Python, & membaca logika kode C | `file`, `strings`, `objdump`, `gcc`, `python3` |
| **02** | [`02-nmap-enumeration/`](./02-nmap-enumeration/README.md) | *Service Level Enumeration* (pemetaan port terbuka, banner, versi layanan, & *attack surface*) di `127.0.0.1` | `nmap`, `curl`, `nc` |

---

## 🧭 Checklist Cepat Reverse Engineering Pemula (LKS)

Saat menerima berkas program/biner (`.elf`, tanpa ekstensi, `.c`, atau `.py`):
1. **Identifikasi berkas:** `file target` (apakah ELF 64-bit, skrip Python, atau arsip?).
2. **Cari string terbaca:** `strings -n 6 target | grep -iE "ARSINTEK|flag|pin|pass|key"`.
3. **Jalankan di lingkungan aman:** `chmod +x target && ./target` lalu amati pesan input/output-nya.
4. **Analisis kode / simbol fungsi:**
   - Jika berupa kode sumber (`.py`/`.c`): lakukan ***Paper Reverse Engineering*** — lacak perubahan variabel baris demi baris lalu balikkan algoritmanya.
   - Jika biner ELF: cek simbol fungsi dengan `nm target` atau `objdump -d target | grep -A 25 "<nama_fungsi>:"`.
5. **Service Enumeration (`Nmap`):** mulai dari pemindaian port cepat + deteksi versi layanan (`nmap -sV -sC <IP_TARGET>`), lalu periksa banner tiap layanan terbuka.

> **Referensi:** [Resources & Cheat Sheet RE / Nmap](../resources/README.md)
