#!/usr/bin/env python3
"""
Generator Artefak Lab Pertemuan 5 — File Forensics (LKS Cyber Security)
Membuat struktur folder dan berkas latihan untuk:
- Lab 1: Identifikasi Magic Bytes & Analisis Metadata
- Lab 2: Ekstraksi Strings & Steganography Dasar
- Lab 3: File Carving (Appended Archive)
- Mini-CTF: F-01 s.d. F-04

Catatan Mentor:
Ganti seluruh nilai placeholder pada bagian KONFIGURASI (format flag repo:
ARSINTEK{...}) sebelum menjalankan skrip dan mengunggah folder hasil ke
repositori lab. Skrip dapat dijalankan dari direktori mana saja dan akan
membuat subfolder artefak di folder yang sama dengan skrip ini.
"""

import base64
import os
import shutil
import struct
import subprocess
import zlib
import zipfile
from pathlib import Path

# ==============================================================================
# KONFIGURASI MENTOR (Isi dengan nilai latihan Anda sebelum eksekusi)
# ==============================================================================
SECRETS = {
    "lab1_passphrase": "lab01_secret",
    "lab2_base64_msg": "lab02_secret",
    "lab2_steg_msg": "lab02_steg_secret",
    "lab3_carved_text": "lab03_carved_secret",
    "f01_flag": "70e53bd3-2ffa-40af-a425-59906e4781d8",
    "f02_flag": "23bb71fc-b3ef-4864-b096-6700a7db9e86",
    "f03_flag": "0fa1b4c0-8f84-49e0-84c7-56a8dd84b01a",
    "f04_flag": "7de1703c-f4ef-441a-a6e1-71994f351f48",
}

OUTPUT_DIR = Path(__file__).resolve().parent


def make_minimal_png(width: int = 16, height: int = 16) -> bytes:
    """Membuat berkas PNG valid minimal tanpa dependensi eksternal."""
    def chunk(chunk_type: bytes, data: bytes) -> bytes:
        c = chunk_type + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    signature = b"\x89PNG\r\n\x1a\n"
    ihdr = chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    raw_scanlines = b"".join(b"\x00" + (b"\x1e\x90\xff" * width) for _ in range(height))
    idat = chunk(b"IDAT", zlib.compress(raw_scanlines))
    iend = chunk(b"IEND", b"")
    return signature + ihdr + idat + iend


def make_minimal_jpeg(comment: str = "") -> bytes:
    """Membuat berkas JPEG minimal valid dengan opsional segmen COM (Comment)."""
    soi = b"\xff\xd8"
    app0 = b"\xff\xe0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00"
    com_seg = b""
    if comment:
        com_bytes = comment.encode("utf-8")
        com_seg = b"\xff\xfe" + struct.pack(">H", len(com_bytes) + 2) + com_bytes
    # Minimal SOF0, DHT, SOS, EOI stub agar dikenali oleh 'file' dan 'exiftool'
    dqt = b"\xff\xdb\x00\x43\x00" + (b"\x08" * 64)
    sof0 = b"\xff\xc0\x00\x0b\x08\x00\x01\x00\x01\x01\x01\x11\x00"
    sos = b"\xff\xda\x00\x08\x01\x01\x00\x00\x3f\x00\xd2\xcf\x20"
    eoi = b"\xff\xd9"
    return soi + app0 + com_seg + dqt + sof0 + sos + eoi


def make_zip_bytes(filename: str, content: str) -> bytes:
    """Membuat arsip ZIP di memori."""
    import io
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr(filename, content.encode("utf-8"))
    return buf.getvalue()


