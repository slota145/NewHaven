class_name PigPenNode
extends PastureNode
## A pig pen: the fence and the gate of a pasture, but a stone sty with a mossy roof, a long trough before it (`rack`) and
## a wallow. The mud is largest in autumn, dries in summer until the keeper pours water on it, and freezes in winter.
## PigsView asks where the mud is.

## Metres from the middle to the edge of the largest mud.
const WIDE := 2.9
const TILE := 0.25
const MUD: Array[Color] = [Color("#7d6240", 0.0), Color("#6a4e32", 0.0), Color("#573d28", BuildingModels.INSIDE), Color("#6d5a48", BuildingModels.INSIDE)]
const ICE: Array[Color] = [Color("#7d6240", 0.0), Color("#75604a", 0.0), Color("#9fb0b5", BuildingModels.INSIDE), Color("#b9cbd2", BuildingModels.INSIDE)]
## How large it is by season; and in summer when it has been watered.
const SIZES: Array[float] = [0.82, 0.55, 1.0, 0.8]
const WATERED := 0.82
const WINTER := 3

var wallow := Vector2.ZERO
## Size of the mud now, 0..1.
var mud := 0.0

var _mud := MeshInstance3D.new()
var _looks := Vector2(-1, -1)
var _meal: StringName = &""


## 0..1: how large the mud is now.
func mud_size(season: int, wet: bool, rain := false) -> float:
	if rain and season != WINTER:
		return 1.0
	return maxf(SIZES[season], WATERED if wet and season < 2 else 0.0)


func frozen() -> bool:
	return _sim.calendar.season(_sim.tick) == WINTER


func in_mud(p: Vector2, share := 1.0) -> bool:
	return p.distance_to(wallow) < _reach(p) * share


## A place in the mud.
func mud_spot(pick: float, share: float) -> Vector2:
	var p := wallow + Vector2.from_angle(pick * TAU)
	return wallow + Vector2.from_angle(pick * TAU) * _reach(p) * share


func _reach(p: Vector2) -> float:
	var a := (p - wallow).angle()
	return WIDE * mud * (0.8 + 0.12 * sin(a * 2.0 + _b.id) + 0.09 * sin(a * 5.0 + 1.3 * _b.id))


func setup(sim: Simulation, b: Building) -> void:
	super(sim, b)
	mud = SIZES[sim.calendar.season(sim.tick)]


func _build_shed(m: MeshBuilder, progress: float) -> void:
	StyModels.sty(m, 0.6, progress)


func _furnish(m: MeshBuilder) -> void:
	PastureModels.trough(m, trough)
	StyModels.trough(m, rack)
	_worn(m)


func _place_things() -> void:
	super()
	# no haystack here: its place is free again
	var cell := _cell2(stack)
	for d: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var other := _cell(_middle(cell) + Vector2(d))
		if other != _cell2(trough.origin) and other != _cell2(rack.origin):
			solid.erase(other)
	_place_wallow()


## Where the ground is even and there is room around, not before the gate and not under the roof.
func _place_wallow() -> void:
	var best := -INF
	wallow = shearing
	for at: int in open_cells:
		var c := _middle(at)
		if not free_at(c) or _by_shed(c) < 1.0:
			continue
		var y := _sim.region.height_m(floori(c.x), floori(c.y))
		var score := minf(c.distance_to(inside), 4.5) * 1.6 - c.distance_to(Vector2(rack.origin.x, rack.origin.z)) * 0.25
		for x: int in range(-3, 4):
			for z: int in range(-3, 4):
				var q := c + Vector2(x, z)
				if x * x + z * z < 11 and free_at(q) and _by_shed(q) > 0.6:
					score += 1.0 - 2.0 * minf(absf(_sim.region.height_m(floori(q.x), floori(q.y)) - y), 0.5)
		if score > best:
			best = score
			wallow = c


func _finish() -> void:
	if _leaf.get_parent():
		return
	for node: MeshInstance3D in [_leaf, _stack, _rack_hay, _mud]:
		node.material_override = material_override
		add_child(node)
	_leaf.mesh = PastureModels.gate()
	_rack_hay.transform = rack


func _process(delta: float) -> void:
	if _leaf.get_parent() == null:
		return
	_swing_gate(delta)
	var h := _b.herd
	var season := _sim.calendar.season(_sim.tick)
	mud = move_toward(mud, mud_size(season, h != null and _sim.tick < h.wet_until, _sim.weather.raining()), delta * 0.12)
	var looks := Vector2(roundf(mud * 12.0), float(season == WINTER))
	if looks != _looks:
		_looks = looks
		_mud.mesh = _make_mud(looks.x / 12.0, season == WINTER)
	# the trough empties while they eat
	var left := 0.0
	if h and h.fed_slot >= 0:
		left = clampf((h.fed_until - 30 * 60 + PigsView.MEAL - _sim.tick) / float(PigsView.MEAL), 0.0, 1.0)
	if h and h.chore == FarmHerd.Chore.FEED:
		left = clampf((_sim.tick - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0) - 0.2, 0.0, 1.0)
	_rack_hay.visible = left > 0.0
	if left > 0.0:
		var rich := h.pail > PigKeeping.FULL if h.pail else h.well_fed
		var meal: StringName = &"swill" if rich else &"peelings"
		if meal != _meal:
			_meal = meal
			_rack_hay.mesh = CitizenMeshes.load_of(meal)
		_rack_hay.transform = rack * Transform3D(Basis.from_scale(Vector3(1, lerpf(0.55, 1.0, left), 1)), Vector3.ZERO)


