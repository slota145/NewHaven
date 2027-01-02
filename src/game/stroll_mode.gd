class_name StrollMode
extends Node
## The player walks through the settlement as a figure of their own, the governor, seen from behind. Nothing here changes the
## simulation: the figure is only in the picture, people greet it, gulls make room, and time goes on.

signal turned(on: bool)
## The king's board, from the quay or from the helm of a warship.
signal board_wanted(at_helm: bool)

## Whoever is this near greets by themselves (m), again after so many seconds, and never two at once.
const NEAR := 5.0
const AGAIN := 100.0
const BETWEEN := Vector2(2.5, 6.0)
## How far a wave is seen.
const WAVE_REACH := 14.0
const ANSWERS := 2
## How near one has to come to a store or a bench.
const AT_STORE := 2.7
const AT_CAMP := 4.2
const AT_BLOCK := 2.4
const AT_CARGO := 2.9
## From so far they see that there is something to carry.
const SEES_CARGO := 16.0
const AT_BENCH := 1.7
const AT_BOARD := 2.6

var on := false
var walker: Stroll
var figure := GovernorView.new()
## Something to read is in the way of the levers.
var reads := func() -> bool: return false
var controls := StrollControls.new()
var panel := GovernorPanel.new()
var angling := Angling.new()
var tackle := AnglingView.new()
var tail := ChildTail.new()
var chopping := Chopping.new()
var logs := ChoppingView.new()
var crate := CrateView.new()
## The place at the water whose crates are within reach (0 = none; numbers of Quayside), and when they last asked for one.
var _landing := 0
var _asked := -1
var _told_cargo := false
var _told_view := false
var _gull_talk := false
## The hut at whose block they stand (null = none), the block, and where the feet are.
var _hut: Building
var _block := Vector3.ZERO
var _stand := Vector3.ZERO
## [the cell of the bench, the side of it], or empty: on their feet.
var sits: Array[int] = []
var _fish_yaw := 0.0
var _fish_talk := 0.0
var _tail_wait := 3.0
var _store := -1
var _store_name := ""
var _offer_wait := 0.0
var ship: HelmMode
var seat := EngineSeat.new(self)
var trees := TreeWork.new(self)
var smith := SmithWork.new(self)
var potter := PotterWork.new(self)
var bakes := BakerWork.new(self)
var crafts: Array[CraftWork] = [smith, potter, bakes]
var drift := DriftView.new()
var fleet: FleetView
var look: GovernorLook
var sim: Simulation
var goods: Dictionary[StringName, GoodDef] = {}
var clock: SimClock
var rig: CameraRig
var region: RegionView
var citizens: CitizensView
var gulls: PortLifeView
var birds: BirdsView
var speech: SpeechBubbles
## The captains, in a battle.
var shouts := ShipShouts.new()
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
	tackle.setup(citizens._wood)
	world.add_child(tackle)
	logs.setup(sim, citizens._wood)
	world.add_child(logs)
	trees.setup(world, citizens._wood)
	ship = HelmMode.new(self, fleet)
	drift.setup(sim, citizens._wood)
	world.add_child(drift)
	crate.setup(citizens._wood)
	world.add_child(crate)
	crate.gull.told.connect(controls.note)
	crate.gull.called.connect(func() -> void: _hear(&"gull"))
	if sim.governor.crate_count > 0:
		sim.submit(GovernorPutsCommand.new(false))  # saved in the middle of the way
	sim.submit(GovernorLogsCommand.new(GovernorLogsCommand.What.DROP))
	if sim.governor.smith.count > 0:
		sim.submit(GovernorForgesCommand.new())
	if sim.governor.potter.count > 0:
		sim.submit(GovernorPotsCommand.new())
	if sim.governor.baker.count > 0:
		sim.submit(GovernorLoavesCommand.new())
	chopping.told.connect(controls.note)
	chopping.hit.connect(_struck)
	chopping.split.connect(_split)
	angling.told.connect(controls.note)
	angling.splashed.connect(func(strong: bool) -> void: _hear(&"fish" if strong else &"splash"))
	angling.landed.connect(_landed)
	walker = Stroll.new(sim, citizens.ground_at, citizens.level_at)
	rig.sight = walker.sight
	tail.free = walker.free_at
	citizens.tail = tail
	controls.rig = rig
	controls.hide()
	ui.add_child(controls)
	smith.setup(world, ui, citizens._wood)
	potter.setup(world, ui, citizens._wood)
	bakes.setup(world, ui, citizens._wood)
	for show_: WaresShow in [PotBench.new(), LoafStall.new()] as Array[WaresShow]:
		show_.setup(sim, citizens._wood)
		world.add_child(show_)
	shouts.name = "ShipShouts"
	shouts.camera = rig.camera
	ui.add_child(shouts)
	ui.move_child(shouts, controls.get_index())
	ui.add_child(panel)
	controls.waved.connect(wave)
	controls.left.connect(leave)
	controls.wardrobe.connect(open_wardrobe)
	controls.tapped.connect(_tap)
	controls.acted.connect(act)
	controls.fired.connect(func() -> void: ship.fire())
	controls.let_up.connect(func() -> void: craft().let_up())
	controls.handled.connect(func(at: Vector2, how: int) -> void: craft().finger(at, how))
	controls.moved_on.connect(func() -> void:
		craft().next()
		_offer_wait = 0.0)
	controls.put_away.connect(func() -> void: craft().leave())
	controls.nudged.connect(func(by: int) -> void: craft().nudge(by))
	controls.order_given.connect(func(order: int) -> void: ship.sea.give_order(order))
	controls.dashed.connect(func() -> void: ship.sea.dash())
	controls.anchored.connect(func() -> void: ship.sea.anchor())
	controls.boarded.connect(func() -> void: ship.sea.board())
	controls.struck.connect(func() -> void: ship.sea.strike())
	controls.parried.connect(func(to: int) -> void: ship.sea.parry(to))
	controls.ventured.connect(func() -> void: board_wanted.emit(true))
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
	_told_cargo = false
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
	if ship.sea.trial:
		ship.sea.go_home()
		return
	panel.close()
	get_up()
	craft().leave()
	if sim.governor.smith.count > 0:
		sim.submit(GovernorForgesCommand.new())
	if sim.governor.potter.count > 0:
		sim.submit(GovernorPotsCommand.new())
	if sim.governor.baker.count > 0:
		sim.submit(GovernorLoavesCommand.new())
	potter.view.hide()
	bakes.view.hide()
	smith.view.carry(-1, Transform3D.IDENTITY)
	seat.leave()
	ship.leave()
	tail.clear()
	tackle.hide_all()
	logs.hide_all()
	crate.hide_all()
	trees.hide_all()
	sim.submit(GovernorLogsCommand.new(GovernorLogsCommand.What.DROP))
	if sim.governor.crate_count > 0:
		sim.submit(GovernorPutsCommand.new(false))
	on = false
	controls.let_go()
	controls.hide()
	figure.visible = false
	rig.walk(false)
	region.see_through(false)
	walker.perch = null
	citizens.roads.walls.towers.look_in(Vector3.INF, Vector3.INF)
	citizens.walker = Vector3.INF
	gulls.walker = Vector3.INF
	birds.walker = Vector3.INF
	speech.chatter.among = false
	if clock.speed_index == 0 and _speed_before > 0:
		clock.set_speed_index(_speed_before)
	turned.emit(false)