def try_steghide_embed(cover_jpg: Path, secret_text: str, passphrase: str) -> bool:
    """Menyematkan pesan via steghide jika tersedia di sistem (mis. Kali Linux)."""
    if not shutil.which("steghide"):
        return False
    tmp_txt = cover_jpg.with_suffix(".tmp.txt")
    tmp_txt.write_text(secret_text, encoding="utf-8")
    try:
        subprocess.run(
            ["steghide", "embed", "-cf", str(cover_jpg), "-ef", str(tmp_txt), "-p", passphrase, "-f"],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        return True
    except subprocess.CalledProcessError:
        return False
    finally:
        if tmp_txt.exists():
            tmp_txt.unlink()


def build_labs(base_dir: Path) -> None:
    lab1 = base_dir / "lab-01-metadata"
    lab2 = base_dir / "lab-02-strings-steg"
    lab3 = base_dir / "lab-03-carving"
    ctf = base_dir / "mini-ctf"

    for d in (lab1, lab2, lab3, ctf):
        d.mkdir(parents=True, exist_ok=True)

    # --- Lab 1: Ekstensi Palsu & Metadata ---
    # File PNG disamarkan sebagai .pdf untuk melatih perintah 'file'
    (lab1 / "dokumen_rahasia.pdf").write_bytes(make_minimal_png())
    # File JPEG dengan komentar metadata berisi passphrase
    (lab1 / "foto_bukti.jpg").write_bytes(
        make_minimal_jpeg(comment=f"Passphrase: {SECRETS['lab1_passphrase']}")
    )

    # --- Lab 2: Strings & Steganography ---
    encoded = base64.b64encode(SECRETS["lab2_base64_msg"].encode("utf-8")).decode("ascii")
    noise = os.urandom(512) + f"\nDEBUG_TOKEN={encoded}\n".encode("utf-8") + os.urandom(256)
    (lab2 / "binary_log.bin").write_bytes(noise)

    steg_jpg = lab2 / "pesan_gambar.jpg"
    steg_jpg.write_bytes(make_minimal_jpeg(comment="Analisis steganografi dasar"))
    if try_steghide_embed(steg_jpg, SECRETS["lab2_steg_msg"], SECRETS["lab1_passphrase"]):
        print(f"[OK] Payload steghide disematkan ke: {steg_jpg}")
    else:
        print(
            f"[WARN] steghide tidak tersedia atau menolak cover JPEG minimal: {steg_jpg}. "
            "Gunakan gambar JPEG asli di Kali Linux."
        )
        # Fallback catatan jika dijalankan tanpa steghide / cover JPEG tidak kompatibel
        (lab2 / "README_STEGHIDE.txt").write_text(
            "Jalankan 'steghide embed' di Kali Linux dengan cover JPEG asli untuk "
            "menyisipkan payload ke pesan_gambar.jpg.\n",
            encoding="utf-8",
        )

    # --- Lab 3: File Carving (Appended ZIP setelah EOI JPEG) ---
    carved_zip = make_zip_bytes("catatan_tersembunyi.txt", SECRETS["lab3_carved_text"])
    (lab3 / "arsip_gambar.jpg").write_bytes(make_minimal_jpeg() + carved_zip)

    # --- Mini-CTF: F-01 s.d. F-04 ---
    (ctf / "F01_metadata_bocor.jpg").write_bytes(
        make_minimal_jpeg(comment=f"AuthorNote: {SECRETS['f01_flag']}")
    )
    (ctf / "F02_ekstensi_palsu.txt").write_bytes(
        make_zip_bytes("flag_f02.txt", SECRETS["f02_flag"])
    )
    f03_jpg = ctf / "F03_rahasia_piksel.jpg"
    f03_jpg.write_bytes(make_minimal_jpeg(comment="F03_Target"))
    if try_steghide_embed(f03_jpg, SECRETS["f03_flag"], SECRETS["lab1_passphrase"]):
        print(f"[OK] Payload steghide disematkan ke: {f03_jpg}")
    else:
        print(
            f"[WARN] steghide tidak tersedia atau menolak cover JPEG minimal: {f03_jpg}. "
            "Gunakan gambar JPEG asli di Kali Linux."
        )

    (ctf / "F04_file_dalam_file.png").write_bytes(
        make_minimal_png() + make_zip_bytes("flag_f04.txt", SECRETS["f04_flag"])
    )


if __name__ == "__main__":
    build_labs(OUTPUT_DIR)
    print(f"[OK] Artefak lab Pertemuan 5 berhasil dibuat di: {OUTPUT_DIR.resolve()}")
