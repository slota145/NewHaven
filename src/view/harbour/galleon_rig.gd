class_name GalleonRig
extends ShipRig
## The sails of the galleon: two square ones on each of the two big masts, the lower ones with a golden sun, a slanting one
## behind, two between the foremast and the bowsprit; the flag and a pennant with the sun.

## [mast, height of the yard, half of its length, half of the sail below, height of the sail, sun]
const SQUARE: Array[Array] = [
	[GalleonLook.FORE, 9.7, 4.1, 4.35, 5.0, 0.85], [GalleonLook.MAIN, 11.2, 5.0, 5.2, 6.6, 1.3],
	[GalleonLook.FORE, 15.6, 2.9, 3.8, 5.2, 0.0], [GalleonLook.MAIN, 18.2, 3.5, 4.6, 6.2, 0.0]]
const LATEEN: Array = [Vector2.ZERO, Vector2(3.6, -2.6), Vector2(-3.4, 3.1), Vector2(3.1, -3.3), Vector2(-3.9, -2.9), 0.75]
const LATEEN_AT := Vector3(0, 9.8, GalleonLook.MIZZEN.x)

static var _meshes: Array[ArrayMesh] = []

var _squares: Array[MeshInstance3D] = []
var _rolls: Array[MeshInstance3D] = []
var _jibs: Array[MeshInstance3D] = []
var _pivot := Node3D.new()
var _lateen: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _meshes.is_empty():
		for s: Array in SQUARE:
			_meshes.append_array([_yard(s[2]), _sail(s[2] - 0.25, s[3], s[4], s[5]), _roll(s[2] - 0.25)])
		_meshes.append_array([CaravelRig._yard(LATEEN), CaravelRig._sail(LATEEN, false), CaravelRig._rolled(LATEEN)])
		var tip := GalleonLook.BOWSPRIT
		var fore := GalleonLook.FORE
		_meshes.append(ShipMesh._sheet([Vector3.ZERO, Vector3(0, fore.y - 3.2 - tip.y, fore.x + 0.6 - tip.z + 0.8), Vector3(0, -1.6, fore.x + 3.0 - tip.z), Vector3(0, -0.4, -0.6)], 0.9))
		_meshes.append(ShipMesh._sheet([Vector3.ZERO, Vector3(0, 5.6, -6.3), Vector3(0, -0.9, -4.6), Vector3(0, -0.3, -0.4)], 0.6))
		_meshes.append_array([ShipMesh.flag(), _sun_flag()])
	var canvas := cloth(water_y, &"swell", 0.07)
	for i: int in SQUARE.size():
		var mast: Vector3 = SQUARE[i][0]
		var at := Vector3(0, SQUARE[i][1], mast.x + 0.42)
		_part(self, _meshes[i * 3], wood, at)
		_squares.append(_part(self, _meshes[i * 3 + 1], canvas, at))
		_rolls.append(_part(self, _meshes[i * 3 + 2], wood, at))
	_pivot.position = LATEEN_AT
	add_child(_pivot)
	_part(_pivot, _meshes[12], wood)
	_lateen = _part(_pivot, _meshes[13], canvas)
	_rolls.append(_part(_pivot, _meshes[14], wood))
	_jibs = [_part(self, _meshes[15], canvas, GalleonLook.BOWSPRIT + Vector3(0, -0.1, -0.5)), _part(self, _meshes[16], canvas, Vector3(0, 6.6, 15.6))]
	var waving := cloth(water_y, &"wave", 0.09)
	_part(self, _meshes[17], waving, Vector3(0, GalleonLook.MAIN.y + 1.75, GalleonLook.MAIN.x)).scale = Vector3.ONE * 1.15
	pennant_size = 1.9
	pennant = _part(self, _meshes[18], waving, Vector3(0, GalleonLook.FORE.y + 1.2, GalleonLook.FORE.x))
	var poles := MeshBuilder.new()
	for mast: Vector3 in [GalleonLook.MAIN, GalleonLook.FORE]:
		poles.beam(Vector3(0, mast.y, mast.x), Vector3(0, mast.y + (1.9 if mast == GalleonLook.MAIN else 1.3), mast.x), 0.11, ShipMesh.MAST)
	_part(self, poles.build(), wood)