## Flat tiles, frayed at the rim, with a puddle in the middle.
func _make_mud(size: float, ice: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var was := mud
	mud = size
	var steps := ceili(WIDE * 1.15 / TILE)
	var from := (wallow / TILE).floor() * TILE
	var colors := ICE if ice else MUD
	for x: int in range(-steps, steps + 1):
		for z: int in range(-steps, steps + 1):
			var lo := from + Vector2(x, z) * TILE
			var c := lo + Vector2.ONE * TILE * 0.5
			var r := RegionGenerator.hash01(_b.id + 9, floori(c.x / TILE), floori(c.y / TILE))
			var far := c.distance_to(wallow) / maxf(_reach(c), 0.01) + (r - 0.5) * 0.16
			if far > 1.12 or not free_at(c) or _by_shed(c) < 0.5:
				continue
			var level := 0 if far > 0.93 else 1 if far > 0.7 else 2 if far > 0.4 or r < 0.12 else 3
			var y := _sim.region.height_m(floori(c.x), floori(c.y)) + 0.02 + 0.004 * (2 - absi(level - 1))
			var color := colors[level]
			color = Color(color.lightened(0.07 * r) if level < 3 else color.lightened(0.16 if r > 0.86 else 0.0), color.a)
			var hi := lo + Vector2.ONE * TILE
			m.quad(Vector3(lo.x, y, lo.y), Vector3(hi.x, y, lo.y), Vector3(hi.x, y, hi.y), Vector3(lo.x, y, hi.y), Vector3.UP, color)
			for d: Vector2i in PathGrid.NEIGHBOURS:
				# down the side of a step in the ground
				var next := c + Vector2(d) * TILE
				var drop := y - _sim.region.height_m(floori(next.x), floori(next.y)) - 0.02
				if floori(next.x) == floori(c.x) and floori(next.y) == floori(c.y) or drop < 0.1 or drop > 1.1 or next.distance_to(wallow) > _reach(next) * 1.05:
					continue
				var side := Vector3(d.x, 0, d.y)
				var along := Vector3(d.y, 0, -d.x) * TILE * 0.5
				var rim := Vector3(c.x, y, c.y) + side * (TILE * 0.5 + 0.012)
				m.quad(rim + along, rim - along, rim - along + Vector3.DOWN * drop, rim + along + Vector3.DOWN * drop, side, Color(color.darkened(0.12), color.a))
			if level == 1 and r > 0.8 or level == 2 and r > 0.94:
				# clods and hoof marks
				m.box(Vector3(lo.x + 0.05, y - 0.02, lo.y + 0.06), Vector3(lo.x + 0.18, y + 0.035, lo.y + 0.17), Color(color.darkened(0.1), color.a))
	mud = was
	return m.build() if not m.is_empty() else null


## So far from a thing, or a little farther, where no wall is.
func _step_to(thing: Vector2, far: float) -> Vector2:
	var way := (shearing - thing).normalized() if shearing.distance_to(thing) > 0.1 else Vector2.DOWN
	for more: float in [0.0, 0.6]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
			var at := thing + way.rotated(turn) * (far + more)
			if free_at(at) and _to_wall(at) > 0.35:
				return at
	return shearing


func _to_wall(p: Vector2) -> float:
	if not has_shed:
		return INF
	var at := shed.affine_inverse() * Vector3(p.x, shed.origin.y, p.y)
	return StyModels.to_wall(Vector2(at.x, at.z))


# --- the keeper ---------------------------------------------------------------------------------------------

func shepherd(h: FarmHerd, time: float) -> Job:
	var u := clampf((time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0), 0.0, 1.0)
	var j := Job.new()
	j.step = u
	match h.chore:
		FarmHerd.Chore.FEED:
			var t := Vector2(rack.origin.x, rack.origin.z)
			_face(j, _step_to(t, 1.05), t)
			j.does = &"feed" if u > 0.15 and u < 0.85 else &"pail"
		FarmHerd.Chore.WET:
			var way := (shearing - wallow).normalized() if shearing.distance_to(wallow) > 0.3 else Vector2.DOWN
			var at := wallow + way * 1.2
			for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
				var p := wallow + way.rotated(turn) * maxf(_reach(wallow + way.rotated(turn)) + 0.2, 1.0)
				if free_at(p) and _by_shed(p) > 0.6:
					at = p
					break
			_face(j, at, wallow)
			j.does = &"wet"
		FarmHerd.Chore.SCRATCH:
			_face(j, shearing + Vector2(0, -0.6), shearing + Vector2(0, 1))
			j.does = &"scratch" if u > 0.2 and u < 0.92 else &"stand"
		_:
			return super(h, time)
	return j
