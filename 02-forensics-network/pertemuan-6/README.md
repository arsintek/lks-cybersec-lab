# 🌐 Modul 2 — Pertemuan 6: Network & Log Forensics (PCAP Wireshark & Log grep)

Lab praktik terpandu **Pertemuan 6 (Modul 2: Digital Forensics & Analisis Jaringan — Bobot 20%)** untuk persiapan **LKS Cyber Security (Blue Team — Jeopardy CTF)**. Pada sesi 180 menit ini peserta membongkar jejak serangan melalui inspeksi paket jaringan (`HTTP`, `FTP`, `DNS`, `TCP`) dengan **Wireshark/tshark** serta penelusuran log autentikasi dan web server menggunakan **grep, awk, sort, dan uniq**.

> **Catatan Mentor (Pembuatan Artefak):** Seluruh berkas PCAPNG dan log pada lab ini dihasilkan secara deterministik oleh [`generate_lab_pertemuan6.py`](./generate_lab_pertemuan6.py) (hanya memakai pustaka standar Python 3). Untuk membuat ulang artefak dari root repositori:
> ```bash
> python3 02-forensics-network/pertemuan-6/generate_lab_pertemuan6.py
> ```
> Kunci jawaban dan panduan penilaian dipegang mentor (tidak disertakan di repositori publik).

---

## 🎯 Target Kompetensi & Perkakas

Setelah menyelesaikan pertemuan ini, peserta mampu:

1. Melakukan *triage* PCAP dengan **Statistics → Protocol Hierarchy**, *Display Filter*, **Follow TCP/HTTP Stream**, dan **Export Objects**.
2. Menemukan kredensial HTTP/FTP *cleartext*, mengekstrak berkas dari trafik, serta mendekode **DNS exfiltration Base64**.
3. Mendeteksi **brute-force SSH** dan login berhasil dari `auth.log` (`grep`, `awk`, `sort`, `uniq -c`).
4. Menemukan indikasi **SQL Injection / Directory Traversal** serta akses file sensitif berstatus `200 OK` dari `access.log`.

Perkakas utama: `wireshark`, `tshark`, `grep`, `awk`, `sort`, `uniq`, `base64`, `unzip`.

```bash
# Verifikasi ketersediaan Wireshark & grep
wireshark --version | head -n 1
grep --version | head -n 1

# (Opsional) Jika Wireshark/tshark belum terpasang
sudo apt update && sudo apt install -y wireshark tshark
```

---

## 🧰 Persiapan Lab (Salin ke Folder Kerja)

Lakukan dari terminal Kali Linux. Sesuaikan lokasi folder repositori Anda:

```bash
# 1. Ambil pembaruan materi lab dari repositori
cd ~/lks-cybersec/lks-cybersec-lab   # sesuaikan dengan lokasi repo Anda
git pull origin main

# 2. Salin berkas ke folder kerja terpisah (anti merge conflict)
mkdir -p ~/latihan-p6 && cp -r 02-forensics-network/pertemuan-6/* ~/latihan-p6/
cd ~/latihan-p6

# 3. Buat subfolder output untuk hasil ekstraksi
mkdir -p extracted
```

**Aturan kebersihan lab:**

- ✓ **Jangan edit di folder repo** — selalu kerjakan salinan di `~/latihan-p6/`.
- ✓ **Siapkan folder output** — simpan hasil Export Objects/Follow Stream ke `extracted/`.
- ✓ **Jalankan Wireshark non-root** — untuk membaca `.pcap/.pcapng` statis cukup `wireshark nama_file.pcapng &` tanpa `sudo`.

---

## 📂 Daftar Berkas Target

