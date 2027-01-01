class_name FleetView
extends Node3D
## The settlement's own ships: down the slipway with a splash, rocking, under sail with a wake, and moored at a
## deck or at anchor. Their names are on both bows.

const DROPS := 90
## A drop is so long in the air (s).
const FALL := 1.15

var _sim: Simulation
var _clock: SimClock
## The foam around the hulls, and the wakes of all of them.
var _white: ShaderMaterial
var wakes: WakeView
var _nodes: Dictionary[int, Ship3D] = {}
var _drops := MultiMesh.new()
var _drops_node := MultiMeshInstance3D.new()
var _splash := 0.0
## The ship the governor is on (0 = none), where it is steered: x, z, direction, speed (m/s), or null: it goes as planned.
## On this ship the one at the bow is out of the way (0 = everybody stays), see BoardingView.
var cleared := 0
var aboard := 0
var _steered: Variant
var _steered_sail := 0.0
var _nets := NetsView.new()
## The catch in a hold, by how full it is (0..8).
var _heaps: Dictionary[int, ArrayMesh] = {}
## Bangs are heard and startle birds (CitizensView.bangs).
var citizens: CitizensView
var cannonade := CannonadeView.new()
var practice := PracticeView.new()
var _plain := ShaderMaterial.new()
var _delta := 0.0
## Where a crate is that somebody of the crew is pulling out of the water (INF = none).
var hooked := Vector3.INF
var _cook: ShaderMaterial
## A battle on the open sea: its ships instead of those of the settlement, and how much of its next step is over (0..1).
var battle: SeaBattle
var battle_part := 0.0
var _ashore: Dictionary[int, Ship3D] = {}
var _fighting: Dictionary[int, Boat] = {}


class Ship3D:
	extends Node3D
	var hull := Node3D.new()
	var look: ShipLook
	var rig: ShipRig
	var foam := MeshInstance3D.new()
	## Half its width and length at the water.
	var half := Vector2.ONE
	var ties := MeshInstance3D.new()
	var tied_to := Vector3i.ZERO
	var light := OmniLight3D.new()
	var crew := MultiMesh.new()
	## They have all gone into a rowing boat.
	var deserted := false
	## In a battle the hands are drawn by BattleCrew; only the helmsman, the one at the bow, the lookout and rowers stay here.
	var busy := false
	## What the crew wears.
	var outfit := &""
	## Whoever speaks for the ship (0 at the helm, 1 at the bow) does so for so long (s).
	var speaker := 0
	var speaks := 0.0
	var crew_node := MultiMeshInstance3D.new()
	## Mops of those who scrub the deck, and the suds before them.
	var mops := MultiMesh.new()
	var mops_node := MultiMeshInstance3D.new()
	var suds := MeshInstance3D.new()
	var wood := ShaderMaterial.new()
	## Of a warship: the planks, the ports, and how far each side is open (-x, +x).
	var planks: MeshInstance3D
	var guns: ShipGuns
	var open := Vector2.ZERO
	var oars: Oars
	## What was shown last of the broadsides of both sides, and where the balls left their guns.
	var heard: Array[float] = [-1.0, -1.0]
	var left: Dictionary[int, Vector3] = {}
	var fish := MeshInstance3D.new()
	## Smoke from the cook's chimney, and an awning that is up (1) or rolled together (0).
	var puffs: MultiMeshInstance3D
	var awning: MeshInstance3D
	var shade := 0.0
	## On big ships: the capstan and the lookout's spyglass; pennants for the launch.
	var capstan := MeshInstance3D.new()
	var glass := MeshInstance3D.new()
	var sun: MeshInstance3D
	## After a battle: holes, the top of the mast, and what of it was shown last.
	var wounds: ShipWounds
	## In a battle: how it leans.
	var sway: ShipSway
	var top: Node3D
	var hurt := 0
	## What of its dress is shown (ShipDress), and the figurehead and such.
	var shown := ""
	var finery: Node3D
	var dressing: Array[MeshInstance3D] = []
	var level := -1


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_white = WakeView.edge_look(_water())
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.16
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.mesh = drop
	_drops.instance_count = DROPS
	_drops_node.multimesh = _drops
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#e6f6f4")
	water.roughness = 0.4
	_drops_node.material_override = water
	_drops_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops_node.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(sim.region.size + 200, 60, sim.region.size + 300))
	_drops_node.visible = false
	add_child(_drops_node)
	var plain := _plain
	plain.shader = ShipView.SHADER
	plain.set_shader_parameter("water_y", _water())
	add_child(_nets)
	add_child(cannonade)
	cannonade.setup(sim)
	add_child(practice)
	practice.setup(sim)
	practice.broke.connect(func(at: Vector3) -> void:
		if citizens and citizens.ears:
			citizens.ears.play(&"load_down", at))
	_nets.setup(plain, sim.region.size, _water())


