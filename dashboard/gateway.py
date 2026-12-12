#!/usr/bin/env python3
"""Local demo gateway for staff requests. Run with: python3 dashboard/gateway.py"""
from __future__ import annotations

import json
import secrets
from datetime import datetime, timezone
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

ROOT = Path(__file__).resolve().parent.parent
TOKEN = secrets.token_urlsafe(24)
REQUESTS: dict[str, dict] = {}
RETENTION_SECONDS = 24 * 60 * 60


def prune_requests():
    now = datetime.now(timezone.utc).timestamp()
    expired = [key for key, value in REQUESTS.items()
               if now - datetime.fromisoformat(value["receivedAt"]).timestamp() > RETENTION_SECONDS]
    for key in expired:
        REQUESTS.pop(key, None)


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def authorized(self) -> bool:
        supplied = parse_qs(urlparse(self.path).query).get("token", [""])[0]
        if secrets.compare_digest(supplied, TOKEN):
            return True
        self.send_error(403, "Forbidden", "Token lipsă sau invalid")  # status line must stay latin-1; Romanian text goes in the body
        return False

    def json_response(self, value, status=200):
        data = json.dumps(value, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if urlparse(self.path).path == "/v1/sos":
            if self.authorized():
                prune_requests()
                self.json_response(list(REQUESTS.values()))
            return
        if urlparse(self.path).path == "/":
            self.path = "/dashboard/index.html" + ("?" + urlparse(self.path).query if urlparse(self.path).query else "")
        super().do_GET()

    def do_POST(self):
        if not self.authorized():
            return
        path = urlparse(self.path).path
        if path == "/v1/sos":
            try:
                prune_requests()
                length = min(int(self.headers.get("Content-Length", "0")), 4096)
                body = json.loads(self.rfile.read(length))
                ident = str(body["sosId"])
                kind = body["kind"]
                if kind not in {"medical", "lost", "unsafe"}:
                    raise ValueError("categorie invalidă")
                lat, lon = body.get("lat"), body.get("lon")
                if (lat is None) != (lon is None):
                    raise ValueError("coordonate incomplete")
                item = {
                    "sosId": ident, "kind": kind, "lat": lat, "lon": lon,
                    "timestamp": body.get("timestamp"), "hops": max(0, int(body.get("hops", 0))),
                    "status": "activ", "receivedAt": datetime.now(timezone.utc).isoformat(),
                }
                REQUESTS[ident] = item
                self.json_response(item, 201)
            except (ValueError, KeyError, TypeError, json.JSONDecodeError) as error:
                self.json_response({"error": str(error)}, 400)
            return
        if path.startswith("/v1/sos/") and path.endswith("/ack"):
            prune_requests()
            ident = path.removeprefix("/v1/sos/").removesuffix("/ack")
            if ident not in REQUESTS:
                self.json_response({"error": "Cererea nu există"}, 404)
                return
            REQUESTS[ident]["status"] = "preluată"
            self.json_response(REQUESTS[ident])
            return
        self.send_error(404)

    def log_message(self, fmt, *args):
        # Do not log request paths because they may contain the gateway token.
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", 8787), Handler)
    print("Dashboard: http://127.0.0.1:8787/dashboard/index.html?token=" + TOKEN)
    print("Pe telefon, setează gateway-ul la http://IP-UL-MAC-UL:8787?token=" + TOKEN)
    print("Folosește doar pe o rețea locală de demo. Ctrl+C oprește gateway-ul.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
