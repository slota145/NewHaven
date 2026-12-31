class_name Splinters
extends MultiMeshInstance3D
## Cubes and boards that fly out of a ship when a ball hits it: they tumble through the air, fall into the sea and swim there
## for a while before they go under. One draw, and never more of them than MOST.

const MOST := 260
const FALLS := 9.8
const SWIMS := Vector2(5.0, 12.0)
const FRESH: Array[Color] = [Color("#d9b27c"), Color("#c99a62"), Color("#e6c593")]


class Piece:
	extends RefCounted
	var at := Vector3.ZERO
	var goes := Vector3.ZERO
	var size := Vector3.ONE
	var turn := Basis.IDENTITY
	var axis := Vector3.UP
	var spins := 0.0
	var color := Color.WHITE
	var swims := 0.0
	var wet := false


var pieces: Array[Piece] = []
## Where something heavy has just fallen into the water, for little drops: [place, size].
var plops: Array[Array] = []
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	multimesh.mesh = box
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 0.95
	material_override = look
	custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(8000, 80, 8000))
	_rng.seed = 5


func clear() -> void:
	pieces.clear()
	plops.clear()
	multimesh.visible_instance_count = 0


## cubes: those of ShipWounds.open; ship: its hull; out: away from the side in the world; ball: the way the ball went.
func burst(cubes: Array[Array], ship: Transform3D, out: Vector3, speed: Vector3) -> void:
	for c: Array in cubes:
		_add(ship * (c[0] as Vector3), out, speed, Vector3.ONE * _rng.randf_range(0.15, 0.22), c[1] if _rng.randf() < 0.65 else FRESH[_rng.randi() % 3], _rng.randf_range(3.0, 10.0))


## Boards and slivers, also where there was a hole already.
func boards(at: Vector3, n: int, out: Vector3, speed: Vector3, wood: Color) -> void:
	for i: int in n:
		var long := _rng.randf_range(0.35, 1.1)
		_add(at + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.4, 0.4)), out, speed,
			Vector3(_rng.randf_range(0.06, 0.16), 0.06, long), wood if i % 3 == 0 else FRESH[_rng.randi() % 3], _rng.randf_range(4.0, 13.0))


func _add(at: Vector3, out: Vector3, speed: Vector3, size: Vector3, color: Color, hard: float) -> void:
	if pieces.size() >= MOST:
		pieces.pop_front()
	var p := Piece.new()
	p.at = at
	p.size = size
	p.color = Color(color, 1.0)
	p.goes = speed + (out + Vector3(_rng.randf_range(-0.75, 0.75), _rng.randf_range(0.15, 1.25), _rng.randf_range(-0.75, 0.75))).normalized() * hard
	p.turn = Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf() * TAU)
	p.axis = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
	p.spins = _rng.randf_range(3.0, 14.0)
	p.swims = _rng.randf_range(SWIMS.x, SWIMS.y) * (1.0 if size.z > 0.3 else 0.6)
	pieces.append(p)


func step(delta: float, level: float) -> void:
	for i: int in range(pieces.size() - 1, -1, -1):
		var p := pieces[i]
		var water := level + Waves.height(p.at.x, p.at.z)
		if not p.wet:
			p.goes.y -= FALLS * delta
			p.goes *= 1.0 - 0.25 * delta
			p.at += p.goes * delta
			p.turn = p.turn.rotated(p.axis, p.spins * delta)
			if p.at.y < water:
				p.wet = true
				p.spins = 0.25
				# it lies flat then
				p.turn = Basis(Vector3.UP, p.turn.get_euler().y)
				if p.size.length() > 0.5 or i % 3 == 0:
					plops.append([Vector3(p.at.x, water, p.at.z), p.size.length()])
		else:
			p.swims -= delta
			if p.swims < -1.2:
				pieces.remove_at(i)
				continue
			p.goes *= exp(-delta * 2.0)
			p.at += Vector3(p.goes.x, 0, p.goes.z) * delta
			p.at.y = water + 0.03 + minf(p.swims, 0.0) * 0.5
			p.turn = p.turn.rotated(Vector3.UP, p.spins * delta)
	for i: int in pieces.size():
		multimesh.set_instance_transform(i, Transform3D(pieces[i].turn * Basis.from_scale(pieces[i].size), pieces[i].at))
		multimesh.set_instance_color(i, pieces[i].color)
	multimesh.visible_instance_count = pieces.size()
