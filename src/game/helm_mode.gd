class_name HelmMode
extends RefCounted
## The part of the walk (StrollMode) that takes place at the helm of one of our ships.

enum State { ASHORE, CASTING_OFF, STEERING, HOMEWARD }

## How near one has to come to the ship.
const AT_SHIP := 2.7
const POSE := 9.0
## The look goes past the sails, not into them.
const ASIDE := 0.55
## The governor waits so long for the crew to come back, and calls it so often (ticks).
const PATIENCE := 150
const CALL_EVERY := 5
const SANDS := ["Mielizna! Dno też chciało poznać gubernatora.", "Piasek. Sternik udaje, że tak miało być.", "Stoimy na mieliźnie. Suwak na „Wstecz” i spływamy."]
const EDGE := "Dalej jest już wielkie morze. Kapitan mówi: jeszcze nie dziś!"
const SHIPS := ["Puk! Przepraszamy sąsiada, to tylko burta.", "Za blisko! Ktoś na drugim statku rozlał herbatę.", "Stuknięcie na dzień dobry. Farba wytrzymała."]
const FIRE := ["„%s” wita całą zatokę! Trzymaj kapelusz!", "Salwa z „%s”! Śledzie proszą o ciszę.", "„%s” kaszle dymem na wiwat!"]
const LOADING := ["Chwilka, kanonierzy wycierają nosy i ładują.", "Jeszcze ładujemy! Armaty nie lubią pośpiechu."]
const REFUSED: Dictionary[int, String] = {
	GovernorHelm.No.STORM: "Sztorm! Sternik kładzie się na trapie i nie puszcza.",
	GovernorHelm.No.SHIP: "Chwilę, w porcie manewruje duży okręt.",
	GovernorHelm.No.BUSY: "Załoga ma jeszcze coś na głowie. Spróbuj później!"}

var state := State.ASHORE
var helm := Helm.new()
var _mode: StrollMode
var _sim: Simulation
var _fleet: FleetView
var _boat: Boat
## The ship whose crew is called (0 = none), since when, and the last call (ticks).
var _asked_for := 0
var _asked_since := 0
var _called := 0
var _told := false
var _sent := -1
var _since := 0.0
var _fished := 0
var _talk := 12.0
var _look := Vector2.ZERO


func _init(mode: StrollMode, fleet: FleetView) -> void:
	_mode = mode
	_sim = mode.sim
	_fleet = fleet
	helm.bumped.connect(func(ship: bool) -> void:
		_mode.controls.sails = 0.0  # the crew takes them in
		var words: Array = SHIPS if ship else SANDS
		_mode.controls.note(EDGE if not ship and _at_edge() else words[randi() % words.size()])
		if not ship and _at_edge():
			return
		_mode._hear(&"load_down"))
	if _sim.governor.helm.aboard:
		_sim.submit(GovernorDocksCommand.new())  # saved on board


func _at_edge() -> bool:
	var size := _sim.region.size
	var near_ := helm.half_long + 3.0
	return helm.at.y > size + SeaVoyage.OFFING - near_ or helm.at.x < 5.0 + near_ or helm.at.x > size - 5.0 - near_


func on() -> bool:
	return state != State.ASHORE


## The nearest ship of ours one can board from here (null = none).
func near() -> Boat:
	var best: Boat = null
	var reach := AT_SHIP
	for b: Boat in _sim.fleet.boats.values():
		if _sim.governor.helm.suits(b):
			var d := _mode.walker.at.distance_to(Walk.centre(_sim.governor.helm.gangway(b), _sim.region.size))
			if d < reach:
				reach = d
				best = b
	return best


func board() -> void:
	var b := near()
	if b == null or _asked_for:
		return
	var no := _sim.governor.helm.refuses(b)
	if no != GovernorHelm.No.NONE:
		_mode.controls.note(REFUSED.get(no, "Ten statek ma teraz inne plany."))
		return
	_sim.submit(GovernorBoardsCommand.new(b.id))
	_asked_for = b.id
	_asked_since = _sim.tick
	_called = _sim.tick
	_told = false


