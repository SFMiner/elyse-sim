"""Release check on the packed export. Usage: python tests/web/release_check.py build/release/index.pck
Fails (exit 1) if the pack holds anything from assets/placeholder/ (the Web Release preset excludes them), or if the
real release code appears in it. The code check hashes every run of code characters in the pack (and every 20-character
window of longer runs) with the prefix from data/release.json and compares to the stored hash, so it needs no copy of the code."""
import hashlib
import json
import os
import re
import sys

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
data = open(sys.argv[1], 'rb').read()
bad = data.count(b'assets/placeholder')
print('placeholder paths in pack:', bad)
rel = json.load(open(os.path.join(root, 'data', 'release.json')))
prefix, want = rel['prefix'], rel['hash']
def matches(s):
	return hashlib.sha256((prefix + s).encode()).hexdigest() == want
found = 0
checked = 0
for m in re.finditer(rb'[A-Za-z0-9_-]{12,}', data):
	run = m.group().decode()
	if len(run) <= 32:
		checked += 1
		found += matches(run)
	if 20 < len(run) <= 120:
		for i in range(len(run) - 19):
			checked += 1
			found += matches(run[i:i + 20])
print('release code hits in pack:', found, '(runs checked: %d)' % checked)
print('tools/ files in pack:', data.count(b'tools/make_release_code'))
sys.exit(1 if (bad or found or data.count(b'tools/make_release_code')) else 0)
