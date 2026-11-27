#!/usr/bin/env python3
import os
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

CONF = os.path.expanduser("~/.config/cava/ws.conf")
latest = b""
last_t = 0.0
last_req = 0.0
proc = None

try:
    import dbus
    bus = dbus.SessionBus()
except Exception:
    bus = None
bus_lock = threading.Lock()


def showing_desktop():
    if bus is None:
        return False
    try:
        with bus_lock:
            o = bus.get_object("org.kde.KWin", "/KWin")
            return bool(o.Get("org.kde.KWin", "showingDesktop", dbus_interface="org.freedesktop.DBus.Properties"))
    except Exception:
        return False


def reader(p):
    global latest, last_t
    for line in p.stdout:
        latest = line.strip().rstrip(b";")
        last_t = time.time()


def manager():
    global proc
    while True:
        active = time.time() - last_req < 5
        running = proc is not None and proc.poll() is None
        if active and not running:
            proc = subprocess.Popen(["cava", "-p", CONF], stdout=subprocess.PIPE)
            threading.Thread(target=reader, args=(proc,), daemon=True).start()
        elif not active and running:
            proc.terminate()
            proc = None
        time.sleep(0.5)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        global last_req
        if self.path == "/desk":
            body = b"1" if showing_desktop() else b"0"
        else:
            last_req = time.time()
            body = latest if time.time() - last_t < 0.5 else b""
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


threading.Thread(target=manager, daemon=True).start()
ThreadingHTTPServer(("127.0.0.1", 47823), Handler).serve_forever()