## On the open sea.
func at_war() -> bool:
	return ship != null and ship.sea.on()


## Esc: out of the wardrobe, then up again.
func back() -> void:
	if panel.visible:
		panel.close()
	elif crafting():
		craft().leave()
	else:
		leave()


## The menu is open: the thumbs rest.
func listen(yes: bool) -> void:
	controls.let_go()
	controls.visible = on and yes and not panel.visible and not reads.call()


func open_wardrobe() -> void:
	if ship.on():
		controls.note("Garderoba została na brzegu. Na pokładzie wieje i tak wszystko jedno.")
		return
	get_up()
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
	if angling.state == Angling.State.BITE:
		angling.strike()
		return
	if chopping.state == Chopping.State.AIM:
		chopping.strike()
		return
	if trees.on():
		trees.work.strike()
		return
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
	if at_war() and ship.sea.there() and not controls.visible:
		return  # the menu is open
	ship.step(controls.rudder() if controls.visible else 0.0, delta)
	if ship.on():
		ship.place(delta)
		_surroundings()
		crate.show_at(&"", figure.transform, 0.0, false, false, delta)
		if _answers > 0:
			_meet(delta)
		ship.offer()
		return
	if panel.visible:
		walker.step(Vector2.ZERO, false, delta)
	elif crafting():
		if controls.visible:
			craft().step(delta)
	elif controls.visible:
		var wish := controls.wish()
		var stick: Vector2 = wish[0]
		var ahead := Vector2(-sin(rig.yaw), -cos(rig.yaw))
		var right := Vector2(cos(rig.yaw), -sin(rig.yaw))
		if seat.on():
			seat.step(stick, delta)
			walker.speed = 0.0
			stick = Vector2.ZERO
		if stick.length() > 0.25 and not trees.work.falling():
			get_up()
		if seat.on() or trees.on():
			pass
		elif sits.is_empty() and not angling.busy() and _hut == null:
			walker.step(right * stick.x + ahead * stick.y, wish[1], delta)
		else:
			walker.speed = 0.0
			walker.running = false
		if controls.untouched > 1.2 and walker.speed > 0.6:
			# the look slowly turns the way one goes, so one thumb is enough
			rig.rotate_by(-stick.x * 0.95 * delta)
	_work(delta)
	_place(delta)
	_follow(delta)
	_meet(delta)


