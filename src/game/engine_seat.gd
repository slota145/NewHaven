class_name EngineSeat
extends RefCounted
## The governor at a gun or an engine of the castle (StrollMode): looking around turns it, the thumb up and down makes the
## shot longer or shorter, a ring shows where it will fall, and everybody near has an opinion about the result.

const AT := 1.25
const TURNS := 0.75
const FARTHER := 16.0
const HITS: Array[String] = ["Trafiony! Garnek poleciał osobno, duma Kruków osobno.", "W sam środek! Słomiany kapitan nie zgłasza sprzeciwu.", "Trafienie! Załoga udaje, że tak właśnie uczyła.", "Bum i nie ma! Rybacy proszą, żeby zostawić im chociaż morze.", "Celnie! Mewy trzymają się teraz bliżej dział niż celów."]
const MISSES: Array[String] = ["Pudło, ale bardzo dostojne.", "Ryby uznały to za zaczepkę.", "Blisko! Dla kogoś, kto nie patrzył, to było trafienie.", "Kruk ze słomy nawet nie mrugnął. Fakt, nie ma czym."]
const CHEESE := "To był ser. Kto włożył ser do procy?!"

var id := -1
var aim := Vector2.ZERO
var _mode: StrollMode
var _hits := 0
var _due := -1
var _cheese := false
var _said := 0
var _since := 99.0
var _pitch := 0.26


func _init(mode: StrollMode) -> void:
	_mode = mode


func on() -> bool:
	return id >= 0


func engine() -> CastleEngine:
	return _mode.sim.engines.list.get(id)


func _view() -> EnginesView:
	return _mode.citizens.engines


## The one they stand at, ready and free.
func near() -> CastleEngine:
	var w := _mode.walker
	for e: CastleEngine in _mode.sim.engines.list.values():
		if absf(w.height - e.height()) < 0.8 and w.at.distance_to(e.at()) < CastleEngine.ROOM[e.kind] + AT and _mode.sim.engines.free_for_governor(e):
			return e
	return null


func man(e: CastleEngine) -> void:
	id = e.id
	aim = Vector2(e.yaw(), lerpf(CastleEngine.NEAR[e.kind], CastleEngine.FAR[e.kind], 0.4))
	_hits = _mode.sim.engines.hits
	_due = -1
	_since = 99.0
	_mode.sim.submit(EngineCommand.new(EngineCommand.What.MAN, id))
	_mode.walker.speed = 0.0
	var spot: Vector2 = [Vector2(PI, 1.5), Vector2(PI, 1.5), Vector2(2.5, 1.9), Vector2(2.45, 2.3)][e.kind]
	_mode.walker.at = e.at() + Vector2(sin(e.yaw() + spot.x), cos(e.yaw() + spot.x)) * spot.y
	_mode.rig.yaw = wrapf(aim.x - PI, -PI, PI)
	_pitch = _mode.rig.walk_pitch
	_mode.controls.man(true)
	_mode.controls.note("%s: patrz w bok, by obracać, kciuk w górę i w dół zmienia odległość." % e.title())


func leave() -> void:
	if not on():
		return
	_mode.sim.submit(EngineCommand.new(EngineCommand.What.MAN, -1))
	id = -1
	_mode.figure.work = -1.0
	_mode.rig.eye_part = 0.0
	_mode.rig.walk_pitch = _pitch
	_mode.controls.man(false)
	_mode.controls.task("")
	if _view():
		_view().governor = -1


func step(stick: Vector2, delta: float) -> void:
	var e := engine()
	if e == null or e.phase != CastleEngine.Phase.READY:
		leave()
		return
	_since += delta
	_mode.rig.rotate_by(-stick.x * TURNS * delta)
	var all := e.within(_mode.rig.yaw + PI, aim.y + stick.y * FARTHER * delta * (1.0 if e.kind != CastleEngine.Kind.TREBUCHET else 1.6))
	aim = all
	var v := _view()
	v.governor = id
	v.aim = aim
	var to := e.at() + Vector2(sin(aim.x), cos(aim.x)) * aim.y
	_look(e, to)
	var why := _mode.sim.engines.in_the_way(e, to)
	if why == "" and e.kind == CastleEngine.Kind.CANNON and e.charges == 0 and _mode.sim.stockpile.amount(EngineSystem.POWDER) == 0 and not _mode.sim.setup.free_building:
		why = "Brakuje prochu"
	v.clear = why == ""
	_mode.walker.yaw = aim.x
	_mode.figure.work = BatteryView.HAT + fposmod(_since, 1.0) * 0.99 if _since < 1.6 and e.kind == CastleEngine.Kind.CANNON else BatteryView.PEEK + 0.5 if v.loaded(e) > 0.85 and e.kind < CastleEngine.Kind.MANGONEL else -1.0
	_mode.controls.hush(why != "" or v.loaded(e) < 1.0)
	_mode.controls.offer("Odejdź", UiTheme.symbol("castle"))
	_mode.controls.task("%s · %d m · trafienia: %d" % [e.title(), roundi(aim.y), _mode.sim.engines.hits] if why == "" else why)
	_tell(e)


## From behind and above, so that the engine, the wall before it and the place where it will fall are all seen.
func _look(e: CastleEngine, to: Vector2) -> void:
	var back: Vector3 = [Vector3(0.9, 3.3, 4.6), Vector3(0.9, 3.5, 4.6), Vector3(1.6, 4.2, 6.5), Vector3(3.2, 5.4, 9.5)][e.kind]
	var way := Vector2(sin(aim.x), cos(aim.x))
	var at := e.at() - way * back.z + way.orthogonal() * back.x
	var rig := _mode.rig
	rig.eye = Vector3(at.x, e.height() + back.y, at.y)
	rig.eye_part = 1.0
	rig.walk_pitch = clampf(atan2(rig.eye.y - _mode.sim.region.water_level_m(), at.distance_to(to)) + 0.04, 0.12, 0.6)


func fire() -> void:
	var e := engine()
	if e == null or _view() == null or not _view().clear or _view().loaded(e) < 1.0 or _due >= 0 and _mode.sim.tick < _due:
		return
	_hits = _mode.sim.engines.hits
	_mode.sim.submit(GovernorShootsCommand.new(id, aim.x, aim.y))
	_due = _mode.sim.tick + 2 + ceili(CastleEngine.flight(e.kind, aim.y) / CastleEngine.SECOND)
	_since = 0.0
	_cheese = false


func _tell(e: CastleEngine) -> void:
	if _due < 0:
		return
	if not e.shots.is_empty() and e.shots[-1].cheese and e.shots[-1].governor and _mode.sim.tick - e.shots[-1].tick < 3:
		_cheese = true
	if _mode.sim.tick <= _due + 1:
		return
	_due = -1
	_said += 1
	if _mode.sim.engines.hits > _hits:
		_mode.controls.note(HITS[_said % HITS.size()])
		if _mode.citizens.ears:
			_mode.citizens.ears.play(&"cheer", _mode.figure.position, 0.6)
	elif _cheese:
		_mode.controls.note(CHEESE)
	elif _said % 2 == 0:
		_mode.controls.note(MISSES[(_said >> 1) % MISSES.size()])
