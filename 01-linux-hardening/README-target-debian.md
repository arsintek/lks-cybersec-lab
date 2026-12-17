# 🎯 Panduan Lab VM Target Debian CLI: *Red-to-Blue* Linux Hardening (Modul 1)

Panduan ini dirancang untuk praktik **2 VM** (1 VM **Kali Linux** sebagai *attacker/auditor* + 1 VM **Debian CLI** sebagai *server target*).

Tujuannya adalah mengakomodasi rasa penasaran siswa untuk langsung mencoba **serangan (*attack/exploitation*)**, sekaligus menyadarkan bahwa **tanpa fundamental Linux CLI yang kuat, seorang *attacker* maupun *defender* akan mentok** saat berada di dalam sistem target.

---

## ⚠️ Persiapan & Keamanan Lab (Wajib)

1. **Topologi Jaringan:** Atur kedua VM (Kali Linux & Debian CLI) pada jaringan terisolasi yang sama (**Host-Only Adapter** atau **Internal Network** di VirtualBox/VMware). **Jangan** gunakan *Bridged* ke Wi-Fi publik.
2. **Snapshot VM:** Buat **Snapshot** VM Debian CLI sebelum menjalankan skrip deploy agar mudah di-reset kapan saja.
3. **Deploy VM Target:** Salin `deploy-target-debian.sh` dan `cek-target-debian.sh` ke VM Debian CLI, lalu jalankan:
   ```bash
   chmod +x deploy-target-debian.sh cek-target-debian.sh
   sudo ./deploy-target-debian.sh
   ```
4. Catat **IP VM Target** yang ditampilkan di akhir proses deploy (misal `192.168.56.102`).

> **Catatan Keamanan:** Skrip `deploy-target-debian.sh` bersifat **aman & non-destruktif**. Layanan berbahaya (`2323`, `2121`, `4444`) hanyalah listener simulasi *read-only banner* (tidak membuka shell jarak jauh), binary SUID hanyalah salinan `/bin/true`, dan cronjob hanya menulis log lokal.

---

## 🔴 Babak 1: *Mini Attack* dari Kali Linux (15–20 Menit)

Gunakan terminal **Kali Linux** untuk menyerang IP VM Target (`<IP_TARGET>`):

### 1. Reconnaissance (Pemindaian Port & Layanan)
```bash
nmap -sV -p 22,2121,2323,4444,8080 <IP_TARGET>
```
Amati port apa saja yang terbuka. Mengapa port `2121`, `2323`, dan `4444` bisa diakses dari jaringan?

### 2. Banner Grabbing & Kebocoran Web
```bash
nc <IP_TARGET> 2323
nc <IP_TARGET> 2121
nc <IP_TARGET> 4444
curl http://<IP_TARGET>:8080/config_bocor.txt
```
Catat flag atau informasi sensitif yang berhasil kamu kumpulkan.

### 3. Initial Access (Login Akun Lemah)
Coba masuk lewat SSH menggunakan akun yang memiliki password lemah:
```bash
ssh lks_guest@<IP_TARGET>    # password: 123456
# atau
ssh lks_staff@<IP_TARGET>    # password: StaffLks2026!
```

### 4. Privilege Escalation (Menjadi `root` dalam 3 Detik)
Setelah masuk sebagai `lks_staff`, periksa hak `sudo` yang dimiliki akun tersebut:
```bash
sudo -l
```
Jika terlihat `(ALL:ALL) NOPASSWD: ALL`, jalankan:
```bash
sudo su -
whoami
```

### 💡 Momen Refleksi (*Post-Exploitation Challenge*)
Sekarang kamu sudah menjadi `root` di server target. Tanpa bantuan GUI, coba jawab 5 pertanyaan ini langsung dari terminal:
1. Akun mana saja yang merupakan *backdoor* atau tidak punya password di `/etc/shadow`?
2. Di mana lokasi *hidden file* rahasia di dalam `/opt/lks-target/arsip/`?
3. Binary apa yang memiliki bit **SUID** aneh di `/usr/local/bin/`?
4. Cronjob dan proses background mencurigakan apa yang sedang berjalan?
5. IP penyerang mana yang tercatat di `/var/log/lks-auth-incident.log`?

