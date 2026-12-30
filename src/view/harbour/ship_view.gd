class_name ShipView
extends Node3D
## Shows the ship visiting the harbour: sailing with full sails and a wake, furling them, rocking on the waves,
## moored with ropes and a gangplank, its crew, the settlers waiting on deck, and lights at night.

const SHADER := preload("res://assets/shaders/ship.gdshader")
## How long somebody takes from the deck to the quay, and how long before that they stand ready (ticks).
const PLANK_WALK := 9.0
## A sailor's way with a load from the hatch to the quay and back (ticks).
const ROUND := 26.0
## The last one is the captain's clerk at the desk on the quay.
const CREW := 7

var _sim: Simulation
var _clock: SimClock
var _ship := Node3D.new()
var _wood := ShaderMaterial.new()
var _sail := ShaderMaterial.new()
var _flag := ShaderMaterial.new()
## [node, basis when furled]
var _sails: Array[Array] = []
var _gaff: MeshInstance3D
var _foam := MeshInstance3D.new()
## The wakes of all ships; how far the hull reaches at the water (half its width and length).
var wakes: WakeView
var _half := Vector2.ONE
var _ties := MeshInstance3D.new()
var _ties_for: Ship
var _plank := MeshInstance3D.new()
## The ship's end of the gangplank: on the ship, and from the quay's end when the ship lies level.
var _plank_gate := Vector3.ZERO
var _plank_rest := Vector3.UP
var _cargo := MeshInstance3D.new()
## Goods for the Old Continent on the quay.
var waiting: CargoView
var _light := OmniLight3D.new()
var _crew: MultiMesh
var _loads: Dictionary[StringName, MeshInstance3D] = {}
var _load_material: Material


func setup(sim: Simulation, clock: SimClock, load_material: Material) -> void:
	_sim = sim
	_clock = clock
	_load_material = load_material
	for m: ShaderMaterial in [_wood, _sail, _flag]:
		m.shader = SHADER
		m.set_shader_parameter("water_y", sim.region.water_level_m() - 0.1)
	_sail.set_shader_parameter("swell", 0.07)
	_flag.set_shader_parameter("wave", 0.09)
	visible = false


## The meshes are made when the first ship comes.
func _build() -> void:
	add_child(_ship)
	_part(ShipMesh.hull(), _wood, Vector3.ZERO)
	_part(ShipMesh.rigging(), _wood, Vector3.ZERO)
	for s: Array in ShipMesh.sails():
		_sails.append([_part(s[0], _sail, s[1]), s[2]])
	_gaff = _part(ShipMesh.gaff(), _wood, Vector3.ZERO)
	var flag := ShipMesh.flag()
	_part(flag, _flag, Vector3(0, 19.7, ShipMesh.MAIN_MAST))
	_part(flag, _flag, Vector3(0, 7.3, -11.0)).scale = Vector3.ONE * 0.8
	_light.light_color = Color("#ffb84a")
	_light.omni_range = 11.0
	_light.position = Vector3(0, 5.6, -9.0)
	_ship.add_child(_light)
	_foam.mesh = ShipMesh.foam()
	_foam.material_override = WakeView.edge_look(_sim.region.water_level_m() - 0.1)
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foam.extra_cull_margin = 2.0
	add_child(_foam)
	_half = ShipLook.half_of(_foam.mesh)
	_ties.material_override = _wood
	add_child(_ties)
	_plank.material_override = _wood
	add_child(_plank)
	_cargo.mesh = CitizenMeshes.camp_store()
	_cargo.material_override = _load_material
	add_child(_cargo)
	_crew = MultiMesh.new()
	_crew.transform_format = MultiMesh.TRANSFORM_3D
	_crew.use_custom_data = true
	_crew.mesh = PersonMeshes.whole(PersonMeshes.SAILOR, false, true)
	_crew.instance_count = CREW
	var people := MultiMeshInstance3D.new()
	people.multimesh = _crew
	var look := ShaderMaterial.new()
	look.shader = CitizensView.SHADER
	people.material_override = look
	people.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(_sim.region.size + 400, 60, _sim.region.size + 600))
	add_child(people)


