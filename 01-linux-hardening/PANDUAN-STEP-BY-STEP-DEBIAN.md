# 🧭 Panduan Step-by-Step dari Nol: Praktik VM Target Debian CLI (Modul 1)

Panduan ini disusun **urut dari paling awal** untuk siswa agar tidak bingung saat menjalankan lab **2 VM (Kali Linux + Debian CLI)** untuk materi **Modul 1: Linux Hardening**.

---

## 🗺️ Gambaran Besar: Kenapa Pakai 2 VM?

Kita memakai **2 mesin virtual (VM)** sekaligus:
1. **VM 1 — Kali Linux** → berperan sebagai **Penyerang (*Attacker*)**.
2. **VM 2 — Debian CLI** → berperan sebagai **Server Target** yang akan diserang dulu, lalu diamankan (*hardening*).

Alur praktiknya terdiri dari **6 Tahap**:
```text
[Tahap 1] Atur Jaringan 2 VM
    ↓
[Tahap 2] Ambil Snapshot VM Debian (Pengaman)
    ↓
[Tahap 3] Clone Repo & Jalankan deploy-target-debian.sh di Debian
    ↓
[Tahap 4] BABAK 1: Serang Debian dari Kali Linux
    ↓
[Tahap 5] BABAK 2: Hardening (Tutup Semua Celah) di Debian
    ↓
[Tahap 6] BABAK 3: Uji Serangan Ulang + Cek Nilai (cek-target-debian.sh)
```

---

## 🔧 Tahap 1: Mengatur Jaringan 2 VM (VirtualBox / VMware)

Supaya VM **Debian CLI** bisa mengunduh script & paket dari internet **sekaligus** bisa dihubungi oleh **Kali Linux**, atur jaringan pada **kedua VM** sebelum dinyalakan:

### Pengaturan di VirtualBox (untuk VM Debian CLI & VM Kali Linux)
1. Klik kanan VM → **Settings** → **Network**.
2. **Adapter 1**:
   - Centang *Enable Network Adapter*
   - *Attached to*: **NAT** *(untuk akses internet saat `git clone` dan `apt install`)*
3. **Adapter 2**:
   - Centang *Enable Network Adapter*
   - *Attached to*: **Host-Only Adapter** *(atau **Internal Network** dengan nama yang sama di kedua VM, agar Kali & Debian bisa saling terhubung secara privat)*

> **Tips:** Jika hanya ingin pakai 1 adapter, boleh pakai **Host-Only** setelah selesai `git clone` & `deploy-target-debian.sh`. **Jangan** pakai *Bridged* ke Wi-Fi umum!

### Cek IP & Tes Koneksi
1. Nyalakan kedua VM (**Debian CLI** dan **Kali Linux**).
2. Di terminal **Debian CLI**, cek alamat IP jaringan Host-Only (biasanya `192.168.56.xxx`):
   ```bash
   ip -br a
   ```
   Catat IP tersebut (misalnya: `192.168.56.102`).
3. Di terminal **Kali Linux**, tes koneksi ke Debian:
   ```bash
   ping -c 3 192.168.56.102
   ```
   Jika muncul `64 bytes from ...`, artinya kedua VM sudah terhubung!

---

## 📸 Tahap 2: Buat Snapshot VM Debian CLI (WAJIB)

Sebelum menjalankan skrip apa pun di Debian CLI:
1. Di VirtualBox: klik VM Debian CLI → menu **Snapshots** → klik **Take** → beri nama `Fresh Debian Sebelum Lab 1`.
2. Gunanya: jika nanti salah edit konfigurasi atau ingin mengulang dari nol, cukup klik **Restore** (selesai dalam hitungan detik).

---

## 🚀 Tahap 3: Download & Jalankan Script Deploy di VM Debian CLI

Kerjakan langkah ini **di dalam VM Debian CLI**:

### 1. Pastikan `git` dan `sudo` sudah terinstal
Pada Debian CLI *fresh install*, kadang `sudo` dan `git` belum ada. Login sebagai `root` sementara:
```bash
su -
# masukkan password root Debian kamu
apt update && apt install -y git sudo
```
*(Jika user biasamu belum masuk grup `sudo`, tambahkan dulu: `usermod -aG sudo <nama_user_kamu>`, lalu ketik `exit` dan login ulang).*

