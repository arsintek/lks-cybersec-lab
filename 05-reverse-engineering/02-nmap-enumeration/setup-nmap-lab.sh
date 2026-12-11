#!/bin/bash

# ==========================================================
# Skrip Setup Lab Modul 5 (02): Service Enumeration (Nmap)
# Menjalankan 4 layanan simulasi aman khusus di 127.0.0.1
# Author  : Agung Ribowo, S.Kom., M.Kom. (PT Arsindo Solusi Teknologi)
# Repo    : https://github.com/arsintek/lks-cybersec-lab
# ==========================================================

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

STATE_DIR="/tmp/lks-nmap-lab"
PID_FILE="${STATE_DIR}/lab.pid"

[ -t 1 ] && clear 2>/dev/null || true
echo -e "${CYAN}==========================================================${NC}"
echo -e "${CYAN}   SETUP LAB 02 MODUL 5 - NMAP SERVICE ENUMERATION        ${NC}"
echo -e "${CYAN}==========================================================${NC}"
echo ""

if ! command -v python3 >/dev/null 2>&1; then
    echo -e "${RED}[ERROR] python3 tidak ditemukan.${NC}"
    exit 1
fi

# Hentikan instance sebelumnya jika ada (idempoten)
if [ -f "$PID_FILE" ]; then
    OLD_PID="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$OLD_PID" ]; then
        kill "$OLD_PID" >/dev/null 2>&1 || true
    fi
fi
rm -rf "$STATE_DIR"
mkdir -p "$STATE_DIR"

cat > "${STATE_DIR}/mock_services.py" <<'EOF'
#!/usr/bin/env python3
"""4 lightweight read-only localhost services for Nmap enumeration practice."""
import http.server
import socket
import threading


def run_banner_server(port: int, banner: bytes):
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", port))
    srv.listen(16)
    while True:
        conn, _ = srv.accept()
        try:
            conn.settimeout(1.5)
            conn.sendall(banner)
            try:
                conn.recv(256)
            except OSError:
                pass
        except OSError:
            pass
        finally:
            conn.close()


class EnumHTTPHandler(http.server.BaseHTTPRequestHandler):
    server_version = "ArsintekHTTP/2.7"
    sys_version = "(LKS-Enum-Lab)"

    def log_message(self, fmt, *args):
        return

    def do_GET(self):
        if self.path == "/":
            body = b"<h1>Portal Layanan Internal LKS</h1><p>Gunakan Nmap & curl untuk enumerasi endpoint tersembunyi.</p>\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/robots.txt":
            body = b"User-agent: *\nDisallow: /status-internal\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/status-internal":
            body = b"STATUS: OK\nSERVICE: ArsintekHTTP/2.7\nFLAG 3: ARSINTEK{nmap_http_enum_robots_ditemukan}\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            body = b"404 Not Found\n"
            self.send_response(404)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)


def run_http_server(port: int):
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", port), EnumHTTPHandler)
    httpd.serve_forever()


if __name__ == "__main__":
    threads = [
        threading.Thread(
            target=run_banner_server,
            args=(18021, b"220 ProFTPD 1.3.5b Server (LKS Lab) [ARSINTEK{nmap_banner_ftp_terdeteksi}]\r\n"),
            daemon=True,
        ),
        threading.Thread(
            target=run_banner_server,
            args=(18022, b"SSH-2.0-OpenSSH_8.9p1_LKS_ARSINTEK{nmap_versi_ssh_teridentifikasi}\r\n"),
            daemon=True,
        ),
        threading.Thread(
            target=run_http_server,
            args=(18080,),
            daemon=True,
        ),
        threading.Thread(
            target=run_banner_server,
            args=(19999, b"=== ARST-TELEMETRY-DAEMON v1.4 ===\r\nFLAG 4: ARSINTEK{nmap_port_tinggi_service_enum}\r\n"),
            daemon=True,
        ),
    ]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
EOF

nohup python3 "${STATE_DIR}/mock_services.py" </dev/null >/dev/null 2>&1 &
echo $! > "$PID_FILE"
sleep 1

if kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo -e "  [${GREEN}OK${NC}] 4 layanan simulasi aktif secara terisolasi di 127.0.0.1 (rentang port 18000-20000)."
    echo -e "  [${CYAN}INFO${NC}] PID proses: $(cat "$PID_FILE")"
else
    echo -e "  [${RED}ERROR${NC}] Gagal menyalakan layanan simulasi."
    exit 1
fi
echo ""
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo -e "${GREEN}LAB NMAP ENUMERATION SIAP!${NC}"
echo -e "Mulai pindai : ${CYAN}nmap -sT -sV -p 18000-20000 127.0.0.1${NC}"
echo -e "Panduan      : ${CYAN}05-reverse-engineering/02-nmap-enumeration/README.md${NC}"
echo -e "Bersihkan    : ${CYAN}./05-reverse-engineering/02-nmap-enumeration/cleanup-nmap-lab.sh${NC}"
echo -e "${CYAN}----------------------------------------------------------${NC}"
echo ""
