class_name FellingView
extends Node3D
## Trees under the axe: the notch in the trunk, the fall, the tree lying on the ground losing its branches and being cut
## into logs, and the stumps that stay until a new tree grows. Everything follows from the woodcutter's hut
## (Building.target, felled_tick, work), so a loaded game looks the same. CitizensView asks here where to stand.

## Ticks a tree takes to fall.
const FALL_TICKS := 7.0
const STUMP := 0.45
## Part of cutting up during which the branches go; then the trunk is cut in two places.
const BRANCHES := 0.5
const CUTS: Array[float] = [0.75, 0.97]
## How long the trunk is above the stump, before scaling (leafy, conifer).
const LENGTH: Array[float] = [3.7, 5.1]

## A tree somebody works on: the woodcutters of a hut, or whoever clears a place (Forestry).
class Cut:
	extends RefCounted
	var target := -1
	## The tick when it fell (-1 = it stands), and how far it is cut through, or cut up (0..1).
	var felled := -1
	var share := 0.0
	## The governor's tree has its own time (ticks since it fell; INF = the time of the game).
	var clock := INF


## Draws the wood; it leaves out the trees that are drawn here (optional).
var region_view: RegionView
## The tree the governor is at (StrollMode; null = none), and how far those are cut up that they left lying (1 = three logs).
var governors: Cut
var left_lying: Dictionary[int, float] = {}
var _sim: Simulation
var _clock: SimClock
var _material: Material
var _pieces: Dictionary[StringName, MultiMesh] = {}
var _counts: Dictionary[StringName, int] = {}
var _stumps: MultiMesh
var _stumps_old := true
var _woods_of := -1
## Way each tree falls (radians), by cell.
var _ways: Dictionary[int, float] = {}


func setup(sim: Simulation, clock: SimClock, tree_material: Material) -> void:
	_sim = sim
	_clock = clock
	_material = tree_material
	_stumps = _multimesh(TreeMeshes.stump())
	var changed := func(_cells: PackedInt32Array) -> void: _stumps_old = true
	sim.events.trees_removed.connect(changed)
	sim.events.trees_grown.connect(changed)
	sim.events.roads_changed.connect(func(_a: Variant = null, _b: Variant = null) -> void: _stumps_old = true)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	_counts.clear()
	_take_over()
	var time := now()
	for cut: Cut in cuts(time):
		_draw(cut, time)
	for key: StringName in _pieces:
		_pieces[key].visible_instance_count = _counts.get(key, 0)
	if _stumps_old or _woods_of != _sim.forestry.version:
		_stumps_old = false
		_woods_of = _sim.forestry.version
		_show_stumps()


## A tree the axe has touched is drawn here in pieces, no longer with the wood.
func _take_over() -> void:
	if region_view == null:
		return
	var mine: Dictionary[int, bool] = {}
	for cut: Cut in cuts(now()):
		if cut.felled < 0 and cut.share > 0.04 or cut == governors and cut.felled >= 0 and _sim.region.has_tree(cut.target):
			mine[cut.target] = true
	var changed := PackedInt32Array()
	for cell: int in mine:
		if not region_view.left_out.has(cell):
			changed.append(cell)
	for cell: int in region_view.left_out:
		if not mine.has(cell) and _sim.region.has_tree(cell):  # (a fallen one is redrawn anyway)
			changed.append(cell)
	if changed.is_empty() and mine.size() == region_view.left_out.size():
		return
	region_view.left_out = mine
	if not changed.is_empty():
		region_view.rebuild_trees(changed)


## All trees somebody works on.
func cuts(time: float) -> Array[Cut]:
	var out: Array[Cut] = []
	for b: Building in _sim.buildings.buildings.values():
		if b.done and b.target >= 0:
			out.append(cut_of(b))
	for id: int in _sim.forestry.jobs:
		var cut := cut_by(id, time)
		if cut:
			out.append(cut)
	if governors:
		out.append(governors)
	for cell: int in _sim.governor.trunks:
		if governors == null or governors.target != cell:
			var cut := Cut.new()
			cut.target = cell
			cut.felled = 0
			cut.clock = 1000.0
			cut.share = left_lying.get(cell, 1.0)
			out.append(cut)
	return out