### 2. Clone repository lab
```bash
cd ~
git clone https://github.com/arsintek/lks-cybersec-lab.git
cd lks-cybersec-lab/01-linux-hardening
```

### 3. Jalankan skrip deploy target
```bash
chmod +x deploy-target-debian.sh cek-target-debian.sh
sudo ./deploy-target-debian.sh
```
- Saat muncul konfirmasi, ketik **`YA`** lalu tekan **Enter**.
- Tunggu proses instalasi paket (`openssh-server`, `ufw`, `python3`, `cron`, `libpam-pwquality`, `rsyslog`) hingga muncul pesan:
  **`VM TARGET DEBIAN CLI SIAP UNTUK UJI HARDENING MODUL 1!`**
- Catat **IP VM Target** yang tampil di layar.

---

## 🔴 Tahap 4 (Babak 1): Serang VM Debian dari Kali Linux

Sekarang **pindah ke VM Kali Linux**. Ganti `<IP_TARGET>` dengan IP Debian CLI kamu (misal `192.168.56.102`).

### Langkah 1: Scan port terbuka dengan `nmap`
```bash
nmap -sV -p 22,2121,2323,4444,8080 <IP_TARGET>
```
**Yang kamu lihat:** Port `22` (SSH), `2121` (FTP), `2323` (Telnet), `4444` (Backdoor), dan `8080` (Web) semuanya **open**.

### Langkah 2: Banner grabbing & cek file web bocor
```bash
nc <IP_TARGET> 2323
nc <IP_TARGET> 2121
nc <IP_TARGET> 4444
curl http://<IP_TARGET>:8080/config_bocor.txt
```
Catat flag yang muncul di layar!

### Langkah 3: Login SSH pakai akun lemah
Coba masuk ke server target menggunakan akun yang sengaja dibuat lemah:
```bash
ssh lks_staff@<IP_TARGET>
# masukkan password: StaffLks2026!
```
*(Kamu juga bisa mencoba `ssh lks_guest@<IP_TARGET>` dengan password `123456`.)*

### Langkah 4: Privilege Escalation (Jadi `root`)
Setelah berhasil masuk sebagai `lks_staff`, jalankan:
```bash
sudo -l
```
Terlihat `(ALL:ALL) NOPASSWD: ALL`. Langsung naik jadi `root`:
```bash
sudo su -
whoami
```
Hasilnya `root` — server berhasil diambil alih!

### Langkah 5: Coba Audit dari Dalam Server (Latihan Fundamental CLI)
Selagi sudah masuk di terminal Debian, coba cari bukti-bukti ini pakai perintah CLI:
```bash
# 1. Lihat daftar user di sistem
cat /etc/passwd | grep lks_

# 2. Cari akun tanpa password di /etc/shadow
awk -F: '($2 == "") {print $1}' /etc/shadow

# 3. Cari hidden file di /opt/lks-target/arsip
find /opt/lks-target/arsip -name ".*"

# 4. Lihat port yang listening
ss -tulpn

# 5. Lihat proses mencurigakan
ps aux | grep lks

# 6. Lihat cronjob ilegal
ls -la /etc/cron.d/

# 7. Cari binary SUID di /usr/local/bin
find /usr/local/bin -perm -4000 2>/dev/null

# 8. Analisis log serangan
grep "Failed password" /var/log/lks-auth-incident.log
```
Setelah selesai eksplorasi, ketik `exit` beberapa kali sampai kembali ke terminal Kali Linux.

---

## 🔵 Tahap 5 (Babak 2): Hardening VM Debian CLI (Urut & Aman)

Sekarang **kembali ke console VM Debian CLI** (login dengan user admin utamamu, **bukan** `lks_staff` atau `lks_guest`).

> **ATURAN PENTING:** Layanan **SSH (`port 22`)** dan **Web (`lks-web` port `8080`)** adalah layanan produksi yang **WAJIB TETAP HIDUP**. Jangan dimatikan!

Ikuti urutan 5 kategori ini satu per satu:

