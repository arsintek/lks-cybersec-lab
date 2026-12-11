# ⚙️ Modul 5 — Lab 01: Analisis Biner ELF & Kode Sumber (C / Python)

Lab ini merupakan bagian pertama **Sesi 13 (Modul 5: Reverse Engineering & Enumerasi Dasar — Bobot 15%)** dengan format **Jeopardy-Style CTF**. Seluruh 4 tantangan tersedia langsung di folder `challenges/`.

---

## 🎯 Target Kompetensi (Selaras Kisi-Kisi LKS)

1. **Identifikasi & Eksekusi Biner ELF:** menggunakan `file` untuk mengenali arsitektur ELF 64-bit dan menjalankannya secara aman di terminal Linux.
2. **Ekstraksi String (`strings`):** menemukan PIN atau teks statis yang tertanam (*hardcoded*) di dalam biner terkompilasi.
3. ***Paper Reverse Engineering* (Python & C):** membaca alur logika kode sumber 20–30 baris (pembalikan string, pergeseran karakter, operasi XOR) dan membalikkan algoritmanya.
4. **Inspeksi Simbol & Disassembly Dasar (`nm` & `objdump`):** melihat nama fungsi dan perbandingan karakter di dalam biner ELF ketika flag dipecah ke beberapa fungsi.

---

## 📂 Daftar Tantangan (`challenges/`)

```bash
cd 05-reverse-engineering/01-binary-code-analysis
chmod +x challenges/chall-01-vault challenges/chall-03-logic challenges/chall-04-checker
file challenges/*
```

| No | Berkas Tantangan | Format | Fokus Teknik |
| :-: | :--- | :--- | :--- |
| **1** | `challenges/chall-01-vault` | Biner ELF x86-64 | `file`, `strings`, & eksekusi biner |
| **2** | `challenges/chall-02-trace.py` | Kode Sumber Python 3 | *Paper Reverse Engineering* (trace mundur list & slice) |
| **3** | `challenges/chall-03-logic.c` + `chall-03-logic` | Kode Sumber C + ELF | Membaca array byte XOR `0x2A` & verifikasi ke biner |
| **4** | `challenges/chall-04-checker` | Biner ELF x86-64 | `nm` / `objdump -d` pada fungsi `verifikasi_kunci` |

---

## 🧪 Bagian A — Praktik Terpandu (Segmen 2 — 60 Menit)

### 1. Biner ELF & `strings` (Tantangan 1)
Cek tipe berkas, jalankan programnya, lalu ekstrak teks terbaca di dalamnya:
```bash
file challenges/chall-01-vault
strings -n 6 challenges/chall-01-vault | grep -E "LKS|ARSINTEK"
./challenges/chall-01-vault
```
Masukkan PIN yang Anda temukan untuk melihat **Flag 1** secara langsung!

### 2. *Paper Reverse Engineering* Kode Python (Tantangan 2)
Buka dan baca `challenges/chall-02-trace.py` (~25 baris):
```bash
cat challenges/chall-02-trace.py
```
Amati dua langkah transformasi pada fungsi `periksa_flag(teks)`:
1. `teks` dibalik dengan `teks[::-1]`.
2. Setiap huruf diubah ke nilai ASCII lalu ditambah `3` (`ord(huruf) + 3`).

Untuk membalikkannya: kurangi setiap angka di `TARGET` dengan `3`, ubah kembali menjadi karakter `chr(...)`, lalu balikkan kembali urutannya (`[::-1]`), dan uji ke program:
```bash
python3 challenges/chall-02-trace.py
```

### 3. Membaca Logika Kode C & Rekonstruksi XOR (Tantangan 3)
Baca `challenges/chall-03-logic.c`:
```bash
cat challenges/chall-03-logic.c
```
Setiap karakter input dibandingkan dengan `(input[i] ^ 0x2A) == encoded[i]`. Karena sifat XOR (`A ^ K ^ K = A`), cukup XOR-kan kembali seluruh byte di array `encoded[]` dengan `0x2A` menggunakan Python 3, lalu masukkan hasilnya ke `./challenges/chall-03-logic` untuk memastikan valid!

### 4. Inspeksi Simbol & Disassembly Dasar (Tantangan 4)
Jika Anda menjalankan `strings challenges/chall-04-checker`, Anda akan melihat ada pengecoh dan potongan teks terpisah. Periksa daftar fungsi dengan `nm` dan baca disassembly fungsi `verifikasi_kunci` dengan `objdump`:
```bash
nm challenges/chall-04-checker | grep -E "bagian|verifikasi"
objdump -d -M intel challenges/chall-04-checker | grep -A 55 "<verifikasi_kunci>:"
```
Perhatikan instruksi perbandingan `cmp` terhadap nilai hex ASCII (`0x41` = `'A'`, `0x52` = `'R'`, dst.) untuk merekonstruksi kunci 10 karakter, lalu masukkan ke `./challenges/chall-04-checker` untuk mencetak **Flag 4**!

---

## 🚩 Bagian B — Mini-CTF Mandiri & Verifikasi Skor (Segmen 3 — 60 Menit)

Simpan seluruh **4 Flag** berformat `ARSINTEK{...}` ke dalam berkas:
```bash
~/lks-workspace/flags/modul5-lab01.txt
```

Lalu verifikasi jawaban Anda (25 poin per flag, total 100 poin):
```bash
chmod +x ./cek-re01.sh
./cek-re01.sh ~/lks-workspace/flags/modul5-lab01.txt
# atau mode interaktif:
./cek-re01.sh
```