func _step_aboard() -> void:
	_boat = _sim.governor.helm.boat()
	state = State.CASTING_OFF
	_sent = -1
	_fished = _sim.governor.helm.fished
	_talk = 9.0
	var def := _sim.fleet.def_of(_boat.kind)
	helm.half_long = def.half_long
	helm.half_width = def.half_width
	helm.quick = def.speed
	var size := _sim.region.size
	helm.water = func(p: Vector2) -> bool:
		return p.x > 5.0 and p.x < size - 5.0 and p.y < size + SeaVoyage.OFFING and SeaChart.free_water(_sim, Vector2i(p.floor()), def.depth)
	helm.start(_boat.pose(_sim.tick))
	_mode.tail.clear()
	_mode.walker.speed = 0.0
	_mode.walker.running = false
	var rig := _mode.rig
	_look = Vector2(rig.walk_distance, rig.walk_pitch)
	rig.walk_reach = Vector2(7.0, 42.0)
	rig.walk_distance = def.half_long * 1.5 + 8.0
	rig.distance = rig.walk_distance
	rig.walk_pitch = 0.5
	_mode.controls.note("„%s” odbija od brzegu. Trzymaj kapelusz!" % _boat.name)


func act() -> void:
	if state == State.STEERING:
		_sim.submit(GovernorDocksCommand.new())
		state = State.HOMEWARD
		_mode.controls.sail(false)
		_mode.controls.note("Sternik przejmuje koło. Płyniemy do pomostu.")


## All guns, with powder alone.
func fire() -> void:
	if state != State.STEERING:
		return
	if _boat.powder <= 0:
		_mode.controls.note("Prochownia pusta. Załoga przyniesie proch, gdy wrócimy do pomostu.")
		return
	if not _sim.gunnery.ready(_boat):
		_mode.controls.note(LOADING[randi() % LOADING.size()])
		return
	_sim.submit(GovernorFiresCommand.new())
	_mode.controls.note(FIRE[randi() % FIRE.size()] % _boat.name)


## Out of the picture, wherever the ship is: it comes home without the governor.
func leave() -> void:
	if _sim.governor.helm.aboard or _asked_for:
		_sim.submit(GovernorDocksCommand.new())
	if on():
		_ashore()


func _ashore() -> void:
	state = State.ASHORE
	_mode.controls.sail(false)
	_fleet.aboard = 0
	_boat = null
	_asked_for = 0
	var rig := _mode.rig
	rig.walk_reach = CameraRig.WALK_DISTANCE
	rig.walk_distance = _look.x
	rig.walk_pitch = _look.y
	if rig.walking:
		rig.distance = rig.walk_distance


func step(rudder: float, delta: float) -> void:
	if state == State.ASHORE:
		if _asked_for:
			_wait()
		return
	if not _sim.fleet.boats.has(_boat.id):
		_land()
		return
	match state:
		State.CASTING_OFF:
			if _sim.governor.helm.afloat():
				helm.start(_boat.pose(_sim.tick))
				state = State.STEERING
				_mode.controls.sail(true, Gunnery.armed(_boat))
		State.STEERING:
			_note_ships()
			helm.step(rudder, _mode.controls.sails, delta)
			_mode.controls.sails_set = helm.sail
			_mode.controls.hush(not _sim.gunnery.ready(_boat))
			# also while the game is paused, or the ship would have to leap afterwards
			_since += delta
			if _sent != _sim.tick or _since > 0.25:
				_sent = _sim.tick
				_since = 0.0
				_sim.submit(GovernorSteersCommand.new(helm.at, rad_to_deg(helm.yaw)))
			if _sim.governor.helm.fished > _fished:
				_fished = _sim.governor.helm.fished
				_mode._hear(&"splash")
				_mode.figure.nod()
				_mode.controls.note("Skrzynia wyłowiona! Załoga wystawi ją na nabrzeże.")
			if _sim.weather.rough():
				_mode.controls.note("Idzie sztorm! Sternik przejmuje koło i wracamy.")
				_sim.submit(GovernorDocksCommand.new())
				state = State.HOMEWARD
				_mode.controls.sail(false)
		State.HOMEWARD:
			if _boat.phase == Boat.Phase.MOORED:
				_land()
				return
	if state != State.CASTING_OFF:
		_talk -= delta
		if _talk <= 0.0:
			_talk = randf_range(18.0, 32.0)
			for id: int in _mode._around(34.0):
				if _mode.speech.hail(id, false, &"hail_helm"):
					break
	# the look comes round behind the ship by itself
	if _mode.controls.untouched > 1.6:
		var rig := _mode.rig
		rig.rotate_by(wrapf(_pose().z + PI + ASIDE - rig.yaw, -PI, PI) * (1.0 - exp(-delta * 1.1)))


