class_name CabinGull
extends Control
## The gull at the captain's window and the biscuit it is planning to steal. It hops nearer when nobody seems to be looking
## and whenever the player is busy with the map; a tap sends it back, for a while. Lies on the picture of the table,
## places in its pixels (assets/ui/map, tools/cut_map.py).

const GULL := preload("res://assets/ui/map/gull.png")
const BISCUIT := preload("res://assets/ui/map/biscuit.png")
const GULL_BOX := Rect2(2195, 66, 290, 304)
const BISCUIT_BOX := Rect2(1742, 468, 188, 150)
## Between its feet, and the tip of its beak.
const FEET := Vector2(2312, 345)
const BEAK := Vector2(2206, 142)
const EYE := Vector2(2274.5, 103.0)
## Window sill, nearer, the edge of the card: from there it is one lunge.
const PERCHES: Array[Vector2] = [Vector2.ZERO, Vector2(-128, 26), Vector2(-262, 38)]
## All that is left of it.
const CRUMBS: Array[Vector3] = [Vector3(1846, 520, 6), Vector3(1862, 541, 4), Vector3(1880, 516, 5), Vector3(1853, 566, 4), Vector3(1893, 551, 7),
	Vector3(1873, 579, 4), Vector3(1830, 496, 4), Vector3(1904, 582, 4), Vector3(1818, 548, 5)]
const HOP := 0.42
const LUNGE := 0.75

enum { SIT, HOPPING, LUNGING }

var perch := 0
var stolen := false
var _act := SIT
var _t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _wait := 11.0
var _time := 0.0
var _blink := 3.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 5.0)
	match _act:
		SIT:
			_wait -= delta
			if _wait <= 0.0:
				come_closer()
		HOPPING:
			_t += delta / HOP
			if _t >= 1.0:
				_act = SIT
		LUNGING:
			_t += delta / LUNGE
			if _t >= 0.5 and not stolen:
				stolen = true
			if _t >= 1.0:
				_hop_to(0)
	queue_redraw()


## One hop nearer; from the last perch it takes the biscuit.
func come_closer() -> void:
	if _act != SIT:
		return
	_wait = randf_range(9.0, 16.0)
	if stolen:
		return
	if perch < PERCHES.size() - 1:
		_hop_to(perch + 1)
	else:
		_act = LUNGING
		_t = 0.0


## Caught in the act: back to the window. With the biscuit it only hops for joy.
func shoo() -> void:
	if _act != SIT:
		return
	UiSound.play(&"gull")
	_hop_to(0)
	_wait = randf_range(18.0, 26.0)


func gull_rect() -> Rect2:
	return Rect2(GULL_BOX.position + _place(), GULL_BOX.size)


func _hop_to(where: int) -> void:
	_from = PERCHES[perch]
	_to = PERCHES[where]
	perch = where
	_act = HOPPING
	_t = 0.0


func _place() -> Vector2:
	match _act:
		HOPPING:
			return _from.lerp(_to, smoothstep(0.0, 1.0, _t)) + Vector2(0, -52.0 * sin(clampf(_t, 0.0, 1.0) * PI))
		LUNGING:
			return PERCHES[perch] + Vector2(-34, 96) * _reach()
	return PERCHES[perch]


## 0 = standing, 1 = at the biscuit.
func _reach() -> float:
	return smoothstep(0.12, 0.45, _t) * (1.0 - smoothstep(0.58, 0.95, _t)) if _act == LUNGING else 0.0


func _draw() -> void:
	if not stolen:
		draw_texture_rect(BISCUIT, BISCUIT_BOX, false)
	else:
		for crumb: Vector3 in CRUMBS:
			draw_circle(Vector2(crumb.x + 2, crumb.y + 3), crumb.z, Color(0.2, 0.1, 0.05, 0.35))
			draw_circle(Vector2(crumb.x, crumb.y), crumb.z, Color("#6b4322"))
			draw_circle(Vector2(crumb.x - 0.8, crumb.y - 0.8), crumb.z - 1.8, Color("#d9a35c"))
	var going_back := _act == HOPPING and _to.x > _from.x + 1.0
	var lean := -1.05 * _reach()
	if _act == SIT:
		# looks the other way, very innocently; from time to time leans towards the biscuit
		lean = 0.02 * sin(_time * 1.3) - 0.11 * smoothstep(0.55, 0.95, sin(_time * 0.6 + 1.0)) * (0.0 if stolen else 1.0)
	elif _act == HOPPING:
		lean = 0.12 * sin(_t * TAU)
	var squash := 1.0 + 0.012 * sin(_time * 2.3)
	var feet := FEET + _place()
	draw_set_transform(feet, lean, Vector2(-1.0 if going_back else 1.0, squash))
	draw_texture_rect(GULL, Rect2(GULL_BOX.position - FEET, GULL_BOX.size), false)
	if _blink < 0.0:
		draw_circle(EYE - FEET, 8.5, Color("#e4dfd6"))
		draw_line(EYE - FEET + Vector2(-7, 2), EYE - FEET + Vector2(7, 2), Color("#4a3a30"), 2.5, true)
	if stolen:
		draw_set_transform(feet + ((BEAK - FEET) * Vector2(-1.0 if going_back else 1.0, 1.0)).rotated(lean), lean + 0.35, Vector2(0.62, 0.62))
		draw_texture_rect(BISCUIT, Rect2(-Vector2(150, 18), BISCUIT_BOX.size), false)
	draw_set_transform(Vector2.ZERO)
