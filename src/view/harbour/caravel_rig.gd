class_name CaravelRig
extends ShipRig
## Three slanting yards with their sails, a letter on the biggest, a foresail and a long thin pennant.

## For each mast: its place, the lower fore end and the upper after end of the yard, the lower corners of the sail
## (all z, y from the middle of the yard), and how full the sail is.
const SAILS: Array[Array] = [
	[CaravelLook.MAIN, Vector2(2.3, -1.5), Vector2(-2.5, 2.2), Vector2(2.0, -3.9), Vector2(-2.5, -3.7), 0.85],
	[CaravelLook.FORE, Vector2(1.35, -1.0), Vector2(-1.35, 1.2), Vector2(1.25, -2.7), Vector2(-1.3, -2.6), 0.5],
	[CaravelLook.MIZZEN, Vector2(1.6, -1.5), Vector2(-1.9, 1.7), Vector2(1.5, -1.75), Vector2(-2.0, -1.5), 0.5]]
const TACK := Vector2(7.6, 3.1)
const PENNANT := Color("#2f5796", 1.0)

static var _meshes: Array[ArrayMesh] = []

var _yards: Array[Node3D] = []
var _cloth: Array[MeshInstance3D] = []
var _rolls: Array[MeshInstance3D] = []
var _jib: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _meshes.is_empty():
		for i: int in 3:
			_meshes.append_array([_yard(SAILS[i]), _sail(SAILS[i], i == 0), _rolled(SAILS[i])])
		_meshes.append_array([_foresail(), _streamer()])
	var sails := cloth(water_y, &"swell", 0.05)
	for i: int in 3:
		var mast: Vector3 = SAILS[i][0]
		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, mast.z, mast.x)
		add_child(pivot)
		_yards.append(pivot)
		_part(pivot, _meshes[i * 3], wood)
		_cloth.append(_part(pivot, _meshes[i * 3 + 1], sails))
		_rolls.append(_part(pivot, _meshes[i * 3 + 2], wood))
	_jib = _part(self, _meshes[9], sails)
	_jib.position = Vector3(0, TACK.y, TACK.x)
	var flag := _part(self, _meshes[10], cloth(water_y, &"wave", 0.12))
	pennant = flag
	flag.position = Vector3(0, CaravelLook.MAIN.y - 0.25, CaravelLook.MAIN.x - 0.12)


