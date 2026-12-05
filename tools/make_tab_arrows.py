"""Draws the four tab-bar scroll arrows (left/right, normal/highlight) as 54x54 PNGs in assets/ui/.
54 base px is 44 CSS px at the smallest scale FrameFit allows on a phone (0.82). Run from the project root."""
from PIL import Image, ImageDraw
S = 4
N = 54
for side in ("left", "right"):
	for hi in (False, True):
		im = Image.new("RGBA", (N * S, N * S), (0, 0, 0, 0))
		d = ImageDraw.Draw(im)
		fill = (255, 255, 255, 255) if hi else (237, 237, 237, 255)
		d.rounded_rectangle((4 * S, 4 * S, (N - 4) * S, (N - 4) * S), radius=8 * S, fill=(95, 95, 95, 255) if hi else (60, 60, 60, 255), outline=fill, width=2 * S)
		cx, cy, r = N * S / 2, N * S / 2, 11 * S
		k = 1 if side == "right" else -1
		d.polygon([(cx - k * r * 0.6, cy - r), (cx + k * r * 0.7, cy), (cx - k * r * 0.6, cy + r)], fill=fill)
		im.resize((N, N), Image.LANCZOS).save("assets/ui/tab_arrow_%s%s.png" % (side, "_hi" if hi else ""))
