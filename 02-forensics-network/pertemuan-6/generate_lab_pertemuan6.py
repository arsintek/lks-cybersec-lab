#!/usr/bin/env python3
"""
Generator Artefak Lab Pertemuan 6 — Network & Log Forensics (LKS Cyber Security)
Membuat berkas praktik terpandu dan Mini-CTF N-01 s.d. N-05:
- capture_insiden.pcapng   (Lab 1: kredensial HTTP POST + ekspor arsip ZIP)
- auth.log                 (Lab 2A: brute-force SSH)
- access.log               (Lab 2B: SQLi/LFI & akses file sensitif)
- mini-ctf/N01_ftp_leak.pcapng
- mini-ctf/N02_dns_exfil.pcapng
- mini-ctf/N03_ssh_breach.log
- mini-ctf/N04_web_attack.log
- mini-ctf/N05_web01_db_password/ (config.php, index.php, uploads/)

Catatan Mentor:
Skrip ini hanya memakai pustaka standar Python 3 (tanpa Scapy/tshark) sehingga
bisa dijalankan dari terminal Kali Linux mana pun. Jalankan dari root repo:
    python3 02-forensics-network/pertemuan-6/generate_lab_pertemuan6.py
"""

from __future__ import annotations

import base64
import io
import socket
import struct
import zipfile
from datetime import datetime, timezone
from pathlib import Path

# ==============================================================================
# KONFIGURASI MENTOR
# ==============================================================================
SECRETS = {
    "lab1_http_user": "ardi_pegawai",
    "lab1_http_pass": "ArdiLks2026!",
    "lab1_flag": "ARSINTEK{http_post_pl41n_l4b1}",
    "ftp_user": "admin_lks",
    "ftp_pass": "R4h4s1a_J4r1ng4n!",
    "n01_flag": "ARSINTEK{ftp_pl41nt3xt_l34k}",
    "n02_flag": "ARSINTEK{dns_tunn3l_b64_exf1l}",
    "n03_attacker_ip": "203.0.113.77",
    "n03_accepted_time": "03:17:42",
    "n03_user": "svc_backup",
    "n04_flag": "ARSINTEK{d1r_tr4v3rs4l_sqli_200}",
    "n05_db_pass": "Sup3rDbP@ss",
}

OUTPUT_DIR = Path(__file__).resolve().parent

# Alamat MAC deterministik untuk paket Ethernet
MACS = {
    "192.168.56.101": "00:0c:29:aa:10:65",  # workstation korban/klien
    "192.168.56.50": "00:0c:29:bb:20:50",   # server portal/FTP
    "192.168.56.1": "00:50:56:c0:00:08",    # gateway/DNS resolver
    "203.0.113.53": "00:50:56:c0:00:09",    # DNS authoritative (exfil)
}

CLIENT_IP = "192.168.56.101"
SERVER_IP = "192.168.56.50"
RESOLVER_IP = "192.168.56.1"

FLAGS = {
    "FIN": 0x01,
    "SYN": 0x02,
    "RST": 0x04,
    "PSH": 0x08,
    "ACK": 0x10,
}


# ==============================================================================
# UTILITAS PAKET & PCAPNG (PUSTAKA STANDAR)
# ==============================================================================
def checksum(data: bytes) -> int:
    if len(data) % 2:
        data += b"\x00"
    total = 0
    for i in range(0, len(data), 2):
        total += (data[i] << 8) + data[i + 1]
    while total >> 16:
        total = (total & 0xFFFF) + (total >> 16)
    return (~total) & 0xFFFF


def mac_bytes(mac: str) -> bytes:
    return bytes(int(part, 16) for part in mac.split(":"))


def ip_bytes(ip: str) -> bytes:
    return socket.inet_aton(ip)


class PcapNg:
    """Penulis pcapng minimal (SHB + IDB + Enhanced Packet Blocks)."""

    def __init__(self) -> None:
        self.packets: list[tuple[float, bytes]] = []

    def add(self, ts: float, raw: bytes) -> None:
        self.packets.append((ts, raw))

    def write(self, path: Path) -> None:
        self.packets.sort(key=lambda item: item[0])
        out = io.BytesIO()

        # Section Header Block (SHB)
        shb = struct.pack("<III", 0x0A0D0D0A, 28, 0x1A2B3C4D)
        shb += struct.pack("<HHq", 1, 0, -1)
        shb += struct.pack("<I", 28)
        out.write(shb)

        # Interface Description Block (IDB): Ethernet, snaplen 65535
        idb = struct.pack("<IIHHI", 1, 20, 1, 0, 65535)
        idb += struct.pack("<I", 20)
        out.write(idb)

        for ts, raw in self.packets:
            sec = int(ts)
            usec = int(round((ts - sec) * 1_000_000))
            if usec >= 1_000_000:
                sec += 1
                usec -= 1_000_000
            timestamp = sec * 1_000_000 + usec
            padded = raw + (b"\x00" * ((4 - len(raw) % 4) % 4))
            block_len = 32 + len(padded)
            epb = struct.pack("<II", 6, block_len)
            epb += struct.pack(
                "<IIIII",
                0,
                (timestamp >> 32) & 0xFFFFFFFF,
                timestamp & 0xFFFFFFFF,
                len(raw),
                len(raw),
            )
            epb += padded
            epb += struct.pack("<I", block_len)
            out.write(epb)

        path.write_bytes(out.getvalue())