| Berkas | Tahap | Fokus Investigasi |
| :--- | :--- | :--- |
| `capture_insiden.pcapng` | **Lab 1** | HTTP POST login *cleartext* & Export Objects arsip ZIP |
| `auth.log` | **Lab 2A** | Brute-force SSH, IP penyerang, dan login berhasil |
| `access.log` | **Lab 2B** | SQLi/Directory Traversal & akses file sensitif web |
| `mini-ctf/N01_ftp_leak.pcapng` | **Mini-CTF N-01** | Kredensial FTP & ekstraksi file via `ftp-data` |
| `mini-ctf/N02_dns_exfil.pcapng` | **Mini-CTF N-02** | DNS tunneling & dekode Base64 |
| `mini-ctf/N03_ssh_breach.log` | **Mini-CTF N-03** | Log SSH brute-force & `Accepted password` |
| `mini-ctf/N04_web_attack.log` | **Mini-CTF N-04** | Payload web 200 OK & token rahasia |
| `mini-ctf/N05_web01_db_password/` | **Mini-CTF N-05 (Bonus)** | Simulasi web root `web01`: `config.php`, `index.php`, `uploads/` — temukan password database lewat terminal |
| `mini-ctf/BRIEFING-N05.md` | **Mini-CTF N-05 (Bonus)** | Briefing misi N-05 dalam Bahasa Indonesia |
| `cek-pertemuan6.sh` | Verifikasi | Validasi SHA-256 6 jawaban (Lab 1 + N-01 s.d. N-05) |
| `generate_lab_pertemuan6.py` | Mentor | Generator artefak lab (pustaka standar Python) |

---

## 🧪 Segmen 2 — Praktik Terpandu (60 Menit)

### Lab 1 (Wireshark) — Membongkar Kredensial HTTP & File Rahasia

**Skenario:** Seorang karyawan login ke portal internal HTTP tanpa HTTPS, lalu mengunduh sebuah arsip rahasia. Temukan **username/password** serta **isi berkas** yang diunduh.

#### Langkah 1 — Buka File & Cek Peta

```bash
wireshark capture_insiden.pcapng &
```

Buka menu **Statistics → Protocol Hierarchy** untuk melihat protokol aktif (DNS, TCP, HTTP).

#### Langkah 2 — Tangkap Kredensial POST

Ketik pada **Display Filter**:

```text
http.request.method == "POST"
```

Pilih paket `POST /login.php`, lalu periksa panel **Packet Details** bagian **HTML Form URL Encoded** untuk melihat `username` dan `password`.

*Alternatif CLI (tshark):*

```bash
tshark -r capture_insiden.pcapng -Y 'http.request.method == "POST"' \
  -T fields -e http.request.uri -e urlencoded-form.key -e urlencoded-form.value
```

#### Langkah 3 — Baca Percakapan Penuh

Klik kanan paket login → **Follow → TCP Stream** (atau **Follow → HTTP Stream**). Catat:

- Halaman tujuan setelah login berhasil (`Location` pada respons `302 Found`).
- Nama berkas yang diminta melalui `GET` setelah halaman dashboard.

*Alternatif CLI:*

```bash
tshark -r capture_insiden.pcapng -Y 'http.request' \
  -T fields -e frame.number -e http.request.method -e http.request.uri
```

#### Langkah 4 — Ekstrak File Terkirim

Buka **File → Export Objects → HTTP...**, pilih berkas arsip target, klik **Save** ke folder `extracted/`, lalu periksa isinya:

```bash
unzip -l extracted/arsip_rahasia.zip
unzip extracted/arsip_rahasia.zip -d extracted/
cat extracted/catatan_rahasia.txt
```

*Alternatif CLI:*

```bash
mkdir -p extracted
tshark -r capture_insiden.pcapng --export-objects http,extracted
unzip -p extracted/arsip_rahasia.zip
```

Catat **flag Lab 1** berformat `ARSINTEK{...}` yang ditemukan di dalam arsip.

---

### Lab 2A (Log Forensics) — Brute-Force SSH pada `auth.log`

```bash
# 1. Hitung total percobaan login gagal
grep -ic "failed password" auth.log

# 2. Temukan IP penyerang paling aktif
grep "Failed password" auth.log | grep -oE "([0-9]{1,3}\.){3}[0-9]{1,3}" | sort | uniq -c | sort -nr

# 3. Cek apakah penyerang akhirnya berhasil masuk!
grep "Accepted" auth.log
```

