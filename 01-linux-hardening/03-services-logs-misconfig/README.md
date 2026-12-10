# 🛡️ Modul 1 — Lab 03: Exposed Services, Misconfigurations, & Standalone Logs

Lab ini merupakan materi **Sesi 4 (Modul 1 — Bobot 30%)** yang fokus pada identifikasi port/layanan berbahaya (*exposed services*), pembersihan *cronjob* ilegal, remediasi *common Linux misconfigurations* (bit SUID & skrip `/tmp`), serta investigasi *standalone logs* (`ss`, `systemctl`, `journalctl`, `/var/log`).

> **Keamanan VM Peserta:** Seluruh layanan simulasi hanya *listening* pada `127.0.0.1` (localhost) sehingga tidak terekspos ke jaringan luar, dan binary SUID simulasi menggunakan salinan `true` yang tidak dapat disalahgunakan untuk eskalasi hak akses.

---

## 🎯 Target Kompetensi (Selaras Rubrik Juri LKS)

1. **Audit & Penonaktifan *Exposed Services* (Rubrik 3.1 & 3.3):** memeriksa port terbuka dengan `ss -tulpn`, menonaktifkan layanan berbahaya secara permanen (`systemctl disable --now`), sambil memastikan layanan web produksi (`lks-lab03-web`) tetap berjalan (*Availability*).
2. **Pembersihan *Cronjob* Ilegal (Rubrik 3.2):** mengaudit `/etc/cron.d/` dan menghapus jadwal persistensi mencurigakan.
3. **Remediasi *Misconfigurations* (Rubrik 5.2):** menemukan binary ber-bit SUID tidak wajar dengan `find ... -perm -4000`, mencabut bit SUID (`chmod u-s`), dan membersihkan skrip mencurigakan di `/tmp`.
4. **Analisis *Standalone Logs* & Laporan Audit (Rubrik 5.1 & 5.3):** memverifikasi layanan logging (`systemd-journald`/`rsyslog`), menelusuri bukti insiden pada log autentikasi & web, lalu menyusun laporan perubahan singkat.

---

## 🚀 Persiapan Awal

Dari direktori utama repositori (`lks-cybersec-lab`), jalankan:

```bash
chmod +x 01-linux-hardening/03-services-logs-misconfig/*.sh
./01-linux-hardening/03-services-logs-misconfig/setup-lab03.sh
```

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Audit Port Terbuka & Layanan Aktif (`ss` & `systemctl`)
Periksa seluruh port yang *listening* di localhost dan daftar unit layanan `lks-lab03`:
```bash
sudo ss -tulpn | grep -E '8088|2323|4444'
systemctl list-unit-files --state=enabled | grep lks-lab03
```
Anda akan menemukan **3 layanan**:
- `lks-lab03-web` (`127.0.0.1:8088`) → **Layanan produksi wajib (JANGAN DIMATIKAN!)**. Uji dengan `curl -I http://127.0.0.1:8088`.
- `lks-lab03-telnet` (`127.0.0.1:2323`) → **Berbahaya!** Ambil **Flag 1** dari banner-nya terlebih dahulu, lalu hentikan & nonaktifkan.
- `lks-lab03-backdoor` (`127.0.0.1:4444`) → **Berbahaya!** Segera hentikan & nonaktifkan.

```bash
# Ambil Flag 1 dari banner port 2323 sebelum dimatikan
nc -w 2 127.0.0.1 2323

# Matikan dan nonaktifkan kedua layanan berbahaya secara permanen
sudo systemctl disable --now lks-lab03-telnet
sudo systemctl disable --now lks-lab03-backdoor

# Pastikan layanan web produksi TETAP HIDUP (Availability Check)
curl -I http://127.0.0.1:8088
```

