class_name OfficeView
extends Node3D
## What moves at the harbour masters' offices (HarbourOffice): the harbour master on the gallery with a spyglass, following
## ships that sail, on the way down to write on the board or to hoist a flag; the chalk on the board and the flags on the
## mast. They change only when somebody has really been there. Tells CitizensView where the harbour master stands.

## Poses of citizen.gdshader.
const SPYGLASS := 168.0
const HOIST := 148.0
const WRITE := 220.0
const SALUTE := 222.0
const NOTE := 224.0
const LAST := 226.0
const PACE := 1.35
## On the stairs inside of the tower nobody is seen.
const STAIRS := 3.2
const STEP := 1.3
const WRITES := 9.0
const LOOKS := 8.0
const RESTS := 2.6
const HOISTS := 4.5
## Without important news the board is written not more often than that (s), and the farthest ship that is followed (m).
const SELDOM := 28.0
const SEES := 260.0
const FAR := 170.0

enum Does { WATCH, WRITE, HOIST }


class Office:
	extends RefCounted
	var chalk := MeshInstance3D.new()
	var ours := MeshInstance3D.new()
	var guest := MeshInstance3D.new()
	var glass := MeshInstance3D.new()
	var book := MeshInstance3D.new()
	## What the board says, and whose flag is up (&"" = none) and how high (0..1).
	var said := ""
	var flies := &""
	var high := 1.0
	## The harbour master: where, looking which way, what next, and the way there.
	var there := false
	var at := Vector3.ZERO
	var yaw := 0.0
	var does := Does.WATCH
	var way: Array[Vector3] = []
	var walked := 0.0
	var since := 0.0
	var angle := PI * 0.5
	var turns := 0
	var last_board := 0.0
	var wrote_until := 0

	func parts() -> Array[MeshInstance3D]:
		return [chalk, ours, guest, glass, book]


var rig: CameraRig
## After each bang the hat has to be held.
var gunners: BatteryView
const HAT_TICKS := 6.0
var _sim: Simulation
var _clock: SimClock
var _wood: Material
var _offices: Dictionary[int, Office] = {}
var _seconds := 0.0


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	# before CitizensView, which then says what is in the hands
	process_priority = -1


func _process(delta: float) -> void:
	if _sim:
		update(delta if _clock == null or not _clock.paused else 0.0)


func update(delta: float) -> void:
	_seconds += delta
	var there: Dictionary[int, bool] = {}
	for b: Building in _sim.office.houses():
		there[b.id] = true
		var o: Office = _offices.get(b.id)
		if o == null:
			o = _new_office(b)
		var near := rig == null or b.middle().distance_to(Vector2(rig.target.x, rig.target.z)) < FAR
		_live(b, o, delta, near)
	for id: int in _offices.keys():
		if not there.has(id):
			for part: MeshInstance3D in _offices[id].parts():
				part.queue_free()
			_offices.erase(id)


func _new_office(b: Building) -> Office:
	var o := Office.new()
	o.ours.mesh = ShipMesh.flag()
	o.glass.mesh = FleetView.spyglass()
	o.book.mesh = HarbourOfficeModels.book()
	var cloth := ShipRig.cloth(-100.0, &"wave", 0.11)
	for part: MeshInstance3D in o.parts():
		part.material_override = cloth if part == o.ours or part == o.guest else _wood
		add_child(part)
	o.glass.visible = false
	o.book.visible = false
	o.said = _news()
	o.chalk.mesh = HarbourOfficeModels.chalk(_lines())
	o.chalk.global_transform = BuildingModels.within(b, HarbourOfficeModels.board())
	o.chalk.scale = Vector3.ONE
	o.flies = _guest_flag()
	_set_flag(o)
	o.wrote_until = _sim.office.writes_until
	_offices[b.id] = o
	return o