func _make(boat: Boat) -> Ship3D:
	var s := Ship3D.new()
	add_child(s)
	s.look = ShipLook.look_of(boat)
	s.rig = s.look.rig()
	s.wood.shader = ShipView.SHADER
	s.wood.set_shader_parameter("water_y", _water())
	s.add_child(s.hull)
	for mesh: ArrayMesh in s.look.ready_parts():
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = s.wood
		s.hull.add_child(part)
		if s.planks == null:
			s.planks = part
	s.hull.add_child(s.rig)
	s.rig.setup(s.wood, _water())
	for side: int in [-1, 1]:
		s.hull.add_child(name_text(boat, s.look, side))
	s.light.light_color = Color("#ffb84a")
	s.light.omni_range = 6.0
	s.light.position = s.look.lantern
	s.hull.add_child(s.light)
	s.foam.mesh = s.look.foam_part()
	s.foam.material_override = _white
	s.foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.foam.extra_cull_margin = 2.0
	s.add_child(s.foam)
	s.half = ShipLook.half_of(s.foam.mesh)
	s.ties.material_override = s.wood
	s.add_child(s.ties)
	s.crew.transform_format = MultiMesh.TRANSFORM_3D
	s.crew.use_custom_data = true
	var guest := GuestStyle.of(boat.kind)
	s.outfit = (boat.kind if guest else PersonMeshes.CORSAIR if boat.corsair else PersonMeshes.SAILOR if s.look.nest != Vector3.INF or s.look.armchair != Vector3.INF or s.look is PrizeLook else &"shipyard")
	s.crew.mesh = PersonMeshes.whole(s.outfit, guest != null and guest.female, true)
	s.crew.instance_count = 2 + s.look.more_hands.size() + (1 if s.look.nest != Vector3.INF else 0)
	s.crew_node.multimesh = s.crew
	var look := ShaderMaterial.new()
	look.shader = CitizensView.SHADER
	s.crew_node.material_override = look
	s.crew_node.custom_aabb = AABB(Vector3(-15, -3, -15), Vector3(30, 24, 30))
	s.hull.add_child(s.crew_node)
	s.mops.transform_format = MultiMesh.TRANSFORM_3D
	s.mops.use_custom_data = true
	s.mops.mesh = PersonMeshes.tool(&"mop")
	s.mops.instance_count = s.crew.instance_count
	s.mops_node.multimesh = s.mops
	s.mops_node.material_override = look
	s.mops_node.custom_aabb = s.crew_node.custom_aabb
	s.suds.material_override = s.wood
	for extra: Node3D in [s.mops_node, s.suds]:
		extra.visible = false
		s.hull.add_child(extra)
	s.fish.material_override = s.wood
	s.hull.add_child(s.fish)
	if s.look.capstan != Vector3.INF:
		s.capstan.mesh = GalleonLook.capstan_mesh()
		s.capstan.position = s.look.capstan
	if s.look.nest != Vector3.INF:
		s.glass.mesh = spyglass()
	for extra: MeshInstance3D in [s.capstan, s.glass]:
		extra.material_override = s.wood
		s.hull.add_child(extra)
	if s.look.chimney != Vector3.INF:
		_light_stove(s)
	var shade := s.look.awning()
	if shade:
		s.awning = MeshInstance3D.new()
		s.awning.mesh = shade
		s.awning.material_override = ShipRig.cloth(_water(), &"wave", 0.0)
		s.awning.visible = false
		s.hull.add_child(s.awning)
	if not s.look.rowers.is_empty():
		s.oars = Oars.new()
		s.hull.add_child(s.oars)
		s.oars.setup(s.look, s.wood)
	var lines := s.look.dressing()
	for i: int in lines.size():
		var line := MeshInstance3D.new()
		line.mesh = lines[i]
		line.material_override = ShipRig.cloth(_water(), &"wave", 0.05) if i else s.wood
		s.hull.add_child(line)
		s.dressing.append(line)
	return s


const PUFFS := 9

func _light_stove(s: Ship3D) -> void:
	if _cook == null:
		_cook = ShaderMaterial.new()
		_cook.shader = BuildingsView.SMOKE_SHADER
	var puff := BoxMesh.new()
	puff.size = Vector3.ONE * 0.34
	puff.material = _cook
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = puff
	many.instance_count = PUFFS
	for k: int in PUFFS:
		many.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 0.7), Vector3.ZERO))
		many.set_instance_custom_data(k, Color(float(k) / PUFFS, absi(hash(k)) % 100 / 100.0, 0, 0))
	s.puffs = MultiMeshInstance3D.new()
	s.puffs.multimesh = many
	s.puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.puffs.custom_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 8, 16))
	s.puffs.visible = false
	s.add_child(s.puffs)


## The cook makes soup whenever somebody is on board and nobody shoots; the awning goes up at a pier, in daylight or not.
func _comforts(boat: Boat, s: Ship3D, pose: Vector3, speed: float) -> void:
	if s.puffs:
		var minute := _sim.calendar.minute_of_day(_sim.tick)
		s.puffs.visible = battle == null and boat.phase not in [Boat.Phase.SLIDE, Boat.Phase.REST, Boat.Phase.HAUL] and minute >= 5 * 60 + 30 and minute < 21 * 60
		if s.puffs.visible:
			# it stays a little behind a ship under way
			var back := Vector3(-sin(pose.z), 0, -cos(pose.z)) * clampf(speed, 0.0, 1.5) * 0.8
			s.puffs.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP + back, Vector3.BACK), s.hull.transform * s.look.chimney)
			_cook.set_shader_parameter("gale", RainView.gale)
	if s.awning:
		var up := boat.phase == Boat.Phase.MOORED and boat.has_place and boat.id != aboard and not boat.leaving and RainView.gale < 0.3
		s.shade = move_toward(s.shade, 1.0 if up else 0.0, _delta * 0.7)
		s.awning.visible = s.shade > 0.01
		var k := smoothstep(0.0, 1.0, s.shade)
		# it is drawn from the mast to the stern
		var front := s.awning.mesh.get_aabb().end.z
		s.awning.transform = Transform3D(Basis.from_scale(Vector3(1, 1, k)), Vector3(0, 0, front * (1.0 - k)))


