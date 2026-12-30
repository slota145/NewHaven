class_name CargoView
extends Node3D
## Goods waiting on the quay for a ship to the Old Continent, exactly as many as there are, and the harbour desk
## with its canopy, scales, ledger and letter box.

## Goods in one piece of the pile (a load of a porter).
const PER_LOAD := 8
const COLUMNS := 6
const MOST := 24
const LOOK_EVERY := 0.2

const POST := Color("#6b4527", 0.0)
const PLANKS: Array[Color] = [Color("#a9743f", 0.0), Color("#9a6736", 0.0), Color("#b5804a", 0.0)]
const NAVY := Color("#2c4a7c", 0.0)
const BRASS := Color("#d9a441", 0.0)

var _sim: Simulation
var _pile := Node3D.new()
var _loads: Array[MeshInstance3D] = []
## Beams and boards that keep the goods dry.
var _pallet := MeshInstance3D.new()
var _meshes: Dictionary[StringName, ArrayMesh] = {}
var _desk := MeshInstance3D.new()
var _material: Material
var _shown := ""
var _timer := 0.0


func setup(sim: Simulation, material: Material) -> void:
	_sim = sim
	_material = material
	_desk.mesh = desk()
	_desk.material_override = material
	add_child(_desk)
	add_child(_pile)
	_pallet.mesh = pallet()
	_pallet.material_override = material
	_pile.add_child(_pallet)
	_look()


func _process(delta: float) -> void:
	_timer -= delta
	if _sim and _timer <= 0.0:
		_timer = LOOK_EVERY
		_look()


## Pieces of the pile that can be seen.
func pieces() -> int:
	var n := 0
	for m: MeshInstance3D in _loads:
		n += 1 if m.visible else 0
	return n


## Where a sailor picks a load up.
func beside() -> Vector3:
	return _place(_sim.letters.porter_cell())


## Behind the desk, looking over it towards the water (deep below when there is no desk).
func clerk() -> Transform3D:
	if not _desk.visible:
		return Transform3D(Basis(), Vector3(0, -100, 0))
	return _desk.transform * Transform3D(Basis(), Vector3(0, 0, -0.48))


func _place(cell: int) -> Vector3:
	if cell < 0:
		return Vector3(0, -100, 0)
	var at := Walk.centre(cell, _sim.region.size)
	return Vector3(at.x, _sim.roads.height_m(floori(at.x), floori(at.y)), at.y)


func _look() -> void:
	var berth := _sim.harbour.berth()
	var pile := _sim.letters.pile_cell()
	var table := _sim.letters.desk_cell() if not _sim.letter_defs.is_empty() else -1
	# what is to go to the stores is in crates
	var parts: Dictionary[StringName, int] = {}
	var of: Dictionary[StringName, StringName] = {}
	for good: StringName in _sim.letters.quay:
		var n: int = _sim.letters.quay[good]
		var crates := 0 if good == HorseKeeping.HORSE else clampi(-_sim.letters.short(good), 0, n)
		if n > crates:
			parts[good] = n - crates
			of[good] = good
		if crates:
			var key := StringName("crated_" + good)
			parts[key] = crates
			of[key] = good
	var state := "%d %d %s %s" % [pile, table, parts, berth.out if berth else Vector2i.ZERO]
	if state == _shown:
		return
	_shown = state
	_desk.visible = table >= 0
	var turn := Basis(Vector3.UP, atan2(berth.out.x, berth.out.y)) if berth else Basis()
	_desk.transform = Transform3D(turn, _place(table))
	_pile.transform = Transform3D(turn, _place(pile))
	var tall: Array[float] = []
	tall.resize(COLUMNS)
	tall.fill(0.13)
	var i := 0
	var kinds := parts.keys()
	for good: StringName in kinds:
		if not _meshes.has(good):
			_meshes[good] = CitizenMeshes.piece_of(good)
	# broad things below, small ones on top
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		var wide := _meshes[a].get_aabb().size
		var narrow := _meshes[b].get_aabb().size
		return wide.x * wide.z > narrow.x * narrow.z if not is_equal_approx(wide.x * wide.z, narrow.x * narrow.z) else String(a) < String(b))
	_pallet.visible = not kinds.is_empty()
	for good: StringName in kinds:
		for k: int in CitizenMeshes.pieces_of(of[good], parts[good]):
			if i >= MOST:
				break
			if i >= _loads.size():
				var node := MeshInstance3D.new()
				node.material_override = _material
				_pile.add_child(node)
				_loads.append(node)
			var m := _loads[i]
			m.mesh = _meshes[good]
			m.visible = true
			var c := i % COLUMNS
			var box := m.mesh.get_aabb()
			@warning_ignore("integer_division")
			m.transform = Transform3D(Basis.from_scale(Vector3(0.75, 1.0, 1.0)),
				Vector3(-0.58 if c % 2 else 0.58, tall[c] - box.position.y, (c / 2 - 1) * 0.47))
			tall[c] += box.size.y
			i += 1
	for k: int in range(i, _loads.size()):
		_loads[k].visible = false


