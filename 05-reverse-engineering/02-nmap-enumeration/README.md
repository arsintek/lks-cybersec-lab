# 📡 Modul 5 — Lab 02: Service Level Enumeration dengan Nmap

Lab ini merupakan bagian kedua **Sesi 13 (Modul 5: Reverse Engineering & Enumerasi Dasar — Bobot 15%)** untuk melatih **pemindaian port**, **deteksi versi layanan (*banner grabbing*)**, dan **pemetaan permukaan serangan awal** menggunakan **Nmap** secara aman di `127.0.0.1`.

> **Keamanan & Etika (OpSec):** Semua target layanan simulasi hanya aktif pada `127.0.0.1` (localhost) pada rentang port `18000–20000` dan tidak memerlukan hak `root`. Jangan pernah memindai alamat IP publik atau jaringan tanpa izin tertulis.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Port Discovery:** memindai rentang port non-standar dengan `nmap -p 18000-20000 127.0.0.1`.
2. **Service & Version Detection (`-sV` & `-sC`):** mengidentifikasi protokol, banner, dan versi layanan pada port terbuka.
3. **Follow-Up Enumeration (`curl` & `nc`):** memeriksa endpoint web (`/robots.txt`) serta melakukan *banner grabbing* manual dengan Netcat (`nc`).

---

## 🚀 Persiapan Awal (Menyalakan Target Simulasi Lokal)

```bash
cd 05-reverse-engineering/02-nmap-enumeration
chmod +x *.sh
./setup-nmap-lab.sh
```

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 30 Menit)

### 1. Pemindaian Port Cepat pada Rentang Target
Temukan 4 port terbuka yang berada di antara port `18000` sampai `20000`:
```bash
nmap -sT -p 18000-20000 127.0.0.1
```

### 2. Deteksi Versi Layanan & Skrip Default (`-sV -sC`)
Setelah mengetahui 4 port yang terbuka, jalankan pemindaian deteksi versi dan skrip default Nmap pada port-port tersebut:
```bash
nmap -sT -sV -sC -p 18021,18022,18080,19999 127.0.0.1
```
Amati output Nmap:
- **Port `18021` (FTP):** perhatikan banner `ProFTPD` → **Flag 1**.
- **Port `18022` (SSH):** perhatikan string versi `SSH-2.0-OpenSSH_...` → **Flag 2**.
- **Port `18080` (HTTP):** perhatikan header `Server` dan hasil pemeriksaan `http-robots.txt`!

### 3. Enumerasi Lanjutan dengan `curl` & `nc`
- Periksa `/robots.txt` dan path tersembunyi yang ditemukan pada port `18080` (**Flag 3**):
  ```bash
  curl -i http://127.0.0.1:18080/robots.txt
  curl -i http://127.0.0.1:18080/status-internal
  ```
- Ambil banner layanan kustom pada port tinggi `19999` dengan Netcat (**Flag 4**):
  ```bash
  nc -w 2 127.0.0.1 19999
  ```

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 30 Menit)

Simpan seluruh **4 Flag** berformat `ARSINTEK{...}` ke dalam berkas:
```bash
~/lks-workspace/flags/modul5-lab02.txt
```

Lalu verifikasi jawaban Anda (25 poin per flag, total 100 poin):
```bash
./cek-re02.sh ~/lks-workspace/flags/modul5-lab02.txt
# atau mode interaktif:
./cek-re02.sh
```

---

## 🧹 Bersihkan Layanan Simulasi Setelah Selesai

```bash
./cleanup-nmap-lab.sh
```
