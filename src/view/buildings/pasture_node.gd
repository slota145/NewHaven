class_name PastureNode
extends FieldNode
## A pasture: the meadow as it is, inside a rail fence with a gate that opens for whoever comes near. An open shed on an L, a
## trough, a hay rack, a block of salt and a haystack find their places by themselves; the stack is as large as the hay
## there really is. SheepView asks this node where the sheep may go, CitizensView where the shepherd works.

## Metres from the shearing place within which the shepherd watches and mows.
const WORK_REACH := 9.0

## Half the width of the shed, and where the nook begins (its roof covers x or z less than that).
var half := 2.5
var nook_from := -0.5
## Steps of the ground (0.25 m) that a shed can bridge.
var uneven := 2
## Where the shed stands (its space: PastureModels), if there was room for one.
var shed := Transform3D.IDENTITY
var has_shed := false
## Cells the sheep walk around, and all others (nearest to the shed first).
var solid: Dictionary[int, bool] = {}
var open_cells := PackedInt32Array()
var trough := Transform3D.IDENTITY
var rack := Transform3D.IDENTITY
var stack := Vector3.ZERO
var shearing := Vector2.ZERO
## Just inside the gate, and just outside.
var inside := Vector2.ZERO
var outside := Vector2.ZERO
## Whoever wants the gate open says so in every frame.
var gate_wanted := false

var _own: Dictionary[int, bool] = {}
var _leaf := MeshInstance3D.new()
var _leaf_yaw := 0.0
var _swing := 0.0
var _stack := MeshInstance3D.new()
var _stack_size := -1
var _rack_hay := MeshInstance3D.new()
static var _stacks: Dictionary[int, ArrayMesh] = {}


func setup(sim: Simulation, b: Building) -> void:
	_sim = sim
	_b = b
	_along_z = b.size.y > b.size.x
	order = b.cells.duplicate()
	for cell: int in b.cells:
		_own[cell] = true
	_find_gate()
	_place_shed()
	_place_things()


func scarecrow_cell() -> int:
	return -1


func share_out(_farmers: int) -> void:
	pass


func grow(_value: float, _waiting := 0) -> void:
	pass


