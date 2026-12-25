"""Moves the emulated phone like a runner with 160 steps per minute.

Usage: python3 tool/android_footsteps.py [console port]
"""

import math
import pathlib
import socket
import sys
import time

port = int(sys.argv[1]) if len(sys.argv) > 1 else 5554
console = socket.create_connection(("127.0.0.1", port), timeout=10)
console.recv(4096)
token = (pathlib.Path.home() / ".emulator_console_auth_token").read_text().strip()
console.sendall(f"auth {token}\n".encode())
time.sleep(0.5)
print(console.recv(4096).decode(errors="replace"), flush=True)
console.setblocking(False)

sent = 0
since = time.time()
while True:
    push = max(0.0, math.sin(time.time() * 160 / 60 * 2 * math.pi))
    line = f"sensor set acceleration 0.3:0.2:{9.81 + 9 * push * push:.2f}\n"
    console.setblocking(True)
    console.sendall(line.encode())
    console.setblocking(False)
    try:
        console.recv(65536)
    except BlockingIOError:
        pass
    sent += 1
    if time.time() - since >= 10:
        print(f"{time.strftime('%H:%M:%S')} {sent / 10:.0f} movements per second", flush=True)
        sent = 0
        since = time.time()
    time.sleep(0.02)
