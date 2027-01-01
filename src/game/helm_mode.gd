class_name HelmMode
extends RefCounted
## The part of the walk (StrollMode) that takes place at the helm of one of our ships.

enum State { ASHORE, CASTING_OFF, STEERING, HOMEWARD }

## How near one has to come to the ship.
const AT_SHIP := 2.7
const POSE := 9.0
## In an armchair: steering, and waving.
const SITS := 330.0
const SITS_WAVING := 332.0
## Nobody fishes from a ship that moves faster (m/s).
const STILL := 0.35
## The look goes past the sails, not into them.
const ASIDE := 0.55
## The governor waits so long for the crew to come back, and calls it so often (ticks).
const PATIENCE := 150
const CALL_EVERY := 5
const SANDS := ["Mielizna! Dno też chciało poznać gubernatora.", "Piasek. Sternik udaje, że tak miało być.", "Stoimy na mieliźnie. Suwak na „Wstecz” i spływamy."]
const EDGE := "Dalej jest już wielkie morze. Kapitan mówi: jeszcze nie dziś!"
const SHIPS := ["Puk! Przepraszamy sąsiada, to tylko burta.", "Za blisko! Ktoś na drugim statku rozlał herbatę.", "Stuknięcie na dzień dobry. Farba wytrzymała."]
const FIRE := ["„%s” wita całą zatokę! Trzymaj kapelusz!", "Salwa z „%s”! Śledzie proszą o ciszę.", "„%s” kaszle dymem na wiwat!"]
const VOLLEY := ["Plusk! Morze trafione w sam środek.", "Równiutko! Śledzie wywiesiły białą flagę.", "Woda pokonana. Przynajmniej na chwilę.", "Kanonierzy biją sobie brawo."]
const HITS: Array[Array] = [
	["Trafiona! Beczka oddała honory i klepki.", "Jest! Bosman stawia kreskę na maszcie.", "W sam brzuszek! Klepki lecą na wszystkie strony."],
	["Dwie naraz! Kanonierzy tańczą na pokładzie.", "Podwójne trafienie! Śledzie biją brawo płetwami."],
	["Cały rządek! Bednarz będzie miał co robić.", "Trzy na trzy! Mewy przyznają order z piórka."]]
const RAMMED := ["Taranowanie się nie liczy! Bosman udaje, że nie widział.", "Beczka pod kadłubem. To miała być tarcza, nie próg."]
## The look has to be so far to a side for its guns to aim, and a little less to go on aiming.
const ASIDE_ON := 0.68
const ASIDE_OFF := 0.58
## With a gun at the bow: so near to straight ahead it aims, as if one looked from so high (m).
const BOW_LOOK := 0.75
const BOW_EYE := 17.0
const BOW_ASIDE := 0.24
## The look comes round by itself after so many seconds, later while somebody aims.
const BACK := 1.6
const BACK_AIMING := 9.0
const LOADING := ["Chwilka, kanonierzy wycierają nosy i ładują.", "Jeszcze ładujemy! Armaty nie lubią pośpiechu."]
const REFUSED: Dictionary[int, String] = {
	GovernorHelm.No.STORM: "Sztorm! Sternik kładzie się na trapie i nie puszcza.",
	GovernorHelm.No.SHIP: "Chwilę, w porcie manewruje duży okręt.",
	GovernorHelm.No.BUSY: "Załoga ma jeszcze coś na głowie. Spróbuj później!"}

var state := State.ASHORE
## In a battle: how much of the lean of the ship the horizon takes over, and the wider view at full speed (degrees).
const TIPS := 0.45
const WIDER := 7.0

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
## The side the guns aim from (0 = none: they salute), where to (Cannonade.aim), and whether nobody is there.
var side := 0
var shot: Array[float] = []
var free := false
## How far the picture has gone from behind the ship to its rail (0..1), and which side that is.
var _over := 0.0
## A broadside is on its way since that tick (-1 = none); barrels sailed over so far.
var _volley := -1
var _rammed := 0
var _rail := 1
## The boat has been thrown back by the last shot.
var _kicked := false
var sea: BattleMode
## Fishing from the deck of the yacht, and its boat hook.
var fishing := false
var hook := HookView.new()
var _fish_look := Vector3.ZERO


