# 🛡️ Modul 1: Dasar Linux & Infrastructure Hardening (Bobot 30%)

Modul 1 adalah pilar dengan bobot terbesar pada **LKS Cyber Security** (**30%** total: **20%** praktik lab *Linux Infrastructure Hardening* + **10%** 5 soal *CTF Dasar Linux*).

Seluruh lab pada modul ini dirancang **aman untuk dijalankan di VM Kali Linux peserta**:
- Menggunakan ruang sandbox terisolasi (`/opt/lks-*`), berkas *drop-in* khusus (`/etc/sudoers.d/99-lks-*`, `/etc/cron.d/lks-*`), dan layanan simulasi yang hanya *listening* pada `127.0.0.1`.
- Menyediakan **backup otomatis** untuk konfigurasi UFW serta skrip `cleanup-*.sh` agar VM Kali Linux harian peserta selalu dapat dikembalikan ke kondisi bersih.
- Dilengkapi skrip auto-audit (`cek-*.sh`) dengan sistem **Skor 0–100** yang diselaraskan langsung dengan **16 Indikator Rubrik Juri LKS Cyber Security 2027**.

---

## 📂 Daftar Lab Praktik Modul 1 (Selaras Silabus Sesi 2–5)

| Lab | Folder | Fokus Materi & Kisi-Kisi | Cakupan Rubrik Juri |
| :---: | :--- | :--- | :--- |
| **01** | [`01-cli-lab/`](./01-cli-lab/README.md) | Administrasi Linux CLI: navigasi, user/group, `chmod`/`chown`, `grep`/`pipe`, proses, & manajemen paket | 1.1, 1.2, 1.3, 3.2, 3.3, 5.1, 5.2 |
| **02** | [`02-pam-ssh-firewall/`](./02-pam-ssh-firewall/README.md) | PAM & kebijakan akun (`chage`), audit `root`/`sudoers` (`visudo`), pengerasan `sshd_config`, & *Host Firewall* (`ufw`) | 1.1, 1.2, 1.4, 2.1, 2.2, 2.3, 4.1, 4.2, 4.3 |
| **03** | [`03-services-logs-misconfig/`](./03-services-logs-misconfig/README.md) | Audit *exposed services* (`ss`, `systemctl`), *cronjob* ilegal, bit SUID & `/tmp`, serta analisis *standalone logs* (`journalctl`, `/var/log`) | 3.1, 3.2, 3.3, 5.1, 5.2, 5.3 |
| **04** | [`04-full-hardening-sim/`](./04-full-hardening-sim/README.md) | **Simulasi Penuh Linux Hardening:** gabungan seluruh **16 indikator Rubrik Juri (100 poin)** + uji persistensi layanan & *availability penalty* | **Lengkap 1.1 s.d. 5.3 (100 Poin)** |

---

## ⚙️ Aturan Emas *Blue Team* (Wajib Diingat Saat Praktik & Lomba)

1. **Jangan jalankan dua lab secara bersamaan tanpa cleanup** agar tidak membingungkan saat memeriksa proses dan aturan firewall. Selesaikan satu lab, catat flag-nya, lalu jalankan `cleanup-*.sh` sebelum pindah ke lab berikutnya.
2. **Validasi sebelum restart:** Selalu uji `sudo visudo -c` untuk `sudoers` dan `sudo sshd -t -f <file>` untuk konfigurasi SSH sebelum menerapkan perubahan.
3. **Prinsip *Service Availability*:** Jangan mematikan layanan produksi yang diwajibkan soal (Web/SSH sah). Di LKS, mematikan layanan sah berakibat **penalti 50% hingga gugur (0 poin)** pada kategori terkait.
4. **Uji Persistensi:** Pastikan layanan berbahaya tidak hanya di-`stop`, tetapi juga di-`disable`, dan firewall UFW aktif secara permanen (`systemctl is-enabled ufw`).

> **Referensi:** [Cheat Sheet Perintah Linux.pdf](../resources/Cheat%20Sheet%20Perintah%20Linux.pdf) & [Resources & Latihan Mandiri](../resources/README.md)
