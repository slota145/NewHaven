class_name StrollMode
extends Node
## The player walks through the settlement as a figure of their own, the governor, seen from behind. Nothing here changes the
## simulation: the figure is only in the picture, people greet it, gulls make room, and time goes on.

signal turned(on: bool)

## Whoever is this near greets by themselves (m), again after so many seconds, and never two at once.
const NEAR := 5.0
const AGAIN := 100.0
const BETWEEN := Vector2(2.5, 6.0)
## How far a wave is seen.
const WAVE_REACH := 14.0
const ANSWERS := 2

var on := false
var walker: Stroll
var figure := GovernorView.new()
var controls := StrollControls.new()
var panel := GovernorPanel.new()
var look: GovernorLook
var sim: Simulation
var clock: SimClock
var rig: CameraRig
var region: RegionView
var citizens: CitizensView
var gulls: PortLifeView
var birds: BirdsView
var speech: SpeechBubbles
var _greeted: Dictionary[int, float] = {}
var _time := 0.0
var _wait := 1.5
var _answers := 0
var _answer_wait := 0.0
var _speed_before := -1
var _pitch_before := 0.0
var _distance_before := 0.0


func setup(world: Node3D, ui: CanvasLayer) -> void:
	look = GovernorLook.read()
	figure.dress(look)
	world.add_child(figure)
	walker = Stroll.new(sim, citizens.ground_at, citizens.level_at)
	rig.sight = walker.sight
	controls.rig = rig
	controls.hide()
	ui.add_child(controls)
	ui.add_child(panel)
	controls.waved.connect(wave)
	controls.left.connect(leave)
	controls.wardrobe.connect(open_wardrobe)
	controls.tapped.connect(_tap)
	panel.changed.connect(func() -> void:
		figure.dress(look)
		speech.chatter.lady = look.female)
	panel.closed.connect(_wardrobe_closed)
	process_priority = -1  # before the camera and the people


## Comes down near this place (as_is: without a look into the wardrobe); false when nobody can stand anywhere around.
func enter(near: Vector2, as_is := false) -> bool:
	if on or not walker.start(near):
		return false
	on = true
	_wait = 1.5
	_answers = 0
	walker.yaw = rig.yaw + PI
	rig.walk(true)
	region.see_through(true)
	figure.visible = true
	controls.show()
	speech.chatter.among = true
	speech.chatter.lady = look.female
	_speed_before = clock.speed_index
	clock.set_speed_index(0)
	_place(0.0)
	turned.emit(true)
	if not look.chosen and not as_is:
		open_wardrobe()
	return true


func leave() -> void:
	if not on:
		return
	panel.close()
	on = false
	controls.let_go()
	controls.hide()
	figure.visible = false
	rig.walk(false)
	region.see_through(false)
	citizens.walker = Vector3.INF
	gulls.walker = Vector3.INF
	birds.walker = Vector3.INF
	speech.chatter.among = false
	if clock.speed_index == 0 and _speed_before > 0:
		clock.set_speed_index(_speed_before)
	turned.emit(false)


## Esc: out of the wardrobe, then up again.
func back() -> void:
	if panel.visible:
		panel.close()
	else:
		leave()


## The menu is open: the thumbs rest.
func listen(yes: bool) -> void:
	controls.let_go()
	controls.visible = on and yes and not panel.visible


func open_wardrobe() -> void:
	controls.let_go()
	controls.hide()
	_pitch_before = rig.walk_pitch
	_distance_before = rig.walk_distance
	rig.walk_pitch = 0.08
	rig.walk_distance = 3.6
	rig.distance = 3.6
	rig.beside = 0.75
	# from the front, the figure right of the panel, and from a side where nothing stands before it
	rig.yaw = _open_side()
	walker.yaw = rig.yaw - 0.3
	speech.hide()
	panel.open(look)