class Traffic:
    def __init__(self, start: datetime) -> None:
        self.pcap = PcapNg()
        self.ts = start.timestamp()
        self._ip_id = 1000

    def next_ip_id(self) -> int:
        self._ip_id = (self._ip_id + 1) & 0xFFFF
        return self._ip_id

    @staticmethod
    def _eth(src_ip: str, dst_ip: str, payload: bytes, proto: int, ts: float, ip_id: int) -> bytes:
        src = ip_bytes(src_ip)
        dst = ip_bytes(dst_ip)
        ip_header_wo = struct.pack(
            "!BBHHHBBH4s4s",
            0x45,
            0,
            20 + len(payload),
            ip_id,
            0x4000,
            64,
            proto,
            0,
            src,
            dst,
        )
        ip_csum = checksum(ip_header_wo)
        ip_header = struct.pack(
            "!BBHHHBBH4s4s",
            0x45,
            0,
            20 + len(payload),
            ip_id,
            0x4000,
            64,
            proto,
            ip_csum,
            src,
            dst,
        )
        eth = mac_bytes(MACS[dst_ip]) + mac_bytes(MACS[src_ip]) + struct.pack("!H", 0x0800)
        return eth + ip_header + payload

    def add_tcp(
        self,
        src_ip: str,
        dst_ip: str,
        sport: int,
        dport: int,
        seq: int,
        ack: int,
        flags: int,
        payload: bytes,
        ts: float,
        window: int = 64240,
    ) -> None:
        tcp_wo = struct.pack(
            "!HHIIBBHHH",
            sport,
            dport,
            seq & 0xFFFFFFFF,
            ack & 0xFFFFFFFF,
            5 << 4,
            flags,
            window,
            0,
            0,
        )
        pseudo = ip_bytes(src_ip) + ip_bytes(dst_ip) + struct.pack("!BBH", 0, 6, len(tcp_wo) + len(payload))
        tcp_csum = checksum(pseudo + tcp_wo + payload)
        tcp = struct.pack(
            "!HHIIBBHHH",
            sport,
            dport,
            seq & 0xFFFFFFFF,
            ack & 0xFFFFFFFF,
            5 << 4,
            flags,
            window,
            tcp_csum,
            0,
        ) + payload
        raw = self._eth(src_ip, dst_ip, tcp, 6, ts, self.next_ip_id())
        self.pcap.add(ts, raw)

    def add_udp(
        self,
        src_ip: str,
        dst_ip: str,
        sport: int,
        dport: int,
        payload: bytes,
        ts: float,
    ) -> None:
        length = 8 + len(payload)
        udp_wo = struct.pack("!HHHH", sport, dport, length, 0)
        pseudo = ip_bytes(src_ip) + ip_bytes(dst_ip) + struct.pack("!BBH", 0, 17, length)
        udp_csum = checksum(pseudo + udp_wo + payload) or 0xFFFF
        udp = struct.pack("!HHHH", sport, dport, length, udp_csum) + payload
        raw = self._eth(src_ip, dst_ip, udp, 17, ts, self.next_ip_id())
        self.pcap.add(ts, raw)