**Pertanyaan verifikasi:**

- IP mana yang melakukan serangan brute-force?
- Jam berapa login berhasil terjadi? (lihat baris `Accepted password` dari IP penyerang)
- User apa yang berhasil disusupi?

---

### Lab 2B (Log Forensics) — Serangan Web pada `access.log`

```bash
# 1. Daftar 5 IP teratas pengakses web
awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -n 5

# 2. Cari percobaan SQL Injection / LFI
grep -iE "union|select|\.\./|/etc/passwd" access.log

# 3. Cek akses ke halaman/file rahasia (status 200)
grep " 200 " access.log | grep -iE "admin|flag|backup"
```

**Pertanyaan verifikasi:**

- Tool scanner apa yang terlihat di kolom `User-Agent`?
- File sensitif apa yang berhasil dibuka dengan status `200 OK`?

---

## 🚩 Segmen 4 — Mini-CTF Mandiri (60 Menit)

Kerjakan 4 misi utama berikut ditambah 1 misi bonus **N-05** secara mandiri. Pindah ke folder `mini-ctf/`:

```bash
cd ~/latihan-p6/mini-ctf
```

| Kode | Berkas Target | Skenario Misi & Pertanyaan Investigasi | Kompetensi Diuji |
| :---: | :--- | :--- | :--- |
| **N-01** | `N01_ftp_leak.pcapng` | Admin mengirim berkas cadangan melalui FTP tanpa enkripsi. Temukan **password login FTP** dan **isi berkas yang diunduh (`RETR`)** untuk memperoleh flag. | Wireshark: filter `ftp`/`ftp-data` & Follow Stream Raw |
| **N-02** | `N02_dns_exfil.pcapng` | Terjadi kebocoran data lewat kueri DNS (*DNS Tunneling*). Filter paket DNS, gabungkan subdomain ter-encode **Base64** (`p1` s.d. `p4`), lalu dekode flag-nya. | Wireshark: filter `dns` & dekode Base64 |
| **N-03** | `N03_ssh_breach.log` | Server mengalami ratusan percobaan login SSH. Temukan **IP penyerang terbanyak**, **jam keberhasilan login (`Accepted`)**, serta **user yang berhasil disusupi**. | Log Forensics: `grep`, `sort`, `uniq -c` |
| **N-04** | `N04_web_attack.log` | Aplikasi web diserang menggunakan teknik **Directory Traversal & SQLi**. Temukan **URL payload yang mengembalikan status `200 OK`** beserta **token rahasia di parameter**. | Log Forensics: `grep -iE`, status code HTTP |
| **N-05** | `N05_web01_db_password/` | **Bonus — Kredensial Database dari Shell `www-data`:** Kamu mendapat akses shell di `web01`. Jelajahi direktori `~/html` (simulasi folder lab), temukan file yang tepat, lalu baca password database. | Enumerasi berkas lewat terminal (`ls`, `cat`, `find`, `grep`) |

**Format flag latihan:** `ARSINTEK{...}`. Catat setiap perintah/filter yang berhasil digunakan sebagai bahan **Mini Write-Up**.

### 🖥️ Briefing Misi N-05 (Bonus) — Cari Password Database

**Konteks:**

Kamu sudah mendapatkan akses shell di server web `web01` sebagai user `www-data`. Aplikasi toko yang berjalan di server tersebut membaca password database dari sebuah file konfigurasi di dalam web root.

**Misi:**

Jelajahi direktori kerja, temukan file yang tepat, baca isinya, dan temukan password database. Folder `N05_web01_db_password/` pada lab ini adalah simulasi direktori `~/html` di server `web01`.

**Cara menjalankan:**

Tidak ada layanan web atau koneksi jaringan yang perlu dijalankan. Lakukan investigasi langsung dari terminal Kali Linux:

```bash
cd ~/latihan-p6/mini-ctf/N05_web01_db_password
ls
```