## The fence is put up post by post, then comes the shed.
func show_work(progress: float) -> void:
	var m := MeshBuilder.new()
	var edges := _edges()
	var shown := edges.size() if progress >= 1.0 else floori(edges.size() * minf(progress / 0.6, 1.0))
	var gate := _b.door()
	for i: int in shown:
		var p: Vector2i = edges[i][0]
		var d: Vector2i = edges[i][1]
		var a := Vector3(p.x + maxi(d.x, 0), _sim.region.height_m(p.x, p.y), p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		if p + d == gate and _sim.region.index(p.x, p.y) == _cell(inside):
			PastureModels.gate_post(m, a)
			PastureModels.gate_post(m, a + along)
			continue
		PastureModels.fence(m, a, along, absi(p.x * 3 + p.y * 5 + d.x))
		# where the fence goes up or down a step, and at corners, it needs another post
		m.box(a + along - Vector3(0.065, 0.3, 0.065), a + along + Vector3(0.065, PastureModels.FENCE + 0.08, 0.065), PastureModels.POST)
	if has_shed and progress > 0.3:
		var one := MeshBuilder.new()
		_build_shed(one, 1.0 if progress >= 1.0 else (progress - 0.3) / 0.75)
		m.append(one, shed)
	if progress >= 1.0:
		_furnish(m)
		_finish()
	mesh = m.build() if not m.is_empty() else null


func _build_shed(m: MeshBuilder, progress: float) -> void:
	PastureModels.shed(m, 0.6, progress)


func _furnish(m: MeshBuilder) -> void:
	PastureModels.trough(m, trough)
	PastureModels.rack(m, rack)
	PastureModels.salt(m, _on(_beside(rack, Vector3(1.3, 0, 0))))
	_worn(m)


func _finish() -> void:
	if _leaf.get_parent():
		return
	for node: MeshInstance3D in [_leaf, _stack, _rack_hay]:
		node.material_override = material_override
		add_child(node)
	_leaf.mesh = PastureModels.gate()
	_stack.position = stack
	_rack_hay.mesh = CitizenMeshes.load_of(&"rack_hay")
	_rack_hay.transform = rack


func _process(delta: float) -> void:
	if _leaf.get_parent() == null:
		return
	_swing_gate(delta)
	var h := _b.herd
	var size := 0
	if h and h.hay > 0:
		size = clampi(ceili(float(h.hay) / maxi(Shepherding.hay_wanted(h), 1) * PastureModels.STACKS), 1, PastureModels.STACKS)
	if size != _stack_size:
		_stack_size = size
		if size and not _stacks.has(size):
			_stacks[size] = PastureModels.stack(size)
		_stack.mesh = _stacks[size] if size else null
	_rack_hay.visible = h != null and _sim.tick < h.fed_until and h.fed_until > 0


func _swing_gate(delta: float) -> void:
	_swing = move_toward(_swing, 1.0 if gate_wanted else 0.0, delta * 1.6)
	gate_wanted = false
	_leaf.basis = Basis(Vector3.UP, _leaf_yaw - smoothstep(0.0, 1.0, _swing) * 1.75)


# --- where things are ---------------------------------------------------------------------------------------

func _cell(p: Vector2) -> int:
	return _sim.region.index(floori(p.x), floori(p.y))


## A place on the ground.
func _on(p: Vector3) -> Vector3:
	return Vector3(p.x, _sim.region.height_m(floori(p.x), floori(p.z)), p.z)


static func _beside(at: Transform3D, by: Vector3) -> Vector3:
	return at * by


func herd() -> FarmHerd:
	return _b.herd


## Whether a sheep can be there.
func free_at(p: Vector2) -> bool:
	var cell := _cell(p)
	return _own.has(cell) and not solid.has(cell)


func owns(p: Vector2) -> bool:
	return _own.has(_cell(p))


func _find_gate() -> void:
	var gate := _b.door()
	outside = Vector2(gate) + Vector2(0.5, 0.5)
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var p := gate + d
		if _sim.region.in_bounds(p.x, p.y) and _own.has(_sim.region.index(p.x, p.y)):
			inside = Vector2(p) + Vector2(0.5, 0.5)
			break
	var out := outside - inside
	var y := _sim.region.height_m(floori(inside.x), floori(inside.y))
	var hinge := inside + out * 0.5 - Vector2(out.y, -out.x) * 0.5
	_leaf.position = Vector3(hinge.x, y, hinge.y)
	_leaf_yaw = atan2(-(-out.x), out.y)
	# from the hinge along the fence
	var along := Vector2(out.y, -out.x)
	_leaf_yaw = atan2(-along.y, along.x)


## On even ground, snug in a corner of the fence with its nook to the middle, neither far from the gate nor in its way.
@warning_ignore("integer_division")
func _place_shed() -> void:
	var map := _sim.region
	var middle := Vector2(_b.origin) + Vector2(_b.size) * 0.5
	var best := INF
	var wide := roundi(half * 2.0)
	for z: int in range(_b.origin.y, _b.origin.y + _b.size.y - wide + 1):
		for x: int in range(_b.origin.x, _b.origin.x + _b.size.x - wide + 1):
			var lo := 1000
			var hi := -1000
			var fits := true
			for i: int in wide * wide:
				var cell := map.index(x + i % wide, z + i / wide)
				if not _own.has(cell):
					fits = false
					break
				lo = mini(lo, map.heights[cell])
				hi = maxi(hi, map.heights[cell])
			var centre := Vector2(x + half, z + half)
			if not fits or hi - lo > uneven or centre.distance_to(inside) < half + 1.4:
				continue
			for r: int in 4:
				var nook := Vector2(1, 1).rotated(-r * PI * 0.5)
				var score := centre.distance_to(inside) * 0.5 + (hi - lo) * 3.0 - nook.normalized().dot((middle - centre).normalized() if middle != centre else Vector2.ZERO) * 3.0
				for i: int in wide:
					# cells behind the two outer walls
					for q: Vector2 in [centre - nook * (half + 0.5) + Vector2(nook.x, 0) * (i + 0.5), centre - nook * (half + 0.5) + Vector2(0, nook.y) * (i + 0.5)]:
						if _own.has(_cell(q)):
							score += 0.5
				if score < best:
					best = score
					has_shed = true
					shed = Transform3D(Basis(Vector3.UP, r * PI * 0.5), Vector3(centre.x, hi * RegionMap.HEIGHT_STEP, centre.y))


## A kind of pasture may have places of its own for these two. True = done.
func _place_rack() -> bool:
	return false


func _place_trough() -> bool:
	return false


## Then the smaller things around it.
func _place_things() -> void:
	var near := shed * Vector3(0.9, 0, 0.9) if has_shed else Vector3(inside.x, 0, inside.y)
	var gate := inside
	open_cells = _b.cells.duplicate()
	var list := Array(open_cells)
	list.sort_custom(func(a: int, c: int) -> bool:
		var da := Vector2(near.x, near.z).distance_squared_to(_middle(a))
		var dc := Vector2(near.x, near.z).distance_squared_to(_middle(c))
		return da < dc or da == dc and a < c)
	open_cells = PackedInt32Array(list)
	var roofed: Dictionary[int, bool] = {}
	var at_edge: Dictionary[int, bool] = {}
	for cell: int in open_cells:
		if has_shed:
			var local := shed.affine_inverse() * Vector3(_middle(cell).x, shed.origin.y, _middle(cell).y)
			if absf(local.x) < half and absf(local.z) < half:
				roofed[cell] = true
	for e: Array in _edges():
		at_edge[_sim.region.index((e[0] as Vector2i).x, (e[0] as Vector2i).y)] = true
	# the shed's outer walls stand at its edge: sheep go in and out over the nook only (SheepView._clear)
	if not _place_rack() and has_shed:
		rack = _put(_cell2(shed * Vector3(0.0, 0, 0.0)), atan2(shed.basis.x.x, shed.basis.x.z) - PI * 0.25)
	elif not has_shed:
		rack = _put(open_cells[mini(6, open_cells.size() - 1)], 0.0)
	solid[_cell2(rack.origin)] = true
	var found := 1 if _place_trough() else 0
	for cell: int in open_cells:
		if found == 2:
			break
		var c := _middle(cell)
		if roofed.has(cell) or solid.has(cell) or c.distance_to(gate) < 2.4 or found == 1 and c.distance_to(Vector2(trough.origin.x, trough.origin.z)) < 2.6:
			continue
		if at_edge.has(cell) != (found == 0) or _by_shed(c) < (1.2 if found == 0 else 1.8):
			continue
		if found == 1 and not _by_fence(cell, at_edge):
			continue
		if found == 0:
			var along := 0.0
			for d: Vector2i in PathGrid.NEIGHBOURS:
				if not _own.has(_cell(c + Vector2(d))):
					along = 0.0 if d.x == 0 else PI * 0.5
			trough = _put(cell, along)
		else:
			stack = _put(cell, 0.0).origin
			for d: Vector2i in PathGrid.NEIGHBOURS:
				solid[_cell(c + Vector2(d))] = true
		solid[cell] = true
		found += 1
	if found < 2:
		# a narrow plot: anywhere
		for cell: int in open_cells:
			if found < 2 and not solid.has(cell) and not roofed.has(cell) and _middle(cell).distance_to(gate) > 1.8:
				if found == 0:
					trough = _put(cell, 0.0)
				else:
					stack = _put(cell, 0.0).origin
				solid[cell] = true
				found += 1
	var best := INF
	shearing = inside
	var wish := shed * Vector3(half + 0.1, 0, half + 0.1) if has_shed else Vector3(inside.x, 0, inside.y)
	for cell: int in open_cells:
		var c := _middle(cell)
		var way := c.distance_to(Vector2(wish.x, wish.z))
		if way >= best or roofed.has(cell) or c.distance_to(gate) < 1.5:
			continue
		var room := true
		for i: int in 9:
			var q := c + Vector2(i % 3 - 1, floori(i / 3.0) - 1)
			room = room and free_at(q) and absf(_sim.region.height_m(floori(q.x), floori(q.y)) - _sim.region.height_m(floori(c.x), floori(c.y))) < 0.3
		if room:
			best = way
			shearing = c


## One step from the fence, with room for a large stack on all sides.
func _by_fence(cell: int, at_edge: Dictionary[int, bool]) -> bool:
	var c := _middle(cell)
	var near := false
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			if not free_at(c + Vector2(x, z)) or c.distance_to(inside) < 3.0:
				return false
			near = near or at_edge.has(_cell(c + Vector2(x, z)))
	return near


func _by_shed(p: Vector2) -> float:
	if not has_shed:
		return INF
	var local := shed.affine_inverse() * Vector3(p.x, shed.origin.y, p.y)
	return Vector2(maxf(absf(local.x) - half, 0.0), maxf(absf(local.z) - half, 0.0)).length() + 0.5


func _cell2(p: Vector3) -> int:
	return _cell(Vector2(p.x, p.z))


func _middle(cell: int) -> Vector2:
	return Vector2(_pos(cell)) + Vector2(0.5, 0.5)


func _put(cell: int, yaw: float) -> Transform3D:
	var c := _middle(cell)
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, _sim.region.height_m(floori(c.x), floori(c.y)), c.y))