func _place(delta: float) -> void:
	var holds := angling.busy() or angling.fish > 0 or chopping.wood > 0 or trees.carried() > 0 or _made_by() != null
	if not seat.on():
		figure.work = GovernorView.CHOPS + 0.98 * chopping.lift() if _hut else craft().pose() if crafting() else trees.pose()
	figure.show_at(walker, delta, _seat() if not sits.is_empty() else null, holds or _crate() > 0)
	if _hut:
		figure.position.y = _stand.y
	var at := figure.position
	var body := Transform3D(Basis(Vector3.UP, figure.rotation.y), at)
	if tackle.show_at(angling, body, citizens._water_y(), not sits.is_empty() or figure.waves() and walker.speed < 0.25, delta):
		_hear(&"gull")
	crate.show_at(sim.governor.crate_good, body, walker.speed, walker.running, PortLifeView.night_of(sim) < 0.5 and not sim.weather.rough(), delta)
	trees.show_at(body)
	for one: CraftWork in crafts:
		one.show_carried(body)
	logs.show_at(chopping, body, _block, _hut != null, delta)
	controls.float_at = _block + Vector3(0, 0.3, 0) if chopping.state == Chopping.State.AIM else tackle.float_at
	controls.ring = chopping.ring()
	if trees.on() and trees.work.ring() != INF and walker.speed == 0.0:
		controls.float_at = trees.aims_at()
		controls.ring = trees.work.ring()
	controls.ring_fits = (trees.work.would() if trees.on() else chopping.would()) == Chopping.Hit.CLEAN
	rig.target = at
	_surroundings()


## Everybody around knows where the governor is.
func _surroundings() -> void:
	var at := figure.position
	citizens.walker = at
	gulls.walker = at
	birds.walker = at
	region.look_through(rig.camera.global_position, at + Vector3(0, 1.0, 0), 0.25 if trees.on() else 1.15)
	citizens.roads.walls.towers.look_in(rig.camera.global_position, at)


# --- things to do ---------------------------------------------------------------------------------------------

func _hear(what: StringName, strength := 1.0) -> void:
	if citizens.ears:
		citizens.ears.play(what, figure.position, strength)


## The button in the middle.
func act() -> void:
	if ship.on():
		ship.act()
	elif seat.on():
		seat.leave()
	elif crafting():
		craft().act()
	elif angling.busy():
		angling.strike()
	elif trees.on():
		trees.work.strike()
	elif _hut:
		if chopping.busy():
			chopping.strike()
		else:
			_next_log()
	elif not sits.is_empty():
		get_up()
	elif _windlass():
		var t := _windlass()
		sim.submit(ShutGateCommand.new(t.id, not t.shut))
		_hear(&"load_down")
	elif _load() == 0 and seat.near() != null:
		seat.man(seat.near())
	elif _tower_way() != TowerWay.NONE:
		_climb()
	elif trees.at_hut():
		_lay_logs()
	elif _at_store():
		_hand_over()
	elif _landing and _load() == 0:
		if _asked != sim.tick:
			_asked = sim.tick
			sim.submit(GovernorTakesCommand.new(_landing))
			crate.lift()
			walker.speed = 0.0
			_hear(&"load_down")
	elif not _bench().is_empty():
		sits = _bench()
		walker.speed = 0.0
	elif _load() == 0 and ship.near() != null:
		ship.board()
	elif _at_board():
		board_wanted.emit(false)
	elif _can_chop():
		_take_axe()
	elif _load() == 0 and _craft_near() != null:
		get_up()
		_craft_near().begin(_craft_near().near())
	elif _load() == 0 and trees.trunk() >= 0:
		_to_trunk(trees.trunk())
	elif _load() == 0 and trees.tree(_tree_reach()) >= 0:
		trees.begin(trees.tree(_tree_reach()))
	elif not angling.full() and _load() == angling.fish:
		_fish()
	_offer_wait = 0.0


## Off the bench, the rod put away.
func get_up() -> void:
	sits = []
	angling.stop()
	chopping.stop()
	trees.leave()
	_hut = null
	logs.hut = 0


# --- towers of the castle ---------------------------------------------------------------------------------------

enum TowerWay { NONE, UP, DOWN, IN, OUT }
const TOWER_WORDS: Dictionary[int, String] = {TowerWay.UP: "Na górę", TowerWay.DOWN: "Zejdź", TowerWay.IN: "Wejdź", TowerWay.OUT: "Na dół"}
const AT_GATE := 1.5


