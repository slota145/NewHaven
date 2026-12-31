class_name RavenRig
extends BrigRig
## Moss-green sails with patches of every other green there was in the shop, and the flag of the Raven Brotherhood: a bone-white
## raven with a golden spoon. When it gives up, the flags come down and somebody's shirt goes up.

const MOSS: Array[Color] = [Color("#2f5a3a", 1.0), Color("#295034", 1.0), Color("#356441", 1.0)]
const PATCHES: Array[Color] = [Color("#6f9c6c", 1.0), Color("#86a878", 1.0), Color("#4f7f58", 1.0)]
const FLAG_GREEN := Color("#23482f", 1.0)
const BONE := Color("#e6dcc0", 1.0)
const SPOON := Color("#e0ae3c", 1.0)
const RAVEN: Array[String] = [
	".........###........",
	".......##.###.......",
	"ooo..#######........",
	"ooo.....#####.......",
	".oooo...######......",
	"....o...#######.....",
	"........########....",
	".........########...",
	".........#########..",
	"..........########..",
	"............#######.",
	"...........#.#..####",
	"..........##.##...##"]
## Where the shirt hangs, on the pole at the stern, and how long all that takes (s).
const POLE := Vector3(0, 7.3, -11.0)
const LOWERS := 2.4

static var _sewn: Array[Array] = []
static var _raven: ArrayMesh
static var _shirt: ArrayMesh

var flags: Array[MeshInstance3D] = []
var _tops: Array[float] = []
var _white: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _sewn.is_empty():
		_sewn = ShipMesh.sails()
		for i: int in _sewn.size():
			_sewn[i][0] = _patched(_sewn[i][0], i)
		_raven = _flag_mesh()
		_shirt = _shirt_mesh()
	var canvas := cloth(water_y, &"swell", 0.07)
	for s: Array in _sewn:
		_sails.append([_part(s[0], canvas, s[1]), s[2]])
	_gaff = _part(RavenLook.darkened(ShipMesh.gaff()), wood, Vector3.ZERO)
	var waving := cloth(water_y, &"wave", 0.09)
	flags = [_part(_raven, waving, Vector3(0, 19.7, ShipMesh.MAIN_MAST)), _part(_raven, waving, POLE)]
	flags[1].scale = Vector3.ONE * 0.9
	for f: MeshInstance3D in flags:
		_tops.append(f.position.y)
	_white = _part(_shirt, waving, POLE)
	_white.visible = false


func dye() -> void:
	pass


## since: seconds since it gave up (below 0: it has not).
func give_up(since: float) -> void:
	var k := clampf(since / LOWERS, 0.0, 1.0)
	for i: int in flags.size():
		flags[i].position.y = _tops[i] - (_tops[i] - 5.6) * k
		flags[i].visible = k < 1.0
	_white.visible = k >= 1.0
	_white.position.y = lerpf(5.6, POLE.y, clampf(since / LOWERS - 1.0, 0.0, 1.0))


static func _patched(mesh: ArrayMesh, sail: int) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in range(0, colors.size() - 3, 4):
		@warning_ignore("integer_division")
		var quad := i / 4
		var c := MOSS[quad % 3]
		if RegionGenerator.hash01(501 + sail, quad, 1) < 0.075:
			c = PATCHES[(quad + sail) % 3]
		for k: int in 4:
			colors[i + k] = c
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func _flag_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	const W := 27
	const H := 17
	for r: int in H:
		# the end has seen better days
		var end := W - floori(RegionGenerator.hash01(77, r, 3) * 5.0)
		for c: int in end:
			var x := c - 3
			var y := r - 2
			var what := RAVEN[y][x] if y >= 0 and y < RAVEN.size() and x >= 0 and x < RAVEN[y].length() else "."
			var color := BONE if what == "#" else SPOON if what == "o" else FLAG_GREEN
			m.quad(Vector3(0, -r * 0.1, c * 0.1), Vector3(0, -r * 0.1, (c + 1) * 0.1), Vector3(0, -(r + 1) * 0.1, (c + 1) * 0.1), Vector3(0, -(r + 1) * 0.1, c * 0.1), Vector3.RIGHT, color)
	return m.build()


## The white flag is the cook's.
static func _shirt_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	const SHIRT: Array[String] = [
		"..##...##..",
		".#########.",
		"###########",
		"##.#####.##",
		"##.#####.##",
		"...##o##...",
		"...#####...",
		"...#####...",
		"...#####..."]
	for r: int in SHIRT.size():
		for c: int in SHIRT[r].length():
			if SHIRT[r][c] == ".":
				continue
			var white := Color("#f7f4ea", 1.0) if SHIRT[r][c] == "#" else Color("#c9a26a", 1.0)
			var z := 0.05 + c * 0.17
			m.quad(Vector3(0, -r * 0.17, z), Vector3(0, -r * 0.17, z + 0.17), Vector3(0, -(r + 1) * 0.17, z + 0.17), Vector3(0, -(r + 1) * 0.17, z), Vector3.RIGHT, white)
	return m.build()