static func _part(to: Node3D, mesh: ArrayMesh, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = material
	p.position = at
	to.add_child(p)
	return p


func pose(k: float, out: float) -> void:
	for i: int in _squares.size():
		# one after another, the lower ones first
		var open := smoothstep(0.0, 1.0, clampf(k * 1.9 - i * 0.22, 0.0, 1.0))
		_squares[i].visible = open > 0.02
		_squares[i].scale = Vector3(lerpf(0.95, 1.0, open), maxf(open, 0.02), lerpf(0.4, 1.0, open))
		_rolls[i].visible = open < 0.6
		_rolls[i].scale = Vector3(1.0, 1.0 - open * 0.9, 1.0 - open * 0.7)
	var open := smoothstep(0.0, 1.0, k)
	slant(_pivot, _lateen, LATEEN, k, out)
	_rolls[4].visible = open < 0.6
	for jib: MeshInstance3D in _jibs:
		jib.visible = k > 0.1
		jib.scale = Vector3.ONE * maxf(open, 0.01)


## The slanting sail of a mizzen (its shape as in CaravelRig.SAILS), drawn up towards its yard or let down.
static func slant(pivot: Node3D, sail: MeshInstance3D, shape: Array, k: float, out: float) -> void:
	pivot.rotation.y = out * 0.6
	var open := smoothstep(0.0, 1.0, k)
	var a: Vector2 = shape[1]
	var b: Vector2 = shape[2]
	var slope := (b.y - a.y) / (b.x - a.x)
	var tall := lerpf(0.05, 1.0, open)
	sail.basis = Basis(Vector3(lerpf(0.2, 1.0, open), 0, 0), Vector3(0, tall, 0), Vector3(0, (1.0 - tall) * slope, 1))
	sail.position.y = (1.0 - tall) * (a.y - slope * a.x)
	sail.visible = k > 0.02


static func _yard(half: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-half, -0.12, -0.12), Vector3(half, 0.12, 0.12), ShipMesh.YARD, true)
	m.box(Vector3(-half * 0.45, -0.17, -0.17), Vector3(half * 0.45, 0.17, 0.17), ShipMesh.YARD, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * (half - 0.15) - 0.06, -0.16, -0.16), Vector3(s * (half - 0.15) + 0.06, 0.16, 0.16), ShipMesh.GOLD, true)
		m.beam(Vector3(s * half * 0.9, 0.12, 0), Vector3(0, 1.7, -0.3), 0.055, ShipMesh.ROPE)
	return m.build()


## Where the sail is: u from -1 to 1 across, v from 0 at the yard to 1 at its foot.
static func _at(u: float, v: float, half: float, low: float, height: float) -> Vector3:
	return Vector3(u * lerpf(half, low, v), -v * height + 0.55 * (1.0 - u * u) * v, 1.3 * sin(PI * minf(v * 0.8 + 0.08, 1.0)) * (1.0 - 0.55 * u * u))


## Hanging from the yard and full of wind from behind. sun: radius of the golden sun sewn onto both of its sides
## (0 = none, below 0 = a wheel of cheese); picture: rows of # instead of it.
static func _sail(half: float, low: float, height: float, sun: float, picture: Array[String] = []) -> ArrayMesh:
	var m := MeshBuilder.new()
	const COLUMNS := 20
	const ROWS := 14
	for r: int in ROWS:
		for c: int in COLUMNS:
			var u0 := c * 2.0 / COLUMNS - 1.0
			var u1 := (c + 1) * 2.0 / COLUMNS - 1.0
			var a := _at(u0, r / float(ROWS), half, low, height)
			var b := _at(u1, r / float(ROWS), half, low, height)
			var d := _at(u1, (r + 1) / float(ROWS), half, low, height)
			var e := _at(u0, (r + 1) / float(ROWS), half, low, height)
			var normal := (b - a).cross(e - a).normalized()
			@warning_ignore("integer_division")
			m.quad(a, b, d, e, normal if normal.z > 0.0 else -normal, ShipMesh.CLOTH[0 if c / 2 % 2 else 2])
	for r: int in picture.size():
		# stitched square by square, in its own proportions
		var size := minf(height * 0.74 / picture.size(), half * 1.3 / picture[r].length())
		for c: int in picture[r].length():
			if picture[r][c] != "#":
				continue
			var at := func(x: float, y: float) -> Vector3:
				var v := 0.5 + (y - picture.size() * 0.5) * size / height
				return _at((x - picture[r].length() * 0.5) * size / lerpf(half, low, v), v, half, low, height)
			for front: float in [-1.0, 1.0]:
				_patch(m, [at.call(c, r), at.call(c + 1, r), at.call(c + 1, r + 1), at.call(c, r + 1)], front, ShipMesh.FLAG_GOLD, 0.07)
	if sun == 0.0:
		return m.build()
	var big := absf(sun)
	for front: float in [-1.0, 1.0]:
		var on := func(angle: float, r: float) -> Vector3:
			var v := 0.5 - sin(angle) * r * big / height
			var u := cos(angle) * r * big / lerpf(half, low, v)
			return _at(u, v, half, low, height) + Vector3(0, 0, 0.07 * front)
		if sun < 0.0:
			_cheese(m, on, front)
			continue
		for i: int in 32:
			var a0 := i * TAU / 32.0
			var a1 := (i + 1) * TAU / 32.0
			for ring: int in 4:
				_patch(m, [on.call(a0, ring * 0.24), on.call(a1, ring * 0.24), on.call(a1, (ring + 1) * 0.24), on.call(a0, (ring + 1) * 0.24)], front)
		for i: int in 16:
			# long and short rays by turns, straight ones
			var a := i * TAU / 16.0
			var tip := 1.9 if i % 2 == 0 else 1.5
			for part_: int in 3:
				var r0 := lerpf(1.1, tip, part_ / 3.0)
				var r1 := lerpf(1.1, tip, (part_ + 1) / 3.0)
				var w0 := 0.13 * (1.0 - part_ / 3.0) / r0 * 1.1
				var w1 := 0.13 * (1.0 - (part_ + 1) / 3.0) / r1 * 1.1
				_patch(m, [on.call(a - w0, r0), on.call(a + w0, r0), on.call(a + w1, r1), on.call(a - w1, r1)], front)
	return m.build()