## Where the ladders lead from here: from the door at the ground into the room, from the room to the top or down again.
func _tower_way() -> TowerWay:
	if walker.perch:
		return TowerWay.DOWN
	var t := _tower()
	if t == null or _load() > 0:
		return TowerWay.NONE
	if absf(walker.height - t.floor_cm / 100.0) > 1.0:
		return TowerWay.IN if not t.doors.is_empty() else TowerWay.UP
	if t.gate >= 0 and walker.at.distance_to(t.place(t.hatch())) < 1.0:
		return TowerWay.OUT
	return TowerWay.UP


## The gate at whose windlass they stand (null = at none).
func _windlass() -> CastleTower:
	if walker.perch or _load() > 0:
		return null
	for t: CastleTower in sim.walls.towers.list.values():
		if t.is_gate() and absf(walker.height - t.floor_cm / 100.0) < 0.6:
			var p := t.local(walker.at)
			if absf(p.x) < 1.25 and p.y > -0.35 and p.y < CastleTower.WINDLASS + 0.3:
				return t
	return null


## The tower whose room they are in or at whose door they stand.
func _tower() -> CastleTower:
	for t: CastleTower in sim.walls.towers.list.values():
		if t.solid():
			continue
		if t.depth(walker.at) > CastleTower.THICK and absf(walker.height - t.floor_cm / 100.0) < 0.6:
			return t
		if t.gate >= 0 and walker.at.distance_to(t.step_of_gate()) < AT_GATE and walker.height < t.floor_cm / 100.0 - 1.5:
			return t
	return null


func _climb() -> void:
	var way := _tower_way()
	var t := walker.perch if walker.perch else _tower()
	walker.perch = null
	match way:
		TowerWay.UP:
			walker.perch = t
			walker.at = t.place(t.trapdoor()) if sim.engines.near(t.middle(), 2.0) else t.middle()
			if not _told_view:
				_told_view = true
				controls.note("Widok wart każdego schodka. Schodków było dużo.")
		TowerWay.OUT:
			walker.at = t.step_of_gate()
		_:
			if t.doors.is_empty():
				walker.at = t.step_of_gate() if t.gate >= 0 else t.middle()
			else:
				walker.at = t.middle()
	walker.speed = 0.0
	walker.height = t.floor_cm / 100.0 if way == TowerWay.DOWN or way == TowerWay.IN and not t.doors.is_empty() else -1000.0
	walker.height = walker.ground(walker.at)
	_hear(&"load_down")


## A block with logs is near, and the hands are free for it.
func _can_chop() -> bool:
	return logs.hut_near(walker.at, AT_BLOCK) != null and _why_not() == ""


## At a block: why they cannot chop there now ("" = they can, or there is no block). Said aloud, or nobody knows what is wrong.
func _why_not() -> String:
	var b := logs.hut_near(walker.at, AT_BLOCK)
	if b == null:
		return ""
	if angling.fish + _crate() + trees.carried() > 0 or _made_by() != null:
		return "Masz zajęte ręce. Najpierw zanieś to, co niesiesz."
	chopping.gives = sim.governor.gives(b.id)
	if chopping.full():
		return "Więcej szczap nie uniesiesz. Zanieś je do składu."
	if sim.governor.to_split(b.id) <= 0:
		return "Kloce na dziś się skończyły. Zetnij drzewo i przynieś tu kłody albo zajrzyj jutro rano."
	if _stand_at(b) == Vector3.INF:
		return "Nie ma jak stanąć przy pieńku, coś zasłania dojście."
	return ""


## At the water a tree has to be right beside them: they may want to fish.
func _tree_reach() -> float:
	return 1.25 if _water() != INF else TreeWork.AT_TREE


func _next_log() -> void:
	chopping.gives = sim.governor.gives(_hut.id)
	chopping.start()


func _lay_logs() -> void:
	if _asked == sim.tick:
		return
	_asked = sim.tick
	sim.submit(GovernorLogsCommand.new(GovernorLogsCommand.What.LAY, logs.hut_near(walker.at, AT_BLOCK).id))
	controls.note("Kłody leżą przy pieńku. Teraz je porąb: z jednej są dwie szczapy!")
	_hear(&"load_down")
	figure.nod()


func _to_trunk(cell: int) -> void:
	if trees.half_done(cell):
		trees.go_on(cell)
	elif _asked != sim.tick:
		_asked = sim.tick
		sim.submit(GovernorLogsCommand.new(GovernorLogsCommand.What.TAKE, cell))
		walker.speed = 0.0
		_hear(&"load_down")


## Somebody near has something to say about it.
func say_near(reach: float, what: StringName) -> void:
	for id: int in _around(reach):
		if speech.hail(id, false, what):
			return


