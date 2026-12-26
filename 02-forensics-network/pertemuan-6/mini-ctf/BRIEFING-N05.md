# 🖥️ Briefing Misi N-05 (Bonus) — Cari Password Database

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
