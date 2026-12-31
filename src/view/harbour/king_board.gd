class_name KingBoard
extends Node3D
## The king's board on the quay (assets/concepts/military/sea_people_v01.jpg): three parchments with golden seals under a little
## roof, one, two and three swords for how hard it is. Above each hangs the first flag that was taken there, below are chalk
## strokes for all of them, and after the first hard one a golden spoon shines in the middle of the roof.

const WOOD := Color("#6b4527", 0.0)
const LIGHT := Color("#a9743f", 0.0)
const DARK := Color("#54351e", 0.0)
const PAPER := Color("#f0e1bd", 0.0)
const INK := Color("#6d5a45", 0.0)
const GOLD := Color("#d9a441", 0.0)
const STEEL := Color("#b9c0c6", 0.0)
const NAVY := Color("#2c4a7c", 0.0)
const CHALK := Color("#eee9dc", 0.0)
const COLUMN := 0.86
## Strokes that have room under a parchment.
const STROKES := 10
const LOOK_EVERY := 0.5
const FLAG_AT := 2.62

var _sim: Simulation
var _wood: Material
var _board := MeshInstance3D.new()
var _flags: Array[MeshInstance3D] = []
var _shown := ""
var _timer := 0.0


func setup(sim: Simulation, material: Material) -> void:
	_sim = sim
	_wood = material
	_board.material_override = material
	add_child(_board)
	var cloth := ShipRig.cloth(-100.0, &"wave", 0.03)
	for i: int in Commissions.LEVELS:
		var flag := MeshInstance3D.new()
		flag.mesh = RavenRig.flag_mesh()
		flag.material_override = cloth
		# it hangs down from the beam, the raven upright
		var size := flag.mesh.get_aabb()
		var wide := 0.78 / size.size.z
		flag.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * wide), Vector3((i - 1) * COLUMN, FLAG_AT, 0)) \
			* Transform3D(Basis.IDENTITY, -size.get_center())
		add_child(flag)
		_flags.append(flag)
	_look()


func _process(delta: float) -> void:
	_timer -= delta
	if _sim and _timer <= 0.0:
		_timer = LOOK_EVERY
		_look()


func _look() -> void:
	var cell := _sim.commissions.board_cell()
	var berth := _sim.harbour.berth()
	var state := "%d %s %s" % [cell, _sim.commissions.wins, berth.out if berth else Vector2i.ZERO]
	if state == _shown:
		return
	_shown = state
	visible = cell >= 0 and berth != null
	if not visible:
		return
	var at := Walk.centre(cell, _sim.region.size)
	transform = Transform3D(Basis(Vector3.UP, atan2(berth.out.x, berth.out.y)), Vector3(at.x, _sim.roads.height_m(floori(at.x), floori(at.y)), at.y))
	_board.mesh = board(_sim.commissions.wins)
	for i: int in _flags.size():
		_flags[i].visible = _sim.commissions.wins[i] > 0


## Its front looks towards +z; the back is the same, so that one can read it from both sides.
static func board(wins: Array[int]) -> ArrayMesh:
	var b := MeshBuilder.new()
	for x: float in [-1.36, 1.36]:
		b.box(Vector3(x - 0.09, 0, -0.09), Vector3(x + 0.09, 3.1, 0.09), WOOD)
		b.box(Vector3(x - 0.16, 0, -0.3), Vector3(x + 0.16, 0.14, 0.3), DARK)
		for z: float in [-1.0, 1.0]:
			b.beam(Vector3(x, 0.12, z * 0.26), Vector3(x, 0.62, z * 0.07), 0.08, DARK)
		b.box(Vector3(x - 0.11, 3.1, -0.11), Vector3(x + 0.11, 3.2, 0.11), GOLD, true)
	# a beam for the flags, the board itself, a sill
	b.box(Vector3(-1.5, 2.94, -0.06), Vector3(1.5, 3.05, 0.06), DARK, true)
	for i: int in 5:
		b.box(Vector3(-1.27, 0.72 + i * 0.29, -0.045), Vector3(1.27, 0.72 + i * 0.29 + 0.275, 0.045), LIGHT if i % 2 else Color("#9a6736", 0.0), true)
	b.box(Vector3(-1.3, 0.64, -0.1), Vector3(1.3, 0.72, 0.1), DARK, true)
	b.box(Vector3(-1.3, 2.17, -0.12), Vector3(1.3, 2.25, 0.12), NAVY, true)
	b.box(Vector3(-1.3, 2.25, -0.09), Vector3(1.3, 2.29, 0.09), GOLD, true)
	for back: bool in [false, true]:
		var face := MeshBuilder.new()
		for i: int in Commissions.LEVELS:
			_parchment(face, (i - 1) * COLUMN, i + 1, wins[i])
		b.append(face, Transform3D(Basis(Vector3.UP, PI if back else 0.0), Vector3.ZERO))
	if wins[Commissions.LEVELS - 1] > 0:
		_spoon(b)
	return b.build()