## The nearest place to stand at the block of a hut (INF = both are taken).
func _stand_at(b: Building) -> Vector3:
	var best := Vector3.INF
	for p: Vector3 in ChoppingView.stands(b):
		var flat := Vector2(p.x, p.z)
		if walker.free_at(flat) and absf(citizens.level_at(flat) - p.y) < 0.8 \
				and (best == Vector3.INF or flat.distance_to(walker.at) < Vector2(best.x, best.z).distance_to(walker.at)):
			best = p
	return best


func _take_axe() -> void:
	var b := logs.hut_near(walker.at, AT_BLOCK)
	_stand = _stand_at(b)
	_block = ChoppingView.block(b)
	_hut = b
	logs.hut = b.id
	walker.at = Vector2(_stand.x, _stand.z)
	walker.speed = 0.0
	walker.running = false
	walker.yaw = atan2(_block.x - _stand.x, _block.z - _stand.z)
	_fish_talk = randf_range(8.0, 16.0)
	var ahead := Vector2(sin(walker.yaw), cos(walker.yaw))
	# the split wood beside the step, where there is room
	for side: float in [1.0, -1.0]:
		var at := walker.at + ahead.orthogonal() * side * 0.95 - ahead * 0.15
		if side < 0.0 or walker.open(at):
			logs.heap = Transform3D(Basis(Vector3.UP, walker.yaw), Vector3(at.x, citizens.ground_at(at) + 0.02, at.y))
			break
	# from the side where nothing hides the log
	var best := -1.0
	for turn: float in [0.7, -0.7]:
		var yaw := walker.yaw + PI + turn
		var eye := _block + Vector3(sin(yaw), 0.55, cos(yaw)) * 5.0
		var free := walker.sight(_block + Vector3(0, 0.8, 0), eye)
		if free > best + 0.05:
			best = free
			rig.yaw = wrapf(yaw, -PI, PI)
	rig._shown_yaw = rig.yaw - wrapf(rig.yaw - rig._shown_yaw, -PI, PI)
	rig.walk_pitch = maxf(rig.walk_pitch, 0.32)
	_next_log()


func _struck(how: Chopping.Hit) -> void:
	logs.struck()
	_hear(&"mallet" if how == Chopping.Hit.MISS else &"split")
	if chopping.streak > 0 and chopping.streak % 3 == 0:
		for id: int in _around(12.0):
			if speech.hail(id, false, &"hail_streak"):
				break


func _split() -> void:
	if _hut:
		sim.submit(GovernorSplitsCommand.new(_hut.id))
	if chopping.full():
		controls.note("Więcej nie uniesiesz! Zanieś szczapy do składu.")
		get_up()


func _fish() -> void:
	var yaw := _water()
	if yaw == INF:
		return
	_fish_yaw = yaw
	_to_the_edge(Vector2(sin(yaw), cos(yaw)))
	_fish_talk = randf_range(6.0, 14.0)
	walker.speed = 0.0
	walker.running = false
	angling.start()
	# the basket beside the feet, the gull behind it
	var ahead := Vector2(sin(yaw), cos(yaw))
	for side: float in [-1.0, 1.0]:
		var at := walker.at + ahead.orthogonal() * side * 0.75 - ahead * 0.1
		var bird := at + ahead.orthogonal() * side * 0.55 - ahead * 0.35
		if side > 0.0 or walker.open(at) and walker.open(bird):
			tackle.basket_at = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, citizens.ground_at(at) + 0.17, at.y))
			tackle.call_gull(Vector3(bird.x, citizens.ground_at(bird), bird.y), yaw)
			break
	# over the shoulder, so that the float is seen
	rig.yaw = wrapf(yaw + PI + 0.75, -PI, PI)
	rig.walk_pitch = maxf(rig.walk_pitch, 0.5)
	rig._shown_yaw = rig.yaw - wrapf(rig.yaw - rig._shown_yaw, -PI, PI)


## A few steps nearer, as long as the float still comes down in the water.
func _to_the_edge(ahead: Vector2) -> void:
	# before the railing of a quay, not in it
	var room := 0.68 if sim.roads.has_deck(sim.region.index(floori(walker.at.x), floori(walker.at.y))) else Stroll.RADIUS
	for i: int in 12:
		var on_ := walker.at + ahead * 0.1
		if not walker.free_at(on_ + ahead * room) or absf(citizens.level_at(on_) - citizens.level_at(walker.at)) > 0.3 \
				or not Angling._wet(sim, on_ + ahead * Angling.LINE) or not gulls.clear_of_ships(on_ + ahead * Angling.LINE):
			return
		walker.at = on_