### 2. Audit & Pembersihan *Cronjob* Ilegal
Periksa berkas cron sistem:
```bash
ls -la /etc/cron.d/
cat /etc/cron.d/lks-lab03-rogue
```
Catat **Flag 2**, lalu hapus *cronjob* ilegal tersebut:
```bash
sudo rm -f /etc/cron.d/lks-lab03-rogue
```

### 3. Remediasi Bit SUID & Skrip Mencurigakan di `/tmp`
Cari berkas dengan bit SUID di folder sandbox dan periksa `/tmp`:
```bash
find /opt/lks-hardening-03 -perm -4000 -type f -ls
ls -la /tmp/lks-lab03*
cat /tmp/lks-lab03-dropper.sh
```
Catat **Flag 3**, lalu cabut bit SUID dan hapus skrip di `/tmp`:
```bash
sudo chmod u-s /opt/lks-hardening-03/bin/lks-suid-sim
sudo rm -f /tmp/lks-lab03-dropper.sh
find /opt/lks-hardening-03 -perm -4000 -type f
```

### 4. Analisis *Standalone Logs* & Penulisan Laporan Audit
Pastikan layanan logging aktif dan periksa log simulasi insiden:
```bash
systemctl is-active systemd-journald
journalctl -n 10 --no-pager

# Cari IP penyerang & eskalasi sudo di auth-incident.log (Flag 4 ada di sini!)
grep -E "Failed password|Accepted|sudo" /opt/lks-hardening-03/logs/auth-incident.log

# Cek pola serangan web di nginx-access.log
grep -E "passwd|OR|403|404" /opt/lks-hardening-03/logs/nginx-access.log
```
Tuliskan ringkasan minimal 3 temuan dan perbaikan Anda ke `/opt/lks-hardening-03/laporan-audit.txt` (melatih **Rubrik 5.3**):
```bash
sudo nano /opt/lks-hardening-03/laporan-audit.txt
```
Contoh isi singkat:
```text
1. Menonaktifkan layanan berbahaya lks-lab03-telnet (2323) dan lks-lab03-backdoor (4444) dengan systemctl disable --now.
2. Menghapus cronjob ilegal /etc/cron.d/lks-lab03-rogue dan skrip /tmp/lks-lab03-dropper.sh.
3. Mencabut bit SUID pada /opt/lks-hardening-03/bin/lks-suid-sim serta menjaga web produksi port 8088 tetap aktif.
```

---

## 🚩 Bagian B — Mini-CTF Mandiri (Segmen 3 — 60 Menit)

Kumpulkan seluruh **5 Flag** berformat `ARSINTEK{...}` dan simpan di `~/lks-workspace/flags/modul1-lab03.txt`:

| No | Tantangan | Target / Petunjuk | Format Flag |
| :-: | :--- | :--- | :--- |
| **1** | **Exposed Telnet Banner** | Hubungi `127.0.0.1:2323` (`nc -w 2 127.0.0.1 2323`) sebelum menonaktifkan layanannya | `ARSINTEK{...}` |
| **2** | **Rogue Cron Persistence** | Baca isi `/etc/cron.d/lks-lab03-rogue` sebelum menghapusnya | `ARSINTEK{...}` |
| **3** | **Dropper di `/tmp`** | Periksa isi `/tmp/lks-lab03-dropper.sh` sebelum membersihkannya | `ARSINTEK{...}` |
| **4** | **Privilege Escalation Log** | Gunakan `grep "sudo"` pada `/opt/lks-hardening-03/logs/auth-incident.log` | `ARSINTEK{...}` |
| **5** | **Audit Skor 100** | Selesaikan seluruh perbaikan + laporan audit hingga `cek-lab03.sh` memberi **Skor 100 / 100** | `ARSINTEK{...}` |

### Verifikasi Skor Otomatis
```bash
./01-linux-hardening/03-services-logs-misconfig/cek-lab03.sh
```

---

## 🧹 Bagian C — Bersihkan Lab

```bash
./01-linux-hardening/03-services-logs-misconfig/cleanup-lab03.sh
```