## The tree of a woodcutter's hut.
func cut_of(b: Building) -> Cut:
	var cut := Cut.new()
	cut.target = b.target
	cut.felled = b.felled_tick
	cut.share = ProductionSystem.cut_share(b, _sim.building_defs[b.def_id])
	return cut


## The tree somebody fells for the player (null = none now).
func cut_by(person: int, time: float) -> Cut:
	var j: Forestry.Job = _sim.forestry.jobs.get(person)
	var c: Citizen = _sim.population.citizens.get(person)
	if j == null or c == null or j.kind != Forestry.Kind.FELL or j.since < 0 or c.wood:
		return null
	var cut := Cut.new()
	cut.target = j.cell
	cut.felled = j.felled
	cut.share = Forestry.part(j, time)
	return cut


func now() -> float:
	return _sim.tick + _clock.alpha() if _clock else float(_sim.tick)


## 0 = stands, 1 = lies. Heavier at the end, with a small bounce.
static func fallen(b: Cut, time: float) -> float:
	if b.felled < 0:
		return 0.0
	var t := (time - b.felled if b.clock == INF else b.clock) / FALL_TICKS
	if t < 1.0:
		return pow(maxf(t, 0.0), 2.4)
	return 1.0 - 0.05 * absf(sin((t - 1.0) * 5.0)) * exp(-(t - 1.0) * 3.0)


## The tree in the cell as it stands (the same as RegionView draws it).
static func tree_at(map: RegionMap, cell: int) -> Transform3D:
	@warning_ignore("integer_division")
	var z := cell / map.size
	var x := cell % map.size
	var r1 := RegionGenerator.hash01(map.world_seed + 21, x, z)
	var r2 := RegionGenerator.hash01(map.world_seed + 22, x, z)
	var r3 := RegionGenerator.hash01(map.world_seed + 23, x, z)
	var s := 0.85 + 0.42 * r1
	return Transform3D(Basis(Vector3.UP, r2 * TAU).scaled(Vector3(s, s * (0.9 + 0.25 * r3), s)),
		Vector3(x + 0.2 + 0.6 * r3, map.height_m(x, z), z + 0.2 + 0.6 * r2))


static func tint_at(map: RegionMap, cell: int) -> Color:
	@warning_ignore("integer_division")
	var z := cell / map.size
	var x := cell % map.size
	var r1 := RegionGenerator.hash01(map.world_seed + 21, x, z)
	var r2 := RegionGenerator.hash01(map.world_seed + 22, x, z)
	var r3 := RegionGenerator.hash01(map.world_seed + 23, x, z)
	var tint := 0.82 + 0.36 * r3
	return Color(tint * (0.95 + 0.1 * r1), tint, tint * (0.9 + 0.15 * r2), 1.0)


## The way the tree falls: where there is room and the ground is level.
func way(cell: int) -> float:
	if _ways.has(cell):
		return _ways[cell]
	var map := _sim.region
	var root := tree_at(map, cell).origin
	var best := 0.0
	var least := INF
	for i: int in 8:
		var angle := i * PI / 4.0
		var cost := float(absi(hash(Vector2i(cell, i))) % 100) / 100.0
		for step: int in range(1, 7):
			var x := floori(root.x + sin(angle) * step)
			var z := floori(root.z + cos(angle) * step)
			if not map.in_bounds(x, z):
				cost += 20.0
				continue
			var to := map.index(x, z)
			if _sim.buildings.occupancy[to] or _sim.roads.has(to) or _sim.gardens.cells.has(to) or _sim.paths.is_water(to):
				cost += 20.0
			elif map.has_tree(to):
				cost += 4.0
			cost += absf(map.height_m(x, z) - root.y) * 3.0
		if cost < least:
			least = cost
			best = angle
	_ways[cell] = best
	return best


