## Imported from the dogestive-sim project (Journey of a Baby Carrot). Edits are listed in docs/IMPORT_NOTES.md.
class_name DigestiveMapView
extends Node2D
## Draws the map: white background, the artwork and a pulsing ring at the current station.
## No station dots: the artwork's pink pointer dots already mark each stop.
## Map-local space == screen. Knows only DigestiveSimSystem.

const COL_HIGHLIGHT: Color = Color("#e8641b")
const PULSE_SECONDS: float = 3.0

var _system: DigestiveSimSystem
var _background: Texture2D
var _highlight: int = -1
var _points: Array[Vector2] = []
var _pulse: float = 0.0


func setup(sys: DigestiveSimSystem) -> void:
	_system = sys
	_background = ArtLib.organ(sys.background_path)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)
	queue_redraw()


## Rings the pointer dot(s) of one organ (map-space points from the system's organ_anchors); an empty array clears it.
func set_organ_highlight(points: Array) -> void:
	_points.clear()
	for p: Variant in points:
		_points.append(p as Vector2)
	_highlight = -1
	_pulse = PULSE_SECONDS if Motion.reduced() else 0.0
	set_process(not _points.is_empty() and not Motion.reduced())
	queue_redraw()


## -1 = none. Otherwise a pulsing ring is drawn around that station.
func set_highlight(index: int) -> void:
	_points.clear()
	if _system == null or index < 0 or index >= _system.station_count():
		_highlight = -1
	else:
		_highlight = index
	_pulse = PULSE_SECONDS if Motion.reduced() else 0.0   # reduced motion: the ring is drawn still from the start
	set_process(_highlight >= 0 and not Motion.reduced())
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if _pulse > PULSE_SECONDS:
		# Sims-site rule: nothing keeps moving on its own for long. Settle on a still ring.
		_pulse = PULSE_SECONDS
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _system == null:
		return
	draw_rect(Rect2(Vector2.ZERO, _system.map_size), Color.WHITE)
	if _background != null:
		draw_texture_rect(_background, _system.background_rect, false)
	if _highlight >= 0:
		_draw_ring(_system.station_pos(_highlight))
	for p: Vector2 in _points:
		_draw_ring(p)


func _draw_ring(hp: Vector2) -> void:
	var wave: float = 0.5 + 0.5 * sin(_pulse * 6.0)
	var ring_r: float = 19.0 + 5.0 * wave
	draw_arc(hp, ring_r + 5.0, 0.0, TAU, 48, Color(COL_HIGHLIGHT.r, COL_HIGHLIGHT.g, COL_HIGHLIGHT.b, 0.35 * (1.0 - wave)), 4.0, true)
	# White edge so the orange ring still shows on orange organs.
	draw_arc(hp, ring_r, 0.0, TAU, 48, Color.WHITE, 8.0, true)
	draw_arc(hp, ring_r, 0.0, TAU, 48, COL_HIGHLIGHT, 4.0, true)
