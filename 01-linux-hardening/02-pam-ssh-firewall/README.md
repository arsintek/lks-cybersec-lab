# 🛡️ Modul 1 — Lab 02: PAM, Sudoers, Pengamanan SSH, & Host Firewall

Lab ini merupakan materi **Sesi 3 (Modul 1 — Bobot 30%)** yang melatih pengerasan akses akun (*Privileged Access Management* / PAM, `sudoers`, kebijakan kata sandi), konfigurasi aman SSH (`sshd_config`), dan pengaturan *Host Firewall* menggunakan **UFW**.

> **Keamanan VM Peserta:** Seluruh praktik diisolasi di `/opt/lks-hardening-02`, drop-in `/etc/sudoers.d/99-lks-lab02`, dan layanan SSH khusus di `127.0.0.1:2222` sehingga **tidak menyentuh `/etc/ssh/sshd_config` asli**. Status UFW sebelum lab juga di-backup otomatis dan dipulihkan saat menjalankan `cleanup-lab02.sh`.

---

## 🎯 Target Kompetensi (Selaras Rubrik Juri LKS)

1. **Audit Akun & *Account Policy* (Rubrik 1.1 & 1.4):** mengunci/menonaktifkan akun tak terpakai (`usermod`, `passwd -l`), mengatur masa berlaku password (`chage`), mendeteksi password kosong di berkas shadow, serta memperketat kebijakan kompleksitas PAM (`pwquality`).
2. **Audit Hak Akses `sudo` (Rubrik 1.2):** memeriksa `/etc/sudoers.d/*`, menghapus aturan `NOPASSWD: ALL` yang berbahaya dengan `visudo`, dan menjaga aturan *least privilege* tetap valid (`visudo -c`).
3. **Pengamanan SSH & *Availability* (Rubrik 2.1, 2.2, & 2.3):** menonaktifkan `PermitRootLogin`, `PermitEmptyPasswords`, membatasi `MaxAuthTries <= 4`, membatasi `AllowUsers`, memvalidasi sintaks (`sshd -t`), dan memastikan layanan SSH tetap berjalan (`sshd -T`, `ss -tulpn`).
4. **Konfigurasi *Host Firewall* UFW (Rubrik 4.1, 4.2, & 4.3):** menerapkan kebijakan *default deny incoming*, menghapus port berbahaya (`23/tcp`), hanya membuka port wajib (*allowlist*), dan memastikan aturan persisten pasca-*reboot*.

---

## 🚀 Persiapan Awal

Pastikan paket `openssh-server` dan `ufw` sudah terpasang di VM Kali Linux Anda (cukup sekali):

```bash
sudo apt update && sudo apt install -y openssh-server ufw
```

Lalu jalankan skrip setup lab dari direktori utama repositori (`lks-cybersec-lab`):

```bash
chmod +x 01-linux-hardening/02-pam-ssh-firewall/*.sh
./01-linux-hardening/02-pam-ssh-firewall/setup-lab02.sh
```

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Audit Akun, Sudoers, & Kebijakan PAM
Periksa akun latihan, berkas `sudoers` drop-in, dan masa berlaku password `lks_ops`:
```bash
cat /etc/passwd | grep -v nologin | grep lks_
sudo visudo -c && sudo cat /etc/sudoers.d/99-lks-lab02
sudo chage -l lks_ops
```

Lakukan perbaikan berikut:
- **Tugas 1a (Rubrik 1.1):** Kunci akun tidak terpakai `lks_guest` dan nonaktifkan shell-nya (atau hapus):
  ```bash
  sudo usermod -s /usr/sbin/nologin lks_guest
  sudo passwd -l lks_guest
  ```
- **Tugas 1b (Rubrik 1.2):** Catat **Flag 1** dari `/etc/sudoers.d/99-lks-lab02`, lalu hapus baris berbahaya `lks_intern ALL=(ALL:ALL) NOPASSWD: ALL` (**pertahankan** baris `lks_ops`):
  ```bash
  sudo visudo -f /etc/sudoers.d/99-lks-lab02
  sudo visudo -c
  ```