func _part(mesh: ArrayMesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	_ship.add_child(node)
	return node


func _process(_delta: float) -> void:
	var ship := _sim.harbour.ship if _sim else null
	visible = ship != null
	if ship == null:
		return
	if _sails.is_empty():
		_build()
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	var now := Time.get_ticks_msec() / 1000.0
	var moored := ship.phase == Ship.Phase.MOORED
	var pose := ship.pose(time)
	var before := ship.pose(time - 1.0)
	var speed := Vector2(pose.x - before.x, pose.y - before.y).length() / HarbourSystem.SPEED
	var water := _sim.region.water_level_m() - 0.1
	var set_sails := ship.sails(time)
	_ship.transform = Transform3D(Basis(Vector3.UP, pose.z), Vector3(pose.x, water, pose.y)) * on_waves(pose, _half) * rocking(now, clampf(speed, 0.0, 1.0), set_sails)
	var flat := Transform3D(Basis(Vector3.UP, pose.z), Vector3(pose.x, water, pose.y))
	_foam.transform = flat.scaled_local(Vector3(1.0 + 0.03 * sin(now * 1.7), 1.0, 1.0))
	if wakes:
		wakes.sail(0, pose, _half, 7.0)
	for i: int in _sails.size():
		# one after another
		var k := smoothstep(0.0, 1.0, clampf(set_sails * 1.8 - i * 0.8 / _sails.size(), 0.0, 1.0))
		var sail: MeshInstance3D = _sails[i][0]
		var furled: Basis = _sails[i][1]
		sail.basis = Basis(furled.x.lerp(Vector3.RIGHT, k), furled.y.lerp(Vector3.UP, k), furled.z.lerp(Vector3.BACK, k))
		if i == ShipMesh.SPANKER:
			# the gaff carries the upper edge; at the end it lies on the folded sail
			var from := sail.transform * ShipMesh.THROAT
			var to := sail.transform * ShipMesh.PEAK
			_gaff.transform = Transform3D(Basis.looking_at(to - from), from + Vector3(0, 0.15 * (1.0 - k), 0))
	var night := PortLifeView.night_of(_sim)
	_wood.set_shader_parameter("night", night)
	_light.visible = night > 0.05
	_light.light_energy = 1.8 * night
	var tied := moored or (ship.phase == Ship.Phase.LEAVING and time < ship.leave_tick + 2.0)
	_ties.visible = tied
	_plank.visible = tied
	_cargo.visible = moored and _sim.letters.desk_cell() < 0
	if tied and _ties_for != ship:
		_ties_for = ship
		_tie(ship)
	if tied:
		# the gangplank lies on the quay and its other end goes up and down with the ship
		_plank.basis = Basis(Quaternion(_plank_rest.normalized(), (_ship.transform * _plank_gate - _plank.position).normalized()))
	_show_crew(ship, time, moored)


## The hull on the waves that are under it now (Waves). A little more than they would: it looks livelier.
static func on_waves(pose: Vector3, half: Vector2) -> Transform3D:
	var ride := Waves.ride(pose.x, pose.y, pose.z, half.y * 0.55, half.x)
	return Transform3D(Basis.IDENTITY.slerp(ride.basis.orthonormalized(), 0.6), ride.origin)


## How the ship moves by itself besides: rolling, pitching and heaving, much more at sea than at the wall. Waves of different
## lengths meet, so it never looks like a clock. Full sails also make it lean a little.
static func rocking(now: float, speed: float, sails: float) -> Transform3D:
	speed += 0.75 * RainView.gale * (1.0 - 0.4 * speed)
	var roll := (sin(now * 0.95) + 0.45 * sin(now * 0.57 + 1.3)) * lerpf(0.02, 0.055, speed) + 0.03 * sails
	var pitch := (sin(now * 1.15 + 0.7) + 0.4 * sin(now * 0.71)) * lerpf(0.005, 0.028, speed)
	var heave := (sin(now * 1.05 + 2.0) + 0.4 * sin(now * 0.63)) * lerpf(0.03, 0.08, speed)
	return Transform3D(Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll), Vector3(0, heave, 0))


# --- at the wall ------------------------------------------------------------------------------------------