class TcpSession:
    def __init__(
        self,
        traffic: Traffic,
        ts: float,
        client_ip: str,
        client_port: int,
        server_ip: str,
        server_port: int,
        client_isn: int = 1000,
        server_isn: int = 5000,
    ) -> None:
        self.t = traffic
        self.ts = ts
        self.cip = client_ip
        self.cport = client_port
        self.sip = server_ip
        self.sport = server_port
        self.cseq = client_isn
        self.sseq = server_isn
        self.closed = False

    def wait(self, seconds: float) -> None:
        self.ts += seconds

    def _advance(self, ts: float | None) -> float:
        if ts is None:
            self.ts += 0.002
            return self.ts
        self.ts = ts
        return ts

    def _client(self, flags: int, payload: bytes = b"", ts: float | None = None) -> None:
        ts = self._advance(ts)
        self.t.add_tcp(self.cip, self.sip, self.cport, self.sport, self.cseq, self.sseq, flags, payload, ts)
        self.cseq += len(payload) + (1 if flags & FLAGS["SYN"] else 0) + (1 if flags & FLAGS["FIN"] else 0)

    def _server(self, flags: int, payload: bytes = b"", ts: float | None = None) -> None:
        ts = self._advance(ts)
        self.t.add_tcp(self.sip, self.cip, self.sport, self.cport, self.sseq, self.cseq, flags, payload, ts)
        self.sseq += len(payload) + (1 if flags & FLAGS["SYN"] else 0) + (1 if flags & FLAGS["FIN"] else 0)

    def handshake(self) -> "TcpSession":
        self._client(FLAGS["SYN"])
        self._server(FLAGS["SYN"] | FLAGS["ACK"])
        self._client(FLAGS["ACK"])
        return self

    def client_data(self, data: bytes, ts: float | None = None, max_segment: int = 1200) -> None:
        offset = 0
        while offset < len(data):
            chunk = data[offset : offset + max_segment]
            offset += len(chunk)
            self._client(FLAGS["PSH"] | FLAGS["ACK"], chunk, ts=ts if offset == len(chunk) else None)
            if offset == len(chunk):
                self.wait(0.01)
            self._server(FLAGS["ACK"])
        if not data:
            self._client(FLAGS["PSH"] | FLAGS["ACK"], b"", ts=ts)
            self._server(FLAGS["ACK"])

    def server_data(self, data: bytes, ts: float | None = None, max_segment: int = 1200) -> None:
        offset = 0
        while offset < len(data):
            chunk = data[offset : offset + max_segment]
            offset += len(chunk)
            self._server(FLAGS["PSH"] | FLAGS["ACK"], chunk, ts=ts if offset == len(chunk) else None)
            if offset == len(chunk):
                self.wait(0.01)
            self._client(FLAGS["ACK"])
        if not data:
            self._server(FLAGS["PSH"] | FLAGS["ACK"], b"", ts=ts)
            self._client(FLAGS["ACK"])

    def close(self, initiator: str = "client", ts: float | None = None) -> None:
        if self.closed:
            return
        self.closed = True
        if initiator == "client":
            self._client(FLAGS["FIN"] | FLAGS["ACK"], ts=ts)
            self._server(FLAGS["ACK"])
            self._server(FLAGS["FIN"] | FLAGS["ACK"])
            self._client(FLAGS["ACK"])
        else:
            self._server(FLAGS["FIN"] | FLAGS["ACK"], ts=ts)
            self._client(FLAGS["ACK"])
            self._client(FLAGS["FIN"] | FLAGS["ACK"])
            self._server(FLAGS["ACK"])


# ==============================================================================
# UTILITAS PROTOKOL APLIKASI
# ==============================================================================
def make_zip(filename: str, content: str) -> bytes:
    buf = io.BytesIO()
    info = zipfile.ZipInfo(filename, date_time=(2026, 12, 25, 9, 0, 0))
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = 0o600 << 16
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr(info, content.encode("utf-8"))
    return buf.getvalue()


def http_request(method: str, path: str, host: str, headers: dict[str, str] | None = None, body: bytes = b"") -> bytes:
    headers = dict(headers or {})
    headers.setdefault("Host", host)
    headers.setdefault("User-Agent", "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120.0 Safari/537.36")
    headers.setdefault("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8")
    headers.setdefault("Accept-Language", "id-ID,id;q=0.9,en;q=0.8")
    headers.setdefault("Connection", "keep-alive")
    if body:
        headers["Content-Length"] = str(len(body))
    head = f"{method} {path} HTTP/1.1\r\n" + "".join(f"{k}: {v}\r\n" for k, v in headers.items()) + "\r\n"
    return head.encode("utf-8") + body


def http_response(
    status: int,
    reason: str,
    body: bytes,
    content_type: str = "text/html; charset=UTF-8",
    extra_headers: dict[str, str] | None = None,
) -> bytes:
    headers = {
        "Server": "nginx/1.18.0",
        "Date": "Fri, 25 Dec 2026 02:00:00 GMT",
        "Content-Type": content_type,
        "Content-Length": str(len(body)),
        "Connection": "keep-alive",
    }
    if extra_headers:
        headers.update(extra_headers)
    head = f"HTTP/1.1 {status} {reason}\r\n" + "".join(f"{k}: {v}\r\n" for k, v in headers.items()) + "\r\n"
    return head.encode("utf-8") + body


def dns_name(name: str) -> bytes:
    return b"".join(bytes([len(label)]) + label.encode("ascii") for label in name.split(".")) + b"\x00"


def dns_query_packet(qid: int, name: str) -> bytes:
    header = struct.pack("!HHHHHH", qid, 0x0100, 1, 0, 0, 0)
    return header + dns_name(name) + struct.pack("!HH", 1, 1)