## Which way there is water to fish in (INF = none).
func _water() -> float:
	gulls.note_ships()
	return Angling.spot(sim, walker.at, walker.yaw, gulls.clear_of_ships)


func _landed(boot: bool) -> void:
	if boot:
		tackle.boot_lands()
	_hear(&"load_down")


## The craft they are at; when there is none, one that does nothing.
func craft() -> CraftWork:
	for one: CraftWork in crafts:
		if one.on():
			return one
	return smith


func crafting() -> bool:
	return craft().on()


func _craft_near() -> CraftWork:
	for one: CraftWork in crafts:
		if one.near():
			return one
	return null


## Whose work they carry (null = nobody's).
func _made_by() -> CraftWork:
	for one: CraftWork in crafts:
		if one.carried() > 0:
			return one
	return null


## Pieces in the crate in their arms.
func _crate() -> int:
	return sim.governor.crate_count


## All that is in their arms; it is always one kind.
func _load() -> int:
	return angling.fish + chopping.wood + _crate() + trees.carried() + smith.carried() + potter.carried() + bakes.carried()


## The nearest place with goods from a ship within so many metres (0 = none).
func _cargo(reach: float) -> int:
	var best := 0
	for id: int in sim.governor.landings():
		var cells: Array[int] = [sim.logistics.quayside(id).porter_cell()]
		if id == Letters.QUAY:
			cells.append(sim.letters.pile_cell())
		for cell: int in cells:
			var d := walker.at.distance_to(Walk.centre(cell, sim.region.size))
			if d < reach:
				reach = d
				best = id
	return best


func _in_crate() -> String:
	var def: GoodDef = goods.get(sim.governor.crate_good)
	return def.display_name.to_lower() if def else String(sim.governor.crate_good)


func _put_crate() -> void:
	if _asked == sim.tick:
		return
	_asked = sim.tick
	controls.note("%s: %s +%d. Dziękujemy!" % [_store_name, _in_crate(), _crate()])
	sim.submit(GovernorPutsCommand.new(true))
	crate.put_down(_before_the_feet().translated(Vector3(0, 0.12, 0)))
	_thanked(&"hail_crate")


func _at_store() -> bool:
	return _load() > 0 and _hut == null and _store >= 0 and walker.at.distance_to(Walk.centre(_store, sim.region.size)) < (AT_CAMP if _store == sim.routine.campfire else AT_STORE)


## Only what lies in a store counts.
func _hand_over() -> void:
	if _crate() > 0:
		_put_crate()
		return
	if trees.carried() > 0:
		if _asked != sim.tick:
			_asked = sim.tick
			controls.note("%s: drewno +%d. Dziękujemy!" % [_store_name, trees.carried()])
			sim.submit(GovernorLogsCommand.new(GovernorLogsCommand.What.STORE))
			trees.put_down(_before_the_feet())
			_thanked(&"hail_wood")
		return
	if _made_by():
		if _asked != sim.tick:
			_asked = sim.tick
			var tag: StringName = &"hail_forged" if _made_by() == smith else &"hail_potted" if _made_by() == potter else &"hail_baked"
			controls.note("%s: %s" % [_store_name, _made_by().store()])
			_thanked(tag)
		return
	var fish := angling.fish > 0
	var count := angling.fish if fish else chopping.wood
	sim.submit(GovernorBringsCommand.new(&"fish" if fish else &"wood", count))
	controls.note("%s: %s +%d. Dziękujemy!" % [_store_name, "ryby" if fish else "drewno", count])
	var spot := _before_the_feet()
	if fish:
		tackle.put_down(spot.translated(Vector3(0, 0.15, 0)), count)
	else:
		logs.put_down(spot, count)
	angling.fish = 0
	chopping.wood = 0
	_thanked(&"hail_fish" if fish else &"hail_wood")


func _before_the_feet() -> Transform3D:
	var ahead := Vector2(sin(walker.yaw), cos(walker.yaw)) * 0.75
	var at := walker.at + ahead if walker.open(walker.at + ahead) else walker.at - ahead * 0.8
	return Transform3D(Basis(Vector3.UP, walker.yaw), Vector3(at.x, citizens.ground_at(at) + 0.02, at.y))


func _thanked(how: StringName) -> void:
	_hear(&"load_down")
	figure.nod()
	for id: int in _around(12.0):
		if speech.hail(id, false, how):
			break


## The nearest store for what is carried, or the camp.
func _find_store() -> void:
	var size := sim.region.size
	var here := clampi(floori(walker.at.y), 0, size - 1) * size + clampi(floori(walker.at.x), 0, size - 1)
	_store = sim.logistics.nearest_store_or_camp(here, angling.fish > 0 or _crate() > 0 and sim.logistics.is_food(sim.governor.crate_good))
	_store_name = "Obóz"
	for b: Building in sim.logistics.stores():
		if sim.routine.door_cell(b) == _store:
			_store_name = sim.building_defs[b.def_id].display_name