static func _part(to: Node3D, mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = material
	to.add_child(p)
	return p


func pose(k: float, out: float) -> void:
	var open := smoothstep(0.0, 1.0, k)
	var rolled := 1.0 - smoothstep(0.05, 0.6, k)
	for i: int in 3:
		_yards[i].rotation.y = out * (2.1 if i == 0 else 1.8)
		# drawn up towards the slanting yard
		var a: Vector2 = SAILS[i][1]
		var b: Vector2 = SAILS[i][2]
		var slope := (b.y - a.y) / (b.x - a.x)
		var tall := lerpf(0.05, 1.0, open)
		_cloth[i].basis = Basis(Vector3(lerpf(0.2, 1.0, open), 0, 0), Vector3(0, tall, 0), Vector3(0, (1.0 - tall) * slope, 1))
		_cloth[i].position.y = (1.0 - tall) * (a.y - slope * a.x)
		_cloth[i].visible = k > 0.02
		_rolls[i].visible = rolled > 0.01
	_jib.visible = k > 0.1
	_jib.scale = Vector3.ONE * maxf(open, 0.01)


static func _at(p: Vector2, x := 0.0) -> Vector3:
	return Vector3(x, p.y, p.x)


## The yard hangs on one side of its mast.
static func _yard(sail: Array) -> ArrayMesh:
	var m := MeshBuilder.new()
	var a: Vector2 = sail[1]
	var b: Vector2 = sail[2]
	m.beam(_at(a.lerp(b, -0.06), 0.2), _at(a.lerp(b, 1.04), 0.2), 0.13, ShipMesh.YARD)
	m.beam(_at(a.lerp(b, 0.25), 0.2), _at(a.lerp(b, 0.7), 0.2), 0.19, ShipMesh.YARD)
	for t: float in [0.02, 0.35, 0.6, 0.97]:
		var p := _at(a.lerp(b, t), 0.2)
		m.box(p - Vector3(0.12, 0.07, 0.07), p + Vector3(0.12, 0.07, 0.07), ShipMesh.ROPE, true)
	return m.build()


## Cloth between the yard and the two lower corners, blown out to one side.
static func _sail(sail: Array, letter: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var columns := 24 if letter else 12
	var rows := 24 if letter else 12
	var at := func(c: int, r: int) -> Vector3:
		var u := c / float(columns)
		var v := r / float(rows)
		var p := (sail[1] as Vector2).lerp(sail[2], u).lerp((sail[3] as Vector2).lerp(sail[4], u), v)
		p.y += 0.25 * sin(PI * u) * v
		return _at(p, 0.27 + float(sail[5]) * sin(PI * minf(v * 0.85 + 0.08, 1.0)) * (1.0 - 0.7 * pow(absf(u * 2.0 - 1.0), 2.0)))
	for r: int in rows:
		for c: int in columns:
			var a: Vector3 = at.call(c, r)
			var b: Vector3 = at.call(c + 1, r)
			var d: Vector3 = at.call(c + 1, r + 1)
			var e: Vector3 = at.call(c, r + 1)
			var normal := (b - a).cross(e - a).normalized()
			@warning_ignore("integer_division")
			var color := ShipMesh.CLOTH[0 if c * 6 / columns % 2 else 2]
			if letter and _is_letter(c - 7, r - 11):
				color = Color(CaravelLook.BRASS, 1.0)
			m.quad(a, b, d, e, normal if normal.x > 0.0 else -normal, color)
	return m.build()


## An envelope of 10 × 7 cells with a seal in the middle.
static func _is_letter(x: int, y: int) -> bool:
	if x < 0 or x > 9 or y < 0 or y > 6:
		return false
	var edge := x == 0 or x == 9 or y == 0 or y == 6
	return edge or mini(x, 9 - x) == y or x in [4, 5] and y in [3, 4, 5]


static func _rolled(sail: Array) -> ArrayMesh:
	var m := MeshBuilder.new()
	var a: Vector2 = sail[1]
	var b: Vector2 = sail[2]
	var n := roundi(a.distance_to(b) / 0.55)
	for i: int in n:
		# it hangs in soft bags between the ties
		var from := a.lerp(b, i / float(n))
		var to := a.lerp(b, (i + 1) / float(n))
		var low := Vector2(0, -0.2)
		var thick := 0.24 + 0.07 * (i % 2)
		m.beam(_at(from + low, 0.22), _at(to + low, 0.22), thick, Color(ShipMesh.CLOTH[i % 3], 0.0))
		m.beam(_at(from + Vector2(0, 0.1), 0.22), _at(from + Vector2(0, -0.36), 0.22), 0.07, ShipMesh.ROPE)
	return m.build()


## The triangle between the bowsprit and the foremast; its tack is the origin.
static func _foresail() -> ArrayMesh:
	var m := MeshBuilder.new()
	const N := 10
	var head := Vector2(CaravelLook.FORE.x + 0.35, CaravelLook.FORE.y - 0.9) - TACK
	var clew := Vector2(CaravelLook.FORE.x + 0.9, 2.75) - TACK
	var at := func(c: int, r: int) -> Vector3:
		var v := r / float(N)
		var p := (head * (1.0 - v)).lerp(head.lerp(clew, v), c / float(N))
		return _at(p, 0.45 * sin(PI * c / float(N)) * sin(PI * (0.15 + 0.7 * v)))
	for r: int in N:
		for c: int in N:
			var a: Vector3 = at.call(c, r)
			var b: Vector3 = at.call(c + 1, r)
			var d: Vector3 = at.call(c + 1, r + 1)
			var e: Vector3 = at.call(c, r + 1)
			var normal := (d - a).cross(e - b).normalized()
			@warning_ignore("integer_division")
			m.quad(a, b, d, e, normal if normal.x > 0.0 else -normal, ShipMesh.CLOTH[0 if c / 3 % 2 else 2])
	return m.build()


static func _streamer() -> ArrayMesh:
	var m := MeshBuilder.new()
	const LONG := 26
	for c: int in LONG:
		var half := 0.24 * (1.0 - c / float(LONG)) + 0.03
		var z := -c * 0.1
		m.quad(Vector3(0, half, z), Vector3(0, half, z - 0.1), Vector3(0, -half, z - 0.1), Vector3(0, -half, z), Vector3.RIGHT, PENNANT)
	return m.build()