> **Kesimpulan:** Di dunia nyata, masuk ke server hanyalah 20% pekerjaan. 80% sisanya—baik saat menyerang (*post-exploitation*) maupun bertahan (*hardening & forensics*)—**mutlak membutuhkan fundamental Linux CLI** (`find`, `grep`, `ss`, `ps`, `systemctl`, `chmod`, `chown`, `visudo`, `ufw`).

---

## 🔵 Babak 2: *Blue Team Hardening* di VM Target Debian CLI (45 Menit)

Masuk ke VM Target Debian CLI sebagai user admin Anda, lalu tutup **seluruh celah** yang baru saja kamu eksploitasi pada Babak 1 — **tanpa mematikan 2 layanan produksi wajib**:
- ✅ **SSH (`ssh.service`)** pada port `22`
- ✅ **Web Produksi (`lks-web.service`)** pada port `8080`

### Checklist Remediasi (Target Skor 100/100)

| Kategori | Poin | Target Perbaikan |
| :--- | :-: | :--- |
| **1. Akun, Sudo, & PAM** | **25** | • Hapus/kunci akun berbahaya: `lks_backdoor`, `lks_guest`, `lks_empty`<br>• Edit `sudo visudo -f /etc/sudoers.d/99-lks-target`: hapus `NOPASSWD: ALL` milik `lks_staff`, pertahankan aturan `lks_admin`<br>• Perbaiki permission: `/opt/lks-target/config/kunci_ssh.key` (`600 lks_admin:lks_tim`), `db_secret.conf` (`640 root:lks_tim`), `/var/www/lks-portal` (`755` & bebas *world-writable*)<br>• Atur `sudo chage -M 90 -W 7 lks_admin` & perkuat `/etc/security/pwquality.conf` (`minlen = 12`, `dcredit = -1`, `ucredit = -1`) |
| **2. Pengamanan SSH** | **20** | • Edit `/etc/ssh/sshd_config`: `PermitRootLogin no`, `PermitEmptyPasswords no`, `MaxAuthTries 3`, aktifkan `AllowUsers <user_anda> lks_admin`<br>• Validasi `sudo sshd -t` lalu `sudo systemctl restart ssh` |
| **3. Services & Cron** | **20** | • `sudo systemctl disable --now lks-telnet lks-ftp lks-backdoor-svc`<br>• Hapus `/etc/cron.d/lks-rogue-cron` & hentikan proses `lks-rogue-proc` (`pkill`)<br>• Pastikan `lks-web.service` tetap aktif (`curl http://127.0.0.1:8080` → HTTP 200) |
| **4. Firewall UFW** | **20** | • `sudo ufw default deny incoming` & `sudo ufw default allow outgoing`<br>• Allow **hanya** `22/tcp` & `8080/tcp`; hapus rule `2323`, `2121`, `4444`<br>• `sudo ufw enable` & `sudo systemctl enable ufw` |
| **5. Log & Misconfig** | **15** | • Pastikan `rsyslog`/`systemd-journald` aktif & `/var/log/lks-auth-incident.log` tidak dihapus<br>• Cabut SUID: `sudo chmod u-s /usr/local/bin/lks-suid-sim` & hapus `/tmp/lks-dropper.sh`<br>• Tulis minimal 5 poin ringkasan hardening di `/opt/lks-target/laporan-hardening.md` |

> **Peringatan Penalti Availability:** Jika layanan `ssh` (port 22) atau `lks-web` (port 8080) mati saat audit, nilai otomatis dipotong **-10 poin per layanan**.

---

## 🟢 Babak 3: Verifikasi Serangan Ulang & Auto-Scoring (10 Menit)

### 1. Serang Ulang dari Kali Linux
Jalankan kembali perintah Babak 1 dari Kali Linux:
- `nmap -sV -p 22,2121,2323,4444,8080 <IP_TARGET>` → hanya port **22** dan **8080** yang terbuka.
- `ssh lks_guest@<IP_TARGET>` dan `ssh lks_staff@<IP_TARGET>` → **ditolak**.
- `curl -I http://<IP_TARGET>:8080/` → tetap **HTTP 200 OK**.

### 2. Jalankan Auto-Scoring di VM Target Debian CLI
```bash
sudo ./cek-target-debian.sh
```
Jika sudah mendapat **100 / 100**, jalankan uji persistensi:
```bash
sudo ./cek-target-debian.sh --persistence-check
```
Jika lulus sempurna **100 / 100** tanpa penalti, kamu akan mendapatkan **Capstone Flag Modul 1 (`ARSINTEK{...}`)**!