Gunakan perintah shell dasar seperti `ls`, `cat`, `file`, `find`, atau `grep` untuk menemukan dan membaca file yang relevan.

**Jawaban:**

Temukan password database. Kamu dapat menuliskan password apa adanya atau dalam format flag `ARSINTEK{<password>}` — keduanya diterima skrip verifikasi.

> Briefing mandiri N-05 juga tersedia di [`mini-ctf/BRIEFING-N05.md`](./mini-ctf/BRIEFING-N05.md).

### Petunjuk Pengerjaan

<details>
<summary><b>N-01 — FTP Cleartext & ekstraksi `ftp-data`</b> (klik untuk membuka petunjuk)</summary>

```bash
wireshark N01_ftp_leak.pcapng &
```

1. Terapkan Display Filter `ftp`, cari baris perintah `USER` dan `PASS` untuk menemukan kredensial FTP.
2. Terapkan filter `ftp-data` (atau ikuti respons `PASV` untuk melihat port data), klik kanan paket data → **Follow → TCP Stream**.
3. Pada dialog Follow Stream, ubah **Show data as** menjadi **Raw**, klik **Save as...**, simpan sebagai `../extracted/backup_admin.zip`, lalu buka arsipnya:

```bash
unzip -l ../extracted/backup_admin.zip
unzip -p ../extracted/backup_admin.zip
```

*Alternatif CLI:*

```bash
tshark -r N01_ftp_leak.pcapng -Y ftp \
  -T fields -e ftp.request.command -e ftp.request.arg

tshark -r N01_ftp_leak.pcapng -Y ftp-data -T fields -e tcp.payload > ../extracted/ftp_data.hex
# Bersihkan newline lalu ubah dari hex ke biner:
tr -d '\n' < ../extracted/ftp_data.hex | xxd -r -p > ../extracted/backup_admin.zip
unzip -p ../extracted/backup_admin.zip
```

</details>

<details>
<summary><b>N-02 — DNS Tunneling & dekode Base64</b> (klik untuk membuka petunjuk)</summary>

```bash
wireshark N02_dns_exfil.pcapng &
```

1. Terapkan Display Filter `dns` atau `dns.flags.response == 0`.
2. Perhatikan kueri mencurigakan menuju `*.exfil.arsintek.local` dengan label berurutan `p1` s.d. `p4`. Setiap kueri membawa satu potongan Base64 pada label subdomain pertama.
3. Gabungkan potongan sesuai urutan `p1` → `p4`, lalu dekode:

```bash
tshark -r N02_dns_exfil.pcapng \
  -Y 'dns.flags.response == 0 && dns.qry.name contains "exfil.arsintek.local"' \
  -T fields -e dns.qry.name | cut -d. -f1 | tr -d '\n' | base64 -d; echo
```

</details>

<details>
<summary><b>N-03 — SSH Brute-Force & penyusunan flag</b> (klik untuk membuka petunjuk)</summary>

```bash
# 1. Ranking IP dengan Failed password terbanyak
grep "Failed password" N03_ssh_breach.log | grep -oE "([0-9]{1,3}\.){3}[0-9]{1,3}" | sort | uniq -c | sort -nr

# 2. Lihat seluruh login berhasil
grep "Accepted" N03_ssh_breach.log

# 3. Lihat aktivitas setelah login (opsional)
grep -iE "sudo|svc_backup" N03_ssh_breach.log
```

Susun flag N-03 dari temuan Anda dengan format:

```text
ARSINTEK{<IP_PENYERANG>_<HH:MM:SS>_<USER>}
```

Gunakan **jam dari baris `Accepted password` milik IP penyerang terbanyak**, username dalam huruf kecil, tanpa spasi. Contoh bentuk (bukan jawaban): `ARSINTEK{1.2.3.4_00:00:00_nama_user}`.

</details>

<details>
<summary><b>N-04 — Payload web & token rahasia</b> (klik untuk membuka petunjuk)</summary>