## Its people come back from the tavern or put the scrubbing brush away first.
func _wait() -> void:
	if _sim.governor.helm.aboard == _asked_for:
		_asked_for = 0
		_step_aboard()
		return
	var b := near()
	if b == null or b.id != _asked_for:
		_asked_for = 0  # walked away
	elif _sim.tick - _asked_since > PATIENCE:
		_asked_for = 0
		_mode.controls.note(REFUSED[GovernorHelm.No.BUSY])
	elif _sim.tick - _called >= CALL_EVERY:
		_called = _sim.tick
		_sim.submit(GovernorBoardsCommand.new(b.id))
		if not _told:
			_told = true
			_mode.controls.note("Załoga zbiera się na pokładzie. Chwilka!")


func waiting() -> bool:
	return _asked_for != 0


func _land() -> void:
	var foot := _sim.governor.helm.gangway(_boat) if _sim.fleet.boats.has(_boat.id) else -1
	var at := Walk.centre(foot, _sim.region.size) if foot >= 0 else _mode.walker.at
	_ashore()
	if not _mode.walker.start(at):
		_mode.leave()
		return
	_mode.controls.note("Ląd! Nogi jeszcze przez chwilę się kołyszą.")


func _pose() -> Vector3:
	if state == State.STEERING:
		return Vector3(helm.at.x, helm.at.y, helm.yaw)
	return _boat.pose(_sim.tick + _mode.clock.alpha())


func _note_ships() -> void:
	helm.ships.clear()
	var time := _sim.tick + _mode.clock.alpha()
	for b: Boat in _sim.fleet.boats.values():
		if b != _boat and b.phase != Boat.Phase.AWAY:
			var p := b.pose(time)
			var def := _sim.fleet.def_of(b.kind)
			helm.ships.append([Vector2(p.x, p.y), p.z, float(def.half_long), def.half_width, b.phase in [Boat.Phase.SAIL, Boat.Phase.OUT, Boat.Phase.VOYAGE]])
	var king := _sim.harbour.ship
	if king:
		var p := king.pose(time)
		helm.ships.append([Vector2(p.x, p.y), p.z, 12.0, 3.4, king.phase != Ship.Phase.MOORED])
	for boat: Transform3D in _mode.gulls._boat_places:
		helm.ships.append([Vector2(boat.origin.x, boat.origin.z), boat.basis.get_euler().y, 2.4, 1.0, false])


## Puts the ship, the governor at its helm and the camera where they are now.
func place(delta: float) -> void:
	var steered: Variant = null
	if state == State.STEERING:
		steered = Vector4(helm.at.x, helm.at.y, helm.yaw, helm.speed)
	var hull := _fleet.show_aboard(_boat.id, steered, helm.sail)
	var look := ShipLook.of(_boat.kind)
	var figure := _mode.figure
	var walker := _mode.walker
	var at := hull * look.helm
	walker.at = Vector2(at.x, at.z)
	walker.height = at.y
	walker.yaw = _pose().z
	figure.work = -1.0 if figure.waves() else POSE + fmod(Time.get_ticks_msec() / 1000.0 * (0.25 + absf(helm.turning) * 1.4), 1.0) * 0.98
	figure.show_at(walker, delta)
	figure.transform = hull.orthonormalized() * Transform3D(Basis.IDENTITY, look.helm)
	_mode.rig.target = Vector3(at.x, at.y, at.z).lerp(hull * Vector3(0, look.helm.y, 0), 0.6)


func offer() -> void:
	var controls := _mode.controls
	controls.float_at = Vector3.INF
	if state != State.STEERING:
		controls.offer("")
		controls.task("Gra stoi na pauzie, statek też." if _mode.clock.paused else "Odbijamy…" if state == State.CASTING_OFF else "Sternik prowadzi do pomostu.")
		return
	controls.offer("Do portu", UiTheme.symbol("anchor"))
	if helm.sail < 0.02 and controls.sails == 0.0:
		controls.task("Suwakiem stawiasz żagle, kciukiem kręcisz kołem.")
		return
	var best := Vector2.INF
	for crate: Array in _sim.governor.helm.drifting().values():
		if (crate[0] as Vector2).distance_to(helm.at) < best.distance_to(helm.at):
			best = crate[0]
	if best == Vector2.INF:
		controls.task("")
		return
	var to := best - helm.at
	var yaw := _mode.rig.yaw
	if to.length() < 60.0:
		controls.float_at = Vector3(best.x, _sim.region.water_level_m() + 0.3, best.y)
	controls.task("Dryfuje skrzynia, %d m" % roundi(to.length()), Vector2(-sin(yaw), -cos(yaw)).angle_to(to))