## The ships as HarbourOfficeModels.chalk wants them.
func _lines() -> Array[Array]:
	var out: Array[Array] = []
	for l: HarbourOffice.Line in _sim.office.lines():
		var style: GuestStyle = null
		if l.what == HarbourOffice.What.GUEST:
			var who: MerchantDef = _sim.fleet.guests.def() if l.boat_id else _sim.merchant_defs.get(_sim.fleet.guests.expected)
			if who:
				style = GuestStyle.of(who.ship)
		out.append([l.where, style, hash(_sim.office.ship_name(l.boat_id)) + int(l.what)])
	return out


func _news() -> String:
	var out := ""
	for l: HarbourOffice.Line in _sim.office.lines():
		out += "%d%d%d " % [l.what, l.where, l.boat_id]
	return out + _sim.fleet.guests.expected


## The merchant who is here or sails in is greeted with their own flag.
func _guest_flag() -> StringName:
	var guests := _sim.fleet.guests
	var boat := guests.boat()
	return guests.def().ship if boat and boat.phase in [Boat.Phase.SAIL, Boat.Phase.MOORED] else &""


func _set_flag(o: Office) -> void:
	o.guest.visible = o.flies != &""
	if o.flies != &"":
		o.guest.mesh = GuestStyle.of(o.flies).flag()


func _live(b: Building, o: Office, delta: float, near: bool) -> void:
	var mast := HarbourOfficeModels.MAST
	var out := deg_to_rad(-62.0)
	o.ours.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, out).scaled(Vector3.ONE * 0.8), mast + Vector3(0, HarbourOfficeModels.MAST_TOP - 0.05, 0)))
	var y := lerpf(1.6, 6.45, smoothstep(0.0, 1.0, o.high))
	o.guest.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, out + PI).scaled(Vector3.ONE * 0.95), mast + Vector3(0, y, 0)))
	for part: MeshInstance3D in [o.chalk, o.ours]:
		part.visible = near
	o.glass.visible = false
	o.book.visible = false
	var in_office := not b.paused and _sim.tavern.attended(b)
	if not in_office:
		o.there = false
		return
	if not o.there:
		# in through the door and up
		o.there = true
		o.at = _tower(0.0, HarbourOfficeModels.FLOOR, 1.2)
		o.yaw = PI
		_go(b, o, Does.WATCH)
	if o.way.is_empty():
		o.since += delta
		_busy(b, o, delta)
	else:
		_walk(o, delta)


# --- the harbour master -------------------------------------------------------------------------------------

static func _tower(x: float, y: float, z: float) -> Vector3:
	return Vector3(HarbourOfficeModels.TOWER.x + x, y, HarbourOfficeModels.TOWER.z + z)


static func _on_gallery(angle: float) -> Vector3:
	return _tower(cos(angle) * HarbourOfficeModels.ROUND, HarbourOfficeModels.GALLERY, sin(angle) * HarbourOfficeModels.ROUND)


static func _door_angle() -> float:
	return HarbourOfficeModels.GALLERY_DOOR * PI / 4.0


