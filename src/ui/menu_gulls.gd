class_name MenuGulls
extends Control
## Gulls over the harbour of the main menu: circling, mostly gliding, now and then beating their wings. Pictures of the
## game's own gull from every side (tools/make_icons.gd). Lies on the picture; places in pixels of the picture.
## They stay above the masts of the brig: gulls do not fly through ships.

const SHEET := preload("res://assets/ui/gulls.png")
const TURNS := 16
const FLAPS := 6
const CELL := 80.0
## [middle, half width of the circle, its half depth, size, seconds for a round (below 0 = the other way), start].
const FLOCK: Array[Array] = [
	[Vector2(1760, 118), 420.0, 34.0, 112.0, 23.0, 0.0],
	[Vector2(1680, 165), 310.0, 40.0, 100.0, -19.0, 0.35],
	[Vector2(2080, 92), 380.0, 30.0, 106.0, 27.0, 0.6],
	[Vector2(1500, 100), 250.0, 22.0, 62.0, -31.0, 0.1],
	[Vector2(1950, 104), 520.0, 36.0, 124.0, 34.0, 0.8],
	[Vector2(1620, 70), 200.0, 16.0, 48.0, 25.0, 0.45],
	[Vector2(2250, 100), 230.0, 28.0, 84.0, -22.0, 0.7],
]

## The morning light.
const WARM := Color(1.0, 0.97, 0.9)
## The highest mast of the picture.
const MAST := Rect2(2060, 185, 380, 600)

## Picture pixels -> pixels of the screen.
var zoom := 1.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i: int in FLOCK.size():
		var g := FLOCK[i]
		var speed: float = TAU / float(g[4])
		var a: float = _time * speed + float(g[5]) * TAU
		var wide: float = g[1]
		var at := place(i, _time)
		var size_: float = float(g[3]) * (1.0 + 0.16 * sin(a))
		var heading := heading_of(Vector2(-sin(a) * wide, cos(a) * wide) * signf(speed))
		# a few beats, then a long glide
		var beat := maxf(sin(_time * 0.45 + i * 1.7), 0.0)
		var up := lerpf(0.12, sin(_time * 9.0 + i), smoothstep(0.35, 0.6, beat))
		var from := Vector2(heading, clampi(roundi((up + 1.0) * 0.5 * (FLAPS - 1)), 0, FLAPS - 1)) * CELL
		draw_texture_rect_region(SHEET, Rect2((at - Vector2.ONE * size_ * 0.5) * zoom, Vector2.ONE * size_ * zoom), Rect2(from, Vector2(CELL, CELL)), WARM)


## Where a gull is; nearer = lower.
static func place(i: int, time: float) -> Vector2:
	var g := FLOCK[i]
	var a: float = time * TAU / float(g[4]) + float(g[5]) * TAU
	return g[0] + Vector2(cos(a) * float(g[1]), sin(a) * float(g[2]) + sin(time * 0.7 + i * 2.1) * 9.0)


## Which column of the sheet: 0 = towards us, a quarter on = to the left. way: x to the right, y towards us.
static func heading_of(way: Vector2) -> int:
	return posmod(roundi(atan2(-way.x, way.y) / TAU * TURNS), TURNS)
