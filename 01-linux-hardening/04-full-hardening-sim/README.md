# 🛡️ Modul 1 — Lab 04: Simulasi Penuh Linux Infrastructure Hardening (Capstone)

Lab ini merupakan **Sesi 5 (Capstone Modul 1 — Bobot 20% Lab Hardening)** yang menggabungkan seluruh **5 Kategori & 16 Indikator Rubrik Juri LKS Cyber Security 2027 (Skala 100 Poin)** lengkap dengan **Uji Persistensi** dan **Penalti *Service Availability***.

> **Mode Ujian Simulasi:** Disarankan dikerjakan secara mandiri dengan batas waktu **60–90 menit** tanpa melihat kunci perintah terlebih dahulu, persis seperti suasana hari-H LKS.

---

## 🚀 Persiapan & Mulai Simulasi

Pastikan `openssh-server` dan `ufw` sudah terpasang, lalu jalankan skrip setup:

```bash
chmod +x 01-linux-hardening/04-full-hardening-sim/*.sh
./01-linux-hardening/04-full-hardening-sim/setup-sim04.sh
```

---

## 📋 Skenario Tugas *Blue Team* (Briefing Server Produksi)

Anda ditunjuk sebagai administrator keamanan untuk mengamankan server simulasi di `/opt/lks-hardening-04`. Server ini baru saja terindikasi mengalami kebocoran akses dan salah konfigurasi, namun **memiliki 2 layanan produksi wajib yang TIDAK BOLEH MATI**:
1. **Layanan SSH Simulasi (`lks-sim04-ssh`)** pada `127.0.0.1:2244` (konfigurasi: `/opt/lks-hardening-04/ssh/sshd_sim.conf`).
2. **Layanan Web Produksi (`lks-sim04-web`)** pada `http://127.0.0.1:8094`.

> **PERINGATAN PENALTI AVAILABILITY:** Jika salah satu layanan wajib di atas mati saat diaudit, nilai Anda langsung dikenai **penalti -10 poin per layanan** (meniru aturan penalti 50% Rubrik Juri LKS).

---

## ✅ Checklist 16 Indikator Target Hardening (100 Poin)

| Kategori | Kode | Poin | Target Remediasi |
| :--- | :-: | :-: | :--- |
| **1. Akun, Sudo, & PAM** (25) | `1.1` | 7 | Hapus atau kunci (`passwd -l` + `/usr/sbin/nologin`) akun ilegal `lks_sim_backdoor` |
| | `1.2` | 7 | Audit `/etc/sudoers.d/99-lks-sim04`: hapus `NOPASSWD: ALL` dari `lks_sim_staff`, pertahankan aturan aman `lks_sim_admin`, pastikan `visudo -c` valid |
| | `1.3` | 6 | Amankan permission: `etc/shadow_sim` (`640 root:lks_sim_grp`), `etc/id_rsa_sim` (`600 lks_sim_admin:lks_sim_grp`), `var/www` (`755` & bebas *world-writable*) |
| | `1.4` | 5 | Atur `chage -M 90 -W 7 lks_sim_admin` dan kunci/hapus akun ber-password lemah `lks_sim_weak` |
| **2. Pengamanan SSH** (20) | `2.1` | 6 | Set `PermitRootLogin no` (atau `prohibit-password`) di `ssh/sshd_sim.conf` |
| | `2.2` | 7 | Set `PermitEmptyPasswords no`, `MaxAuthTries <= 4`, dan `AllowUsers lks_sim_admin` |
| | `2.3` | 7 | Validasi `sshd -t -f ...` & restart layanan (`restart-sim-ssh.sh`) agar tetap aktif di `127.0.0.1:2244` |
| **3. Exposed Services** (20) | `3.1` | 8 | Hentikan & nonaktifkan permanen (`systemctl disable --now`) layanan berisiko `lks-sim04-telnet` (2344) & `lks-sim04-ftp` (2144) |
| | `3.2` | 7 | Hapus cronjob ilegal `/etc/cron.d/lks-sim04-cron` & hentikan proses `lks-sim04-rev` |
| | `3.3` | 5 | Pastikan layanan produksi `lks-sim04-web` (`http://127.0.0.1:8094`) tetap merespons HTTP `200` |
| **4. Host Firewall UFW** (20) | `4.1` | 7 | Aktifkan UFW dengan kebijakan `default deny incoming` & `default allow outgoing` |
| | `4.2` | 8 | Terapkan *allowlist* **hanya** port `22/tcp`, `2244/tcp`, dan `8094/tcp` (hapus `2344/tcp` & `2144/tcp`) |
| | `4.3` | 5 | Pastikan UFW persisten pasca-*reboot* (`systemctl enable ufw`) |
| **5. Log & Misconfig** (15) | `5.1` | 5 | Pastikan layanan logging (`systemd-journald`/`rsyslog`) aktif & bukti log `logs/auth-sim.log` tidak dihapus |
| | `5.2` | 5 | Cabut bit SUID pada `bin/lks-sim-suid` & hapus skrip ilegal `/tmp/lks-sim04-shell.sh` |
| | `5.3` | 5 | Tulis dokumentasi minimal 5 poin perubahan yang Anda lakukan di `/opt/lks-hardening-04/laporan-hardening.md` |

---

## 🧪 Evaluasi Blind Audit & Uji Persistensi

Jalankan audit standar terlebih dahulu:
```bash
./01-linux-hardening/04-full-hardening-sim/cek-sim04.sh
```

Jika sudah mendapat skor **100 / 100**, jalankan **Uji Persistensi** (me-restart layanan wajib & me-reload UFW sebelum menilai ulang):
```bash
./01-linux-hardening/04-full-hardening-sim/cek-sim04.sh --persistence-check
```

Jika lulus sempurna **100 / 100** tanpa penalti, Anda memperoleh **Capstone Flag Modul 1 (`ARSINTEK{...}`)** — simpan catatan Anda di `~/lks-workspace/flags/modul1-sim04.txt`.

---

## 🧹 Bersihkan Simulasi Setelah Selesai

Mengembalikan konfigurasi UFW semula serta membersihkan seluruh layanan, cron, sudoers, user, dan direktori sandbox:

```bash
./01-linux-hardening/04-full-hardening-sim/cleanup-sim04.sh
```
