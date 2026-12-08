# 🛡️ Modul 1 — Lab 01: Administrasi Linux CLI

Lab ini merupakan fondasi **Pilar 1: Dasar Linux & Infrastructure Hardening (bobot 30% di Kisi-Kisi LKS)** yang menggabungkan praktik administrasi CLI (*Blue Team*) dengan pola **5 Tantangan Mini-CTF Dasar Linux** sesuai format lomba.

> **Referensi cepat:** Buka juga [Cheat Sheet Perintah Linux.pdf](../../resources/Cheat%20Sheet%20Perintah%20Linux.pdf) selama praktik.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi & Rubrik Juri LKS)

1. **Navigasi & Pencarian File:** menelusuri struktur direktori, melihat file tersembunyi (`ls -la`), dan mencari file dengan `find`.
2. **Manajemen User & Group (Rubrik 1.1 & 1.2):** mengaudit `/etc/passwd`, menambahkan user ke grup (`usermod`), serta menghapus akun ilegal (`userdel`).
3. **File Permissions & Ownership (Rubrik 1.3 & 5.2):** membaca permission dengan `stat`/`ls -l`, menemukan file *world-writable* (`find ... -perm -0002`), dan mengamankannya dengan `chmod` serta `chown`.
4. **`grep`, `pipe` (`|`), & Analisis Log (Rubrik 5.1):** menyaring ribuan baris log autentikasi/web dengan `grep`, `awk`, `sort`, `uniq -c`, dan `wc -l`.
5. **Manajemen Proses, *Availability*, & Paket (Rubrik 3.2, 3.3, & Kisi-kisi A):** memantau proses (`ps aux`), menghentikan proses mencurigakan (`kill`) **tanpa mematikan layanan sah**, serta mengelola paket dengan `apt`/`dpkg`.

---

## 🚀 Persiapan Awal (Menjalankan Sandbox Lab)

Semua berkas latihan dibuat terisolasi di `/opt/lks-cli-lab` sehingga **aman** dan mudah di-reset di VM Kali Linux peserta.

Dari direktori utama repositori (`lks-cybersec-lab`), jalankan:

```bash
chmod +x 01-linux-hardening/01-cli-lab/*.sh
./01-linux-hardening/01-cli-lab/setup-cli-lab.sh
```

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

Ikuti langkah berikut bersama mentor secara bertahap:

### 1. Navigasi & Pencarian File
```bash
cd /opt/lks-cli-lab
ls -la
find /opt/lks-cli-lab/arsip -type f
```
Perhatikan: `ls` biasa tidak menampilkan file berawalan titik (`.`). Gunakan `ls -la` atau `find` untuk memeriksa folder `arsip/2026/internal`.

### 2. Audit User & Manajemen Group
Gunakan perintah audit standar Rubrik Juri untuk memeriksa akun yang memiliki shell aktif:
```bash
cat /etc/passwd | grep -v nologin | grep lks_
getent group lks_tim
```
- **Tugas 2a:** Masukkan user sah `lks_admin` ke grup `lks_tim`:
  ```bash
  sudo usermod -aG lks_tim lks_admin
  getent group lks_tim
  ```
- **Tugas 2b:** Catat informasi penting (Flag 2) pada kolom komentar user `lks_rogue` di `/etc/passwd` **terlebih dahulu**, lalu hapus akun ilegal tersebut:
  ```bash
  sudo userdel lks_rogue
  id lks_rogue
  ```

### 3. Audit & Perbaikan File Permissions (`chmod` & `chown`)
Periksa kondisi awal permission berkas sensitif dan direktori web:
```bash
stat -c '%a %U:%G %n' /opt/lks-cli-lab/config/*
find /opt/lks-cli-lab/webapp -perm -0002 -ls
```
Perbaiki sesuai prinsip *Least Privilege*:
- `/opt/lks-cli-lab/config/kunci_ssh_sim.key` → permission **`600`**, pemilik **`lks_admin:lks_tim`**:
  ```bash
  sudo chown lks_admin:lks_tim /opt/lks-cli-lab/config/kunci_ssh_sim.key
  sudo chmod 600 /opt/lks-cli-lab/config/kunci_ssh_sim.key
  ```
- `/opt/lks-cli-lab/config/shadow_sim.conf` → permission **`640`**, pemilik **`root:lks_tim`**:
  ```bash
  sudo chown root:lks_tim /opt/lks-cli-lab/config/shadow_sim.conf
  sudo chmod 640 /opt/lks-cli-lab/config/shadow_sim.conf
  ```