### Kategori 1: Akun, Sudoers, Permissions, & PAM (25 Poin)

1. **Hapus atau kunci 3 akun berbahaya** (`lks_backdoor`, `lks_guest`, `lks_empty`):
   ```bash
   sudo userdel -r lks_backdoor
   sudo userdel lks_guest
   sudo userdel lks_empty
   ```
   *(Alternatif jika ingin mengunci tanpa menghapus: `sudo passwd -l <user> && sudo usermod -s /usr/sbin/nologin <user>`)*

2. **Perbaiki Sudoers** (hapus `NOPASSWD: ALL` milik `lks_staff`, **pertahankan** baris `lks_admin`):
   ```bash
   sudo visudo -f /etc/sudoers.d/99-lks-target
   ```
   Hapus baris `lks_staff ALL=(ALL:ALL) NOPASSWD: ALL`, simpan, lalu validasi:
   ```bash
   sudo visudo -c
   ```

3. **Perbaiki File Permissions & Ownership**:
   ```bash
   sudo chown lks_admin:lks_tim /opt/lks-target/config/kunci_ssh.key
   sudo chmod 600 /opt/lks-target/config/kunci_ssh.key

   sudo chown root:lks_tim /opt/lks-target/config/db_secret.conf
   sudo chmod 640 /opt/lks-target/config/db_secret.conf

   sudo chmod 755 /var/www/lks-portal
   sudo chmod 644 /var/www/lks-portal/config_bocor.txt
   ```

4. **Atur Kebijakan Password (`chage` & PAM `pwquality`)**:
   ```bash
   sudo chage -M 90 -W 7 lks_admin
   sudo nano /etc/security/pwquality.conf
   ```
   Ubah isinya menjadi:
   ```ini
   minlen = 12
   dcredit = -1
   ucredit = -1
   ```

---

### Kategori 2: Pengamanan SSH (20 Poin)

1. Edit konfigurasi SSH:
   ```bash
   sudo nano /etc/ssh/sshd_config
   ```
2. Cari blok `# === LKS-MODUL1-SSH-START ===` di bagian paling bawah, ubah menjadi:
   ```text
   PermitRootLogin no
   PermitEmptyPasswords no
   MaxAuthTries 3
   PasswordAuthentication yes
   AllowUsers <user_debian_kamu> lks_admin
   ```
   *(Ganti `<user_debian_kamu>` dengan nama user login utamamu di Debian agar kamu tetap bisa SSH!)*
3. **Wajib validasi sintaks sebelum restart**:
   ```bash
   sudo sshd -t
   sudo systemctl restart ssh
   sudo systemctl status ssh --no-pager
   ```

---

### Kategori 3: Matikan Services Berbahaya, Hapus Cron, & Kill Proses (20 Poin)

1. **Hentikan & nonaktifkan permanen** 3 service berbahaya:
   ```bash
   sudo systemctl disable --now lks-telnet.service lks-ftp.service lks-backdoor-svc.service
   ```
2. **Hapus crontab ilegal & hentikan proses rogue**:
   ```bash
   sudo rm -f /etc/cron.d/lks-rogue-cron
   sudo pkill -f lks-rogue-proc
   ```
3. **Pastikan layanan web produksi tetap hidup**:
   ```bash
   sudo systemctl status lks-web.service --no-pager
   curl -I http://127.0.0.1:8080/
   ```
   Harus muncul `HTTP/1.0 200 OK`.

---

### Kategori 4: Host Firewall UFW (20 Poin)

> **Tips:** Selalu izinkan port `22/tcp` dan `8080/tcp` **sebelum** mengaktifkan UFW agar SSH tidak terputus!

1. Cek rule lama lalu hapus rule port berbahaya (`2323`, `2121`, `4444`):
   ```bash
   sudo ufw delete allow 2323/tcp
   sudo ufw delete allow 2121/tcp
   sudo ufw delete allow 4444/tcp
   ```
2. Set default policy + allowlist hanya port wajib (`22` & `8080`):
   ```bash
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow 22/tcp
   sudo ufw allow 8080/tcp
   ```