## 1 or -1: the side of the ship that is at the wall (its own right is -1: it looks along +z, +x is on its left).
static func wall_side(ship: Ship) -> int:
	var left := Vector2(cos(deg_to_rad(ship.berth.yaw)), -sin(deg_to_rad(ship.berth.yaw)))
	return -1 if left.dot(Vector2(ship.berth.out)) > 0.0 else 1


## The place on the quay where the gangplank ends.
func hull_at() -> Vector3:
	return _ship.position + Vector3(0, 2, 0)


func _foot(b: Berth) -> Vector3:
	return Vector3(b.foot.x + 0.5 + b.out.x * 0.1, _sim.roads.height_m(b.foot.x, b.foot.y), b.foot.y + 0.5 + b.out.y * 0.1)


## A place on the ship when it lies still at the wall.
func _aboard(b: Berth, local: Vector3) -> Vector3:
	return Vector3(b.place.x, _sim.region.water_level_m() - 0.1, b.place.y) + Basis(Vector3.UP, deg_to_rad(b.yaw)) * local


## The gangplank with its ropes, the mooring ropes, and goods on the quay.
func _tie(ship: Ship) -> void:
	var b := ship.berth
	var m := MeshBuilder.new()
	var side := wall_side(ship)
	var along := Vector3(absi(b.out.y), 0, absi(b.out.x))
	_plank.position = _foot(b) + Vector3(0, 0.06, 0)
	_plank_gate = Vector3(side * (ShipMesh.half_width(1.9, 0.0) - 0.3), ShipMesh.DECK + 0.1, 0.0)
	_plank_rest = _aboard(b, _plank_gate) - _plank.position
	var foot := Vector3.ZERO
	var gate := _plank_rest
	for i: int in 5:
		m.beam(gate + along * (i - 2) * 0.24, foot + along * (i - 2) * 0.24, 0.22 if i % 2 else 0.2, ShipMesh.DECK_COLORS[i % 3])
	for i: int in 5:
		var p := gate.lerp(foot, (i + 0.5) / 5.0) + Vector3(0, 0.1, 0)
		m.beam(p - along * 0.55, p + along * 0.55, 0.07, ShipMesh.RAIL)
	for s: int in [-1, 1]:
		for end: Vector3 in [gate, foot]:
			var p := end + along * s * 0.6
			m.beam(p, p + Vector3(0, 0.95, 0), 0.1, ShipMesh.RAIL)
		_rope(m, gate + along * s * 0.6 + Vector3(0, 0.9, 0), foot + along * s * 0.6 + Vector3(0, 0.9, 0), 0.12)
	_plank.mesh = m.build()
	m = MeshBuilder.new()
	# ropes from the bow and the stern to the edge of the quay
	for s: int in [-1, 1]:
		var reach := 0
		var step := Vector2i(absi(b.out.y), absi(b.out.x)) * s
		while reach < 8 and _sim.harbour._is_wall(b.foot + step * (reach + 1), b.out):
			reach += 1
		# to a bollard (at every fourth cell)
		var edge := b.foot + step * maxi(reach, 2)
		for back: int in 4:
			var p := edge - step * back
			if (p.x * absi(step.x) + p.y * absi(step.y)) % 4 == 2 and reach - back > 0:
				edge = p
				break
		var post := Vector3(edge.x + 0.5 + b.out.x * 0.07, _sim.roads.height_m(edge.x, edge.y) + 0.3, edge.y + 0.5 + b.out.y * 0.07)
		var ahead := _aboard(b, Vector3(0, 0, 1)) - _aboard(b, Vector3.ZERO)
		var z := 7.6 if ahead.dot(Vector3(step.x, 0, step.y)) > 0.0 else -8.0
		var end := _aboard(b, Vector3(side * ShipMesh.half_width(2.5, z), 2.9 if z > 0.0 else 4.0, z))
		_rope(m, end, post, 0.45)
		_rope(m, end + Vector3(0, -0.15, 0), post + Vector3(0, -0.1, 0), 0.25)
		# turns around the post
		for i: int in 3:
			m.box(post + Vector3(-0.24, i * 0.07 - 0.12, -0.24), post + Vector3(0.24, i * 0.07 - 0.07, 0.24), Color("#cdb07a", 0.0), true)
	_ties.mesh = m.build()
	# goods further in, if there is room
	var inland := b.foot - b.out * 4 + Vector2i(absi(b.out.y), absi(b.out.x)) * 3
	var room := _sim.region.in_bounds(inland.x, inland.y) and _sim.roads.has(_sim.region.index(inland.x, inland.y))
	_cargo.position = Vector3(inland.x + 0.5, _sim.roads.height_m(inland.x, inland.y), inland.y + 0.5) if room else Vector3(0, -100, 0)


