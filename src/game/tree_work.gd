class_name TreeWork
extends RefCounted
## The governor and their own trees (StrollMode): felling one, taking its branches off, cutting it into logs, and carrying
## these to a woodcutters' hut, where they can be split at the block, or straight to a store.

const AT_TREE := 2.0
const AT_TRUNK := 1.5
const PACE := 1.6
const PUT_DOWN := 2.5

var work := Lumbering.new()
var cut: FellingView.Cut
## Trees left half done (cell -> [stage, strokes at the branches, cuts]).
var _left: Dictionary[int, Array] = {}
var _rank := 0
var _chips := 9.0
var _chips_at := Vector4.ZERO
var _logs := MeshInstance3D.new()
var _put := 0.0
var _mode: StrollMode


func _init(mode: StrollMode) -> void:
	_mode = mode
	work.told.connect(mode.controls.note)
	work.hit.connect(_hit)
	work.falls.connect(_falls)
	work.lies.connect(_lies)
	work.done.connect(_done)


func setup(world: Node3D, wood: Material) -> void:
	_logs.mesh = CitizenMeshes.load_of(&"wood")
	_logs.material_override = wood
	_logs.hide()
	world.add_child(_logs)


func on() -> bool:
	return cut != null


func _felling() -> FellingView:
	return _mode.citizens.felling


func carried() -> int:
	return _mode.sim.governor.logs


# --- what is near -------------------------------------------------------------------------------------------------

## The nearest tree the governor may fell and get at (-1 = none).
func tree(reach := AT_TREE) -> int:
	var sim := _mode.sim
	var map := sim.region
	var at := _mode.walker.at
	var best := -1
	var near := reach
	var c := Vector2i(at.floor())
	for dz: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if not map.in_bounds(c.x + dx, c.y + dz):
				continue
			var cell := map.index(c.x + dx, c.y + dz)
			if not map.has_tree(cell):
				continue
			var root := FellingView.tree_at(map, cell).origin
			var d := at.distance_to(Vector2(root.x, root.z))
			if d < near and absf(root.y - _mode.walker.height) < 1.0 and sim.governor.may_fell(cell) == "" and _place_at(cell) >= 0:
				near = d
				best = cell
	return best


## On which side of it there is room to stand (-1 = nowhere).
func _place_at(cell: int) -> int:
	var c := FellingView.Cut.new()
	c.target = cell
	for rank: int in 2:
		var p: Vector4 = _felling().work_place(c, rank, 0.0)[0]
		if _mode.walker.free_at(Vector2(p.x, p.z)) and absf(p.y - _mode.walker.height) < 1.2:
			return rank
	return -1


## The nearest of their trees that lie around (-1 = none).
func trunk() -> int:
	var best := -1
	var near := AT_TRUNK
	for cell: int in _mode.sim.governor.trunks:
		var root := FellingView.tree_at(_mode.sim.region, cell).origin
		var way := _felling().way(cell)
		var from := Vector2(root.x, root.z)
		var to := from + Vector2(sin(way), cos(way)) * (_felling().length(cell) + 0.5)
		var d := Geometry2D.get_closest_point_to_segment(_mode.walker.at, from, to).distance_to(_mode.walker.at)
		if d < near:
			near = d
			best = cell
	return best


func half_done(cell: int) -> bool:
	return _left.has(cell)


## The nearest hut where the logs can be put down.
func hut() -> Building:
	var best: Building = null
	var near := INF
	for b: Building in _mode.sim.buildings.buildings.values():
		if _mode.sim.governor.room_at(b.id):
			var d := b.middle().distance_to(_mode.walker.at)
			if d < near:
				near = d
				best = b
	return best


func at_hut() -> bool:
	if carried() == 0:
		return false
	var b := _mode.logs.hut_near(_mode.walker.at, StrollMode.AT_BLOCK)
	return b != null and _mode.sim.governor.room_at(b.id)


# --- doing it -----------------------------------------------------------------------------------------------------

func begin(cell: int) -> void:
	_rank = maxi(_place_at(cell), 0)
	_mode.sim.submit(GovernorFellsCommand.new(cell, GovernorFellsCommand.What.CHOOSE))
	_take_on(cell)
	# the lowest branches of a conifer go with the first strokes
	var conifer := _felling().kind(cell) == RegionMap.TREE_CONIFER
	work.start(TreeMeshes.crown_count(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY), 5 if conifer else 4, 1 if conifer else 0)
	_look()


func go_on(cell: int) -> void:
	var was: Array = _left[cell]
	_left.erase(cell)
	_take_on(cell)
	cut.felled = 0
	cut.clock = 1000.0
	var conifer := _felling().kind(cell) == RegionMap.TREE_CONIFER
	work.start(TreeMeshes.crown_count(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY), 5 if conifer else 4, 1 if conifer else 0)
	work.stage = was[0]
	work.gone = was[1]
	work.cuts = was[2]
	work.resume()
	_look()


func _take_on(cell: int) -> void:
	cut = FellingView.Cut.new()
	cut.target = cell
	_felling().governors = cut
	_mode.walker.speed = 0.0
	_mode.walker.running = false