## A golden wheel of cheese with a dark rind and holes, a slice of it already on its way to somebody.
## on: func(angle, distance from the middle) -> the place on the sail.
static func _cheese(m: MeshBuilder, on: Callable, front: float) -> void:
	const SLICE := Vector2(0.3, 1.1)
	const OFF := 0.3
	var at := func(p: Vector2) -> Vector3: return on.call(p.angle(), p.length())
	var parts := 40
	for i: int in parts:
		var a0 := i * TAU / parts
		var a1 := (i + 1) * TAU / parts
		var middle := (a0 + a1) * 0.5
		var out := Vector2.from_angle((SLICE.x + SLICE.y) * 0.5) * OFF if middle > SLICE.x and middle < SLICE.y else Vector2.ZERO
		for ring: int in 4:
			var r0: float = [0.0, 0.42, 0.84, 1.14][ring]
			var r1: float = [0.42, 0.84, 1.14, 1.3][ring]
			_patch(m, [at.call(out + Vector2.from_angle(a0) * r0), at.call(out + Vector2.from_angle(a1) * r0), at.call(out + Vector2.from_angle(a1) * r1), at.call(out + Vector2.from_angle(a0) * r1)], front,
				ShipMesh.CHEESE_RIND if ring == 3 else ShipMesh.FLAG_GOLD)
	for hole: Vector3 in [Vector3(-0.5, 0.45, 0.2), Vector3(-0.15, -0.6, 0.24), Vector3(0.6, -0.25, 0.15), Vector3(-0.72, -0.2, 0.13), Vector3(0.1, 0.1, 0.12), Vector3(-0.02, 0.82, 0.14), Vector3(0.9, 0.78, 0.13)]:
		for i: int in 10:
			var a := Vector2(hole.x, hole.y)
			_patch(m, [at.call(a), at.call(a + Vector2.from_angle(i * TAU / 10.0) * hole.z), at.call(a + Vector2.from_angle((i + 1) * TAU / 10.0) * hole.z), at.call(a)], front, ShipMesh.CHEESE_HOLE, 0.03)


static func _patch(m: MeshBuilder, p: Array[Vector3], front: float, color := ShipMesh.FLAG_GOLD, off := 0.0) -> void:
	var d := Vector3(0, 0, off * front)
	m.quad(p[0] + d, p[1] + d, p[2] + d, p[3] + d, Vector3(0, 0, front), color)


## A round sun of radius 1 with eight rays, up to 1.85 from its middle.
static func _is_sun(p: Vector2) -> bool:
	var r := p.length()
	if r < 0.95:
		return true
	if r < 1.1 or r > 1.85:
		return false
	return absf(wrapf(p.angle(), -PI / 8.0, PI / 8.0)) * r < 0.24


## A sail tied up under its yard in soft bags.
static func _roll(half: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var n := maxi(roundi(half * 2.0 / 0.8), 4)
	for i: int in n:
		var x0 := lerpf(-half, half, i / float(n))
		var x1 := lerpf(-half, half, (i + 1) / float(n))
		var fat := 0.2 + 0.12 * (1.0 - absf(x0 + x1) / (2.0 * half)) + 0.03 * (i % 2)
		m.box(Vector3(x0, -0.12 - fat * 1.7, -fat * 0.6), Vector3(x1, -0.08, fat * 1.1), Color(ShipMesh.CLOTH[i % 3], 0.0), true)
		m.box(Vector3(x0 - 0.04, -0.16 - fat * 1.7, -fat * 0.65), Vector3(x0 + 0.04, 0.14, fat * 1.15), ShipMesh.ROPE, true)
	return m.build()


## A golden sun on blue with a golden edge and a cut tail.
static func _sun_flag() -> ArrayMesh:
	var m := MeshBuilder.new()
	const W := 48
	const H := 27
	for r: int in H:
		var notch := maxi(0, 13 - absi(r - 13))
		var end := W - notch
		for c: int in end:
			var edge := r < 2 or r >= H - 2 or c < 2 or c >= end - 2
			var sun := _is_sun(Vector2(c - 16.0, r - 13.0) / 5.0)
			m.quad(Vector3(0, -r * 0.05, c * 0.05), Vector3(0, -r * 0.05, (c + 1) * 0.05), Vector3(0, -(r + 1) * 0.05, (c + 1) * 0.05), Vector3(0, -(r + 1) * 0.05, c * 0.05), Vector3.RIGHT,
				ShipMesh.FLAG_GOLD if edge or sun else ShipMesh.FLAG_BLUE)
	return m.build()