def dns_response_packet(qid: int, name: str, answer_ip: str | None = None) -> bytes:
    if answer_ip:
        flags = 0x8180
        header = struct.pack("!HHHHHH", qid, flags, 1, 1, 0, 0)
        answer = b"\xc0\x0c" + struct.pack("!HHIH", 1, 1, 300, 4) + ip_bytes(answer_ip)
        return header + dns_name(name) + struct.pack("!HH", 1, 1) + answer
    flags = 0x8183  # NXDOMAIN
    header = struct.pack("!HHHHHH", qid, flags, 1, 0, 0, 0)
    return header + dns_name(name) + struct.pack("!HH", 1, 1)


def add_dns_exchange(
    traffic: Traffic,
    ts: float,
    qid: int,
    name: str,
    answer_ip: str | None,
    client_port: int = 53000,
) -> float:
    traffic.add_udp(CLIENT_IP, RESOLVER_IP, client_port, 53, dns_query_packet(qid, name), ts)
    traffic.add_udp(RESOLVER_IP, CLIENT_IP, 53, client_port, dns_response_packet(qid, name, answer_ip), ts + 0.02)
    return ts + 0.05


# ==============================================================================
# LAB 1 — capture_insiden.pcapng
# ==============================================================================
def build_lab1(base_ts: float) -> None:
    traffic = Traffic(datetime.fromtimestamp(base_ts, tz=timezone.utc))
    ts = base_ts + 0.1

    # Resolusi DNS portal internal
    ts = add_dns_exchange(traffic, ts, 0x4A11, "portal.internal.arsintek.local", SERVER_IP, client_port=53110)

    session = TcpSession(traffic, ts + 0.1, CLIENT_IP, 49160, SERVER_IP, 80, 1000, 9000)
    session.handshake()
    session.wait(0.05)

    host = "portal.internal.arsintek.local"
    login_html = b"""<!DOCTYPE html>
<html><head><title>Portal Internal Arsintek</title></head>
<body>
<h1>Portal Internal Karyawan</h1>
<p>Silakan login menggunakan akun pegawai.</p>
<form method="POST" action="/login.php">
  <label>Username</label><input type="text" name="username">
  <label>Password</label><input type="password" name="password">
  <button type="submit">Masuk</button>
</form>
</body></html>
"""
    session.client_data(http_request("GET", "/", host))
    session.wait(0.05)
    session.server_data(http_response(200, "OK", login_html))

    session.wait(0.08)
    creds = f"username={SECRETS['lab1_http_user']}&password={SECRETS['lab1_http_pass']}".encode("utf-8")
    session.client_data(
        http_request(
            "POST",
            "/login.php",
            host,
            headers={"Content-Type": "application/x-www-form-urlencoded", "Referer": f"http://{host}/"},
            body=creds,
        )
    )
    session.wait(0.06)
    session.server_data(
        http_response(
            302,
            "Found",
            b"",
            extra_headers={"Location": "/dashboard.php", "Set-Cookie": "PHPSESSID=lks2026internal; Path=/"},
        )
    )

    session.wait(0.08)
    dashboard = b"""<!DOCTYPE html>
<html><head><title>Dashboard</title></head>
<body>
<h1>Selamat datang, ardi_pegawai</h1>
<p>Arsip cadangan terbaru: <a href="/unduhan/arsip_rahasia.zip">arsip_rahasia.zip</a></p>
</body></html>
"""
    session.client_data(
        http_request("GET", "/dashboard.php", host, headers={"Cookie": "PHPSESSID=lks2026internal"})
    )
    session.wait(0.05)
    session.server_data(http_response(200, "OK", dashboard))

    session.wait(0.10)
    zip_body = make_zip(
        "catatan_rahasia.txt",
        "Laporan Internal — Jangan Disebarkan\n"
        "Kredensial portal telah bocor melalui HTTP tanpa TLS.\n"
        f"Flag Lab 1: {SECRETS['lab1_flag']}\n",
    )
    session.client_data(http_request("GET", "/unduhan/arsip_rahasia.zip", host))
    session.wait(0.05)
    session.server_data(
        http_response(
            200,
            "OK",
            zip_body,
            content_type="application/zip",
            extra_headers={"Content-Disposition": 'attachment; filename="arsip_rahasia.zip"'},
        )
    )
    session.wait(0.05)
    session.close("client")
    traffic.pcap.write(OUTPUT_DIR / "capture_insiden.pcapng")


# ==============================================================================
# LAB 2 — auth.log & access.log
# ==============================================================================
def fmt_ts(month: str, day: int, hh: int, mm: int, ss: int) -> str:
    return f"{month} {day:02d} {hh:02d}:{mm:02d}:{ss:02d}"


