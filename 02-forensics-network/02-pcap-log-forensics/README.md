# 🌐 Modul 2 — Lab 02: Network Forensics (PCAP/Wireshark) & Log Forensics

Lab ini merupakan materi **Sesi 7 (Modul 2: Digital Forensics & Analisis Jaringan — Bobot 20%)** dengan format **Jeopardy-Style CTF**. Seluruh berkas tangkapan paket (`PCAP`) dan log server insiden sudah siap dianalisis di folder `challenges/`.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Analisis Paket Jaringan (`Wireshark` & `tshark`):** menggunakan *Display Filter* (`ftp`, `http`, `dns`, `tcp`) serta fitur **Follow → TCP Stream** untuk merekonstruksi komunikasi yang tidak terenkripsi.
2. **Deteksi Kredensial Bocor & Eksfiltrasi Data:** menemukan login FTP *cleartext*, respons HTTP sensitif, dan teknik **DNS Exfiltration** (data yang disamarkan menjadi subdomain Hex).
3. ***Log Forensics* Web Server:** menyaring log akses Apache/Nginx (`web-access.log`) untuk mengidentifikasi IP penyerang, pemindaian direktori, percobaan LFI/SQLi, hingga eksfiltrasi data Base64.
4. ***Log Forensics* Autentikasi Linux:** menelusuri log autentikasi (`auth-server.log`) untuk membedakan serangan *brute-force* gagal vs. login berhasil (`Accepted password`) serta aktivitas eskalasi hak akses (`sudo`/`useradd`).

---

## 📂 Daftar Berkas Bukti (`challenges/`)

Pastikan Anda berada di folder `02-forensics-network/02-pcap-log-forensics`:

```bash
cd 02-forensics-network/02-pcap-log-forensics
ls -la challenges/
```

| No | Berkas Bukti | Fokus Investigasi | Perkakas Utama |
| :-: | :--- | :--- | :--- |
| **1–3** | `challenges/traffic-insiden.pcap` | Kredensial FTP, HTTP Export Stream, & DNS Exfiltration | `wireshark`, `tshark`, `xxd` |
| **4** | `challenges/web-access.log` | Rekonstruksi serangan web & eksfiltrasi parameter query | `grep`, `awk`, `sort`, `uniq -c`, `base64 -d` |
| **5** | `challenges/auth-server.log` | Deteksi *brute-force* SSH, login ilegal, & persistensi `sudo` | `grep`, `awk`, `sort`, `uniq -c` |

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Membuka & Menyaring `traffic-insiden.pcap` di Wireshark
Buka berkas PCAP dengan Wireshark (atau jalankan lewat CLI dengan `tshark`):
```bash
wireshark challenges/traffic-insiden.pcap &
```

#### A. Tantangan 1 — Kredensial FTP Tidak Terenkripsi
- Di kotak **Display Filter** Wireshark, ketik: `ftp` lalu tekan Enter.
- Klik kanan salah satu paket FTP → pilih **Follow → TCP Stream**.
- Amati perintah `USER` dan `PASS` yang dikirim dalam teks biasa (*cleartext*) → catat **Flag 1**.
- *Alternatif CLI (`tshark`):*
  ```bash
  tshark -r challenges/traffic-insiden.pcap -Y "ftp"
  ```

#### B. Tantangan 2 — Analisis Transaksi HTTP & Header Sensitif
- Di kotak **Display Filter** Wireshark, ketik: `http` lalu tekan Enter.
- Perhatikan urutan permintaan `POST /api/login` diikuti `GET /admin/export`.
- Klik kanan paket HTTP `200 OK` dari `/admin/export` → pilih **Follow → HTTP Stream** (atau **TCP Stream**) → catat **Flag 2**.
- *Alternatif CLI (`tshark`):*
  ```bash
  tshark -r challenges/traffic-insiden.pcap -Y "http" -V | grep -iE "X-LKS|ARSINTEK"
  ```

#### C. Tantangan 3 — Deteksi DNS Exfiltration (Subdomain Hex)
- Di kotak **Display Filter** Wireshark, ketik: `dns.flags.response == 0` lalu tekan Enter.
- Perhatikan 3 permintaan DNS mencurigakan menuju domain `*.exfil.arsintek.local` dengan urutan label `p1`, `p2`, `p3`.
- Ambil potongan heksadesimal dari `p1`, `p2`, dan `p3` secara berurutan, gabungkan, lalu konversi dari **Hex ke ASCII** menggunakan **CyberChef** atau terminal:
  ```bash
  # Lihat seluruh domain query DNS dengan tshark:
  tshark -r challenges/traffic-insiden.pcap -Y "dns.flags.response == 0" -T fields -e dns.qry.name

  # Gabungkan 3 potongan hex (p1 + p2 + p3) lalu decode ke teks:
  echo "<HEX_P1><HEX_P2><HEX_P3>" | xxd -r -p; echo
  ```

### 2. Investigasi Log Web Server (`web-access.log`) — Tantangan 4
Lakukan analisis bertahap untuk memetakan aktivitas penyerang:
```bash
# 1. Lihat daftar IP beserta jumlah request-nya
awk '{print $1}' challenges/web-access.log | sort | uniq -c | sort -nr

# 2. Saring seluruh aktivitas dari IP mencurigakan (misal 10.99.45.200)
grep "10.99.45.200" challenges/web-access.log
```
Perhatikan kronologi serangan: *directory scanning* (`Gobuster`), *Directory Traversal* (`../../../../etc/passwd`), *SQL Injection* (`sqlmap`), lalu permintaan `GET /api/debug?export_b64=...`. Dekode nilai `export_b64` dengan `base64 -d` untuk mendapatkan **Flag 4**.

### 3. Investigasi Log Autentikasi Linux (`auth-server.log`) — Tantangan 5
Lacak IP penyerang *brute-force* dan cek apakah ada yang berhasil login:
```bash
# 1. Hitung percobaan Failed password per IP
grep "Failed password" challenges/auth-server.log | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort | uniq -c | sort -nr

# 2. Periksa siapa saja yang BERHASIL login (Accepted)
grep "Accepted" challenges/auth-server.log

# 3. Lacak aktivitas pasca-login (sudo / useradd)
grep -E "sudo|useradd" challenges/auth-server.log
```
Temukan perintah `useradd` ilegal yang dijalankan melalui `sudo` untuk mendapatkan **Flag 5**.

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 60 Menit)

Simpan seluruh **5 Flag** berformat `ARSINTEK{...}` ke dalam berkas:
```bash
~/lks-workspace/flags/modul2-lab02.txt
```

Lalu jalankan verifikasi skor otomatis (validasi SHA-256 tanpa membocorkan kunci):

```bash
chmod +x ./cek-forensics02.sh

# Cara 1: Cek otomatis dari file catatan flag Anda
./cek-forensics02.sh ~/lks-workspace/flags/modul2-lab02.txt

# Cara 2: Input interaktif satu per satu di terminal
./cek-forensics02.sh
```