## The nearest free place on a bench of the park.
func _bench() -> Array[int]:
	var best: Array[int] = []
	var near := AT_BENCH
	for cell: int in sim.park.benches:
		for side: int in ParkLife.SEATS:
			var at := _place_on(cell, side).origin
			var d := Vector2(at.x, at.z).distance_to(walker.at)
			if d < near and not _taken(cell, side):
				near = d
				best = [cell, side]
	return best


func _taken(cell: int, side: int) -> bool:
	for id: int in sim.park.visitors:
		var c: Citizen = sim.population.citizens.get(id)
		if sim.park.visitors[id] == side and c and c.act == Citizen.Act.PARK and (c.walk.cells[-1] if c.walk else c.cell) == cell:
			return true
	return false


func _place_on(cell: int, side: int) -> Transform3D:
	return ForestryView.bench_at(sim.region, cell, sim.park.benches[cell]) * Transform3D(Basis.IDENTITY, Vector3(-0.29 + 0.58 * side, 0, 0.16))


func _seat() -> Transform3D:
	return _place_on(sits[0], sits[1])


func _work(delta: float) -> void:
	if not sits.is_empty() and (not sim.park.benches.has(sits[0]) or _taken(sits[0], sits[1])):
		# somebody comes to sit here: a governor moves up, or gets up
		if sim.park.benches.has(sits[0]) and not _taken(sits[0], 1 - sits[1]):
			sits[1] = 1 - sits[1]
		else:
			get_up()
	if _hut:
		if not sim.buildings.buildings.has(_hut.id):
			get_up()
		elif not panel.visible and controls.visible:
			chopping.step(delta)
			_fish_talk -= delta
			if _fish_talk <= 0.0:
				_fish_talk = randf_range(25.0, 45.0)
				for id: int in _around(9.0):
					if sim.population.citizens[id].stage != Citizen.Stage.CHILD and speech.hail(id, false, &"hail_chopping"):
						break
	if not panel.visible and controls.visible:
		trees.step(delta)
	if angling.busy():
		walker.yaw = lerp_angle(walker.yaw, _fish_yaw, 1.0 - exp(-delta * 8.0))
		if not panel.visible and controls.visible:
			angling.step(delta)
		_fish_talk -= delta
		if _fish_talk <= 0.0:
			_fish_talk = randf_range(25.0, 45.0)
			for id: int in _around(9.0):
				if sim.population.citizens[id].stage != Citizen.Stage.CHILD and speech.hail(id, false, &"hail_fishing"):
					break
	if crate.gull.rides() != _gull_talk:
		_gull_talk = crate.gull.rides()
		if _gull_talk:
			for id: int in _around(12.0):
				if speech.hail(id, false, &"hail_gull"):
					break
	_offer_wait -= delta
	if _offer_wait > 0.0 and not angling.busy() and _hut == null and not trees.on() and not crafting():
		return
	_offer_wait = 0.2
	_offer()


