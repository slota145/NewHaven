class_name MarketView
extends Node3D
## What moves at the fish markets (FishMarket): the fish that really lies there, the bell that rings when they open, and the
## gulls. Also tells CitizensView how a settler stands who buys.

const FAR := 150.0
const MOST := 90
const FLOCK := 8
const HANGING := 6
const RINGS := 14.0

var rig: CameraRig
var ears: SoundView
var _sim: Simulation
var _clock: SimClock
var _fish: Dictionary[StringName, MultiMesh] = {}
var _flock := MultiMesh.new()
var _markets: Dictionary[int, Market] = {}
var _counts: Dictionary[StringName, int] = {}
var _seconds := 0.0
var _material: Material


class Market:
	extends RefCounted
	var bell: MeshInstance3D
	var gulls: Array[MarketGull] = []
	var rings := 0.0
	var was_open := true


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_material = wood
	for what: StringName in [&"fish_grey", &"fish_red", &"dry_fish"]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = CitizenMeshes.load_of(what)
		multi.instance_count = MOST
		multi.visible_instance_count = 0
		_fish[what] = multi
		_node(multi, wood)
	_flock.transform_format = MultiMesh.TRANSFORM_3D
	_flock.use_custom_data = true
	_flock.mesh = PortMeshes.gull()
	_flock.instance_count = FLOCK
	_flock.visible_instance_count = 0
	var look := ShaderMaterial.new()
	look.shader = PortLifeView.GULL_SHADER
	_node(_flock, look)


func _node(multi: MultiMesh, material: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(_sim.region.size + 200, 80, _sim.region.size + 300))
	add_child(node)


func _process(delta: float) -> void:
	if _sim:
		update(delta if _clock == null or not _clock.paused else 0.0)


func update(delta: float) -> void:
	_seconds += delta
	_counts.clear()
	var birds := 0
	var houses := _sim.market.houses()
	var there: Dictionary[int, bool] = {}
	for b: Building in houses:
		there[b.id] = true
		var near := rig == null or b.middle().distance_to(Vector2(rig.target.x, rig.target.z)) < FAR
		var m: Market = _markets.get(b.id)
		if m == null:
			m = _new_market(b)
		m.bell.visible = near
		if near:
			birds = _live(b, m, delta, birds)
	for id: int in _markets.keys():
		if not there.has(id):
			_markets[id].bell.queue_free()
			_markets.erase(id)
	for what: StringName in _fish:
		_fish[what].visible_instance_count = _counts.get(what, 0)
	_flock.visible_instance_count = birds


func _new_market(b: Building) -> Market:
	var m := Market.new()
	m.bell = MeshInstance3D.new()
	m.bell.mesh = FishMarketModels.bell()
	m.bell.material_override = _material
	add_child(m.bell)
	m.was_open = MarketWork.open(_sim)
	var perches := FishMarketModels.perches()
	for i: int in 2:
		var perch := _at(b, Transform3D(Basis.IDENTITY, perches[(b.id + i) % perches.size()])).origin
		var angle := b.id * 1.7 + i * 2.2
		m.gulls.append(MarketGull.new(perch + Vector3(0, 0.2, 0), perch + Vector3(cos(angle) * 26.0, 13.0, sin(angle) * 26.0), b.id * 7 + i))
	_markets[b.id] = m
	return m


func _at(b: Building, local: Transform3D) -> Transform3D:
	return BuildingModels.within(b, local)


func _live(b: Building, m: Market, delta: float, birds: int) -> int:
	var open := MarketWork.open(_sim)
	if open and not m.was_open:
		m.rings = RINGS if _sim.tavern.attended(b) else 0.0
	m.was_open = open
	m.rings = maxf(m.rings - delta, 0.0)
	var swing := sin(_seconds * 5.2) * 0.75 * smoothstep(0.0, 4.0, m.rings)
	m.bell.global_transform = _at(b, Transform3D(Basis(Vector3.RIGHT, swing), FishMarketModels.BELL))
	var n := MarketWork.shown(_sim, b)
	var lies: Dictionary[int, Vector3] = {}
	var robbed: Array[int] = []
	for g: MarketGull in m.gulls:
		if g.slot >= 0 and (g.does == MarketGull.Does.BACK or g.does == MarketGull.Does.EAT):
			robbed.append(g.slot)
	for i: int in n:
		if i in robbed:
			continue
		var at := _at(b, FishMarketModels.slot(i))
		lies[i] = at.origin
		_put(&"fish_red" if i * 7 % 5 == 1 else &"fish_grey", at)
	if n > 8:
		for i: int in HANGING:
			_put(&"dry_fish", _at(b, FishMarketModels.hook(i, HANGING)))
	var asleep := not open or _sim.weather.raining()
	for g: MarketGull in m.gulls:
		if g.live(delta, lies, asleep) and ears:
			ears.play(&"gull", g.at)
		if not g.seen() or birds >= FLOCK:
			continue
		var turn := Basis(Vector3.UP, g.yaw) * Basis(Vector3.RIGHT, g.lean)
		_flock.set_instance_transform(birds, Transform3D(turn, g.at))
		_flock.set_instance_custom_data(birds, Color(g.wings, g.folded, 0, 0))
		birds += 1
		if g.has_fish():
			_put(&"fish_grey", Transform3D(turn.scaled(Vector3.ONE * 1.35), g.at + turn * Vector3(0, 0.02, 0.4)))
	return birds


func _put(what: StringName, at: Transform3D) -> void:
	var n: int = _counts.get(what, 0)
	if n < MOST:
		_fish[what].set_instance_transform(n, at)
		_counts[what] = n + 1


## Whether a gull is just now at the fish of this seller.
func thief(b: Building, turn: int) -> bool:
	var m: Market = _markets.get(b.id)
	if m == null:
		return false
	for g: MarketGull in m.gulls:
		if g.robs() and g.slot >= 0 and FishMarketModels.counter_of(g.slot) == turn % 2:
			return true
	return false


## Where a settler who buys is (direction in w), and the pose.
func look(c: Citizen, place: int, time: float) -> Array:
	var b: Building = _sim.buildings.buildings[c.building_id]
	var how := MarketWork.visit(place, time - _sim.market.shoppers[c.id].since, c.until_tick - time)
	return [stand(b, how[0]), MarketWork.buyer_pose(place, _seconds + c.id) if how[1] < 0.0 else how[1]]


static func stand(b: Building, local: Vector4) -> Vector4:
	var at := BuildingModels.within(b, Transform3D(Basis(Vector3.UP, local.w), Vector3(local.x, local.y, local.z)))
	return Vector4(at.origin.x, at.origin.y, at.origin.z, at.basis.get_euler().y)


func gulls_of(id: int) -> Array[MarketGull]:
	return _markets[id].gulls if _markets.has(id) else ([] as Array[MarketGull])