## Kind of the tree in the cell (also when it is cut).
func kind(cell: int) -> int:
	var i: int = _sim.region._tree_lookup().get(cell, -1)
	return _sim.region.tree_kinds[i] if i >= 0 else RegionMap.TREE_LEAFY


## Length of the lying trunk (m).
func length(cell: int) -> float:
	return LENGTH[kind(cell)] * tree_at(_sim.region, cell).basis.y.length()


## Ground under a point (m).
func _ground(at: Vector3) -> float:
	return _sim.region.surface_m(floori(at.x), floori(at.z))


## The lying (or falling) tree: from the stump along +y.
func _lying(b: Cut, time: float) -> Transform3D:
	var tree := tree_at(_sim.region, b.target)
	var angle := way(b.target)
	var ahead := Vector3(sin(angle), 0, cos(angle))
	var part := fallen(b, time)
	var thick := TreeMeshes.THICK * tree.basis.x.length()
	var long := length(b.target)
	var low := maxf(_ground(tree.origin + ahead * 0.4), _ground(tree.origin + ahead * long * 0.5) * 0.5 + _ground(tree.origin + ahead * 0.4) * 0.5)
	var end := maxf(_ground(tree.origin + ahead * long), low - long * 0.35)
	var lie := PI * 0.5 - atan2(end - low, long)
	var turned := Basis(Vector3.UP.cross(ahead), lie * part) * tree.basis
	var from := tree.origin + Vector3(0, STUMP, 0)
	var to := Vector3(tree.origin.x, low + thick, tree.origin.z) + ahead * 0.35
	return Transform3D(turned, from.lerp(to, smoothstep(0.35, 1.0, part)))


func _draw(b: Cut, time: float) -> void:
	var share := b.share
	var tint := tint_at(_sim.region, b.target)
	if b.felled < 0:
		if share <= 0.04:
			return
		_notch(b, share, tint)
		if region_view == null:
			return
		var root := tree_at(_sim.region, b.target)
		root.basis.y = root.basis.y.normalized()
		_put(&"stump", root, tint)
	var shape := kind(b.target)
	var at := _lying(b, time)
	var crowns := TreeMeshes.crown_count(shape)
	for i: int in crowns:
		# from the lowest branch to the top
		var gone := smoothstep(0.0, 0.05, share - BRANCHES * (i + 0.6) / crowns) if b.felled >= 0 else 0.0
		if i == 0 and shape == RegionMap.TREE_CONIFER:
			# the lowest branches of a conifer are in the way of the axe: they go first
			gone = 1.0 if b.felled >= 0 else smoothstep(0.05, 0.14, share)
		if gone < 1.0:
			var middle := TreeMeshes.crown_middle(shape, i)
			_put(StringName("crown%d_%d" % [shape, i]), at * Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - gone)), middle), tint)
	var third := LENGTH[shape] / 3.0
	for i: int in 3:
		# the logs roll a little apart where they are cut
		var apart := 0.0
		for cut: int in 2:
			if i > cut:
				apart += 0.14 * smoothstep(CUTS[cut] - 0.02, CUTS[cut] + 0.02, share)
		_put(StringName("log%d" % shape), at * Transform3D(Basis.IDENTITY, Vector3(0, third * i + apart, 0)), tint)


