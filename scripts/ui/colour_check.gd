class_name ColourCheck
extends RefCounted
## Colour arithmetic for the accessibility checks (tests/test_colour.gd). Nothing in the game calls it.
## Contrast is the WCAG 2.x relative-luminance ratio. Distance is CIE76 delta E in Lab (D65). The colour-vision
## simulations are the Machado, Oliveira and Fernandes (2009) matrices at full severity, applied in linear RGB,
## plus a greyscale view (luminance only). These are models of colour-vision difference, not a person looking.

const MODES: Array[String] = ["normal", "protan", "deutan", "tritan", "grey"]
## Rows of the 3x3 matrix, linear RGB in, linear RGB out (severity 1.0).
const PROTAN: Array[float] = [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998]
const DEUTAN: Array[float] = [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881]
const TRITAN: Array[float] = [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900]
## D65 reference white.
const WHITE_X: float = 0.95047
const WHITE_Z: float = 1.08883


static func to_linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


static func to_srgb(v: float) -> float:
	var c: float = clampf(v, 0.0, 1.0)
	return c * 12.92 if c <= 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055


static func luminance(c: Color) -> float:
	return 0.2126 * to_linear(c.r) + 0.7152 * to_linear(c.g) + 0.0722 * to_linear(c.b)


## WCAG contrast ratio, 1 to 21. Alpha is ignored: pass the colour as it ends up on screen.
static func contrast(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## `fg` drawn over `bg` at fg's alpha, as a solid colour.
static func over(fg: Color, bg: Color) -> Color:
	return Color(lerpf(bg.r, fg.r, fg.a), lerpf(bg.g, fg.g, fg.a), lerpf(bg.b, fg.b, fg.a), 1.0)


static func lab(c: Color) -> Vector3:
	var r: float = to_linear(c.r)
	var g: float = to_linear(c.g)
	var b: float = to_linear(c.b)
	var x: float = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / WHITE_X
	var y: float = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
	var z: float = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / WHITE_Z
	var fx: float = _lab_f(x)
	var fy: float = _lab_f(y)
	var fz: float = _lab_f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _lab_f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## CIE76 colour distance. About 2.3 is just noticeable; 20 is clearly two colours; white to black is 100.
static func delta_e(a: Color, b: Color) -> float:
	return lab(a).distance_to(lab(b))


## `c` as seen under `mode` ("normal", "protan", "deutan", "tritan" or "grey").
static func simulate(c: Color, mode: String) -> Color:
	if mode == "normal":
		return Color(c.r, c.g, c.b, 1.0)
	var r: float = to_linear(c.r)
	var g: float = to_linear(c.g)
	var b: float = to_linear(c.b)
	if mode == "grey":
		var y: float = to_srgb(0.2126 * r + 0.7152 * g + 0.0722 * b)
		return Color(y, y, y, 1.0)
	var m: Array[float] = PROTAN if mode == "protan" else (DEUTAN if mode == "deutan" else TRITAN)
	return Color(
		to_srgb(m[0] * r + m[1] * g + m[2] * b),
		to_srgb(m[3] * r + m[4] * g + m[5] * b),
		to_srgb(m[6] * r + m[7] * g + m[8] * b), 1.0)


## Distance between two colours as seen under `mode`.
static func delta_e_under(a: Color, b: Color, mode: String) -> float:
	return delta_e(simulate(a, mode), simulate(b, mode))


## The nearest two of `named` (name -> Color) under `mode`: {"a", "b", "de"}. Empty with fewer than two colours.
static func closest_pair(named: Dictionary, mode: String) -> Dictionary:
	var best: Dictionary = {}
	var keys: Array = named.keys()
	for i: int in keys.size():
		for j: int in range(i + 1, keys.size()):
			var d: float = delta_e_under(named[keys[i]] as Color, named[keys[j]] as Color, mode)
			if best.is_empty() or d < float(best["de"]):
				best = {"a": String(keys[i]), "b": String(keys[j]), "de": d}
	return best


## The most common colour among the opaque pixels of an icon that are not the outline ink (alpha at least 0.9 and
## not within 0.24 of the ink, summed over the channels): the flat fill the player reads as the molecule's colour.
static func fill_colour(img: Image, ink: Color) -> Color:
	var counts: Dictionary = {}
	for y: int in img.get_height():
		for x: int in img.get_width():
			var p: Color = img.get_pixel(x, y)
			if p.a < 0.9:
				continue
			if absf(p.r - ink.r) + absf(p.g - ink.g) + absf(p.b - ink.b) < 0.24:
				continue
			var key: String = p.to_html(false)
			counts[key] = int(counts.get(key, 0)) + 1
	var best: String = ""
	for k: String in counts:
		if best == "" or int(counts[k]) > int(counts[best]):
			best = k
	return Color(best) if best != "" else Color(0, 0, 0, 0)