## From behind the stump, a little from the side: the axe is seen, and the tree falls away from the camera.
func _look() -> void:
	var root := FellingView.tree_at(_mode.sim.region, cut.target).origin
	var way := _felling().way(cut.target)
	var feet: Vector4 = _felling().work_place(cut, _rank, 0.0)[0]
	var side := Vector3(feet.x - root.x, 0, feet.z - root.z)
	var best := -INF
	var chosen := _mode.rig.yaw
	for turn: float in [PI - 0.75, PI + 0.75, PI - 1.1, PI + 1.1]:
		var yaw := way + turn
		var eye := root + Vector3(sin(yaw) * 6.0, 2.4, cos(yaw) * 6.0)
		var worth := _mode.walker.sight(root + Vector3(0, 1.2, 0), eye) - 0.15 * absf(angle_difference(yaw, _mode.rig.yaw)) \
				+ (0.45 if side.dot(Vector3(sin(yaw), 0, cos(yaw))) < 0.0 else 0.0)  # rather their face than their back
		if worth > best:
			best = worth
			chosen = yaw
	_mode.rig.yaw = wrapf(chosen, -PI, PI)
	_mode.rig._shown_yaw = _mode.rig.yaw - wrapf(_mode.rig.yaw - _mode.rig._shown_yaw, -PI, PI)
	_mode.rig.walk_pitch = clampf(_mode.rig.walk_pitch, 0.24, 0.4)


## Puts the axe away. What lies, lies, and can be gone on with.
func leave() -> void:
	if cut == null:
		return
	if cut.felled < 0:
		_mode.sim.submit(GovernorFellsCommand.new(cut.target, GovernorFellsCommand.What.LEAVE))
	elif work.busy():
		_left[cut.target] = [maxi(work.stage, Lumbering.Stage.BRANCHES), work.gone, work.cuts]
		_felling().left_lying[cut.target] = work.share() if not work.falling() else 0.0
	_let_go()


func _let_go() -> void:
	work.stop()
	_felling().governors = null
	cut = null
	if not _mode.walker.free_at(_mode.walker.at):
		_mode.walker.start(_mode.walker.at)


func step(delta: float) -> void:
	_chips += delta
	_put = maxf(_put - delta, 0.0)
	for cell: int in _left.keys():
		if not _mode.sim.governor.trunks.has(cell) and (cut == null or cut.target != cell):
			_left.erase(cell)
	if cut == null:
		return
	if cut.felled < 0 and not _mode.sim.region.has_tree(cut.target):
		leave()
		return
	work.step(delta)
	if cut == null:
		return
	cut.share = work.share()
	if work.since_fall > 0.0:
		cut.clock = work.since_fall * Lumbering.TICKS
	var place: Vector4 = _felling().work_place(cut, _rank, minf(cut.clock, 1000.0))[0]
	var w := _mode.walker
	var to := Vector2(place.x, place.z)
	var left := w.at.distance_to(to)
	var moved := minf(left, PACE * delta)
	w.at = w.at.move_toward(to, moved)
	w.walked += moved
	w.speed = PACE * 0.6 if left > 0.12 else 0.0
	w.yaw = lerp_angle(w.yaw, place.w if left < 0.5 else atan2(to.x - w.at.x, to.y - w.at.y), 1.0 - exp(-delta * 10.0))
	w.height = lerpf(w.height, w.ground(w.at), 1.0 - exp(-delta * 13.0))


## The pose of the figure (-1 = it walks or waits).
func pose() -> float:
	if cut == null or _mode.walker.speed > 0.0 or work.falling():
		return -1.0
	return (GovernorView.FELLS if cut.felled < 0 else GovernorView.CUTS) + work.stroke()


## Where the ring is drawn.
func aims_at() -> Vector3:
	var w := _mode.walker
	var ahead := Vector3(sin(w.yaw), 0, cos(w.yaw))
	return Vector3(w.at.x, w.height, w.at.y) + ahead * 0.95 + Vector3(0, FellingView.STUMP + 0.05 if cut.felled < 0 else 0.25, 0)


func show_at(body: Transform3D) -> void:
	_logs.visible = carried() > 0 or _put > 0.0
	if carried() > 0:
		_logs.transform = body * Transform3D(Basis.IDENTITY, CitizensView.LOAD * 1.04)
	_mode.citizens.governor_hit = _chips
	_mode.citizens.governor_chips = _chips_at


func hide_all() -> void:
	_logs.hide()
	_put = 0.0
	_chips = 9.0


func put_down(at: Transform3D) -> void:
	_logs.transform = at.translated(Vector3(0, 0.18, 0))
	_put = PUT_DOWN


func _hit(how: Chopping.Hit) -> void:
	var at := aims_at()
	_chips_at = Vector4(at.x, at.y, at.z, _mode.walker.yaw)
	if how != Chopping.Hit.MISS:
		_chips = 0.0
	_mode._hear(&"mallet" if how == Chopping.Hit.MISS else &"axe")


func _falls() -> void:
	cut.felled = 0
	cut.clock = 0.0
	_mode.sim.submit(GovernorFellsCommand.new(cut.target, GovernorFellsCommand.What.FELL))


func _lies() -> void:
	_mode.say_near(16.0, &"hail_felled")


func _done() -> void:
	_felling().left_lying[cut.target] = 1.0
	_let_go()
	_mode.controls.note("Trzy równe kłody! Weź je i zanieś do chaty drwala.")


## What the button says and does next.
func offer() -> void:
	var axe := UiTheme.symbol("axe")
	if work.falling():
		_mode.controls.offer("")
		_mode.controls.task("Uwaga, leci!")
		return
	_mode.controls.offer("Rąb!", axe, false, true)
	match work.stage:
		Lumbering.Stage.STANDS:
			_mode.controls.task("Rąb w pień, gdy kółka się zejdą.")
		Lumbering.Stage.BRANCHES:
			_mode.controls.task("Obrąb gałęzie, tu można szybko! Zostało: %d" % (work.strokes - work.gone))
		_:
			_mode.controls.task("Potnij pień, gdy kółka się zejdą. Cięcie %d z 2" % (work.cuts + 1))