def build_lab2_logs() -> None:
    auth_lines: list[str] = []
    auth_lines.append(f"{fmt_ts('Dec', 25, 8, 50, 1)} srv-portal CRON[1801]: pam_unix(cron:session): session opened for user root(uid=0)")
    auth_lines.append(f"{fmt_ts('Dec', 25, 8, 50, 1)} srv-portal CRON[1801]: pam_unix(cron:session): session closed for user root")
    auth_lines.append(f"{fmt_ts('Dec', 25, 8, 55, 12)} srv-portal sshd[1902]: Failed password for invalid user test from 198.51.100.23 port 40112 ssh2")
    auth_lines.append(f"{fmt_ts('Dec', 25, 8, 55, 20)} srv-portal sshd[1903]: Failed password for invalid user test from 198.51.100.23 port 40118 ssh2")
    auth_lines.append(f"{fmt_ts('Dec', 25, 8, 59, 14)} srv-portal sshd[2010]: Accepted publickey for admin_it from 192.168.56.10 port 50110 ssh2")

    # 24 percobaan gagal dari penyerang (10.10.10.25)
    start = datetime(2026, 12, 25, 9, 2, 11)
    for i in range(24):
        t = start.timestamp() + i * 7
        dt = datetime.fromtimestamp(t)
        user_part = "root" if i % 3 else "invalid user admin"
        auth_lines.append(
            f"{fmt_ts('Dec', 25, dt.hour, dt.minute, dt.second)} srv-portal sshd[{2100 + i}]: "
            f"Failed password for {user_part} from 10.10.10.25 port {44001 + i} ssh2"
        )

    auth_lines.append(f"{fmt_ts('Dec', 25, 9, 14, 5)} srv-portal sshd[2401]: Accepted password for operator from 10.10.10.25 port 51422 ssh2")
    auth_lines.append(f"{fmt_ts('Dec', 25, 9, 14, 5)} srv-portal sshd[2401]: pam_unix(sshd:session): session opened for user operator(uid=1002)")
    auth_lines.append(f"{fmt_ts('Dec', 25, 9, 14, 40)} srv-portal sudo: operator : TTY=pts/1 ; PWD=/home/operator ; USER=root ; COMMAND=/bin/cat /var/backups/config.tar.gz")
    auth_lines.append(f"{fmt_ts('Dec', 25, 9, 20, 1)} srv-portal CRON[2500]: pam_unix(cron:session): session opened for user root(uid=0)")
    auth_lines.append(f"{fmt_ts('Dec', 25, 9, 20, 1)} srv-portal CRON[2500]: pam_unix(cron:session): session closed for user root")
    (OUTPUT_DIR / "auth.log").write_text("\n".join(auth_lines) + "\n", encoding="utf-8")

    normal = [
        '192.168.56.10 - - [25/Dec/2026:08:01:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:08:02:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:08:03:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:08:03:25 +0700] "GET /assets/style.css HTTP/1.1" 200 1024 "-" "Mozilla/5.0"',
        '192.168.56.13 - - [25/Dec/2026:08:04:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.14 - - [25/Dec/2026:08:05:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.15 - - [25/Dec/2026:08:06:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.10 - - [25/Dec/2026:08:07:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:08:08:12 +0700] "GET /assets/style.css HTTP/1.1" 200 1024 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:08:09:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.13 - - [25/Dec/2026:08:10:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
    ]
    attack = [
        '192.168.56.99 - - [25/Dec/2026:09:10:02 +0700] "GET /index.php?id=1 HTTP/1.1" 200 2048 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:10:08 +0700] "GET /index.php?id=1%27 HTTP/1.1" 500 512 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:10:15 +0700] "GET /index.php?id=1%27%20OR%201=1-- HTTP/1.1" 200 2048 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:10:24 +0700] "GET /index.php?id=1%20UNION%20SELECT%20username,password%20FROM%20users-- HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:10:41 +0700] "GET /index.php?id=1%20AND%20SLEEP(5)-- HTTP/1.1" 200 2048 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:11:03 +0700] "GET /download.php?file=../../../../etc/passwd HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:11:10 +0700] "GET /admin/config.php HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:11:18 +0700] "GET /admin/backup.sql HTTP/1.1" 200 88421 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:11:26 +0700] "GET /backup/db.sql HTTP/1.1" 404 162 "-" "sqlmap/1.8"',
        '192.168.56.99 - - [25/Dec/2026:09:11:40 +0700] "GET /flag.php HTTP/1.1" 404 162 "-" "sqlmap/1.8"',
    ]
    more_normal = normal[2:].copy()
    # Selipkan lalu lintas normal setelah serangan
    after_normal = [
        '192.168.56.10 - - [25/Dec/2026:09:12:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:09:13:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:09:14:12 +0700] "GET /assets/style.css HTTP/1.1" 200 1024 "-" "Mozilla/5.0"',
        '192.168.56.13 - - [25/Dec/2026:09:15:12 +0700] "GET /index.php HTTP/1.1" 200 2048 "-" "Mozilla/5.0"',
    ]
    lines = normal[:8] + attack + more_normal + after_normal
    (OUTPUT_DIR / "access.log").write_text("\n".join(lines) + "\n", encoding="utf-8")