3. Aktifkan UFW & pastikan persisten pasca-reboot:
   ```bash
   sudo ufw enable
   sudo systemctl enable ufw
   sudo ufw status verbose
   ```

---

### Kategori 5: Logging, SUID, `/tmp` Dropper, & Laporan (15 Poin)

1. **Cabut bit SUID** & **hapus dropper di `/tmp`**:
   ```bash
   sudo chmod u-s /usr/local/bin/lks-suid-sim
   sudo rm -f /tmp/lks-dropper.sh
   ```
2. **Pastikan logging aktif** (jangan hapus `/var/log/lks-auth-incident.log`!):
   ```bash
   sudo systemctl is-active rsyslog systemd-journald
   ```
3. **Buat laporan dokumentasi hardening** (minimal 5 baris) di `/opt/lks-target/laporan-hardening.md`:
   ```bash
   sudo tee /opt/lks-target/laporan-hardening.md >/dev/null <<'EOF'
   # Laporan Hardening Server Target Debian CLI - Modul 1
   1. Menghapus akun ilegal (lks_backdoor, lks_guest, lks_empty) & mengatur chage lks_admin.
   2. Menghapus aturan sudoers NOPASSWD milik lks_staff dan memperkuat PAM pwquality.
   3. Memperbaiki permission kunci_ssh.key (600), db_secret.conf (640), dan /var/www/lks-portal (755).
   4. Mengamankan /etc/ssh/sshd_config (PermitRootLogin no, PermitEmptyPasswords no, MaxAuthTries 3, AllowUsers).
   5. Menonaktifkan lks-telnet, lks-ftp, lks-backdoor-svc, menghapus cron ilegal, mengaktifkan UFW (allow 22 & 8080), mencabut SUID, dan menghapus /tmp/lks-dropper.sh.
   EOF
   ```

---

## 🟢 Tahap 6 (Babak 3): Uji Serangan Ulang & Cek Nilai Otomatis

### 1. Serang Ulang dari VM Kali Linux
```bash
nmap -sV -p 22,2121,2323,4444,8080 <IP_TARGET>
ssh lks_staff@<IP_TARGET>
curl -I http://<IP_TARGET>:8080/
```
**Hasil yang benar:**
- `nmap` hanya menampilkan port **22** dan **8080** terbuka (`2121`, `2323`, `4444` *filtered/closed*).
- `ssh lks_staff` **ditolak**.
- `curl http://<IP_TARGET>:8080/` tetap **HTTP 200 OK**.

### 2. Jalankan Auto-Scoring di VM Debian CLI
```bash
cd ~/lks-cybersec-lab/01-linux-hardening
sudo ./cek-target-debian.sh
```
- Jika masih ada item `[FAIL]`, baca baris `Petunjuk:` yang muncul, perbaiki, lalu jalankan ulang.
- Jika sudah **100 / 100**, jalankan uji persistensi:
  ```bash
  sudo ./cek-target-debian.sh --persistence-check
  ```
- Catat **Capstone Flag (`ARSINTEK{...}`)** yang muncul!

---

## 🆘 Troubleshooting Cepat (Masalah yang Sering Terjadi)

| Masalah | Penyebab | Solusi |
| :--- | :--- | :--- |
| `sudo: command not found` | Debian CLI baru belum menginstal `sudo` | Ketik `su -`, lalu `apt update && apt install -y sudo`, lalu `usermod -aG sudo <user_kamu>`, lalu logout & login ulang. |
| Kali tidak bisa `ping` Debian | Adapter 2 belum di jaringan yang sama | Pastikan kedua VM memakai **Host-Only Adapter** (atau Internal Network dengan nama sama) dan cek IP dengan `ip -br a`. |
| Terkunci dari SSH setelah edit `sshd_config` / `ufw` | Salah ketik `AllowUsers` atau lupa `ufw allow 22/tcp` | Masuk langsung lewat jendela console VirtualBox/VMware (bukan lewat SSH), perbaiki konfigurasi, lalu restart `ssh` / `ufw`. |
| Ingin mengulang lab dari kondisi awal | Mau latihan ulang dari nol | Jalankan ulang `sudo ./deploy-target-debian.sh` atau *Restore Snapshot* di VirtualBox/VMware. |