static func _rope(m: MeshBuilder, a: Vector3, b: Vector3, sag: float) -> void:
	const N := 7
	var last := a
	for i: int in N:
		var k := (i + 1) / float(N)
		var p := a.lerp(b, k) - Vector3(0, sag * 4.0 * k * (1.0 - k), 0)
		m.beam(last, p, 0.08, Color("#cdb07a", 0.0))
		last = p


# --- people -------------------------------------------------------------------------------------------------

## Where a settler still on board is and looks (x, y, z, angle), and whether they walk (w of the second).
func passenger(c: Citizen, time: float) -> Vector4:
	return boarding(c.until_tick - time)


## The same for whoever is on the ground in so many ticks, a sheep for example.
func boarding(left: float) -> Vector4:
	var ship := _sim.harbour.ship
	if ship == null:
		return Vector4(0, -100, 0, 0)
	var b := ship.berth
	var side := wall_side(ship)
	# on deck in the open space by the gate, further back who goes later
	var row := clampf(left - PLANK_WALK, 0.0, 60.0) / HarbourSystem.PERSON_TICKS
	var i := floori(row)
	var spot := Vector3(-side * (0.2 + (i % 3) * 0.75) + 0.8 * side, ShipMesh.DECK, -0.9 - (i % 4) * 0.55)
	var gate := Vector3(side * 2.3, ShipMesh.DECK, 0.0)
	if left > PLANK_WALK:
		var at := _ship.transform * spot
		return Vector4(at.x, at.y, at.z, deg_to_rad(b.yaw) + side * PI * 0.5)
	var k := 1.0 - clampf(left / PLANK_WALK, 0.0, 1.0)
	var from := _ship.transform * Vector3(0.6 * side, ShipMesh.DECK, -0.9)
	var middle := _ship.transform * gate + Vector3(0, 0.12, 0)
	var foot := _foot(b) + Vector3(0, 0.12, 0)
	var pos := from.lerp(middle, k / 0.45) if k < 0.45 else middle.lerp(foot, (k - 0.45) / 0.55)
	var way := middle - from if k < 0.45 else foot - middle
	return Vector4(pos.x, pos.y, pos.z, atan2(way.x, way.z))


static func walking(c: Citizen, time: float) -> bool:
	return c.until_tick - time <= PLANK_WALK


func _show_crew(ship: Ship, time: float, moored: bool) -> void:
	for good: StringName in _loads:
		_loads[good].visible = false
	var loading := moored and ship.unloading.is_empty() and not _sim.letters.loading.is_empty()
	var busy := loading or moored and not ship.unloading.is_empty() and time > ship.moor_tick + HarbourSystem.PLANK_TICKS
	var breath := Time.get_ticks_msec() / 1000.0
	for i: int in CREW:
		# the captain and the helmsman behind, sailors on the main deck
		var local := Vector3(1.0, ShipMesh.STERN_DECK, -7.6)
		var angle := 0.0
		var pose := 0.0
		var look := Color(1, 2 + 16, 1, 0)
		if i == CREW - 1:
			_show_clerk(moored, breath)
			continue
		if i == 0:
			look = Color(6, 2, 4, 0)
			if moored:
				local = Vector3(wall_side(ship) * 1.6, ShipMesh.STERN_DECK, -6.0)
				angle = wall_side(ship) * PI * 0.5
		elif i == 1:
			local = Vector3(0, ShipMesh.STERN_DECK, -7.2)
			look = Color(3, 1, 0, 0)
			pose = 9.0 + fmod(breath * 0.2, 1.0) if not moored else 0.0
		else:
			var spots: Array[Vector3] = [Vector3(1.3, ShipMesh.DECK, 4.6), Vector3(-1.4, ShipMesh.DECK, 5.2), Vector3(1.4, ShipMesh.DECK, -3.3), Vector3(-1.4, ShipMesh.DECK, 0.6)]
			local = spots[i - 2]
			look = Color([3, 1, 3, 6][i - 2], [1, 2, 0, 1][i - 2] + 16 * (i % 3), i % 4, 0)
			angle = -signf(local.x) * PI * 0.5
			var hauling := ship.phase != Ship.Phase.MOORED and absf(time - ship.sails_tick - 6.0) < 12.0
			pose = 9.0 + fmod(breath * 0.9 + i * 0.3, 1.0) if hauling else 0.0
			if busy and i < 5:
				_carry(ship, time, i, look, loading)
				continue
		look.a = pose
		_crew.set_instance_transform(i, Transform3D(_ship.basis * Basis(Vector3.UP, angle), _ship.transform * local))
		_crew.set_instance_custom_data(i, look)