func _notch(b: Cut, share: float, tint: Color) -> void:
	var tree := tree_at(_sim.region, b.target)
	var angle := way(b.target)
	var thick := TreeMeshes.THICK * tree.basis.x.length()
	# pale wood where the axe has been, on the side of the fall and wider and wider
	var yaw := tree.basis.get_rotation_quaternion().get_euler().y
	var side := roundf(wrapf(angle - yaw, -PI, PI) / (PI * 0.5)) * PI * 0.5 + yaw
	var turned := Basis(Vector3.UP, side) * Basis.from_scale(Vector3(thick * 2.0 + 0.03, 0.05 + 0.13 * share, thick * (0.3 + 1.5 * share)))
	_put(&"notch", Transform3D(turned, Vector3(tree.origin.x, tree.origin.y + STUMP, tree.origin.z) + Vector3(sin(side), 0, cos(side)) * (thick * (0.87 - 0.75 * share) + 0.012)), tint)


## Where the worker of that number stands and looks to (w), and in z of the second value which tool work it is:
## [place, pose of citizen.gdshader without its phase (0 = just waits)].
func work_place(b: Cut, rank: int, time: float) -> Array:
	var tree := tree_at(_sim.region, b.target)
	var angle := way(b.target)
	var share := b.share
	var side := 1.0 if rank % 2 == 0 else -1.0
	var ahead := Vector3(sin(angle), 0, cos(angle))
	var across := Vector3(ahead.z, 0, -ahead.x)
	if b.felled < 0 or time - b.felled < FALL_TICKS + 1.0:
		# beside the trunk, never where it will fall; a step back when it goes
		var back := 0.45 if b.felled >= 0 else 0.0
		var from := (across * side - ahead * 0.35).normalized() * (1.0 + 0.16 * tree.basis.x.length() + back)
		var at := tree.origin + from
		return [Vector4(at.x, _ground(at), at.z, atan2(-from.x, -from.z)), 24.0 if b.felled < 0 and share < 1.0 else 0.0]
	var long := length(b.target)
	var along := 0.0
	if share < BRANCHES:
		along = lerpf(0.4, 0.9, floorf(share / BRANCHES * 3.0) / 2.0)
		if side < 0.0:
			along = 1.25 - along
	else:
		along = 0.333 if share < CUTS[0] else 0.68
		along += 0.1 * side
	var at := tree.origin + ahead * (0.35 + long * along) + across * side * (1.0 if share < BRANCHES else 0.86)
	return [Vector4(at.x, _ground(at), at.z, atan2(-across.x * side, -across.z * side)), 3.0 if share < 1.0 else 0.0]


func _show_stumps() -> void:
	var map := _sim.region
	var cells := _sim.production.stumps()
	for cut: Cut in cuts(now()):
		# where nothing shall grow again the stump goes with the last log
		if cut.felled >= 0 and _sim.forestry.cleared.has(cut.target):
			cells.append(cut.target)
	_stumps.instance_count = cells.size()
	for i: int in cells.size():
		var tree := tree_at(map, cells[i])
		var wide := tree.basis.x.length()
		tree.basis = tree.basis.orthonormalized().scaled(Vector3(wide, 1.0, wide))
		_stumps.set_instance_transform(i, tree)
		_stumps.set_instance_custom_data(i, tint_at(map, cells[i]))


func _put(key: StringName, at: Transform3D, tint: Color) -> void:
	if not _pieces.has(key):
		var mesh: ArrayMesh
		if key == &"notch":
			mesh = TreeMeshes.notch()
		elif key == &"stump":
			mesh = TreeMeshes.stump()
		elif key.begins_with("log"):
			mesh = TreeMeshes.log_piece(LENGTH[int(key.trim_prefix("log"))] / 3.0)
		else:
			mesh = TreeMeshes.crown(int(key.substr(5, 1)), int(key.substr(7)))
		_pieces[key] = _multimesh(mesh)
		_pieces[key].instance_count = 64
	var n: int = _counts.get(key, 0)
	if n >= _pieces[key].instance_count:
		return
	_pieces[key].set_instance_transform(n, at)
	_pieces[key].set_instance_custom_data(n, tint)
	_counts[key] = n + 1


func _multimesh(mesh: ArrayMesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _material
	node.custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(_sim.region.size + 8, 60, _sim.region.size + 8))
	add_child(node)
	return mm