static func _parchment(b: MeshBuilder, x: float, level: int, won: int) -> void:
	var low := 1.12
	var tilt: float = [0.0, -0.02, 0.025][level - 1]
	b.box(Vector3(x - 0.33 + tilt, low, 0.045), Vector3(x + 0.33 + tilt, 2.08, 0.065), PAPER, true)
	b.box(Vector3(x - 0.36 + tilt, low - 0.03, 0.045), Vector3(x + 0.36 + tilt, low + 0.05, 0.095), Color("#dcc796", 0.0), true)
	b.box(Vector3(x - 0.03 + tilt, 2.03, 0.06), Vector3(x + 0.03 + tilt, 2.09, 0.1), GOLD, true)
	for i: int in 4:
		b.box(Vector3(x - 0.24 + tilt, 1.62 - i * 0.075, 0.066), Vector3(x + (0.24 if i % 3 else 0.12) + tilt, 1.645 - i * 0.075, 0.07), INK)
	# swords, points down
	for i: int in level:
		var sx := x + tilt + (i - (level - 1) * 0.5) * 0.17
		b.box(Vector3(sx - 0.018, 1.74, 0.066), Vector3(sx + 0.018, 1.92, 0.08), STEEL, true)
		b.box(Vector3(sx - 0.055, 1.92, 0.066), Vector3(sx + 0.055, 1.945, 0.085), GOLD, true)
		b.box(Vector3(sx - 0.015, 1.945, 0.066), Vector3(sx + 0.015, 2.0, 0.08), DARK, true)
	# the seal on its ribbon
	b.box(Vector3(x + 0.1 + tilt, 1.13, 0.066), Vector3(x + 0.16 + tilt, 1.27, 0.075), NAVY)
	b.box(Vector3(x + 0.19 + tilt, 1.15, 0.066), Vector3(x + 0.25 + tilt, 1.27, 0.075), NAVY)
	b.box(Vector3(x + 0.1 + tilt, 1.2, 0.066), Vector3(x + 0.25 + tilt, 1.35, 0.095), GOLD, true)
	# chalk on the lowest planks: every fifth stroke lies across the others
	for i: int in mini(won, STROKES):
		@warning_ignore("integer_division")
		var five := i / 5
		var from := x - 0.3 + five * 0.32
		if i % 5 < 4:
			b.box(Vector3(from + (i % 5) * 0.06, 0.8, 0.045), Vector3(from + (i % 5) * 0.06 + 0.022, 0.97, 0.052), CHALK)
		else:
			b.beam(Vector3(from - 0.03, 0.83, 0.052), Vector3(from + 0.24, 0.94, 0.052), 0.02, CHALK)


static func _spoon(b: MeshBuilder) -> void:
	b.box(Vector3(-0.2, 3.05, -0.1), Vector3(0.2, 3.13, 0.1), NAVY, true)
	b.box(Vector3(-0.025, 3.13, -0.025), Vector3(0.025, 3.5, 0.025), GOLD, true)
	b.box(Vector3(-0.09, 3.5, -0.03), Vector3(0.09, 3.72, 0.03), GOLD, true)
	b.box(Vector3(-0.06, 3.46, -0.03), Vector3(0.06, 3.76, 0.03), GOLD, true)