## Where so many feet go, the grass is thin: at the gate, the trough, the rack and before the shed.
func _worn(m: MeshBuilder) -> void:
	var bare: Dictionary[int, bool] = {}
	for spot: Vector2 in [inside, Vector2(trough.origin.x, trough.origin.z), Vector2(rack.origin.x, rack.origin.z), shearing]:
		for i: int in 9:
			var p := spot + Vector2(i % 3 - 1, floori(i / 3.0) - 1)
			if owns(p) and (i % 2 == 0 and i != 4) == (RegionGenerator.hash01(_b.id + 3, floori(p.x), floori(p.y)) < 0.3):
				bare[_cell(p)] = true
	for cell: int in bare:
		var p := _pos(cell)
		var y := _sim.region.height_m(p.x, p.y) + 0.015
		var lo := Vector2(0.14, 0.14)
		var hi := Vector2(0.86, 0.86)
		var joined := 0
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if bare.has(_sim.region.index(q.x, q.y)) and absf(_sim.region.height_m(q.x, q.y) + 0.015 - y) < 0.05:
				joined += 1
				if d.x + d.y > 0:
					hi += Vector2(d) * 0.14
				else:
					lo += Vector2(d) * 0.14
		var r := RegionGenerator.hash01(_b.id + 4, p.x, p.y)
		var c := PastureModels.EARTH.lightened(0.05 * r)
		_bare(m, p, lo, hi, y, c)
		if joined < 4:
			# frayed at the rim, no straight lines
			var way := Vector2(0.22, 0.14) if r < 0.5 else Vector2(0.14, 0.22)
			_bare(m, p, Vector2(0.14, 0.14) + way * r - Vector2(0.1, 0.0), Vector2(0.72, 0.6) + way * r, y + 0.003, PastureModels.EARTH.darkened(0.06))