## Around the gallery from one direction to another, the shorter way.
static func _around(from: float, to: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var all := angle_difference(from, to)
	var n := ceili(absf(all) / 0.35)
	for i: int in n:
		out.append(_on_gallery(from + all * (i + 1.0) / n))
	return out


static func _place_of(does: Does, angle: float) -> Vector3:
	if does == Does.WRITE:
		return HarbourOfficeModels.BOARD + Vector3(-0.2, HarbourOfficeModels.PAVING, 0.62)
	if does == Does.HOIST:
		return HarbourOfficeModels.MAST + Vector3(0.5, HarbourOfficeModels.PAVING, 0.3)
	return _on_gallery(angle)


func _go(b: Building, o: Office, does: Does) -> void:
	var was := o.does
	var before := o.angle
	o.does = does
	o.since = 0.0
	if does == Does.WATCH:
		o.angle = _where_to_look(b, o)
		o.turns += 1
	o.way = path(o.at, was, before, does, o.angle)


## The way from a place to the next: around the gallery, through the lookout, down inside of the tower and out at the front.
static func path(at: Vector3, was: Does, before: float, does: Does, angle: float) -> Array[Vector3]:
	var up := at.y > HarbourOfficeModels.GALLERY - 0.5
	if up and does == Does.WATCH:
		return _around(before, angle)
	var out: Array[Vector3] = []
	var front := _tower(0.0, HarbourOfficeModels.PAVING, 3.0)
	if up:
		out.append_array(_around(before, _door_angle()))
		out.append(_tower(0.0, HarbourOfficeModels.GALLERY, 0.0))
		out.append(_tower(0.0, HarbourOfficeModels.FLOOR, 0.0))
		out.append(_tower(0.0, HarbourOfficeModels.FLOOR, 2.0))
	elif was == Does.WRITE:
		out.append(Vector3(-1.0, HarbourOfficeModels.PAVING, 2.15))
	if up or was != Does.WATCH:
		out.append(front)
	if does == Does.WATCH:
		out.append(_tower(0.0, HarbourOfficeModels.FLOOR, 1.9))
		out.append(_tower(0.0, HarbourOfficeModels.FLOOR, 0.0))
		out.append(_tower(0.0, HarbourOfficeModels.GALLERY, 0.0))
		out.append(_on_gallery(_door_angle()))
		out.append_array(_around(_door_angle(), angle))
		return out
	if does == Does.WRITE:
		out.append(Vector3(-1.0, HarbourOfficeModels.PAVING, 2.15))
	out.append(_place_of(does, angle))
	return out


func _walk(o: Office, delta: float) -> void:
	var left := delta
	while left > 0.0 and not o.way.is_empty():
		var to := o.way[0]
		var far := o.at.distance_to(to)
		var climbs := absf(to.y - o.at.y) > 1.0
		var pace := STAIRS if climbs else PACE
		var flat := Vector2(to.x - o.at.x, to.z - o.at.z)
		if flat.length() > 0.05:
			o.yaw = lerp_angle(o.yaw, atan2(flat.x, flat.y), 1.0 - exp(-9.0 * delta))
		if pace * left >= far:
			o.at = to
			o.walked += far
			left -= far / pace
			o.way.pop_front()
		else:
			o.at = o.at.move_toward(to, pace * left)
			o.walked += pace * left
			left = 0.0


func _busy(b: Building, o: Office, delta: float) -> void:
	var turn := 1.0 - exp(-7.0 * delta)
	match o.does:
		Does.WRITE:
			o.yaw = lerp_angle(o.yaw, PI, turn)
			if o.since >= WRITES * 0.7:
				var news := _news()
				if news != o.said:
					o.said = news
					o.chalk.mesh = HarbourOfficeModels.chalk(_lines())
			if o.since >= WRITES:
				o.last_board = _seconds
				o.wrote_until = _sim.office.writes_until
				_next(b, o)
		Does.HOIST:
			var to := HarbourOfficeModels.MAST - o.at
			o.yaw = lerp_angle(o.yaw, atan2(to.x, to.z), turn)
			var wanted := _guest_flag()
			if o.flies != wanted and o.flies != &"" and o.high > 0.0:
				o.high = maxf(o.high - delta / HOISTS, 0.0)
				return
			if o.flies != wanted:
				o.flies = wanted
				o.high = 0.0
				_set_flag(o)
			o.high = minf(o.high + delta / HOISTS, 1.0) if o.flies != &"" else 1.0
			if o.high >= 1.0:
				_next(b, o)
		_:
			var aim := _aim(b, o)
			o.yaw = lerp_angle(o.yaw, aim, turn)
			if o.since > LOOKS + RESTS:
				_next(b, o)


func _next(b: Building, o: Office) -> void:
	var flag := _guest_flag() != o.flies
	var urgent := _sim.office.writes_until > o.wrote_until
	if flag:
		_go(b, o, Does.HOIST)
	elif urgent or _news() != o.said and _seconds - o.last_board > SELDOM:
		_go(b, o, Does.WRITE)
	else:
		_go(b, o, Does.WATCH)


## The nearest ship under sail, seen from the tower (INF = none).
func _sail(b: Building) -> Vector3:
	var here := BuildingModels.within(b, Transform3D(Basis.IDENTITY, HarbourOfficeModels.TOWER)).origin
	var best := Vector3.INF
	var least := SEES
	var ways: Array[Vector3] = []
	var king := _sim.harbour.ship
	if king and king.phase != Ship.Phase.MOORED:
		ways.append(king.pose(_sim.tick))
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase in [Boat.Phase.SAIL, Boat.Phase.OUT, Boat.Phase.VOYAGE, Boat.Phase.HELM, Boat.Phase.TO_YARD]:
			ways.append(boat.pose(_sim.tick))
	for w: Vector3 in ways:
		var far := Vector2(w.x - here.x, w.y - here.z).length()
		if far < least:
			least = far
			best = Vector3(w.x, 0.0, w.y)
	return best


## From the tower towards a place in the world: the angle in the building's own space.
func _towards(b: Building, place: Vector3) -> float:
	var local := BuildingModels.within(b, Transform3D.IDENTITY).affine_inverse() * place
	if b.flip:
		local.x = -local.x
	return atan2(local.z - HarbourOfficeModels.TOWER.z, local.x - HarbourOfficeModels.TOWER.x)


func _where_to_look(b: Building, o: Office) -> float:
	var ship := _sail(b)
	if ship != Vector3.INF and o.turns % 4 != 3:
		return _towards(b, ship)
	# along the horizon: the sea lies to the south
	var here := BuildingModels.within(b, Transform3D(Basis.IDENTITY, HarbourOfficeModels.TOWER)).origin
	return _towards(b, here + Vector3(0, 0, 50)) + [0.0, 0.8, -0.8, 0.3][o.turns % 4]


func _aim(b: Building, o: Office) -> float:
	var ship := _sail(b)
	var to := o.angle
	if ship != Vector3.INF and absf(angle_difference(_towards(b, ship), o.angle)) < 0.7:
		to = _towards(b, ship)
	elif o.since < LOOKS:
		to += 0.3 * sin(o.since * 0.8)
	return PI * 0.5 - to


# --- for CitizensView ---------------------------------------------------------------------------------------

## Where the harbour master is (in the building; direction in w) and the pose.
func look(b: Building) -> Array:
	var o: Office = _offices.get(b.id)
	if o == null:
		var at := _on_gallery(PI * 0.5)
		return [Vector4(at.x, at.y, at.z, 0.0), 0.0]
	var pose := 0.0
	if not o.way.is_empty():
		pose = 1.0 + fposmod(o.walked / STEP, 1.0) * 0.998
	else:
		match o.does:
			Does.WRITE:
				pose = WRITE + fposmod(o.since / 2.2, 1.0) * 0.998 if o.since > 0.5 else 0.0
			Does.HOIST:
				pose = HOIST + fposmod(o.since / 1.5, 1.0) * 0.998
			_:
				pose = SPYGLASS + 0.5 if o.since > 0.6 and o.since < LOOKS else 0.0
	var bang := gunners.since_bang() if gunners else -1.0
	if bang >= 0.0 and bang < HAT_TICKS:
		pose = BatteryView.HAT + bang / HAT_TICKS * 0.998
	return [Vector4(o.at.x, o.at.y, o.at.z, o.yaw), pose]


## Beside a ship that has just moored: first the hand goes to the hat, then all is written down. share: 0..1 of the welcome.
static func welcome(share: float) -> float:
	if share < 0.4:
		return SALUTE + share / 0.4 * 0.998
	return NOTE + fposmod(share * 7.0, 1.0) * 0.998


## What the harbour master holds, once their place in the world is known.
func hold(b: Building, body: Transform3D, pose: float) -> void:
	var o: Office = _offices.get(b.id)
	if o == null:
		return
	o.glass.visible = pose >= SPYGLASS and pose < SPYGLASS + 1.5
	o.book.visible = pose >= NOTE and pose < LAST
	if o.glass.visible:
		o.glass.global_transform = body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.47, 0.2))
	if o.book.visible:
		o.book.global_transform = body * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.1, 1.07, 0.36))