# ==============================================================================
# MINI-CTF N-01 — N01_ftp_leak.pcapng
# ==============================================================================
def build_n01(base_ts: float) -> None:
    traffic = Traffic(datetime.fromtimestamp(base_ts, tz=timezone.utc))
    ts = base_ts + 0.1
    ts = add_dns_exchange(traffic, ts, 0x77A1, "ftp.arsintek.local", SERVER_IP, client_port=53210)

    ctrl = TcpSession(traffic, ts + 0.1, CLIENT_IP, 49200, SERVER_IP, 21, 2000, 7000)
    ctrl.handshake()
    ctrl.wait(0.05)
    ctrl.server_data(b"220 (vsFTPd 3.0.5)\r\n")
    ctrl.wait(0.05)
    ctrl.client_data(f"USER {SECRETS['ftp_user']}\r\n".encode())
    ctrl.wait(0.04)
    ctrl.server_data(b"331 Please specify the password.\r\n")
    ctrl.wait(0.05)
    ctrl.client_data(f"PASS {SECRETS['ftp_pass']}\r\n".encode())
    ctrl.wait(0.05)
    ctrl.server_data(b"230 Login successful.\r\n")
    ctrl.wait(0.04)
    ctrl.client_data(b"TYPE I\r\n")
    ctrl.wait(0.03)
    ctrl.server_data(b"200 Switching to Binary mode.\r\n")
    ctrl.wait(0.05)
    ctrl.client_data(b"PASV\r\n")
    ctrl.wait(0.04)
    ctrl.server_data(b"227 Entering Passive Mode (192,168,56,50,195,80).\r\n")
    ctrl.wait(0.05)

    # Koneksi data pasif menuju port 50000 (195*256 + 80)
    data = TcpSession(traffic, ctrl.ts + 0.02, CLIENT_IP, 49201, SERVER_IP, 50000, 3000, 8000)
    data.handshake()
    data.wait(0.05)

    ctrl.ts = max(ctrl.ts, data.ts) + 0.05
    ctrl.client_data(b"RETR backup_admin.zip\r\n")
    ctrl.wait(0.05)

    zip_body = make_zip(
        "flag_n01.txt",
        "Cadangan admin berhasil diunduh lewat FTP tanpa enkripsi.\n"
        f"{SECRETS['n01_flag']}\n",
    )
    ctrl.server_data(f"150 Opening BINARY mode data connection for backup_admin.zip ({len(zip_body)} bytes).\r\n".encode())
    ctrl.wait(0.05)

    data.ts = ctrl.ts + 0.02
    data.server_data(zip_body)
    data.wait(0.05)
    data.close("server")

    ctrl.ts = max(ctrl.ts, data.ts) + 0.08
    ctrl.server_data(b"226 Transfer complete.\r\n")
    ctrl.wait(0.06)
    ctrl.client_data(b"QUIT\r\n")
    ctrl.wait(0.03)
    ctrl.server_data(b"221 Goodbye.\r\n")
    ctrl.wait(0.03)
    ctrl.close("client")
    traffic.pcap.write(OUTPUT_DIR / "mini-ctf" / "N01_ftp_leak.pcapng")


# ==============================================================================
# MINI-CTF N-02 — N02_dns_exfil.pcapng
# ==============================================================================
def build_n02(base_ts: float) -> None:
    traffic = Traffic(datetime.fromtimestamp(base_ts, tz=timezone.utc))
    ts = base_ts + 0.1

    # Trafik DNS normal sebagai noise
    normal_queries = [
        ("portal.arsintek.local", "192.168.56.50"),
        ("mail.arsintek.local", "192.168.56.25"),
        ("cdn.arsintek.local", "192.168.56.30"),
        ("portal.arsintek.local", "192.168.56.50"),
        ("mail.arsintek.local", "192.168.56.25"),
    ]
    for i, (name, answer) in enumerate(normal_queries):
        ts = add_dns_exchange(traffic, ts, 0x1000 + i, name, answer, client_port=53300 + i)
        ts += 0.4

    encoded = base64.b64encode(SECRETS["n02_flag"].encode("utf-8")).decode("ascii").rstrip("=")
    assert "+" not in encoded and "/" not in encoded, "Base64 flag tidak aman untuk label DNS"
    chunks = [encoded[i : i + 10] for i in range(0, len(encoded), 10)]

    for i, chunk in enumerate(chunks, start=1):
        qname = f"{chunk}.p{i}.exfil.arsintek.local"
        ts = add_dns_exchange(traffic, ts, 0x2000 + i, qname, "203.0.113.53", client_port=53400 + i)
        ts += 0.25

    # Trafik normal setelah exfil
    ts = add_dns_exchange(traffic, ts + 0.5, 0x1099, "portal.arsintek.local", "192.168.56.50", client_port=53399)
    traffic.pcap.write(OUTPUT_DIR / "mini-ctf" / "N02_dns_exfil.pcapng")