func _bare(m: MeshBuilder, p: Vector2i, lo: Vector2, hi: Vector2, y: float, c: Color) -> void:
	m.quad(Vector3(p.x + lo.x, y, p.y + lo.y), Vector3(p.x + hi.x, y, p.y + lo.y), Vector3(p.x + hi.x, y, p.y + hi.y), Vector3(p.x + lo.x, y, p.y + hi.y), Vector3.UP, c)


# --- the shepherd -------------------------------------------------------------------------------------------

## What the shepherd does and where at this moment (time in ticks). step: 0..1 of the chore.
func shepherd(h: FarmHerd, time: float) -> Job:
	var j := Job.new()
	j.does = &"stand"
	var u := clampf((time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0), 0.0, 1.0)
	j.step = u
	var t := Vector2(trough.origin.x, trough.origin.z)
	var r := Vector2(rack.origin.x, rack.origin.z)
	var s := Vector2(stack.x, stack.z)
	match h.chore:
		FarmHerd.Chore.WATER:
			_face(j, _step_to(t, 0.95), t)
			j.does = &"water"
		FarmHerd.Chore.HAY:
			if u < 0.45:
				_face(j, _step_to(s, 1.45), s)
			else:
				_face(j, _step_to(r, 1.35), r)
			j.does = &"fork"
		FarmHerd.Chore.MOW:
			var from := _work_cell(h.chore_from)
			var at := from
			for d: Vector2i in PathGrid.NEIGHBOURS:
				if free_at(from + Vector2(d) * 2.0) and free_at(from + Vector2(d)):
					at = from + Vector2(d) * 2.0
					break
			_face(j, from.lerp(at, u * 0.8), at + (at - from) * 2.0 if at != from else inside)
			j.does = &"mow"
		FarmHerd.Chore.SHEAR:
			_face(j, shearing + Vector2(0, -0.55), shearing + Vector2(0, 1))
			j.does = &"shear" if u > 0.14 and u < 0.9 else &"stand"
		FarmHerd.Chore.RAKE:
			var at := _work_cell(h.chore_from + 7)
			_face(j, at, at + Vector2(0, 1))
			j.does = &"fork"
		FarmHerd.Chore.WATCH:
			_face(j, _work_cell(h.chore_from + 3), _middle(open_cells[open_cells.size() >> 1]))
		FarmHerd.Chore.CLOSE:
			var spot := _step_to(r, 2.6)
			_face(j, spot, r)
			j.does = &"count"
		_:
			_face(j, inside, _middle(open_cells[0]))
	return j