func _init(mode: StrollMode, fleet: FleetView) -> void:
	_mode = mode
	_sim = mode.sim
	_fleet = fleet
	sea = BattleMode.new(self, mode)
	hook.setup(mode.citizens._wood)
	fleet.add_child(hook)
	helm.bumped.connect(func(ship: bool) -> void:
		_mode.controls.sails = 0.0  # the crew takes them in
		if sea.there():
			_mode.controls.note("Burta w burtę! Bosman przeprasza, sąsiedzi też." if ship else BattleMode.ROCKS[randi() % BattleMode.ROCKS.size()])
			if not ship:
				sea.view.shake = 0.6
			_mode._hear(&"load_down")
			return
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
	_volley = -1
	_rammed = _sim.gunnery.practice.ran_over()
	_talk = 9.0
	var def := _sim.fleet.def_of(_boat.kind)
	helm.half_long = def.half_long
	helm.half_width = def.half_width
	helm.quick = def.speed
	helm.nimble = def.nimble
	helm.water = bay_water()
	helm.start(_boat.pose(_sim.tick))
	_mode.tail.clear()
	_mode.walker.speed = 0.0
	_mode.walker.running = false
	var rig := _mode.rig
	_look = Vector2(rig.walk_distance, rig.walk_pitch)
	rig.walk_reach = Vector2(7.0, 42.0)
	rig.walk_distance = def.half_long * 1.5 + 8.0
	rig.distance = rig.walk_distance
	rig.walk_pitch = 0.36 if Gunnery.bow_gun(_boat) else 0.5
	_mode.controls.note("„%s” odbija od brzegu. Trzymaj kapelusz!" % _boat.name)


## Straight out in the water, without a pier (a trial battle).
func put_to_sea(at: Vector2) -> void:
	_step_aboard()
	state = State.STEERING
	helm.start(Vector3(at.x, at.y, 0.0))


## Where the ship may sail near home.
func bay_water() -> Callable:
	var size := _sim.region.size
	var depth := _sim.fleet.def_of(_boat.kind).depth
	return func(p: Vector2) -> bool:
		return p.x > 5.0 and p.x < size - 5.0 and p.y < size + SeaVoyage.OFFING and SeaChart.free_water(_sim, Vector2i(p.floor()), depth)


func act() -> void:
	if sea.on():
		if sea.boarding():
			sea.battle.cut_loose()
			return
		sea.go_home()
	elif fishing:
		_mode.angling.strike()
	elif state == State.STEERING:
		_sim.submit(GovernorDocksCommand.new())
		state = State.HOMEWARD
		_mode.controls.sail(false)
		_mode.controls.note("Sternik przejmuje koło. Płyniemy do pomostu.")


## The side the player looks at, with balls if there is only water; or all guns, with powder alone.
func fire() -> void:
	if state != State.STEERING:
		return
	if sea.on():
		sea.fire()
		return
	if _has_rod():
		_rod()
		return
	if not _sim.gunnery.has_powder(_boat, side):
		_mode.controls.note("Prochownia pusta. Załoga przyniesie proch, gdy wrócimy do pomostu.")
		return
	if not _sim.gunnery.ready(_boat, side):
		_mode.controls.note(LOADING[randi() % LOADING.size()])
		return
	_sim.submit(GovernorFiresCommand.new(side, shot[2] if free else 0.0, shot[3] if free else 0.0))
	if side == 0 or not free:
		_mode.controls.note(FIRE[randi() % FIRE.size()] % _boat.name)
	else:
		_volley = _sim.tick


# --- the yacht ------------------------------------------------------------------------------------------------

func _has_rod() -> bool:
	return _sim.fleet.def_of(_boat.kind).rod


## Takes the rod, or puts it away again.
func _rod() -> void:
	if fishing:
		_put_rod_away()
		return
	if helm.sail > 0.02 or _mode.controls.sails != 0.0 or absf(helm.speed) > STILL:
		_mode.controls.note("Za szybko! Zwiń żagle, bo ryby nie nadążą.")
		return
	var ahead := Helm.ahead_of(helm.yaw + PI * 0.5)
	var out := helm.at + ahead * (ShipLook.of(_boat.kind).angler.x + Angling.LINE)
	if not helm.water.call(out) or not _mode.gulls.clear_of_ships(out):
		_mode.controls.note("Tu spławik nie ma gdzie pływać. Podpłyń kawałek dalej.")
		return
	fishing = true
	var rig := _mode.rig
	_fish_look = Vector3(rig.walk_distance, rig.walk_pitch, rig.yaw)
	_mode.angling.fish = 0
	_mode.angling.full_words = "Kosz pełny! Załoga schowała ryby pod pokład."
	_mode.angling.start()
	rig.walk_distance = 7.5
	rig.distance = rig.walk_distance
	rig.walk_pitch = 0.5
	rig.yaw = wrapf(helm.yaw + PI * 0.5 + PI + 2.1, -PI, PI)  # from the water, past the sails
	rig._shown_yaw = rig.yaw - wrapf(rig.yaw - rig._shown_yaw, -PI, PI)


func _put_rod_away() -> void:
	if not fishing:
		return
	fishing = false
	_stow()
	_mode.angling.stop()
	_mode.angling.full_words = Angling.FULL
	var rig := _mode.rig
	rig.walk_distance = _fish_look.x
	rig.distance = rig.walk_distance
	rig.walk_pitch = _fish_look.y


func _stow() -> void:
	if _mode.angling.fish > 0:
		_sim.submit(GovernorCatchesCommand.new(_mode.angling.fish))
		_mode.angling.fish = 0


func _angle(delta: float) -> void:
	if _mode.controls.sails != 0.0:
		_put_rod_away()
		return
	if _mode.controls.visible:
		_mode.angling.step(delta)
	if not _mode.angling.busy():
		# the basket is full: the crew empties it, and on we go
		_stow()
		_mode.angling.start()


## The governor at the rail with a rod, the basket and the envious gull beside them; the hook and the crates on deck.
func _show_yacht(hull: Transform3D, look: ShipLook, delta: float) -> void:
	_fleet.hooked = hook.at
	if hook.show_at(hull, look, delta):
		_mode._hear(&"load_down")
	if look.angler == Vector3.INF:
		return
	var deck := hull.orthonormalized()
	var body := deck * Transform3D(Basis(Vector3.UP, PI * 0.5), look.angler)
	var tackle := _mode.tackle
	if fishing:
		tackle.basket_at = deck * Transform3D(Basis(Vector3.UP, PI * 0.5), look.angler + Vector3(0.0, 0.17, -0.65))
		tackle.gull_spot = deck * (look.angler + Vector3(-0.55, 0.0, -0.6))
	if tackle.show_at(_mode.angling, body, _fleet.water(), true, delta):
		_mode._hear(&"gull")


## What came of the broadside, and of careless steering.
func _count() -> void:
	var practice := _sim.gunnery.practice
	if practice.ran_over() > _rammed:
		_rammed = practice.ran_over()
		_mode.controls.note(RAMMED[randi() % RAMMED.size()])
		_mode._hear(&"load_down")
	if _volley < 0 or _sim.tick < _volley + 4 or practice.waits():
		return
	_volley = -1
	var n := practice.this_salvo()
	if n > 0:
		var words: Array = HITS[mini(n, HITS.size()) - 1]
		_mode.controls.note(words[randi() % words.size()])
	elif randf() < 0.4:
		_mode.controls.note(VOLLEY[randi() % VOLLEY.size()])


## Broadsides the powder on board is enough for.
func _left() -> int:
	return _boat.powder * 2 + (1 if _boat.open_keg else 0)


## Looking over a side of a warship is aiming: how far to the bow or the stern the look goes turns the guns, and they
## shoot as far as the middle of the picture is.
func _aim() -> void:
	var before := side
	side = 0
	free = false
	if state == State.STEERING and Gunnery.armed(_boat):
		var bearing := _mode.rig.yaw + PI
		side = before
		side = looks_over()
		if side:
			shot = Cannonade.aim(helm.at, helm.yaw, side, bearing - aside(), reach())
			free = Cannonade.clear(_sim, shot, Gunnery.sides(_boat), side, _boat.id) and not _boats_near()
	if state == State.STEERING and Gunnery.armed(_boat):
		_mode.controls.gun_word("Na wiwat" if side == 0 or not free else word(side))


static func word(over: int) -> String:
	return "Wielkie działo" if over == Cannonade.AHEAD else "Lewa burta" if over > 0 else "Prawa burta"


## How far the guns would shoot by the height of the look. With a gun at the bow the picture stays behind the ship.
func reach() -> float:
	return (BOW_EYE if side == Cannonade.AHEAD else ShipLook.of(sea.boat().kind).gun_eye.y) / tan(maxf(_mode.rig.walk_pitch, 0.05))


## So much to the side one looks past the sails, but the big gun is not meant to.
func aside() -> float:
	return BOW_ASIDE if Gunnery.bow_gun(sea.boat()) else 0.0


## The side the look goes over (0 = ahead or astern), or ahead with a gun at the bow.
func looks_over() -> int:
	if Gunnery.bow_gun(sea.boat()):
		return Cannonade.AHEAD if absf(wrapf(_mode.rig.yaw + PI - BOW_ASIDE - helm.yaw, -PI, PI)) < BOW_LOOK else 0
	var over := sin(_mode.rig.yaw + PI - helm.yaw)
	var to := 1 if over > 0.0 else -1
	return to if absf(over) > (ASIDE_OFF if side == to else ASIDE_ON) else 0


## Rowing boats are only in the picture, but nobody shoots at those either.
func _boats_near() -> bool:
	var from := Vector2(shot[0], shot[1])
	var end := from + Cannonade.way(shot[2]) * (shot[3] + Cannonade.ROOM)
	return _mode.gulls._boat_places.any(func(b: Transform3D) -> bool:
		var at := Vector2(b.origin.x, b.origin.z)
		return Geometry2D.get_closest_point_to_segment(at, from, end).distance_to(at) < Gunnery.row(Gunnery.sides(_boat)) * Cannonade.GAP * 0.5 + 5.0)


func _show_aim(delta: float) -> void:
	var marks := _fleet.cannonade
	var over := side != 0 and side != Cannonade.AHEAD
	_over = move_toward(_over, 1.0 if over else 0.0, delta * 1.7)
	if over:
		_rail = side
	if sea.there():
		sea.show_aim()
		return
	if side == 0:
		marks.hide_marks()
		return
	# as long as balls fly the marks stay where those will fall
	var t := _sim.gunnery.since(_boat, side)
	var sent: Array[float] = _boat.shots[Gunnery.at(side)]
	if t >= 0 and not sent.is_empty() and t < Gunnery.length(_boat) - Gunnery.SMOKES + Cannonade.flight(sent):
		marks.show_marks(sent, side, _fleet.muzzles(_boat.id, side), _fleet.water(), CannonadeView.READY, false)
		return
	var ink := CannonadeView.BLOCKED if not free else CannonadeView.LOADING if not _sim.gunnery.ready(_boat, side) \
		else CannonadeView.ON_TARGET if _sim.gunnery.practice.under(shot, Gunnery.sides(_boat), side) else CannonadeView.READY
	marks.show_marks(shot, side, _fleet.muzzles(_boat.id, side), _fleet.water(), ink)


## Out of the picture, wherever the ship is: it comes home without the governor.
func leave() -> void:
	sea.drop()
	if _sim.governor.helm.aboard or _asked_for:
		_sim.submit(GovernorDocksCommand.new())
	if on():
		_put_rod_away()
		_ashore()


func _ashore() -> void:
	_put_rod_away()
	state = State.ASHORE
	hook.clear()
	_fleet.hooked = Vector3.INF
	_mode.tackle.hide_all()
	_mode.controls.sail(false)
	_fleet.cannonade.hide_marks()
	side = 0
	_over = 0.0
	_mode.rig.eye_part = 0.0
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
	if sea.on():
		sea.step(rudder, delta)
		if sea.there():
			sea.aim()
			if not sea.boarding():
				_come_round(delta)
		return
	sea.settle(delta)
	match state:
		State.CASTING_OFF:
			if _sim.governor.helm.afloat():
				helm.start(_boat.pose(_sim.tick))
				state = State.STEERING
				_mode.controls.sail(true, Gunnery.armed(_boat) or _has_rod())
				if _has_rod():
					_mode.controls.note("Fotel wygodny, herbata gorąca. Bosak czeka na skrzynie, a wędka na postój.")
				if _sim.gunnery.may_go_out(_boat):
					_mode.controls.note("Za zatoką widziano zielone żagle Bractwa Kruka. Gdy się odważysz: „Na morze!”")
				elif Gunnery.armed(_boat):
					_mode.controls.note("Bosman wystawił tarcze z beczek. Ustaw na nie dziób i trzymaj się relingu!" if Gunnery.bow_gun(_boat) else "Bosman wystawił tarcze z beczek. Spójrz w bok, a działa wycelują!")
		State.STEERING:
			_note_ships()
			var course := helm.yaw
			_throw_back()
			if fishing:
				_angle(delta)
			helm.step(0.0 if fishing else rudder, _mode.controls.sails, delta)
			if side:
				_mode.rig.rotate_by(wrapf(helm.yaw - course, -PI, PI))  # who aims turns with the ship
			_mode.controls.sails_set = helm.sail
			if _has_rod():
				_mode.controls.gun_word("Dość" if fishing else "Łów", "good_fish")
				_mode.controls.hush(not fishing and (helm.sail > 0.02 or absf(helm.speed) > STILL))
			else:
				_mode.controls.hush(not _sim.gunnery.ready(_boat, side))
			# also while the game is paused, or the ship would have to leap afterwards
			_since += delta
			if _sent != _sim.tick or _since > 0.25:
				_sent = _sim.tick
				_since = 0.0
				_sim.submit(GovernorSteersCommand.new(helm.at, rad_to_deg(helm.yaw)))
			_count()
			if _sim.governor.helm.fished > _fished:
				_fished = _sim.governor.helm.fished
				_mode._hear(&"splash")
				_mode.figure.nod()
				var hooks := ShipLook.of(_boat.kind).hooker != Vector3.INF
				_mode.controls.note("Hop, bosakiem na pokład! Załoga wystawi skrzynię na nabrzeże." if hooks else "Skrzynia wyłowiona! Załoga wystawi ją na nabrzeże.")
				if hooks:
					var where := _sim.governor.helm.latest
					hook.catch(where[1], Vector3((where[0] as Vector2).x, _fleet.water(), (where[0] as Vector2).y))
					_mode.drift.look()
			if _sim.weather.rough() and not _sim.fleet.voyage.steady(_boat):
				_mode.controls.note("Idzie sztorm! Sternik przejmuje koło i wracamy.")
				_put_rod_away()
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
	_aim()
	_come_round(delta)


## The bang of the big gun, and the boat goes astern.
func _throw_back() -> void:
	var t := _sim.gunnery.since(_boat, Cannonade.AHEAD) if Gunnery.bow_gun(_boat) else -1
	if t < Gunnery.bang(0):
		_kicked = false
	elif not _kicked:
		_kicked = true
		if t < Gunnery.bang(0) + 4:
			helm.speed = BattleShip.thrown_back(helm.speed)


func _come_round(delta: float) -> void:
	if not fishing and _mode.controls.untouched > (BACK_AIMING if side and side != Cannonade.AHEAD else BACK):
		var rig := _mode.rig
		rig.rotate_by(wrapf(_pose().z + PI + (BOW_ASIDE if Gunnery.bow_gun(sea.boat()) else ASIDE) - rig.yaw, -PI, PI) * (1.0 - exp(-delta * 1.1)))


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
	var hull := _fleet.show_aboard(sea.battle.flag if sea.there() else _boat.id, steered, helm.sail)
	var look := ShipLook.of(sea.boat().kind)
	var figure := _mode.figure
	var walker := _mode.walker
	# an armchair, if there is one: one sits a little lower than one stands
	var seated := look.armchair != Vector3.INF and not fishing
	var spot := look.armchair - Vector3(0, CitizensView.SITTING * 1.04, 0) if seated else look.angler if fishing else look.helm
	var at := hull * spot
	walker.at = Vector2(at.x, at.z)
	walker.height = at.y
	walker.yaw = _pose().z
	var turns := fmod(Time.get_ticks_msec() / 1000.0 * (0.25 + absf(helm.turning) * 1.4), 1.0) * 0.98
	if seated:
		figure.work = SITS_WAVING + fmod(Time.get_ticks_msec() / 1000.0 * 1.6, 1.0) * 0.98 if figure.waves() else SITS + turns
	else:
		figure.work = -1.0 if figure.waves() or fishing else POSE + turns
	figure.show_at(walker, delta, null, fishing)
	figure.transform = hull.orthonormalized() * Transform3D(Basis(Vector3.UP, PI * 0.5) if fishing else Basis.IDENTITY, spot)
	if sea.boarding():
		_show_aim(delta)
		sea.place_duel(figure, hull * Vector3(0, look.helm.y, 0), delta)
		return
	_mode.rig.target = Vector3(at.x, at.y, at.z).lerp(hull * Vector3(0, look.helm.y, 0), 0.0 if fishing else 0.6)
	_show_yacht(hull, look, delta)
	_show_aim(delta)
	# between the masts and over the rail, or one would only see sails
	var pose := _pose()
	_mode.rig.eye = Vector3(pose.x, _fleet.water(), pose.y) + (look.gun_eye * Vector3(_rail, 1, 1)).rotated(Vector3.UP, pose.z)
	_mode.rig.eye_part = smoothstep(0.0, 1.0, _over)
	if sea.there():
		# the rail goes up and down with the waves, the look only half as much
		_mode.rig.eye.y += Waves.height(pose.x, pose.y) * 0.85
		var t := Time.get_ticks_msec() / 1000.0
		var view := sea.view
		_mode.rig.target += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), cos(t * 43.0)) * view.shake * 0.6 + view.kick
		_mode.rig.eye += view.kick + Vector3(sin(t * 41.0), sin(t * 37.0 + 1.0), cos(t * 45.0)) * view.shake * 0.25
		# the horizon leans with the ship, as much as it lies across the view, and speed makes the sea wider
		var sway := _fleet.ship_node(sea.battle.flag).sway
		var along := cos(wrapf(_mode.rig.yaw + PI - pose.z, -PI, PI))
		var k := 1.0 - exp(-delta * 4.0)
		_mode.rig.tips = lerpf(_mode.rig.tips, -sway.roll * along * TIPS, k) + sin(t * 33.0) * view.shake * 0.012
		_mode.rig.wider = lerpf(_mode.rig.wider, WIDER * clampf(helm.speed / Helm.TOP, 0.0, 1.9) * (1.0 - _over), k * 0.4)
	else:
		_mode.rig.tips = 0.0
		_mode.rig.wider = move_toward(_mode.rig.wider, 0.0, delta * 12.0)