## The name of a ship on one side of its bow.
static func name_text(boat: Boat, look: ShipLook, side: int) -> Label3D:
	var text := Label3D.new()
	text.text = boat.name
	text.font_size = 64
	text.pixel_size = 0.0042
	text.width = 420
	text.outline_size = 0
	text.modulate = Color("#e6dcc0") if boat.corsair else Color("#f3e3b4")
	text.double_sided = false
	text.shaded = true
	text.transform = look.name_board(side) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.012))
	# long names are written smaller
	var long := ThemeDB.fallback_font.get_string_size(boat.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * text.pixel_size
	text.pixel_size *= minf(1.0, look.name_width / maxf(long, 0.1))
	text.visibility_range_end = 60.0
	return text


## The sun of amber at the bow.
static func amber_sun(look: ShipLook, wood: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var m := MeshBuilder.new()
	AmberView.thing(m, &"amber_sun")
	out.mesh = m.build()
	out.material_override = wood
	out.transform = sun_place(look, false)
	return out


## Where it sits: a figurehead takes its place, then it shines under the feet of that.
static func sun_place(look: ShipLook, figure: bool) -> Transform3D:
	if figure:
		return Transform3D(Basis.from_scale(Vector3.ONE * look.sun_size * 0.7), look.figure + Vector3(0, -0.6, 0.1) * look.figure_size)
	return Transform3D(Basis.from_scale(Vector3.ONE * look.sun_size), look.sun)


## Three brass tubes, looking along +z from the eye.
static func spyglass() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 3:
		var r := 0.035 + 0.017 * i
		m.box(Vector3(-r, -r, i * 0.17), Vector3(r, r, (i + 1) * 0.17), ShipMesh.GOLD if i % 2 else ShipMesh.GOLD_LIGHT, true)
	return m.build()


## Ships afloat, by number.
func hulls() -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	for id: int in _nodes:
		var boat: Boat = _boats().get(id)
		if battle:
			var at := battle.ship(id).at
			out[id] = Vector3(at.x, _water() + 1.5, at.y)
		elif boat and boat.phase in [Boat.Phase.REST, Boat.Phase.SAIL, Boat.Phase.MOORED, Boat.Phase.VOYAGE, Boat.Phase.HELM, Boat.Phase.TO_YARD]:
			var pose := boat.pose(_sim.tick)
			out[id] = Vector3(pose.x, _water() + 1.5, pose.y)
	return out


func _water() -> float:
	return _sim.region.water_level_m() - 0.1


func _process(delta: float) -> void:
	if _sim == null:
		return
	_delta = delta
	var boats := _boats()
	for id: int in _nodes.keys():
		if not boats.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
	var time := _time()
	var now := Waves.clock()
	var night := PortLifeView.night_of(_sim) if battle == null else 0.0
	_splash = 0.0
	if wakes and aboard == 0:
		wakes.steered = false
	_nets.begin()
	for id: int in boats:
		if not _nodes.has(id):
			_nodes[id] = _make(boats[id])
		_as_new(boats[id])
		if id != aboard:
			_show(boats[id], _nodes[id], time, now, night)
	_nets.end()
	if battle:
		return  # the rest is in SeaBattleView
	cannonade.begin()
	for id: int in _nodes:
		if _nodes[id].guns and boats.has(id):
			_broadsides(boats[id], _nodes[id], time)
	cannonade.finish()
	practice.show_at(time, delta, _water())
	if _splash <= 0.0 and _drops_node.visible:
		_drops_node.visible = false


## Moves the ship the governor is on at once, and says where its hull is now.
func show_aboard(id: int, steered: Variant, sail: float) -> Transform3D:
	aboard = id
	if wakes:
		wakes.steered = steered != null
	_steered = steered
	_steered_sail = sail
	var boats := _boats()
	if not _nodes.has(id):
		_nodes[id] = _make(boats[id])
	_as_new(boats[id])
	_show(boats[id], _nodes[id], _time(), Waves.clock(), PortLifeView.night_of(_sim) if battle == null else 0.0)
	return _nodes[id].hull.transform


func _boats() -> Dictionary[int, Boat]:
	return _fighting if battle else _sim.fleet.boats


func _time() -> float:
	return battle.time() + battle_part / SeaBattle.STEPS if battle else _sim.tick + (_clock.alpha() if _clock else 0.0)


## Out to a battle (the ships of the settlement are out of sight meanwhile), or back (null).
func go_to(b: SeaBattle) -> void:
	aboard = 0
	_steered = null
	if battle:
		for id: int in _nodes:
			_nodes[id].queue_free()
		_nodes = _ashore
		_ashore = {}
		_fighting.clear()
	elif b:
		_ashore = _nodes
		_nodes = {}
		for id: int in _ashore:
			_ashore[id].visible = false
	battle = b
	practice.visible = b == null
	_plain.set_shader_parameter("water_y", _water() - (4.0 if b else 0.0))
	if b == null:
		return
	for s: BattleShip in b.ships:
		if s.boat.track.is_empty():
			s.boat.add_key(0.0, s.at, rad_to_deg(s.yaw))
		_fighting[s.id] = s.boat
		_nodes[s.id] = _make(s.boat)


func ship_node(id: int) -> Ship3D:
	return _nodes.get(id)


static func _room(yard: Building) -> Transform3D:
	var centre := ProductionSystem.centre(yard)
	return Transform3D(Basis(Vector3.UP, yard.rotation * PI * 0.5), Vector3(centre.x, yard.base_height * RegionMap.HEIGHT_STEP, centre.y))


func _show(boat: Boat, s: Ship3D, time: float, now: float, night: float) -> void:
	s.visible = boat.phase != Boat.Phase.AWAY
	if not s.visible:
		return
	var pose := boat.pose(time)
	var before := boat.pose(time - 0.5)
	var speed := Vector2(pose.x - before.x, pose.y - before.y).length() * 2.0
	var sails := boat.sails(time)
	if boat.id == aboard and _steered != null:
		var s4: Vector4 = _steered
		pose = Vector3(s4.x, s4.y, s4.z)
		speed = absf(s4.w) / Helm.TOP
		sails = _steered_sail
	elif battle:
		var other := battle.ship(boat.id)
		pose = other.ahead_in(battle_part * SeaBattle.STEP_SECONDS)
		speed = other.speed / Helm.TOP
		sails = other.sail
	var fast := clampf(speed / FleetSystem.SPEED, 0.0, 1.0)
	var rocking := ShipView.rocking(now * 1.25 + boat.id * 1.7, fast * 0.6 + 0.25, sails)
	rocking = ShipView.on_waves(pose, s.half) * rocking
	var level := Transform3D(Basis(Vector3.UP, pose.z), Vector3(pose.x, _water(), pose.y))
	rocking = _kicked(boat, time) * rocking
	if s.sway:
		rocking.basis = s.sway.lean_of().basis * rocking.basis
	var afloat := 1.0
	var yard: Building = _sim.buildings.buildings.get(boat.yard)
	if boat.phase in [Boat.Phase.SLIDE, Boat.Phase.HAUL] and yard:
		# how far down the slipway it is; its bow looks at the land
		var room := _room(yard)
		var big := ShoreFace.yard(yard).big
		var z := (room.affine_inverse() * Vector3(pose.x, 0, pose.y)).z
		var at := room * (BigYardModels.on_slip(ShipyardModels.high_of(yard), z, s.look.foot) if big else ShipyardModels.on_slip(ShipyardModels.high_of(yard), z, s.look.foot))
		afloat = smoothstep(20.0, 28.0, z) if big else smoothstep(9.0, 13.0, z)
		s.hull.transform = at * Transform3D(Basis.IDENTITY.slerp(rocking.basis.orthonormalized(), afloat), rocking.origin * afloat)
		_throw(at, pose, 0.0 if boat.phase == Boat.Phase.HAUL else (smoothstep(4.0, 9.0, z + s.look.seaward * 0.6) if big else smoothstep(2.5, 6.0, z)) * clampf(speed * 1.6, 0.0, 1.0), now, 1.75 + s.look.seaward * 0.1 if big else 1.0)
	else:
		# it swings for a while after the launch
		var since := time - boat.end_tick() if boat.phase == Boat.Phase.REST else 99.0
		rocking.basis = rocking.basis * Basis(Vector3.BACK, 0.16 * exp(-since / 9.0) * sin(now * 2.1))
		s.hull.transform = level * rocking
	s.foam.visible = afloat > 0.5
	s.foam.transform = level.scaled_local(Vector3(1.0 + 0.05 * sin(now * 1.7 + boat.id), 1.0, 1.0))
	if wakes and afloat > 0.5 and boat.phase in [Boat.Phase.SAIL, Boat.Phase.OUT, Boat.Phase.VOYAGE, Boat.Phase.HELM, Boat.Phase.TO_YARD]:
		wakes.sail(boat.id, pose, s.half, 4.0 + 4.0 * s.look.wake)
	# the boom is swung away from the net that hangs over the hold
	var part := SeaWork.stage(boat, time)
	var aside := smoothstep(0.3, 0.6, part.y) if part.x == 1.0 else 1.0 - smoothstep(0.9, 1.0, part.y) if part.x == 2.0 else 0.0
	var boom := lerpf(0.38 * sails + 0.03 * sin(now * 0.8 + boat.id), -0.75 * boat.side, aside)
	s.rig.pose(sails, boom)
	if boat.home and boat.id != aboard:
		_nets.show_net(boat, s.hull.transform, time, now)
	if boat.kind == &"caravel":
		_stow_mail(boat, s)
	elif (_sim.fleet.trade.trades(boat) or _sim.fleet.guests.boat_id == boat.id) and battle == null:
		_stow(boat, s)
	else:
		_fill(boat, s, part)
	_arm(boat, s, time)
	_comforts(boat, s, pose, speed)
	if s.oars:
		# when the sails do not pull, or not enough
		s.oars.row(boat.phase in [Boat.Phase.SAIL, Boat.Phase.VOYAGE, Boat.Phase.HELM, Boat.Phase.TO_YARD] and speed > 0.12 and (battle != null or sails < 0.7), _delta)
	if boat.sun and s.sun == null:
		s.sun = amber_sun(s.look, s.wood)
		s.hull.add_child(s.sun)
		s.shown = "-"
	_dress(boat, s, time)
	s.wood.set_shader_parameter("night", night)
	if battle:
		# where the water is under this ship, not where it would be without waves
		s.wood.set_shader_parameter("water_y", _water() + Waves.height(pose.x, pose.y) * 0.8)
	_wounds(boat, s, time)
	_tar(boat, s, time)
	s.light.visible = night > 0.05
	s.light.light_energy = 1.2 * night
	var tied := boat.phase == Boat.Phase.MOORED and boat.has_place
	s.ties.visible = tied
	if tied and s.tied_to != boat.place:
		s.tied_to = boat.place
		_tie(boat, s, level)
	# ships with sailors of their own: these live on board and go below at night
	var home := boat.phase == Boat.Phase.MOORED and _sim.fleet.has_sailors(boat) and night < 0.5
	for line: MeshInstance3D in s.dressing:
		line.visible = boat.phase <= Boat.Phase.REST
	s.glass.visible = false
	s.crew_node.visible = not s.deserted and (home or boat.phase != Boat.Phase.MOORED and boat.crew.is_empty())
	var scrubs := home and HarbourWork.scrubs(_sim, boat.id)
	s.mops_node.visible = scrubs
	s.suds.visible = scrubs
	if scrubs:
		_scrub(s, now)
	elif s.crew_node.visible:
		_crew(boat, s, sails, now, boat.set_tick - time if boat.phase in [Boat.Phase.SAIL, Boat.Phase.VOYAGE] else -1.0)


## Its paint, its sails and all that was put on it (ShipDress); while it is being painted the new colour grows from the middle.
func _dress(boat: Boat, s: Ship3D, time: float) -> void:
	if boat.corsair:
		if s.look is not RavenLook and s.shown != "raven":
			# built like one of ours, painted and rigged like one of theirs
			s.shown = "raven"
			var colours: Dictionary[StringName, StringName] = {&"paint": ShipPaint.RAVEN}
			s.planks.mesh = ShipPaint.hull(s.look, boat.kind, boat.guns > 0, colours)
			ShipPaint.sails(s.rig, ShipPaint.RAVEN, false)
			s.rig.hoist(RavenRig.flag_mesh(), RavenRig._shirt_mesh())
		return
	var work: Array = _sim.dressing.at_work(boat.id, time) if battle == null else [&"", 0.0]
	var painting: bool = work[0] == &"paint"
	var state := "" if boat.dress.is_empty() and not boat.blue_sails and not painting else "%s %s %d" % [boat.dress, boat.blue_sails, floori((work[1] as float) * ShipPaint.STEPS) if painting else -1]
	if state == s.shown:
		return
	s.shown = state
	var look := boat.dress.duplicate()
	if painting:
		look[&"paint"] = boat.wish.get(&"paint", &"")
	s.planks.mesh = ShipPaint.hull(s.look, boat.kind, boat.guns > 0, look, boat.dress.get(&"paint", &"") if painting else &"", work[1] if painting else 1.0)
	ShipPaint.sails(s.rig, boat.dress.get(&"sails", &""), boat.blue_sails)
	ShipPaint.pennant(s.rig, boat.dress.get(&"pennant", &""))
	if s.finery:
		s.finery.queue_free()
	s.finery = ShipPaint.things(s.look, boat.dress, s.wood)
	s.hull.add_child(s.finery)
	if s.sun:
		s.sun.transform = sun_place(s.look, boat.dress.has(&"figure"))


## The gun ports: at a pier those on the side of the water stand open, at sea all of them do.
func _arm(boat: Boat, s: Ship3D, time: float) -> void:
	if (boat.guns > 0) != (s.guns != null):
		s.planks.mesh = s.look.war_hull() if boat.guns else s.look.ready_parts()[0]
		s.shown = "-"
		if s.guns:
			s.guns.queue_free()
			s.guns = null
		else:
			s.guns = s.look.guns()
			s.hull.add_child(s.guns)
			s.guns.setup(s.look, _plain, _water(), boat.corsair)
			s.open = _lids_of(boat, s)
	if s.guns == null:
		return
	var to := _lids_of(boat, s)
	var since := Vector2(_fired(boat, -1, time), _fired(boat, 1, time))
	to = Vector2(1.0 if since.x >= 0.0 else to.x, 1.0 if since.y >= 0.0 else to.y)
	s.open = s.open.move_toward(to, _delta * (2.6 if maxf(since.x, since.y) >= 0.0 else 0.7))
	s.guns.show_guns(1.0, 1.0, s.open, since, not boat.corsair)


## The shot of the big gun throws a small boat back and its bow up, then that comes down again with a splash.
const BOW_DOWN := 1.95

static func _kicked(boat: Boat, time: float) -> Transform3D:
	if not Gunnery.bow_gun(boat):
		return Transform3D.IDENTITY
	var t := _fired(boat, Cannonade.AHEAD, time) - Gunnery.bang(0)
	if t < 0.0:
		return Transform3D.IDENTITY
	var s := t * BatteryView.SECOND
	var up := 0.4 * exp(-s * 0.7) * sin(s * TAU / 2.8)
	# somebody who steers it is thrown back for good (HelmMode), one at a pier only tugs at its ropes
	var back := 0.7 * exp(-s * 1.2) * sin(minf(s * 3.0, PI)) if boat.phase == Boat.Phase.MOORED else 0.0
	return Transform3D(Basis(Vector3.RIGHT, -up), Vector3(0, 0.1 * up, -back))


## Where the bow comes down again, and since when (seconds; below 0 = not now).
func bow_splash(boat: Boat, time: float) -> Vector4:
	var s := (_fired(boat, Cannonade.AHEAD, time) - Gunnery.bang(0)) * BatteryView.SECOND - BOW_DOWN if Gunnery.bow_gun(boat) and _fired(boat, Cannonade.AHEAD, time) >= 0.0 else -1.0
	var at := _nodes[boat.id].hull.transform * Vector3(0, 0, _nodes[boat.id].look.tie_ends.x + 1.4)
	return Vector4(at.x, _water(), at.z, s)


## What flies from both sides of a warship, or from its bow.
func _broadsides(boat: Boat, s: Ship3D, time: float) -> void:
	for side: int in Gunnery.ways(boat):
		var k := Gunnery.at(side)
		var t := _fired(boat, side, time)
		if t >= 0.0:
			_shoot(boat, s, side, t, s.heard[k])
		s.heard[k] = t
	var wet := bow_splash(boat, time)
	if wet.w >= 0.0:
		cannonade.splash(Vector3(wet.x, wet.y, wet.z), wet.w / BatteryView.SECOND, 1, CannonadeView.BOW)


## Ticks since that side fired (-1 = long ago).
static func _fired(boat: Boat, side: int, time: float) -> float:
	var t := time - boat.fired[Gunnery.at(side)]
	return t if boat.fired[Gunnery.at(side)] >= 0 and t < Gunnery.length(boat) else -1.0


## The bangs, and the balls from there into the water; before: what t was in the last picture.
func _shoot(boat: Boat, s: Ship3D, side: int, t: float, before: float) -> void:
	var shot: Array[float] = boat.shots[Gunnery.at(side)]
	var guns := Gunnery.sides(boat)
	var tick := boat.fired[Gunnery.at(side)]
	for i: int in guns:
		var bang := Gunnery.bang(i)
		var key := i * 2 + Gunnery.at(side)
		if before < bang and t >= bang and t < bang + 4.0:
			s.left[key] = s.hull.transform * s.guns.muzzle(i, side).origin
			if citizens and before >= 0.0:
				(citizens.big_bangs if Gunnery.bow_gun(boat) else citizens.bangs).append(s.left[key])
		if shot.is_empty() or t < bang or not s.left.has(key):
			continue
		var place := Cannonade.fall(shot, i, guns, side, tick)
		var to := Vector3(place.x, CannonadeView.height(place, _water()), place.y)
		var takes := Cannonade.flight(shot)
		var size := CannonadeView.BIG if side == Cannonade.AHEAD else 1.0
		cannonade.fly(s.left[key], to, t - bang, takes, size)
		cannonade.splash(to, t - bang - takes, tick + i * 7, size)
		if before < bang + takes and t >= bang + takes and citizens and citizens.ears and i % 2 == 0:
			citizens.ears.play(&"splash", to)


## The muzzles of one side in the world, from the stern to the bow.
func muzzles(id: int, side: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var s: Ship3D = _nodes.get(id)
	if s and s.guns:
		for i: int in 1 if side == Cannonade.AHEAD else s.look.gun_ports().size():
			out.append(s.hull.transform * s.guns.muzzle(i, side).origin)
	return out


func water() -> float:
	return _water()


func _lids_of(boat: Boat, s: Ship3D) -> Vector2:
	match boat.phase:
		Boat.Phase.SLIDE, Boat.Phase.REST, Boat.Phase.HAUL, Boat.Phase.TO_YARD:
			return Vector2.ZERO
		Boat.Phase.MOORED:
			if boat.out == Vector2i.ZERO:
				return Vector2.ONE
			# the wall is on one side
			return Vector2(0, 1) if (s.hull.transform.basis * Vector3.RIGHT).dot(Vector3(boat.out.x, 0, boat.out.y)) > 0.0 else Vector2(1, 0)
	if _sim.weather.rough() and battle == null:
		return Vector2.ZERO
	return Vector2.ONE


## The cloud of the big gun of a gunboat.
const BIG_SMOKE := 1.75

## Flashes and smoke of the broadsides, as BatteryView.things: [name, place in the world].
func smoke() -> Array[Array]:
	var out: Array[Array] = []
	var time := _time()
	var boats := _boats()
	for id: int in _nodes:
		var s := _nodes[id]
		var boat: Boat = boats.get(id)
		if boat == null or s.guns == null:
			continue
		for side: int in Gunnery.ways(boat):
			var since := _fired(boat, side, time)
			for i: int in Gunnery.sides(boat) if since >= 0.0 else 0:
				var t := since - Gunnery.bang(i)
				if t < 0.0:
					continue
				# the smoke stays where the gun was, the ship sails on
				var at := s.hull.transform * s.guns.muzzle(i, side)
				at.origin -= s.hull.transform.basis.z * _way(boat, id) * 0.6 * t * BatteryView.SECOND
				for thing: Array in BatteryView.shot(t, boat.fired[Gunnery.at(side)] + i * 2 + maxi(side, 0)):
					out.append([thing[0], (at.scaled_local(Vector3.ONE * BIG_SMOKE) if side == Cannonade.AHEAD else at) * (thing[1] as Transform3D)])
	return out


## Its speed now (m/s).
func _way(boat: Boat, id: int) -> float:
	if id == aboard and _steered != null:
		return (_steered as Vector4).w
	if battle:
		return battle.ship(id).speed
	var a := boat.pose(_sim.tick)
	var b := boat.pose(_sim.tick - 1.0)
	return Vector2(a.x - b.x, a.y - b.y).length() / BatteryView.SECOND


## A ship on which nothing is to be seen any more, or whose mast is whole again, is put together once more.
func _as_new(boat: Boat) -> void:
	var s := _nodes[boat.id]
	if battle or s.wounds == null or s.top and boat.mast_down or not s.top and (HullMending.hurt(boat) or _sim.tick < boat.patched_until):
		return
	s.queue_free()
	_nodes[boat.id] = _make(boat)


## Holes from the open sea, until they are mended (HullMending), and the light planks afterwards.
func _wounds(boat: Boat, s: Ship3D, time: float) -> void:
	if battle or boat.corsair or not HullMending.hurt(boat) and _sim.tick >= boat.patched_until:
		return
	if s.wounds == null:
		s.wounds = ShipWounds.new(s)
	var fresh := _sim.tick < boat.patched_until
	var state := hash([boat.holes, boat.torn, fresh, boat.patches])
	if state != s.hurt:
		s.hurt = state
		s.wounds.dress(boat.holes, boat.patches if fresh else [[], []])
		s.wounds.ragged(boat.torn)
	if boat.mast_down:
		if s.top == null:
			s.top = s.wounds.take_top()
		# hauled up again from the side, on ropes
		var up := _sim.mending.raised(boat, time)
		s.top.visible = up > 0.0
		s.top.rotation.z = 1.5 * (1.0 - smoothstep(0.0, 0.92, up))


## The tar on the hull: it grows from the middle to both ends under the brushes, and fades away in its last days.
func _tar(boat: Boat, s: Ship3D, time: float) -> void:
	if boat.corsair:
		return
	var done := _sim.tarring.painted(boat.id, time) if battle == null else 0.0
	var left := clampf((boat.tarred_until - time) / (3.0 * GameCalendar.MINUTES_PER_DAY), 0.0, 1.0)
	s.wood.set_shader_parameter("tar", 1.0 if done > 0.0 else left)
	# iron bands, one after the other under the hammers
	var fits := _sim.fitting.painted(boat.id, time) if battle == null else 0.0
	s.wood.set_shader_parameter("bands", (_sim.fleet.def_of(boat.kind).half_long + 2.0) * (1.0 if boat.fitted else fits))
	s.wood.set_shader_parameter("tar_top", s.look.tar_top)
	s.wood.set_shader_parameter("tar_reach", done * (_sim.fleet.def_of(boat.kind).half_long + 2.0) if done > 0.0 else 99.0)


## Where somebody of its crew is and what they do: [place in the world, direction (radians), what].
func crew_place(boat: Boat, c: Citizen, time: float) -> Array:
	var job := SeaWork.job(maxi(boat.crew.find(c.id), 0), boat.crew.size(), boat, time)
	return _on_board(boat, job.at, job.look) + [job.does]


## Beside the hold, where baskets are filled; rank: whose turn. [place, direction, middle of the hold, the basket].
func hold_place(boat: Boat, rank: int) -> Array:
	var s := -1.0 if rank % 2 else 1.0
	if rank % 4 < 2:
		# at the sides, the basket next to them
		var side := _on_board(boat, Vector3(s * 1.05, SeaWork.DECK, -1.0), -90.0 * s)
		return side + [_deck(boat) * Vector3(s * 0.3, 0.95, -1.0), _deck(boat) * Vector3(s * 1.05, SeaWork.DECK + 0.16, -0.35)]
	# before it, one beside the other
	return _on_board(boat, Vector3(s * 0.36, SeaWork.DECK, 0.24), 180.0) \
		+ [_deck(boat) * Vector3(s * 0.3, 0.95, -0.5), _deck(boat) * Vector3(s * 0.95, SeaWork.DECK + 0.16, 0.3)]


func _deck(boat: Boat) -> Transform3D:
	return _nodes[boat.id].hull.transform if _nodes.has(boat.id) else Transform3D.IDENTITY


func _on_board(boat: Boat, at: Vector3, look: float) -> Array:
	var deck := _deck(boat)
	var ahead := deck.basis * Vector3(sin(deg_to_rad(look)), 0, cos(deg_to_rad(look)))
	return [deck * at, atan2(ahead.x, ahead.z)]


func _fill(boat: Boat, s: Ship3D, part: Vector2) -> void:
	var count := float(boat.hold)
	if part.x == 2.0:
		count += SeaFishing.EACH * boat.crew.size() * smoothstep(0.4, 0.85, part.y)
	var level := ceili(clampf(count / SeaFishing.HOLD, 0.0, 1.0) * 8.0)
	if level == s.level:
		return
	s.level = level
	if level and not _heaps.has(level):
		_heaps[level] = NetsView.heap(level / 8.0)
	s.fish.mesh = _heaps[level] if level else null


## The goods on board can be counted: a piece for every load.
func _stow(boat: Boat, s: Ship3D) -> void:
	var state := hash(boat.cargo)
	if state == s.level:
		return
	s.level = state
	var pieces: Array[StringName] = []
	for good: StringName in boat.cargo:
		for i: int in 1 if good == Letters.GOLD else CitizenMeshes.pieces_of(good, boat.cargo[good]):
			pieces.append(good)
	s.fish.mesh = null if pieces.is_empty() else s.look.cargo(pieces)


## The mailbag lies on deck as long as it is full.
func _stow_mail(boat: Boat, s: Ship3D) -> void:
	if boat.mail == s.level:
		return
	s.level = boat.mail
	s.fish.mesh = CaravelLook.bag() if boat.mail else null


## One at the tiller, one on the foredeck: at the launch they wave, then they work the ropes.
## weighing: ticks until the sails are set, as long as the anchor or the ropes come in: four go round the capstan.
func _crew(boat: Boat, s: Ship3D, sails: float, now: float, weighing := -1.0) -> void:
	var launched := boat.phase <= Boat.Phase.REST
	var hauling := sails > 0.0 and sails < 1.0
	var moored := boat.phase == Boat.Phase.MOORED
	var round_ := now * 0.75
	if weighing > 0.0 and s.look.capstan != Vector3.INF:
		s.capstan.rotation.y = -round_
	var shot := Vector2(_fired(boat, -1, _time()), _fired(boat, 1, _time())) if boat.guns else -Vector2.ONE
	var since := maxf(shot.x, shot.y) if minf(shot.x, shot.y) < 0.0 else minf(shot.x, shot.y)
	var bangs := since >= 0.0 and since < Gunnery.length(boat) - Gunnery.SMOKES + 3
	for i: int in s.crew.instance_count:
		var look := Color(3, 1, i, 0) if i else Color(1, 2 + 16, 2, 0)
		look.a = BatteryView.EARS + fmod(now * 0.5 + i * 0.3, 1.0) if bangs else 17.0 + fmod(now / 0.7 + i * 0.4, 1.0) if launched and (i == 1 or fmod(now, 6.0) > 3.0) else 9.0 + fmod(now * (0.8 if i else 0.2), 1.0) if hauling or i == 0 and not moored else 0.0
		var angle := 0.0 if i == 0 else PI * 0.5 if launched else 0.4
		if moored:
			angle = sin(now * 0.13 + i * 2.0 + boat.id) * 1.5
		if weighing > 0.0 and s.look.capstan != Vector3.INF and i in range(2, 6):
			var a := round_ + (i - 2) * PI * 0.5
			# behind the bar, pushing it on
			var from := s.look.capstan + Vector3(cos(a), 0, sin(a)) * 1.1 - Vector3(-sin(a), 0, cos(a)) * 0.5
			look.a = 164.0 + fmod(now * 0.9 + i * 0.25, 1.0)
			s.crew.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-sin(a), cos(a))), from))
			s.crew.set_instance_custom_data(i, look)
			continue
		if s.look.nest != Vector3.INF and i == s.crew.instance_count - 1:
			# to the side, where no sail is in the way
			angle = PI * 0.5 + sin(now * 0.16 + boat.id) * 0.9
			var up := Transform3D(Basis(Vector3.UP, angle), s.look.nest)
			look.a = 168.5 if not launched else 17.0 + fmod(now / 0.7, 1.0)
			s.glass.visible = not launched
			s.glass.transform = up * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.47, 0.2))
			s.crew.set_instance_transform(i, up)
			s.crew.set_instance_custom_data(i, look)
			continue
		if s.oars and i >= 2 and not launched:
			# on the benches, with their backs to the bow
			var stroke := s.oars.stroke()
			look.a = BatteryView.EARS + fmod(now * 0.5 + i * 0.3, 1.0) if bangs else 19.0 + stroke * 0.998 if stroke >= 0.0 else 11.5
			s.crew.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI), s.look.rowers[i - 2] - Vector3(0, CitizensView.SITTING, 0)))
			s.crew.set_instance_custom_data(i, look)
			continue
		if i == 0 and boat.id == aboard and s.look.armchair != Vector3.INF:
			look.a = 0.0  # the wheel is taken, but somebody has to pour the tea
			angle = sin(now * 0.2) * 0.6
		elif i == 1 and boat.id == aboard and hooked != Vector3.INF:
			var to := s.hull.transform.affine_inverse() * hooked - s.look.hooker
			angle = atan2(to.x, to.z)
			look.a = 328.0 + fmod(now * 0.9, 1.0) * 0.98
		elif i == 0 and boat.id == aboard:
			s.crew.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), s.look.helm))  # the governor stands there
			continue
		elif s.busy and i >= 2 or i == 1 and boat.id == cleared:
			s.crew.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), s.look.helm))
			continue
		if s.speaks > 0.0 and i == s.speaker and not bangs:
			look.a = 304.0 + fmod(now * 0.35, 1.0) * 0.998
		s.crew.set_instance_transform(i, Transform3D(Basis(Vector3.UP, angle), s.look.helm if i == 0 else s.look.bow_hand if i == 1 else s.look.more_hands[i - 2]))
		s.crew.set_instance_custom_data(i, look)


