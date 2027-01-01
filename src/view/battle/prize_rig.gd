class_name PrizeRig
extends BrigRig
## The captured raven carries the green sails it had, with deep blue patches among the old ones, our flag on its poles, and the crew's
## washing on two lines between the masts.

const NAVY: Array[Color] = [Color("#2c4f97", 1.0), Color("#2a4787", 1.0)]
const LINES: Array[Array] = [[5.35, 0], [6.9, 3]]
## What hangs there: a picture from above to below, and its colour.
const SHIRT: Array[String] = [".#...#.", "#######", "#######", "#.###.#", "..###..", "..###..", "..###.."]
const TROUSERS: Array[String] = ["#####", "#####", "##.##", "##.##", "##.##", "##.##", "##.##"]
const TOWEL: Array[String] = ["#####", "#####", "#####", "#####", "#####"]
const SOCK: Array[String] = ["##.", "##.", "##.", "###", "###"]
const WASHING: Array[Array] = [[SHIRT, Color("#f4efe2", 1.0)], [TROUSERS, Color("#3a62a8", 1.0)], [SOCK, Color("#d9a83a", 1.0)], [SOCK, Color("#b46ac0", 1.0)],
	[SHIRT, Color("#d98c8c", 1.0)], [TOWEL, Color("#e9d9a0", 1.0)], [TROUSERS, Color("#8a6a4a", 1.0)], [SOCK, Color("#f4efe2", 1.0)]]
const STITCH := 0.11

static var _sewn: Array[Array] = []
static var _ours: ArrayMesh
static var _washing: ArrayMesh
static var _ropes: ArrayMesh
static var _dark: ArrayMesh


func setup(wood: Material, water_y: float) -> void:
	if _sewn.is_empty():
		_sewn = ShipMesh.sails()
		for i: int in _sewn.size():
			_sewn[i][0] = _mended(RavenRig._patched(_sewn[i][0], i), i)
		_ours = ShipMesh.flag()
		_dark = RavenLook.darkened(ShipMesh.gaff())
		_hang_up()
	var canvas := cloth(water_y, &"swell", 0.07)
	for s: Array in _sewn:
		_sails.append([_part(s[0], canvas, s[1]), s[2]])
	_gaff = _part(_dark, wood, Vector3.ZERO)
	var waving := cloth(water_y, &"wave", 0.09)
	_part(_ours, waving, Vector3(0, 19.7, ShipMesh.MAIN_MAST))
	_part(_ours, waving, Vector3(0, 7.3, -11.0)).scale = Vector3.ONE * 0.8
	pennant = _part(null, waving, Vector3(0, 15.0, ShipMesh.FORE_MAST))
	pennant_size = 1.7
	_part(_ropes, wood, Vector3.ZERO)
	_part(_washing, cloth(water_y, &"swell", 0.05), Vector3.ZERO)


## New patches, in the only colour we had: two by two fields of the cloth.
static func _mended(mesh: ArrayMesh, sail: int) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	@warning_ignore("integer_division")
	var quads := colors.size() / 4
	var wide := 10 if quads == 70 else 7
	for n: int in 2:
		var at := floori(RegionGenerator.hash01(611 + sail, n, 4) * quads)
		for more: int in [0, 1, wide, wide + 1]:
			var q := at + more
			if q >= quads or more % wide and q % wide == 0:
				continue
			for k: int in 4:
				colors[q * 4 + k] = NAVY[(q + n) % 2]
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func _hang_up() -> void:
	var ropes := MeshBuilder.new()
	var m := MeshBuilder.new()
	var from := ShipMesh.FORE_MAST - 0.25
	var to := ShipMesh.MAIN_MAST + 0.25
	for line: Array in LINES:
		var y: float = line[0]
		var at := func(t: float) -> Vector3: return Vector3(0, y - 0.35 * 4.0 * t * (1.0 - t), lerpf(from, to, t))
		for i: int in 8:
			ropes.beam(at.call(i / 8.0), at.call((i + 1) / 8.0), 0.045, ShipMesh.ROPE)
		for i: int in 6:
			var what: Array = WASHING[(i + int(line[1])) % WASHING.size()]
			var picture: Array = what[0]
			var t := 0.12 + i * 0.145
			var p: Vector3 = at.call(t)
			for r: int in picture.size():
				var row: String = picture[r]
				for c: int in row.length():
					if row[c] == "#":
						var z := p.z - (c - row.length() * 0.5) * STITCH
						var high := p.y - r * STITCH
						m.quad(Vector3(0, high, z), Vector3(0, high, z - STITCH), Vector3(0, high - STITCH, z - STITCH), Vector3(0, high - STITCH, z), Vector3.RIGHT, (what[1] as Color).darkened(0.05 * ((r + c) % 2)))
			m.box(Vector3(-0.03, p.y - 0.03, p.z - 0.2), Vector3(0.03, p.y + 0.07, p.z - 0.14), Color("#c4935a", 1.0), true)
			m.box(Vector3(-0.03, p.y - 0.03, p.z + 0.14), Vector3(0.03, p.y + 0.07, p.z + 0.2), Color("#c4935a", 1.0), true)
	_ropes = ropes.build()
	_washing = m.build()