## While the ship is in, somebody at the desk on the quay writes everything down.
func _show_clerk(moored: bool, breath: float) -> void:
	var at := waiting.clerk() if waiting and moored else Transform3D(Basis(), Vector3(0, -100, 0))
	_crew.set_instance_transform(CREW - 1, at)
	_crew.set_instance_custom_data(CREW - 1, Color(1, 1 + 16, 2, 9.0 + fmod(breath * 0.35, 1.0)))


## A sailor goes round between the hatch and the quay with what is being unloaded, or with what goes aboard.
func _carry(ship: Ship, time: float, i: int, look: Color, aboard: bool) -> void:
	var b := ship.berth
	var side := wall_side(ship)
	var t := fmod(time / ROUND + (i - 2) / 3.0, 1.0)
	var ashore := t < 0.5
	var loaded := ashore != aboard
	var k := t * 2.0 if ashore else 2.0 - t * 2.0
	var across := Vector3(absi(b.out.y), 0, absi(b.out.x))
	var foot := _foot(b) + Vector3(0, 0.02, 0)
	var pile := foot - Vector3(b.out.x, 0, b.out.y) * 1.3 + across * 0.9
	if waiting:
		pile = waiting.beside()
	var points: Array[Vector3] = [_ship.transform * Vector3(side * 0.6, ShipMesh.DECK, 0.75), _ship.transform * Vector3(side * 2.3, ShipMesh.DECK, 0.0) + Vector3(0, 0.12, 0), foot + Vector3(0, 0.12, 0), pile]
	var lengths := PackedFloat32Array([0.0])
	for j: int in range(1, points.size()):
		lengths.append(lengths[-1] + points[j - 1].distance_to(points[j]))
	var at := k * lengths[-1]
	var j := 1
	while j < points.size() - 1 and lengths[j] < at:
		j += 1
	var pos := points[j - 1].lerp(points[j], (at - lengths[j - 1]) / maxf(lengths[j] - lengths[j - 1], 0.01))
	# to the right of the ones coming back
	pos += across * (0.22 if ashore else -0.22)
	var way := points[j] - points[j - 1] if ashore else points[j - 1] - points[j]
	var basis := Basis(Vector3.UP, atan2(way.x, way.z))
	look.a = (15.0 if loaded else 1.0) + fmod(at / CitizensView.STEP_LENGTH, 1.0)
	_crew.set_instance_transform(i, Transform3D(basis, pos))
	_crew.set_instance_custom_data(i, look)
	if loaded:
		var good: StringName = _sim.letters.loading["good"] if aboard else ship.unloading[0]["good"]
		var key := StringName("%s%d%s" % [good, i, "" if aboard else "c"])
		if not _loads.has(key):
			var node := MeshInstance3D.new()
			node.mesh = CitizenMeshes.load_of(good if aboard else StringName("crated_" + good))
			node.material_override = _load_material
			add_child(node)
			_loads[key] = node
		_loads[key].visible = true
		_loads[key].transform = Transform3D(basis, pos + basis * Vector3(0.0, 1.08, 0.42))