# ==============================================================================
# MINI-CTF N-03 — N03_ssh_breach.log
# ==============================================================================
def build_n03() -> None:
    lines: list[str] = []
    attacker_ip = SECRETS["n03_attacker_ip"]
    users = ["root", "admin", "oracle", "ubuntu", "postgres", "invalid user test"]

    # 128 percobaan gagal dari IP penyerang utama
    start = datetime(2026, 12, 25, 2, 40, 5)
    for i in range(128):
        dt = datetime.fromtimestamp(start.timestamp() + i * 14)
        user = users[i % len(users)]
        lines.append(
            f"{fmt_ts('Dec', 25, dt.hour, dt.minute, dt.second)} srv-backup sshd[{3000 + i}]: "
            f"Failed password for {user} from {attacker_ip} port {40000 + (i * 3) % 20000} ssh2"
        )

    # Noise brute-force dari IP lain
    for i in range(14):
        dt = datetime.fromtimestamp(datetime(2026, 12, 25, 2, 5, 10).timestamp() + i * 22)
        lines.append(
            f"{fmt_ts('Dec', 25, dt.hour, dt.minute, dt.second)} srv-backup sshd[{3300 + i}]: "
            f"Failed password for invalid user admin from 198.51.100.44 port {45000 + i} ssh2"
        )
    for i in range(5):
        dt = datetime.fromtimestamp(datetime(2026, 12, 25, 2, 25, 20).timestamp() + i * 19)
        lines.append(
            f"{fmt_ts('Dec', 25, dt.hour, dt.minute, dt.second)} srv-backup sshd[{3400 + i}]: "
            f"Failed password for invalid user root from 192.0.2.25 port {46000 + i} ssh2"
        )

    # Login berhasil oleh penyerang
    hh, mm, ss = (int(x) for x in SECRETS["n03_accepted_time"].split(":"))
    lines.append(f"{fmt_ts('Dec', 25, hh, mm, ss)} srv-backup sshd[3601]: Accepted password for {SECRETS['n03_user']} from {attacker_ip} port 51234 ssh2")
    lines.append(f"{fmt_ts('Dec', 25, hh, mm, ss)} srv-backup sshd[3601]: pam_unix(sshd:session): session opened for user {SECRETS['n03_user']}(uid=1005)")
    lines.append(f"{fmt_ts('Dec', 25, hh, mm + 1, 5)} srv-backup sudo: {SECRETS['n03_user']} : TTY=pts/0 ; PWD=/home/{SECRETS['n03_user']} ; USER=root ; COMMAND=/usr/bin/tar czf /root/backup.tar.gz /var/www")
    lines.append(f"{fmt_ts('Dec', 25, 8, 1, 10)} srv-backup sshd[3800]: Accepted publickey for backup_admin from 192.168.56.10 port 50112 ssh2")
    lines.append(f"{fmt_ts('Dec', 25, 8, 1, 10)} srv-backup sshd[3800]: pam_unix(sshd:session): session opened for user backup_admin(uid=1001)")

    lines.sort(key=lambda line: datetime.strptime("2026 " + line[:15], "%Y %b %d %H:%M:%S"))
    (OUTPUT_DIR / "mini-ctf" / "N03_ssh_breach.log").write_text("\n".join(lines) + "\n", encoding="utf-8")