static func pallet() -> ArrayMesh:
	var b := MeshBuilder.new()
	for z: float in [-0.62, 0.0, 0.62]:
		b.box(Vector3(-1.2, 0.0, z - 0.06), Vector3(1.2, 0.08, z + 0.06), POST)
	for i: int in 8:
		b.box(Vector3(-1.2 + i * 0.302, 0.08, -0.78), Vector3(-0.92 + i * 0.302, 0.13, 0.78), PLANKS[i % 3], true)
	return b.build()


static func desk() -> ArrayMesh:
	var b := MeshBuilder.new()
	for x: float in [-1.2, 1.2]:
		b.box(Vector3(x - 0.07, 0, -0.77), Vector3(x + 0.07, 2.35, -0.63), POST)
		b.box(Vector3(x - 0.07, 0, 0.63), Vector3(x + 0.07, 2.05, 0.77), POST)
		b.beam(Vector3(x, 2.4, -0.85), Vector3(x, 2.05, 0.95), 0.12, POST)
		b.beam(Vector3(x, 1.7, 0.7), Vector3(x - signf(x) * 0.4, 2.05, 0.7), 0.08, POST)
	# the roof, higher at the back
	for i: int in 9:
		var x := -1.44 + i * 0.32
		var one := MeshBuilder.new()
		one.box(Vector3(x, 0, -1.05), Vector3(x + 0.31, 0.07 + 0.015 * (i % 2), 1.05), PLANKS[i % 3], true)
		b.append(one, Transform3D(Basis(Vector3.RIGHT, atan2(0.35, 1.8)), Vector3(0, 2.3, 0)))
	# the table
	b.box(Vector3(-0.85, 0.78, -0.16), Vector3(0.85, 0.86, 0.5), PLANKS[2], true)
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.08, 0.42]:
			b.box(Vector3(x - 0.05, 0, z - 0.05), Vector3(x + 0.05, 0.78, z + 0.05), POST)
	b.box(Vector3(-0.75, 0.55, 0.4), Vector3(0.75, 0.78, 0.45), PLANKS[1], true)
	# ledger
	b.box(Vector3(-0.24, 0.86, -0.08), Vector3(0.24, 0.88, 0.26), Color("#7a2f2a", 0.0))
	b.box(Vector3(-0.22, 0.88, -0.06), Vector3(-0.01, 0.91, 0.24), Color("#f4e8cc", 0.0))
	b.box(Vector3(0.01, 0.88, -0.06), Vector3(0.22, 0.91, 0.24), Color("#f4e8cc", 0.0))
	for i: int in 4:
		b.box(Vector3(-0.19, 0.91, -0.02 + i * 0.06), Vector3(-0.04, 0.913, 0.0 + i * 0.06), Color("#6d6a66", 0.0))
	# ink and a feather
	b.box(Vector3(0.32, 0.86, 0.1), Vector3(0.42, 0.95, 0.2), Color("#2a2f3a", 0.0))
	b.beam(Vector3(0.37, 0.94, 0.15), Vector3(0.45, 1.25, 0.1), 0.035, Color("#f7f4ec", 0.0))
	# scales
	b.box(Vector3(-0.72, 0.86, 0.1), Vector3(-0.44, 0.89, 0.24), BRASS)
	b.box(Vector3(-0.595, 0.89, 0.155), Vector3(-0.565, 1.3, 0.185), BRASS)
	b.box(Vector3(-0.78, 1.27, 0.155), Vector3(-0.38, 1.3, 0.185), BRASS, true)
	for x: float in [-0.76, -0.4]:
		b.box(Vector3(x - 0.008, 1.06, 0.16), Vector3(x + 0.008, 1.27, 0.176), BRASS)
		b.box(Vector3(x - 0.09, 1.03, 0.08), Vector3(x + 0.09, 1.06, 0.26), BRASS, true)
	# letter box with a letter looking out
	b.box(Vector3(0.52, 0.86, -0.02), Vector3(0.8, 1.06, 0.3), Color("#8a5a30", 0.0))
	b.box(Vector3(0.58, 1.06, 0.1), Vector3(0.74, 1.16, 0.13), Color("#f7ecd2", 0.0))
	b.box(Vector3(0.64, 1.09, 0.13), Vector3(0.68, 1.13, 0.14), Color("#b3261a", 0.0), true)
	# a navy pennant with a golden edge
	b.beam(Vector3(1.2, 2.1, 0.7), Vector3(1.75, 2.1, 0.7), 0.06, POST)
	b.box(Vector3(1.32, 1.35, 0.685), Vector3(1.7, 2.08, 0.715), NAVY, true)
	b.box(Vector3(1.32, 1.3, 0.68), Vector3(1.7, 1.36, 0.72), BRASS, true)
	b.box(Vector3(1.46, 1.62, 0.675), Vector3(1.56, 1.84, 0.725), BRASS, true)
	return b.build()
