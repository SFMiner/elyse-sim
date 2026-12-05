class_name FocusTheme
extends RefCounted
## The one thing Elyse changes in the engine's default theme: a thicker, brighter keyboard focus ring (the default is a
## 2 px light-grey outline). Set on the window, so every control, in every tab, inherits it.

const RING_COLOR: Color = Color(1.0, 0.85, 0.29)   # SimKit's dark-palette focus colour
const RING_WIDTH: int = 3


static func build() -> Theme:
	var t: Theme = Theme.new()
	for cls: String in ["Button", "CheckBox", "CheckButton", "OptionButton", "MenuButton", "LinkButton"]:
		t.set_stylebox("focus", cls, _ring())
	return t


static func _ring() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = RING_COLOR
	sb.set_border_width_all(RING_WIDTH)
	sb.set_corner_radius_all(3)
	sb.set_expand_margin_all(1.0)
	return sb