# ==============================================================================
# MINI-CTF N-04 — N04_web_attack.log
# ==============================================================================
def build_n04() -> None:
    normal = [
        '192.168.56.10 - - [25/Dec/2026:10:01:05 +0700] "GET / HTTP/1.1" 200 5120 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:10:01:18 +0700] "GET /products.php HTTP/1.1" 200 8120 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:10:01:31 +0700] "GET /assets/app.js HTTP/1.1" 200 20480 "-" "Mozilla/5.0"',
        '192.168.56.10 - - [25/Dec/2026:10:02:02 +0700] "GET /product.php?id=2 HTTP/1.1" 200 4120 "-" "Mozilla/5.0"',
        '192.168.56.13 - - [25/Dec/2026:10:02:20 +0700] "GET /products.php HTTP/1.1" 200 8120 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:10:03:01 +0700] "GET /product.php?id=5 HTTP/1.1" 200 4096 "-" "Mozilla/5.0"',
    ]
    attacker_ip = "172.16.10.44"
    attack = [
        f'{attacker_ip} - - [25/Dec/2026:10:10:02 +0700] "GET /product.php?id=1 HTTP/1.1" 200 4096 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:10:09 +0700] "GET /product.php?id=1%27 HTTP/1.1" 500 512 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:10:16 +0700] "GET /product.php?id=1%27%20UNION%20SELECT%20NULL,username,password%20FROM%20users-- HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:10:25 +0700] "GET /product.php?id=1%20AND%201=2 HTTP/1.1" 200 612 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:10:32 +0700] "GET /product.php?id=1%20AND%20SLEEP(5)-- HTTP/1.1" 200 612 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:11:04 +0700] "GET /download.php?file=../../../../etc/passwd HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:11:12 +0700] "GET /download.php?file=../../../../etc/shadow HTTP/1.1" 403 162 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:11:20 +0700] "GET /admin/flag.php HTTP/1.1" 404 162 "-" "sqlmap/1.8"',
        f'{attacker_ip} - - [25/Dec/2026:10:11:33 +0700] "GET /download.php?file=../../../../etc/passwd&token={SECRETS["n04_flag"]} HTTP/1.1" 200 4820 "-" "sqlmap/1.8"',
    ]
    after = [
        '192.168.56.10 - - [25/Dec/2026:10:12:05 +0700] "GET / HTTP/1.1" 200 5120 "-" "Mozilla/5.0"',
        '192.168.56.12 - - [25/Dec/2026:10:12:40 +0700] "GET /product.php?id=3 HTTP/1.1" 200 4110 "-" "Mozilla/5.0"',
        '192.168.56.13 - - [25/Dec/2026:10:13:11 +0700] "GET /products.php HTTP/1.1" 200 8120 "-" "Mozilla/5.0"',
        '192.168.56.11 - - [25/Dec/2026:10:13:52 +0700] "GET /assets/app.js HTTP/1.1" 200 20480 "-" "Mozilla/5.0"',
    ]
    lines = normal + attack + after
    (OUTPUT_DIR / "mini-ctf" / "N04_web_attack.log").write_text("\n".join(lines) + "\n", encoding="utf-8")


# ==============================================================================
# MINI-CTF N-05 (BONUS) — N05_web01_db_password/
# ==============================================================================
def build_n05() -> None:
    challenge_dir = OUTPUT_DIR / "mini-ctf" / "N05_web01_db_password"
    uploads_dir = challenge_dir / "uploads"
    uploads_dir.mkdir(parents=True, exist_ok=True)
    (uploads_dir / ".gitkeep").write_text("", encoding="utf-8")

    config_php = f"""<?php
$db_host = 'localhost';
$db_user = 'webapp';
$db_pass = '{SECRETS['n05_db_pass']}';
$db_name = 'shop';
?>
"""
    (challenge_dir / "config.php").write_text(config_php, encoding="utf-8")

    index_php = """<?php
// Halaman utama aplikasi toko internal web01
require __DIR__ . '/config.php';

$conn = @mysqli_connect($db_host, $db_user, $db_pass, $db_name);
if (!$conn) {
    http_response_code(500);
    die('Koneksi database gagal.');
}

$result = mysqli_query($conn, 'SELECT id, nama, harga FROM produk LIMIT 10');
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <title>Toko Internal web01</title>
</head>
<body>
  <h1>Toko Internal web01</h1>
  <p>Halaman utama aplikasi toko.</p>
</body>
</html>
"""
    (challenge_dir / "index.php").write_text(index_php, encoding="utf-8")

    briefing = """# 🖥️ Briefing Misi N-05 (Bonus) — Cari Password Database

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
"""
    (OUTPUT_DIR / "mini-ctf" / "BRIEFING-N05.md").write_text(briefing, encoding="utf-8")


# ==============================================================================
# MAIN
# ==============================================================================
def main() -> None:
    (OUTPUT_DIR / "mini-ctf").mkdir(parents=True, exist_ok=True)
    base = datetime(2026, 12, 25, 2, 0, 0, tzinfo=timezone.utc).timestamp()
    build_lab1(base)
    build_lab2_logs()
    build_n01(base + 3600)
    build_n02(base + 7200)
    build_n03()
    build_n04()
    build_n05()
    print(f"[OK] Artefak lab Pertemuan 6 berhasil dibuat di: {OUTPUT_DIR.resolve()}")
    for rel in [
        "capture_insiden.pcapng",
        "auth.log",
        "access.log",
        "mini-ctf/N01_ftp_leak.pcapng",
        "mini-ctf/N02_dns_exfil.pcapng",
        "mini-ctf/N03_ssh_breach.log",
        "mini-ctf/N04_web_attack.log",
        "mini-ctf/N05_web01_db_password/config.php",
        "mini-ctf/N05_web01_db_password/index.php",
        "mini-ctf/BRIEFING-N05.md",
    ]:
        p = OUTPUT_DIR / rel
        print(f"     - {rel} ({p.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
