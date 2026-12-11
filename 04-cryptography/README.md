# 🔐 Modul 4: Cryptography Dasar (Bobot 15%)

Modul 4 adalah kategori **Jeopardy-Style CTF** (bobot **15%**, umumnya 4–5 soal level *Easy–Medium* pada hari-H LKS Cyber Security).

Seluruh tantangan pada modul ini dirancang **ramah untuk latihan di PC (Kali Linux) maupun HP Android** menggunakan browser (**CyberChef**, **dCode**, **CrackStation**) dan **Termux** (`python3`, `openssl`).

---

## 📂 Daftar Lab Praktik Modul 4 (Selaras Silabus Sesi 11–12)

| Lab | Folder | Fokus Materi & Kisi-Kisi | Perkakas Utama |
| :---: | :--- | :--- | :--- |
| **01** | [`01-encoding-classical/`](./01-encoding-classical/README.md) | Multi-layer *encoding* (Hex/Base32/Base64), Caesar, Vigenere, Atbash, & Single-Byte XOR | `python3`, `base64`, `xxd`, CyberChef, dCode |
| **02** | [`02-hashing-openssl-rsa/`](./02-hashing-openssl-rsa/README.md) | Identifikasi & audit *weak hash* (MD5/SHA-256), enkripsi AES **OpenSSL**, & kelemahan dasar **RSA** (`n` kecil & `e=3`) | `openssl`, `sha256sum`, `python3`, CrackStation |

---

## 🧭 Peta Cepat Identifikasi Jenis Sandi / *Encoding*

| Ciri Teks / Ciphertext | Kemungkinan Jenis | Langkah Awal |
| :--- | :--- | :--- |
| Karakter `A–Z a–z 0–9 + /` diakhiri `=` | **Base64** | `echo "..." \| base64 -d` atau CyberChef *From Base64* |
| Hanya huruf besar `A–Z` dan angka `2–7` + `=` | **Base32** | `echo "..." \| base32 -d` atau CyberChef *From Base32* |
| Hanya karakter `0–9` dan `a–f` (panjang genap) | **Hexadecimal** atau **Hash** | Cek panjang: 32 hex = MD5, 40 = SHA-1, 64 = SHA-256; selain itu coba `xxd -r -p` |
| Struktur mirip `HYZPUALR{...}` (huruf tetap huruf) | **Classical Cipher** (Caesar/Atbash/Vigenere) | Coba ROT/Caesar (1–25), Atbash, atau Vigenere dengan kata kunci di soal |
| Diawali `Salted__` (Base64 `U2FsdGVkX1...`) | **OpenSSL Symmetric (AES)** | Dekripsi dengan `openssl enc -aes-256-cbc -pbkdf2 -d ...` |
| Berisi bilangan besar `n`, `e`, `c` | **RSA** | Cek apakah `n` kecil (bisa difaktorkan) atau `e=3` dengan `m^3 < n` (akar kubik) |

> **Referensi:** [Resources & Online Tools (CyberChef, dCode, CrackStation)](../resources/README.md)
