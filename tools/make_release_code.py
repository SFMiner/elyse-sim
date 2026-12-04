"""Make a new release code for Elyse's results.

Writes ONLY the hash to data/release.json and prints the plain code once to the terminal.
Paste the printed code into the live registry as the single value of the `release` class
setting. Never save it in a file in this repo (the repo is public). See docs/RELEASE_CODE.md.
Usage: python tools/make_release_code.py
"""
import hashlib
import json
import os
import secrets

ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
LENGTH = 20
PREFIX = "elyse-release|"

code = "".join(secrets.choice(ALPHABET) for _ in range(LENGTH))
digest = hashlib.sha256((PREFIX + code).encode("utf-8")).hexdigest()
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "release.json")
with open(path, "w", encoding="utf-8", newline="\n") as f:
	json.dump({"algo": "sha256", "prefix": PREFIX, "hash": digest}, f, indent="\t")
	f.write("\n")
print("Release code (shown once, copy it now):")
print(code)