## From where one sees the figure best.
func _open_side() -> float:
	var best := rig.yaw
	var most := -INF
	for i: int in 12:
		var yaw := rig.yaw + (((i + 1) >> 1) * (1 if i % 2 else -1)) * TAU / 12.0
		var out := Vector2(sin(yaw), cos(yaw))
		var worth := -0.05 * i
		for k: int in range(2, 11):
			for side: float in [-0.7, 0.0, 0.7]:
				worth += 0.2 if walker.free_at(walker.at + out * k * 0.45 + out.orthogonal() * side) else -0.2
		if worth > most:
			most = worth
			best = yaw
	return wrapf(best, -PI, PI)


func _wardrobe_closed() -> void:
	rig.beside = 0.0
	speech.show()
	rig.walk_pitch = _pitch_before
	rig.walk_distance = _distance_before
	rig.distance = _distance_before
	rig.yaw = wrapf(walker.yaw + PI, -PI, PI)
	rig._shown_yaw = rig.yaw - wrapf(rig.yaw - rig._shown_yaw, -PI, PI)
	controls.visible = on


func wave() -> void:
	figure.wave()
	_answers = ANSWERS
	_answer_wait = 0.45
	for id: int in _around(WAVE_REACH):
		citizens.greet(id)


func _tap(at: Vector2) -> void:
	var id := citizens.person_at(at, rig.camera)
	if id:
		figure.nod()
		speech.poke(id)


func _process(delta: float) -> void:
	if not on:
		return
	step(delta)


func step(delta: float) -> void:
	_time += delta
	if panel.visible:
		walker.step(Vector2.ZERO, false, delta)
	elif controls.visible:
		var wish := controls.wish()
		var stick: Vector2 = wish[0]
		var ahead := Vector2(-sin(rig.yaw), -cos(rig.yaw))
		var right := Vector2(cos(rig.yaw), -sin(rig.yaw))
		walker.step(right * stick.x + ahead * stick.y, wish[1], delta)
		if controls.untouched > 1.2 and walker.speed > 0.6:
			# the look slowly turns the way one goes, so one thumb is enough
			rig.rotate_by(-stick.x * 0.95 * delta)
	_place(delta)
	_meet(delta)


func _place(delta: float) -> void:
	figure.show_at(walker, delta)
	var at := figure.position
	rig.target = at
	citizens.walker = at
	gulls.walker = at
	birds.walker = at
	region.look_through(rig.camera.global_position, at + Vector3(0, 1.0, 0))


## People outside within so many metres, the nearest first.
func _around(reach: float) -> Array[int]:
	var out: Array[int] = []
	var far: Dictionary[int, float] = {}
	for id: int in citizens.heads:
		var c: Citizen = sim.population.citizens.get(id)
		if c == null or not c.outside():
			continue
		var d := Vector2(citizens.heads[id].x, citizens.heads[id].z).distance_to(walker.at)
		if d < reach:
			far[id] = d
			out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
	return out


func _meet(delta: float) -> void:
	if speech.silent or panel.visible:
		return
	if _answers > 0:
		_answer_wait -= delta
		if _answer_wait <= 0.0:
			_answers -= 1
			_answer_wait = 0.7
			_greet(WAVE_REACH, true)
		return
	_wait -= delta
	if clock.paused or _wait > 0.0 or TalkSettings.mode() == TalkSettings.Mode.TAP_ONLY:
		return
	_wait = 0.4
	if _greet(NEAR, false):
		figure.nod()
		_wait = randf_range(BETWEEN.x, BETWEEN.y) * (2.0 if TalkSettings.mode() == TalkSettings.Mode.SOMETIMES else 1.0)


func _greet(reach: float, waved: bool) -> bool:
	for id: int in _around(reach):
		if not waved and _time - _greeted.get(id, -AGAIN) < AGAIN:
			continue
		if speech.hail(id, waved):
			_greeted[id] = _time
			return true
	return false
