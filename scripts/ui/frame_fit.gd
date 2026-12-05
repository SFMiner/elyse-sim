class_name FrameFit
extends Node
## Fits the game to the frame it runs in: a wide window, a short iframe on the sims site, or a phone.
## Scaled down whole, a 360 px frame drew text at about 5 px. Instead the UI never goes below MIN_UI_SCALE (screen px
## per base px, in CSS px on the web), so the view gets smaller in base px and the panels scroll. In a window at least
## as big as the base frame this does exactly what stretch "expand" did (scale = the fit), so nothing changes there.
## Pattern from evolution-simulator ResponsiveLayout.

const BASE_SIZE: Vector2 = Vector2(1180.0, 500.0)
## Smallest UI scale: base text of 14 to 16 px stays about 12 to 14 CSS px on screen.
const MIN_UI_SCALE: float = 0.85
## The view is never narrower than this in base px (a phone's width).
const MIN_VIEW_WIDTH: float = 440.0

var _applying: bool = false


## Screen px per base px for a window (physical px) on a screen with `dpr` physical px per CSS px.
static func view_scale(window: Vector2, dpr: float) -> float:
	var fit: float = minf(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y)
	return minf(maxf(fit, MIN_UI_SCALE * dpr), window.x / MIN_VIEW_WIDTH)


## The view size in base px for a window and screen scale.
static func view_size(window: Vector2, dpr: float) -> Vector2:
	return (window / view_scale(window, dpr)).floor()


func _ready() -> void:
	get_tree().root.size_changed.connect(apply)
	apply()


func apply() -> void:
	if _applying:
		return
	_applying = true
	var win: Window = get_window()
	var window_size: Vector2 = Vector2(win.size)
	if window_size.x >= 1.0 and window_size.y >= 1.0:
		win.content_scale_size = Vector2i(view_size(window_size, maxf(DisplayServer.screen_get_scale(), 1.0)))
	_applying = false
