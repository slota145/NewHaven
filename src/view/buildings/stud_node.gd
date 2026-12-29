class_name StudNode
extends CowPastureNode
## The pasture of a stud: a stable on an L around a cobbled yard with a stone trough (StudModels), a roofed hay rack and a
## post to scratch oneself on out in the grass. The lower halves of the stable doors stand open by day and are shut at night.
## StudView says in every frame which horse the groom is busy with (`cow`) and where it goes around on the long rope.

const BRUSHES := 0.8
## From the middle of a horse to somebody with its forefoot in the lap.
const AT_FOOT := Vector2(0.6, 0.61)
const LUNGE := 3.1
const SHUT := 19 * 60 + 40
const OPEN := 6 * 60 + 4
const RACK_ROOF := 1.9

## Where on its circle the horse on the long rope is, and which way it looks; how high its foot is held.
var round_at := Vector2.ZERO
var lift := 0.0
var post := Vector3.INF

var _leaves: Array[MeshInstance3D] = []
var _open := 1.0


func _init() -> void:
	half = StudModels.HALF
	nook_from = StudModels.YARD
	uneven = 3


func _build_shed(m: MeshBuilder, progress: float) -> void:
	StudModels.stable(m, 1.0, progress)


func _yard(x: float, z: float) -> Vector2:
	var p := shed * Vector3(x, 0, z)
	return Vector2(p.x, p.z)


func _in_yard(p: Vector2) -> bool:
	if not has_shed:
		return false
	var at := shed.affine_inverse() * Vector3(p.x, shed.origin.y, p.y)
	return absf(at.x) < half and absf(at.z) < half


func _floor(p: Vector2) -> float:
	return shed.origin.y + 0.03 if _in_yard(p) else super(p)


## In the yard, where the horses drink on their way out.
func _place_trough() -> bool:
	if not has_shed:
		return false
	trough = shed * Transform3D(Basis.IDENTITY, StudModels.TROUGH)
	for x: float in [1.5, 2.5, 3.5]:
		solid[_cell(_yard(x, 3.5))] = true
	return true


## Out in the grass with room for a horse on every side, not far from the stable; the scratching post a little further on.
func _place_rack() -> bool:
	if not has_shed:
		return false
	var found := false
	for cell: int in open_cells:
		var c := _middle(cell)
		if _by_shed(c) < 3.4 or c.distance_to(inside) < 3.2 or not _wide(c, 2):
			continue
		if not found:
			rack = _put(cell, atan2(shed.basis.x.x, shed.basis.x.z))
			found = true
		elif c.distance_to(Vector2(rack.origin.x, rack.origin.z)) > 5.0:
			post = _put(cell, 0.0).origin
			solid[cell] = true
			break
	return found


func _wide(c: Vector2, by: int) -> bool:
	for x: int in range(-by, by + 1):
		for z: int in range(-by, by + 1):
			if not free_at(c + Vector2(x, z)):
				return false
	return true


func _furnish(m: MeshBuilder) -> void:
	if has_shed:
		StudModels.trough(m, trough)
		_rack_roof(m)
	else:
		PastureModels.trough(m, trough)
	PastureModels.rack(m, rack)
	PastureModels.salt(m, _on(_beside(rack, Vector3(1.6, 0, 0))))
	if post.x != INF:
		StudModels.scratcher(m, post)
	_worn(m)


func _rack_roof(m: MeshBuilder) -> void:
	var one := MeshBuilder.new()
	for x: float in [-0.86, 0.86]:
		one.box(Vector3(x - 0.06, -0.2, -0.06), Vector3(x + 0.06, RACK_ROOF + 0.3, 0.06), StudModels.TIMBER, true)
		for s: float in [-1.0, 1.0]:
			one.beam(Vector3(x, RACK_ROOF - 0.35, 0), Vector3(x, RACK_ROOF, s * 0.42), 0.07, StudModels.TIMBER)
	var top := MeshBuilder.new()
	HouseModels._slopes(top, StudModels._look(), 0.72, RACK_ROOF - 0.08, 1.12, 0.0, 0.62, true, 1.0, HouseModels._dice(12, 3), 0.15)
	one.append(top, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	m.append(one, rack)


func _finish() -> void:
	super()
	if not has_shed or not _leaves.is_empty():
		return
	for i: int in 4:
		var leaf := MeshInstance3D.new()
		leaf.mesh = StudModels.leaf()
		leaf.material_override = material_override
		_leaves.append(leaf)
		add_child(leaf)
	_turn_leaves()


func _process(delta: float) -> void:
	super(delta)
	if _leaves.is_empty():
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var goal := 1.0 if minute >= OPEN and minute < SHUT else 0.0
	if goal != _open:
		_open = move_toward(_open, goal, delta * 0.7)
		_turn_leaves()


## Each pair opens towards the wall between its two doors.
func _turn_leaves() -> void:
	for i: int in 4:
		var first := i % 2 == 0
		var d := StudModels.DOORS[i % 2]
		var hinge := Vector2(d + (StudModels.DOOR - 0.04) * (1.0 if first else -1.0), StudModels.YARD)
		var a := smoothstep(0.0, 1.0, _open) * 1.72
		var way := Vector2((-1.0 if first else 1.0) * cos(a), sin(a))
		if i >= 2:
			hinge = Vector2(hinge.y, hinge.x)
			way = Vector2(way.y, way.x)
		_leaves[i].transform = shed * Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(hinge.x, 0.0, hinge.y))


## Milk there is none.
func bale(_i: int) -> Transform3D:
	return rack


func shepherd(h: FarmHerd, time: float) -> Job:
	if h.chore == FarmHerd.Chore.WATER and has_shed:
		var w := Job.new()
		w.step = clampf((time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0), 0.0, 1.0)
		_face(w, _yard(2.3, 2.35), _yard(2.3, 3.4))
		w.does = &"water"
		return w
	if h.chore not in [FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF, FarmHerd.Chore.LUNGE]:
		var usual := super(h, time)
		if usual.does == &"lure":
			usual.does = &"carrot"
		return usual
	var j := Job.new()
	var u := clampf((time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0), 0.0, 1.0)
	j.step = u
	j.does = &"stand"
	if cow.x == INF:
		_face(j, shearing + Vector2(0, -0.7), shearing + Vector2(0, 1))
		return j
	var at := Vector2(cow.x, cow.y)
	if h.chore == FarmHerd.Chore.LUNGE:
		_face(j, at, round_at)
		j.does = &"lunge"
		return j
	var ahead := Vector2(sin(cow.z), cos(cow.z))
	var side := Vector2(ahead.y, -ahead.x) * flank
	if h.chore == FarmHerd.Chore.HOOF:
		var spot := at + ahead * AT_FOOT.x + side * AT_FOOT.y
		_face(j, spot, spot - ahead)
		j.does = &"hoof" if u > 0.12 and u < 0.92 else &"stand"
		return j
	# from the shoulder to the rump in three places
	var along := lerpf(0.42, -0.62, floorf(clampf((u - 0.1) / 0.84, 0.0, 0.99) * 3.0) / 2.0)
	_face(j, at + ahead * along + side * BRUSHES, at + ahead * along)
	j.does = &"brush" if u > 0.1 and u < 0.94 else &"stand"
	return j