- Direktori `/opt/lks-cli-lab/webapp` → **`755`**, dan berkas di dalamnya **tidak boleh *world-writable*** (misalnya ubah `config_bocor.txt` ke `644` setelah dibaca):
  ```bash
  sudo chmod 755 /opt/lks-cli-lab/webapp
  sudo chmod 644 /opt/lks-cli-lab/webapp/config_bocor.txt
  ```

### 4. Analisis Log dengan `grep` & `pipe` (`|`)
Latih kombinasi *pipeline* pada berkas log di `/opt/lks-cli-lab/logs/`:
```bash
# Hitung total percobaan login gagal di auth-sim.log
grep "Failed password" /opt/lks-cli-lab/logs/auth-sim.log | wc -l

# Urutkan IP penyerang terbanyak dari auth-sim.log
grep "Failed password" /opt/lks-cli-lab/logs/auth-sim.log | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort | uniq -c | sort -nr

# Cek permintaan HTTP 404/401 pada access-sim.log
grep -E " 404 | 401 " /opt/lks-cli-lab/logs/access-sim.log | head -n 10
```

### 5. Manajemen Proses (*Availability*) & Manajemen Paket
Periksa proses simulasi yang sedang berjalan:
```bash
ps aux | grep lks-
```
Anda akan menemukan **2 proses**:
- `lks-web-svc` → simulasi layanan web produksi (**WAJIB TETAP HIDUP**, jangan dimatikan!).
- `lks-backdoor` → simulasi proses backdoor mencurigakan (**HARUS DIHENTIKAN**).

Hentikan **hanya** proses `lks-backdoor` menggunakan PID-nya:
```bash
sudo kill <PID_lks_backdoor>
ps aux | grep lks-
```

Lalu praktikkan manajemen paket dasar (`dpkg` & `apt`) dengan memeriksa paket terpasang dan memasang utilitas `tree`:
```bash
dpkg -l | grep nmap
sudo apt update && sudo apt install -y tree
tree -a /opt/lks-cli-lab
```

---

## 🚩 Bagian B — Mini-CTF Mandiri: 5 Tantangan Dasar Linux (Segmen 3 — 60 Menit)

Kumpulkan seluruh **5 Flag** berformat `ARSINTEK{...}` dan simpan catatan Anda di `~/lks-workspace/flags/modul1-cli.txt`:

| No | Tantangan | Target / Petunjuk | Format Flag |
| :-: | :--- | :--- | :--- |
| **1** | **Hidden File** | Temukan file tersembunyi di dalam `/opt/lks-cli-lab/arsip` | `ARSINTEK{...}` |
| **2** | **Audit Akun Ilegal** | Temukan flag yang disisipkan pada info akun `lks_rogue` di `/etc/passwd` sebelum menghapusnya | `ARSINTEK{...}` |
| **3** | **World-Writable Leak** | Gunakan `find /opt/lks-cli-lab/webapp -perm -0002 -ls` untuk menemukan berkas bocor lalu baca isinya | `ARSINTEK{...}` |
| **4** | **Log Anomaly Hunt** | Gunakan `grep` pada `/opt/lks-cli-lab/logs/auth-sim.log` untuk menemukan baris `ALERT` dari IP penyerang | `ARSINTEK{...}` |
| **5** | **Audit Hardening Skor 100** | Selesaikan seluruh perbaikan pada Bagian A, lalu jalankan skrip auto-audit di bawah ini hingga memperoleh **Skor 100 / 100** | `ARSINTEK{...}` |

### Verifikasi Skor Otomatis (Ala Rubrik Juri)
```bash
./01-linux-hardening/01-cli-lab/cek-cli-lab.sh
```

---

## 🧹 Bagian C — Reset / Bersihkan Lab

Jika ingin mengulang dari awal, cukup jalankan ulang `setup-cli-lab.sh`.
Jika sesi latihan sudah selesai dan ingin membersihkan seluruh user, proses, dan folder lab dari VM Kali Linux:

```bash
./01-linux-hardening/01-cli-lab/cleanup-cli-lab.sh
```

---

## 📚 Latihan Mandiri (PR — Roadmap Minggu 1–2 Kisi-Kisi)

Untuk melatih kecepatan navigasi terminal, `find`, `grep`, `pipe`, dan file permission sebelum sesi berikutnya (PAM, SSH, & Firewall):
- Selesaikan **OverTheWire Bandit — Level 0 s.d. Level 10**: https://overthewire.org/wargames/bandit/
