"""Creates an iPhone simulator with the newest iOS and prints its id.

Usage: python3 tool/ios_simulator.py new|small
"""

import json
import re
import subprocess
import sys


def simctl(*args):
    return subprocess.run(
        ["xcrun", "simctl", *args], check=True, capture_output=True, text=True
    ).stdout


runtimes = [
    r
    for r in json.loads(simctl("list", "runtimes", "-j"))["runtimes"]
    if r["isAvailable"] and "iOS" in r["name"]
]
runtime = max(runtimes, key=lambda r: [int(n) for n in r["version"].split(".")])
phones = [
    t
    for t in runtime["supportedDeviceTypes"]
    if t["name"].startswith("iPhone")
]


def number(phone):
    found = re.match(r"iPhone (\d+)", phone["name"])
    return int(found[1]) if found else 0


if sys.argv[1] == "small":
    # The home button phones have the smallest screen that Apple still supports.
    small = [p for p in phones if " SE " in p["name"] or "mini" in p["name"]]
    phone = small[-1] if small else min(phones, key=number)
else:
    phone = max(phones, key=lambda p: (number(p), p["name"].endswith("Pro")))

print(phone["name"], runtime["name"], file=sys.stderr)
print(simctl("create", "Stradio Test", phone["identifier"], runtime["identifier"]).strip())
