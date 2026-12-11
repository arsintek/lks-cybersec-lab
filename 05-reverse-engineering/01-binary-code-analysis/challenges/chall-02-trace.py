#!/usr/bin/env python3
"""
Tantangan 2: Paper Reverse Engineering (Python)
Baca alur transformasi fungsi periksa_flag() di bawah ini, lalu balikkan
prosesnya (secara manual di kertas atau dengan skrip Python) untuk
menemukan teks asli yang menghasilkan TARGET!
"""

TARGET = [128, 117, 100, 102, 113, 100, 111, 98, 113, 114, 107, 119, 124, 115, 98, 104, 102, 100, 117, 119, 98, 104, 117, 98, 117, 104, 115, 100, 115, 126, 78, 72, 87, 81, 76, 86, 85, 68]


def periksa_flag(teks: str) -> bool:
    dibalik = teks[::-1]
    hasil = []
    for huruf in dibalik:
        hasil.append(ord(huruf) + 3)
    return hasil == TARGET


if __name__ == "__main__":
    masukan = input("Masukkan kandidat Flag 2: ").strip()
    if periksa_flag(masukan):
        print("[OK] BENAR! Anda berhasil merekonstruksi algoritma Python ini.")
    else:
        print("[GAGAL] Belum cocok. Lacak balik operasi [::-1] dan (+ 3) pada TARGET!")