func offer() -> void:
	var controls := _mode.controls
	controls.float_at = Vector3.INF
	controls.may_venture(state == State.STEERING and not sea.on() and _sim.gunnery.may_go_out(_boat))
	if sea.on():
		sea.offer()
		return
	if state != State.STEERING:
		controls.offer("")
		controls.task("Gra stoi na pauzie, statek też." if _mode.clock.paused else "Odbijamy…" if state == State.CASTING_OFF else "Sternik prowadzi do pomostu.")
		return
	if fishing:
		var angling := _mode.angling
		controls.offer("Ciągnij!", UiTheme.icon("good_fish"), angling.state == Angling.State.BITE)
		controls.float_at = _mode.tackle.float_at
		controls.task("Kosz: %d z %d. Ciągnij, gdy spławik zniknie." % [angling.fish, Angling.BASKET])
		return
	controls.offer("Do portu", UiTheme.symbol("anchor"))
	if side:
		controls.task("%d m · trafione: %d · zostało salw: %d" % [roundi(shot[3]), _sim.gunnery.practice.trip, _left()] if free else "Tam są nasi albo brzeg. Stąd strzelamy tylko na wiwat.")
		return
	if helm.sail < 0.02 and controls.sails == 0.0:
		controls.task("Suwakiem stawiasz żagle, kciukiem kręcisz kołem.")
		return
	var best := Vector2.INF
	for crate: Array in _sim.governor.helm.drifting().values():
		if (crate[0] as Vector2).distance_to(helm.at) < best.distance_to(helm.at):
			best = crate[0]
	var barrel := _sim.gunnery.practice.nearest(helm.at)
	var shoots := barrel.distance_to(helm.at) < best.distance_to(helm.at)
	if shoots:
		best = barrel
	if best == Vector2.INF:
		controls.task("")
		return
	var to := best - helm.at
	var yaw := _mode.rig.yaw
	if to.length() < 60.0:
		controls.float_at = Vector3(best.x, _sim.region.water_level_m() + (1.0 if shoots else 0.3), best.y)
	controls.task(("Tarcza z beczek, %d m" if shoots else "Dryfuje skrzynia, %d m") % roundi(to.length()), Vector2(-sin(yaw), -cos(yaw)).angle_to(to))