## Bales of wool under the roof, in the corner.
func bale(i: int) -> Transform3D:
	var at := Vector3(-2.05, 0.24 + 0.41 * floori(i / 3.0), -2.05 + (i % 3) * 0.6)
	if has_shed:
		return shed * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.1 * (i % 2)), at)
	return Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(rack.origin.x - 0.3 + 0.6 * (i % 3), rack.origin.y + 0.24 + 0.41 * floori(i / 3.0), rack.origin.z + 1.0))


func _face(j: Job, at: Vector2, to: Vector2) -> void:
	var way := to - at
	j.at = Vector4(at.x, _floor(at), at.y, atan2(way.x, way.y) if way.length() > 0.05 else 0.0)


func _floor(p: Vector2) -> float:
	return _sim.region.height_m(floori(p.x), floori(p.y))


## So far from a thing, on the side where there is room, towards the shearing place.
func _step_to(thing: Vector2, far: float) -> Vector2:
	var way := (shearing - thing).normalized() if shearing.distance_to(thing) > 0.1 else Vector2.DOWN
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var at := thing + way.rotated(turn) * far
		if free_at(at) and _by_shed(at) > 0.55:
			return at
	return thing + way * far


## A cell in the open for this piece of work.
func _work_cell(pick: int) -> Vector2:
	for i: int in 12:
		var c := _middle(open_cells[absi(hash(Vector2i(pick, i))) % open_cells.size()])
		if free_at(c) and _by_shed(c) > 1.0 and c.distance_to(shearing) < WORK_REACH:
			return c
	return shearing