func _offer() -> void:
	if seat.on():
		return
	var fish := UiTheme.icon("good_fish")
	if crafting():
		craft().offer()
		return
	if angling.busy():
		controls.offer("Ciągnij!", fish, angling.state == Angling.State.BITE)
		controls.task("Kosz: %d z %d. Ciągnij, gdy spławik zniknie." % [angling.fish, Angling.BASKET])
		return
	if _hut:
		_offer_chopping()
		return
	if trees.on():
		trees.offer()
		return
	if _load() > 0:
		_find_store()
	_landing = _cargo(AT_CARGO) if _load() == 0 else 0
	if not _told_cargo and _load() == 0 and _cargo(SEES_CARGO):
		_told_cargo = true
		controls.note("Skrzynie ze statku czekają na nabrzeżu. Podejdź i weź jedną!")
	if not sits.is_empty():
		controls.offer("Wstań", UiTheme.symbol("bench"))
	elif _windlass():
		controls.offer("Otwórz" if _windlass().shut else "Zamknij", UiTheme.symbol("castle"))
	elif _load() == 0 and seat.near() != null:
		controls.offer("Do machiny" if seat.near().kind != CastleEngine.Kind.CANNON else "Do działa", UiTheme.icon("good_cannon"))
	elif _tower_way() != TowerWay.NONE:
		controls.offer(TOWER_WORDS[_tower_way()], UiTheme.symbol("castle"))
	elif trees.at_hut():
		controls.offer("Połóż", UiTheme.symbol("axe"))
	elif _at_store():
		controls.offer("Oddaj", UiTheme.symbol("crate"))
	elif _landing:
		controls.offer("Weź", UiTheme.symbol("crate"))
	elif not _bench().is_empty():
		controls.offer("Usiądź", UiTheme.symbol("bench"))
	elif _load() == 0 and ship.near() != null:
		controls.offer("Czekaj…" if ship.waiting() else "Na pokład", UiTheme.symbol("helm"))
	elif _at_board():
		controls.offer("Zlecenia", UiTheme.symbol("sword"))
	elif _can_chop():
		controls.offer("Rąb", UiTheme.symbol("axe"))
	elif _load() == 0 and _craft_near() != null:
		var one := _craft_near()
		controls.offer("Dokończ" if one.half_done(one.near()) else "Kuj" if one == smith else "Tocz" if one == potter else "Piecz", UiTheme.symbol("hammer") if one == smith else UiTheme.icon("good_pots" if one == potter else "good_bread"))
	elif _load() == 0 and trees.trunk() >= 0:
		controls.offer("Obrób" if trees.half_done(trees.trunk()) else "Weź kłody", UiTheme.symbol("axe"))
	elif _load() == 0 and trees.tree(_tree_reach()) >= 0:
		controls.offer("Zetnij", UiTheme.symbol("axe"))
	elif not angling.full() and _load() == angling.fish and _water() != INF:
		controls.offer("Łów", fish)
	else:
		controls.offer("")
	var hut := trees.hut() if trees.carried() > 0 else null
	if hut and not _at_store():
		var to := hut.middle() - walker.at
		var ahead := Vector2(-sin(rig.yaw), -cos(rig.yaw))
		controls.task("Kłody: %d. Zanieś do chaty drwala, %d m (albo prosto do składu)" % [trees.carried(), roundi(to.length())], ahead.angle_to(to))
	elif _load() > 0 and _store >= 0:
		var to := Walk.centre(_store, sim.region.size) - walker.at
		var ahead := Vector2(-sin(rig.yaw), -cos(rig.yaw))
		controls.task("%s: %d. Zanieś: %s, %d m" % ["Ryby" if angling.fish else "Kłody" if trees.carried() else "Drewno" if chopping.wood else _made_by().title() if _made_by() else "Skrzynia (%s)" % _in_crate(), _load(), _store_name, roundi(to.length())], ahead.angle_to(to))
	elif controls.offered() == "" or controls.offered() in ["Łów", "Zetnij"]:
		controls.task(_why_not())
	else:
		controls.task("")


## Near the board with the king's wishes.
func _at_board() -> bool:
	var cell := sim.commissions.board_cell()
	return cell >= 0 and walker.at.distance_to(Walk.centre(cell, sim.region.size)) < AT_BOARD


func _offer_chopping() -> void:
	var axe := UiTheme.symbol("axe")
	var own: int = sim.governor.laid.get(_hut.id, 0)
	var left := sim.governor.to_split(_hut.id)
	if chopping.busy():
		controls.offer("Rąb!", axe, false, true)
		controls.task("Szczapy: %d z %d. Rąb, gdy kółka się zejdą." % [chopping.wood, GovernorDeeds.LOAD])
	elif left > 0:
		controls.offer("Następny", axe)
		controls.task("Szczapy: %d. %s: %d. Odejdź, żeby je zanieść." % [chopping.wood, "Twoich kłód" if own else "Sękatych kloców", left])
	else:
		controls.note("Koniec kloców na dziś. Rano drwale podrzucą nowe, a kłody możesz przynieść z lasu.")
		get_up()


# --- children who come along ----------------------------------------------------------------------------------

func _plays(id: int) -> bool:
	var c: Citizen = sim.population.citizens.get(id)
	return c != null and c.stage == Citizen.Stage.CHILD and c.act == Citizen.Act.STROLL and c.walk == null and c.cell >= 0 and not sim.weather.raining()


func _place_of(id: int) -> Vector2:
	var c: Citizen = sim.population.citizens.get(id)
	if c == null or not c.outside() or c.cell < 0 and c.walk == null:
		return Vector2.INF
	var at := citizens.position_of(c, sim.tick + clock.alpha())
	return Vector2(at.x, at.z)


func _follow(delta: float) -> void:
	tail.step(walker.at, _plays, _place_of, delta)
	_tail_wait -= delta
	if _tail_wait > 0.0 or walker.speed < 1.0 or panel.visible:
		return
	_tail_wait = 0.8
	for id: int in _around(ChildTail.NEAR):
		var c: Citizen = sim.population.citizens[id]
		if _plays(id) and c.until_tick > sim.tick + 15 and tail.fits(id, _place_of(id), walker.at) and not speech.chatter.situations(c).has(&"baby") \
				and tail.join(id, _place_of(id)):
			if tail.followers.size() == 1:
				speech.hail(id, false, &"hail_tail")
			return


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