```bash
# 1. Cari jejak SQLi / Directory Traversal
grep -iE "union|select|\.\./|/etc/passwd" N04_web_attack.log

# 2. Saring baris payload yang berhasil (200 OK)
grep " 200 " N04_web_attack.log | grep -iE "token|passwd"
```

Temukan baris `200 OK` yang memuat payload `../` dan parameter `token=...`. Nilai parameter `token` tersebut adalah flag N-04.

</details>

---

## ✅ Verifikasi Flag

Simpan seluruh **6 jawaban** (Lab 1 + N-01 s.d. N-05) ke `~/latihan-p6/flags.txt` — satu jawaban per baris — lalu jalankan:

```bash
cd ~/latihan-p6
chmod +x cek-pertemuan6.sh

# Cara 1: verifikasi otomatis dari file catatan flag
./cek-pertemuan6.sh ~/latihan-p6/flags.txt

# Cara 2: input interaktif satu per satu
./cek-pertemuan6.sh
```

Skor maksimal **120** (20 poin per jawaban: 5 tantangan utama + 1 bonus N-05). Untuk N-05, tulis password database apa adanya **atau** dalam format `ARSINTEK{<password>}`. Validasi memakai SHA-256 sehingga kunci tidak tertulis di skrip.

---

## 📝 Segmen 5 — Mini Write-Up

Dokumentasikan langkah dan temuan Anda untuk seluruh misi dalam berkas Markdown, misalnya `writeup-pertemuan6.md`:

```markdown
# Mini Write-Up — Pertemuan 6 Network & Log Forensics

## Lab 1 — HTTP POST & Export Objects
- Filter/perintah:
- Temuan (username, password, halaman tujuan, arsip):
- Flag:

## Lab 2A — Brute-Force SSH
- IP penyerang:
- Jam login berhasil & user:
- Perintah:

## Lab 2B — Serangan Web
- Tool scanner (User-Agent):
- File sensitif yang terbuka:
- Perintah:

## N-01 s.d. N-05
- (ulangi format ringkas: target, filter/perintah, temuan, flag)
```

---

## ⚠️ Troubleshooting Kesalahan Klasik

| Kesalahan Umum | Penyebab / Dampak | Solusi Cepat |
| :--- | :--- | :--- |
| Kotak filter Wireshark berwarna **merah** | Sintaks salah (`=` tunggal atau huruf kapital protokol, mis. `HTTP`) | Gunakan huruf kecil (`http`, `dns`) dan operator `==` |
| Salah pilih **Capture Filter vs Display Filter** | Memasukkan `http` di Capture Filter sebelum rekam memicu error BPF | Untuk `.pcap/.pcapng` yang sudah ada, selalu ketik di **Display Filter** bar |
| `uniq -c` tanpa `sort` | Baris IP identik yang terpisah tidak dihitung sebagai satu kelompok | Selalu `... | sort | uniq -c | sort -nr` |
| Lupa `-i` atau `-E` pada `grep` | `SELECT` gagal menemukan `select`; tanda `|` dibaca sebagai pipe shell | Gunakan `grep -iE "kata1|kata2" file.log` dengan tanda kutip ganda |
| `base64 -d` menghasilkan karakter rusak | Potongan Base64 terduplikasi/tertukar urutan | Pastikan hanya query (`dns.flags.response == 0`) yang diambil dan urutan `p1`–`p4` benar |

### Cheat Sheet Ringkas

```bash
# Wireshark Display Filter
ip.addr == 192.168.56.101
http.request.method == "POST"
ftp || ftp-data
dns && !mdns
frame contains "ARSINTEK"

# tshark CLI
tshark -r file.pcapng -Y "http.request" -T fields -e http.host -e http.request.uri

# Log pipeline
grep -in "error" app.log
grep -iE "union|select|\.\./|cmd=" access.log
grep -ic "Failed password" auth.log
awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -n 5
grep " 200 " access.log | tail -n 20
```

> **Navigasi:** [Kembali ke Modul 2](../README.md) • [Beranda Repositori](../../README.md)
