"""Release check: the packed export must not contain anything from assets/placeholder/.
Usage: python tests/web/release_check.py build/release/index.pck
Exit 1 if a placeholder path is found in the pack (the Web Release preset excludes them)."""
import sys
data = open(sys.argv[1], 'rb').read()
bad = data.count(b'assets/placeholder')
print('placeholder paths in pack:', bad)
sys.exit(1 if bad else 0)