- **Tugas 1c (Rubrik 1.4):** Perketat masa berlaku password `lks_ops` (maksimal 90 hari, peringatan 7 hari sebelum kedaluwarsa) dan perbaiki kebijakan PAM di `/opt/lks-hardening-02/pam/pwquality_lab.conf`:
  ```bash
  sudo chage -M 90 -W 7 lks_ops
  sudo chage -l lks_ops
  sudo nano /opt/lks-hardening-02/pam/pwquality_lab.conf
  # Ubah menjadi: minlen = 12, dcredit = -1, ucredit = -1
  # Simpan di nano: Ctrl+O -> Enter -> Ctrl+X
  ```

### 2. Pengamanan Konfigurasi SSH (`sshd_lab.conf`)
Periksa konfigurasi efektif SSH lab saat ini menggunakan perintah standar Rubrik Juri:
```bash
sudo sshd -T -f /opt/lks-hardening-02/ssh/sshd_lab.conf | grep -iE 'permitrootlogin|permitemptypasswords|maxauthtries|allowusers'
sudo ss -tlnp | grep 2222
```

Catat **Flag 3** pada bagian komentar `/opt/lks-hardening-02/ssh/sshd_lab.conf`, lalu ubah dengan `nano`:
```bash
sudo nano /opt/lks-hardening-02/ssh/sshd_lab.conf
```
Pastikan 4 baris ini sudah benar:
```text
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
AllowUsers lks_ops
```
Validasi sintaks terlebih dahulu sebelum me-restart layanan (wajib dibiasakan agar tidak memutus SSH!):
```bash
sudo sshd -t -f /opt/lks-hardening-02/ssh/sshd_lab.conf
sudo /opt/lks-hardening-02/bin/restart-lab-ssh.sh
sudo ss -tlnp | grep 2222
```

### 3. Konfigurasi *Host Firewall* (UFW)
Periksa status awal UFW:
```bash
sudo ufw status verbose
```
Terapkan prinsip *Default Deny Incoming* + *Allowlist* hanya untuk port wajib (`22/tcp`, `2222/tcp`, `8080/tcp`) dan hapus port Telnet berbahaya (`23/tcp`):
```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw delete allow 23/tcp
sudo ufw allow 22/tcp
sudo ufw allow 2222/tcp
sudo ufw allow 8080/tcp
sudo systemctl enable ufw
sudo ufw --force enable
sudo ufw status numbered
```

---

## 🚩 Bagian B — Mini-CTF Mandiri (Segmen 3 — 60 Menit)

Kumpulkan seluruh **5 Flag** berformat `ARSINTEK{...}` dan simpan di `~/lks-workspace/flags/modul1-lab02.txt`:

| No | Tantangan | Target / Perintah Audit | Format Flag |
| :-: | :--- | :--- | :--- |
| **1** | **Sudoers Backdoor** | Audit `/etc/sudoers.d/99-lks-lab02` sebelum memperbaikinya | `ARSINTEK{...}` |
| **2** | **Empty Password Audit** | Gunakan perintah Rubrik 1.4: `awk -F: '($2=="") {print $0}' /opt/lks-hardening-02/audit/shadow_audit.txt` | `ARSINTEK{...}` |
| **3** | **SSH Misconfiguration** | Inspeksi `/opt/lks-hardening-02/ssh/sshd_lab.conf` | `ARSINTEK{...}` |
| **4** | **Firewall Rule Leak** | Audit `/opt/lks-hardening-02/audit/firewall_audit.log` untuk menemukan aturan `ALLOW ANY` berbahaya | `ARSINTEK{...}` |
| **5** | **Audit Skor 100** | Selesaikan seluruh perbaikan di Bagian A hingga `cek-lab02.sh` memberi **Skor 100 / 100** | `ARSINTEK{...}` |

### Verifikasi Skor Otomatis
```bash
./01-linux-hardening/02-pam-ssh-firewall/cek-lab02.sh
```

---

## 🧹 Bagian C — Bersihkan Lab (Kembalikan UFW & Hapus Sandbox)

Setelah selesai dan mencatat semua flag, jalankan skrip pembersihan agar status UFW, sudoers, layanan SSH lab, dan user dummy kembali bersih seperti semula:

```bash
./01-linux-hardening/02-pam-ssh-firewall/cleanup-lab02.sh
```