## In the morning the whole crew scrubs the deck, only the lookout has other plans.
func _scrub(s: Ship3D, now: float) -> void:
	var places: Array[Vector3] = [s.look.helm, s.look.bow_hand]
	for hand: Vector3 in s.look.more_hands:
		places.append(hand if s.look.rowers.is_empty() else Vector3(0.75, s.look.helm.y, hand.z + 0.55))
	if s.suds.mesh == null:
		s.suds.mesh = HarbourWork.suds(places)
	s.glass.visible = false
	for i: int in s.crew.instance_count:
		var at := Transform3D(Basis(Vector3.UP, 1.2), s.look.nest)
		var look := Color(3, 1, i, 0) if i else Color(1, 2 + 16, 2, 0)
		if i < places.size():
			at = HarbourWork.scrubber(places[i], i, now)
			look.a = HarbourWork.mopping(i, now)
		s.crew.set_instance_transform(i, at)
		s.crew.set_instance_custom_data(i, look)
		s.mops.set_instance_transform(i, at if i < places.size() else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		s.mops.set_instance_custom_data(i, look)


## Water flies up on both sides of the stern and falls back.
func _throw(at: Transform3D, pose: Vector3, strength: float, now: float, size := 1.0) -> void:
	if strength <= 0.02:
		return
	_splash = strength
	_drops_node.visible = true
	for i: int in DROPS:
		var own := absi(hash(i))
		var t := fposmod(now + (own % 997) / 997.0 * FALL, FALL)
		var side := 1.0 if i % 2 else -1.0
		var back := (own >> 10 & 63) / 63.0
		var local := Vector3(side * (1.7 - 0.9 * back * back), 0, -5.5 + 5.0 * (1.0 - back))
		var from := at * (local * size)
		from.y = _water()
		var out := Basis(Vector3.UP, pose.z) * Vector3(side * (0.6 + (own >> 16 & 31) / 16.0), 0, -1.6 * back)
		var up := (2.2 + (own >> 21 & 31) / 9.0) * (0.45 + 0.55 * strength)
		var p := from + out * t + Vector3(0, up * t - 4.9 * t * t, 0)
		var big := (0.6 + (own >> 5 & 15) / 12.0) * smoothstep(0.0, 0.25, strength) if p.y > _water() - 0.1 else 0.001
		_drops.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i + t * 5.0).scaled(Vector3.ONE * big), p))


## Ropes to the deck it lies at, or to the anchor.
func _tie(boat: Boat, s: Ship3D, level: Transform3D) -> void:
	var m := MeshBuilder.new()
	if boat.out == Vector2i.ZERO:
		ShipView._rope(m, level * Vector3(0.35, 1.7, 5.1), level * Vector3(0.6, -2.6, 9.5), 0.1)
	else:
		var out := Vector3(boat.out.x, 0, boat.out.y)
		var side := 1.0 if (level.basis * Vector3.RIGHT).dot(out) < 0.0 else -1.0
		for z: float in [s.look.tie_ends.x, s.look.tie_ends.y]:
			var from := level * Vector3(side * s.look.side(1.3, z), s.look.rail, z)
			var foot := level * Vector3(side * (_sim.fleet.half_width(boat) + 0.3), 0, clampf(z * 0.68, -6.0, 6.0))
			foot.y = _sim.roads.height_m(floori(foot.x), floori(foot.z)) + 0.12
			ShipView._rope(m, from, foot, 0.22)
			m.box(foot - Vector3(0.14, 0.12, 0.14), foot + Vector3(0.14, 0.1, 0.14), ShipyardModels.IRON)
	s.ties.mesh = m.build()
