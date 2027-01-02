class_name PotterWork
extends CraftWork
## The governor at the potter's wheel (StrollMode): quiet hands on the lump, walls and rim that follow the finger, a brush and
## two stamps, the kiln, and the pot carried away. The potters make room meanwhile and have opinions.
## Throwing knows how clay behaves, PotView and PotteryWork draw it, PotterPanel shows the rest; here they meet.

const WHEEL := PotteryModels.WHEEL
## On the edge of the stool, so that the hands are around the clay.
const SEAT := Vector3(PotteryModels.STOOL_AT.x, WHEEL.z - PersonPose.AHEAD_SITS * 1.04 - 0.02, 0.0)
const SEAT_HIGH := LeatherModels.STOOL - CitizensView.SITTING * 1.04
## The fire from the side, and the eye from the other one.
const AT_FIRE := Vector3(5.1, -0.98, 207)
const KILN := Vector3(PotteryModels.KILN.x, 0.55, PotteryModels.FIRE_Z)
## [eye, where it looks] of each Throwing.Stage, in the building before it is turned; then how much narrower the view is.
const LOOKS: Array[Array] = [
	[WHEEL + Vector3(0.12, 0.52, 1.4), WHEEL + Vector3(0, 0.2, 0), -14.0],
	[WHEEL + Vector3(0.12, 0.46, 1.42), WHEEL + Vector3(0, 0.22, 0), -14.0],
	[WHEEL + Vector3(0.12, 0.34, 1.1), WHEEL + Vector3(0, 0.16, 0), -14.0],
	[KILN + Vector3(-1.1, 0.95, 2.3), KILN + Vector3(0.1, 0.25, 0), -8.0],
	[KILN + Vector3(-0.5, 1.05, 2.9), KILN + Vector3(-0.1, 0.72, 1.0), -14.0]]
const SHOWS := Vector3(KILN.x - 0.1, KILN.z + 1.05, 0.0)
const WELL: Array[String] = ["Trochę pijany, ale wody nie przepuści.", "Porządne naczynie, aż szkoda w nim kisić ogórki.", "Garncarka schowała swoje pod stół. Takich rąk tu nie było!"]
const GLOWS := 3.0
## Where a pot is held, and half a hand.
const HELD := 0.42
const PALM := 0.045

var work := Throwing.new()
var view := PotView.new()
var panel := PotterPanel.new()
var _brush := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _changed := true
var _finger := Vector2.INF
var _button := false
var _drawn := -1
var _wheel_wait := 0.0
var _shown := 0.0
## Where the palms are: how high above the wheel, and how wide.
var _hands := Vector2(0.1, 0.15)


func _init(mode: StrollMode) -> void:
	_mode = mode
	work.told.connect(mode.controls.note)
	work.watered.connect(func() -> void: _mode._hear(&"splash_small"))
	work.slumped.connect(func() -> void:
		_changed = true
		_mode._hear(&"mud", 1.0)
		_mode.say_near(14.0, &"hail_pot"))
	work.fed.connect(func() -> void: _mode._hear(&"load_down", 0.7))
	work.turned.connect(func() -> void: _mode.say_near(14.0, &"hail_pot"))
	work.done.connect(_done)
	panel.chosen.connect(_start)
	panel.washed.connect(func() -> void:
		work.pot.wash()
		_changed = true
		_mode._hear(&"splash_small"))


func works_at() -> StringName:
	return GovernorPots.WORKS


func setup(world: Node3D, ui: CanvasLayer, wood: Material) -> void:
	view.name = "GovernorPot"
	world.add_child(view)
	view.hide()
	var m := MeshBuilder.new()
	# along z, its hairs at the end
	m.box(Vector3(-0.006, -0.006, 0.0), Vector3(0.006, 0.006, 0.17), WorkshopModels.PALE, true)
	m.box(Vector3(-0.009, -0.009, 0.16), Vector3(0.009, 0.009, 0.19), HouseModels.IRON, true)
	m.box(Vector3(-0.008, -0.008, 0.19), Vector3(0.008, 0.008, 0.225), Color("#4a3423", 0.0), true)
	_brush.mesh = m.build()
	_brush.material_override = wood
	world.add_child(_brush)
	_brush.hide()
	_lamp.light_color = Color(1.0, 0.8, 0.55)
	_lamp.omni_range = 5.0
	_lamp.shadow_enabled = false
	world.add_child(_lamp)
	_lamp.hide()
	ui.add_child(panel)
	ui.move_child(panel, _mode.controls.get_index() + 1)
	panel.work = work


func carried() -> int:
	return _mode.sim.governor.potter.count


func title() -> String:
	return ThrownPot.TITLES[maxi(_mode.sim.governor.potter.kind, 0)] if _mode.sim.governor.potter.kind != ThrownPot.OWN else "Twoje naczynie"


func half_done(b: Building) -> bool:
	return work.pot != null and work.stage != Throwing.Stage.SHOWN and PotteryWork.cold == b.id


func begin(b: Building) -> void:
	_arrive(b)
	PotteryWork.lent = b.id
	_finger = Vector2.INF
	_button = false
	_changed = true
	if half_done(b):
		_choosing = false
		panel.begin()
		return
	_choosing = true
	work.pot = null
	panel.ask(_mode.sim.governor.potter.stock(b.id), _mode.sim.governor.potter.best)
	_mode.controls.task("")


func _start(kind: int) -> void:
	UiSound.tap()
	_choosing = false
	work.start(kind)
	PotteryWork.cold = building.id
	_changed = true
	panel.begin()
	_mode.controls.note("Połóż dłoń na glinie i trzymaj spokojnie, aż przestanie bić na boki.")


func leave() -> void:
	if building == null:
		return
	if work.stage == Throwing.Stage.SHOWN:
		work.pot = null
	work.let_go()
	PotteryWork.lent = 0
	view.hide()
	_brush.hide()
	_lamp.hide()
	panel.close()
	_drawn = -1
	_depart()


# --- fingers and keys -------------------------------------------------------------------------------------------

func act() -> void:
	if _choosing:
		return
	match work.stage:
		Throwing.Stage.CENTRE:
			_button = true
		Throwing.Stage.THROW:
			work.water()
		Throwing.Stage.KILN:
			if work.baked >= Throwing.BAKES:
				work.open()
			else:
				work.feed()
		Throwing.Stage.SHOWN:
			_take()


func let_up() -> void:
	_button = false
	_finger = Vector2.INF
	work.let_go()


func finger(at: Vector2, how: int) -> void:
	if _choosing or work.pot == null:
		return
	if how == 2:
		let_up()
	elif how == 0 and panel.covers(at):
		_finger = Vector2.INF
	elif how == 0 or _finger != Vector2.INF:
		if how == 0 and not _touches(at):
			return
		_finger = at
		_hold()


func nudge(by: int) -> void:
	if not _choosing and work.stage == Throwing.Stage.PAINT:
		work.colour = wrapi(work.colour + by, 1, ThrownPot.PAINTS.size())


## Near enough to the clay to mean it.
func _touches(at: Vector2) -> bool:
	if work.stage > Throwing.Stage.PAINT:
		return false
	var p := _on_wheel(at, 0.0)
	return absf(p.x) < work.pot.radius(p.y / work.pot.high) + 0.09 and p.y > -0.04 and p.y < work.pot.high + 0.08


## Where a finger on the screen is, as seen from here: to the right of the axis (may be below 0) and above the wheel; ahead: on a
## plane so far before the axis.
func _on_wheel(at: Vector2, ahead: float) -> Vector2:
	var cam := _mode.rig.camera
	var p := at * cam.get_viewport().get_visible_rect().size / panel.size
	var from := cam.project_ray_origin(p)
	var way := cam.project_ray_normal(p)
	var axis := _frame(WHEEL, 0.0).origin
	var front := _front()
	var d := (axis + front * ahead - from).dot(front) / way.dot(front)
	var hit := from + way * d - axis
	return Vector2(hit.dot(front.cross(Vector3.UP) * -1.0), hit.y)


## From the wheel to the camera.
func _front() -> Vector3:
	var to := _mode.rig.camera.global_position - _frame(WHEEL, 0.0).origin
	return Vector3(to.x, 0, to.z).normalized()


func _hold() -> void:
	if _finger == Vector2.INF:
		return
	var p := _on_wheel(_finger, 0.0)
	if work.stage != Throwing.Stage.PAINT:
		work.hold(Vector2(absf(p.x), p.y))
		return
	# the front of the pot, not its middle
	var r := 0.0
	for i: int in 3:
		r = work.pot.radius(p.y / work.pot.high)
		p = _on_wheel(_finger, r * cos(asin(clampf(p.x / r, -1.0, 1.0))))
	if absf(p.x) > r * 1.08 or p.y < 0.0 or p.y > work.pot.high:
		work.let_go()
		return
	var a := asin(clampf(p.x / r, -1.0, 1.0))
	var front := _front()
	var out := front * cos(a) + front.cross(Vector3.UP) * -sin(a)
	var on_pot := view.node.global_basis.inverse() * out
	var x := floori(fposmod(atan2(on_pot.z, on_pot.x), TAU) / TAU * ThrownPot.AROUND)
	var y := clampi(floori(p.y / work.pot.high * ThrownPot.UP), 0, ThrownPot.UP - 1)
	work.hold(Vector2(r, p.y), Vector2i(x, y))
	_brush_at = _frame(WHEEL, 0.0).origin + out * r + Vector3(0, p.y, 0)
	_changed = true


var _brush_at := Vector3.INF


func next() -> void:
	if _choosing:
		return
	match work.stage:
		Throwing.Stage.THROW:
			work.to_paint()
		Throwing.Stage.PAINT:
			work.to_kiln()


func _take() -> void:
	var has := carried() > 0
	leave()
	_mode.controls.note("Zanieś je do składu. Ostrożnie, schodek!" if has else "Naczynie zostaje u garncarzy, a wprawa w rękach.")


func _done() -> void:
	var s := _mode.sim
	var all := work.all_marks()
	var practice := s.governor.potter.stock(building.id) <= 0
	s.submit(GovernorPotsCommand.new(building.id, work.pot.kind, all, work.pot.to_dict()))
	_shown = 0.0
	_changed = true
	var good := GovernorForge.grade(all)
	panel.tell(ThrownPot.TITLES[work.pot.kind], all, work.marks(), WELL[good] + (" (Gliny nie było, więc tylko dla wprawy.)" if practice else ""))
	_mode._hear(&"gate_door", 0.6)
	_mode._hear(&"done")
	if good == 2:
		_mode._hear(&"cheer", 0.5)
	_mode.say_near(16.0, &"hail_potted")


func store() -> String:
	var n := carried()
	_mode.sim.submit(GovernorPotsCommand.new())
	return "%s +%d. %s" % [_mode.goods[GovernorPots.GOOD].display_name.to_lower(), n, "Mistrzowska robota liczy się za dwie!" if n > 1 else "Dziękujemy!"]


# --- every frame ------------------------------------------------------------------------------------------------

func stage() -> int:
	return Throwing.Stage.CENTRE if _choosing else work.stage


func step(delta: float) -> void:
	if building == null:
		return
	if not _mode.sim.buildings.buildings.has(building.id):
		leave()
		return
	if not _choosing:
		if _button and work.stage == Throwing.Stage.CENTRE:
			work.hold(Vector2(0.1, 0.06))
		else:
			_hold()  # the wheel turns under a finger that rests
		work.step(delta)
		_changed = _changed or work.held and work.stage == Throwing.Stage.THROW
		if work.stage == Throwing.Stage.SHOWN:
			_shown += delta
		_sounds(delta)
	PotteryWork.turn = work.turn if not _choosing else 0.4
	PotteryWork.fire = work.fuel if not _choosing and work.stage == Throwing.Stage.KILN else 0.0
	_stand()
	var look: Array = LOOKS[stage()]
	_lamp.position = _watch(look[0], look[1], look[2], 0.0, delta)
	var night := PortLifeView.night_of(_mode.sim)
	_lamp.visible = night > 0.02
	_lamp.light_energy = night * 1.1
	_show()


func _sounds(delta: float) -> void:
	_wheel_wait -= delta
	if _wheel_wait > 0.0:
		return
	_wheel_wait = 0.9
	if work.stage <= Throwing.Stage.THROW:
		_mode._hear(&"potters_wheel", 1.0 if work.held else 0.7)
		if work.held and work.stage == Throwing.Stage.THROW and work.wet > Throwing.DRY:
			_mode._hear(&"wet_clay", 0.6)
	elif work.stage == Throwing.Stage.PAINT and work.spins:
		_mode._hear(&"potters_wheel", 0.35)


func _stand() -> void:
	var w := _mode.walker
	var t := _frame(Vector3(SEAT.x, BuildingModels.FLOOR_Y, SEAT.y), SEAT.z)
	match stage():
		Throwing.Stage.KILN:
			t = _frame(Vector3(AT_FIRE.x, BuildingModels.FLOOR_Y, AT_FIRE.y), AT_FIRE.z)
		Throwing.Stage.SHOWN:
			t = _frame(Vector3(SHOWS.x, BuildingModels.FLOOR_Y, SHOWS.y), SHOWS.z)
		_:
			t.origin.y += SEAT_HIGH
	w.at = Vector2(t.origin.x, t.origin.z)
	w.height = t.origin.y
	w.yaw = atan2(t.basis.z.x, t.basis.z.z)
	w.speed = 0.0


func _body() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _mode.walker.yaw), Vector3(_mode.walker.at.x, _mode.walker.height, _mode.walker.at.y))


## Between both hands, a little below its middle.
static func in_arms(body: Transform3D, pot: ThrownPot, turn := 0.0) -> Transform3D:
	return body * Transform3D(Basis(Vector3.UP, turn), Vector3(0, PersonPose.AROUND_HIGH * 1.04 - pot.high * HELD, PersonPose.AHEAD * 1.04))


## From the middle of a pot to the palms, in the measure of the body.
static func palms(r: float) -> float:
	return (r + PALM) / 1.04


func _show() -> void:
	_brush.hide()
	panel.goal_left.clear()
	panel.goal_right.clear()
	panel.stage = -1 if _choosing or work.pot == null else work.stage
	if _choosing or work.pot == null or work.stage == Throwing.Stage.KILN:
		view.hide()
		return
	view.show()
	if _changed or _drawn != work.stage:
		_drawn = work.stage
		_changed = false
		view.shape(work.pot)
		view.paint(work.pot)
		view.ear(work.pot, work.stage == Throwing.Stage.SHOWN)
	var turned := Basis(Vector3.UP, -work.turn)
	match work.stage:
		Throwing.Stage.SHOWN:
			# still glowing it comes out of the kiln, and the colours appear as it cools
			view.transform = in_arms(_body(), work.pot, 0.6 * sin(_shown * 0.7))
			view.state(0.0, 0.0, 1.0, 1000.0 * (1.0 - smoothstep(0.3, GLOWS, _shown)))
		_:
			view.transform = _frame(WHEEL, 0.0) * Transform3D(turned, Vector3.ZERO)
			var leans := work.askew if work.stage == Throwing.Stage.CENTRE else work.sway * 0.7
			view.state(0.3 + 0.7 * work.wet if work.stage != Throwing.Stage.PAINT else 0.0, leans, 0.0, 20.0)
	if work.stage == Throwing.Stage.PAINT and work.held and work.tool == Throwing.Tool.BRUSH and _brush_at != Vector3.INF:
		_brush.show()
		var from := _body() * Vector3(0.24, 1.05, 0.35)
		var way := (_brush_at - from).normalized()
		_brush.transform = Transform3D(Basis.looking_at(way, Vector3.UP, true), _brush_at - way * 0.225)
	if work.stage == Throwing.Stage.THROW and work.pot.kind != ThrownPot.OWN:
		_goal()


## The shape it shall have, as two lines on the screen.
func _goal() -> void:
	var axis := _frame(WHEEL, 0.0).origin
	var right := _front().cross(Vector3.UP) * -1.0
	var cam := _mode.rig.camera
	var k := panel.size / cam.get_viewport().get_visible_rect().size
	const STEPS := 20
	for i: int in STEPS + 1:
		var t := float(i) / STEPS
		var up := Vector3(0, ThrownPot.HIGH[work.pot.kind] * t, 0)
		var r := ThrownPot.goal(work.pot.kind, t)
		panel.goal_left.append(cam.unproject_position(axis + up - right * r) * k)
		panel.goal_right.append(cam.unproject_position(axis + up + right * r) * k)


func pose() -> float:
	if _choosing:
		return PersonPose.around(PersonPose.AROUND_SITS, PersonPose.high((WHEEL.y - BuildingModels.FLOOR_Y - SEAT_HIGH) / 1.04), 0.2)
	match work.stage:
		Throwing.Stage.KILN:
			return PotteryWork.KNEEL + fposmod(_mode._time / 2.4, 1.0) * 0.998
		Throwing.Stage.SHOWN:
			return PersonPose.around(PersonPose.AROUND_STANDS, PersonPose.high(PersonPose.AROUND_HIGH), palms(work.pot.radius(HELD)))
	# the palms are where the finger is; they wait a little off the clay, and out of the way of the brush
	var y := clampf(work.at.y, 0.03, work.pot.high) if work.held else work.pot.high * 0.4
	var to := Vector2(y, work.pot.radius(y / work.pot.high) + (0.0 if work.held else 0.03))
	if work.stage == Throwing.Stage.PAINT:
		to = Vector2(0.0, 0.19)
	_hands = _hands.lerp(to, 1.0 - exp(-_mode.get_process_delta_time() * 14.0))
	return PersonPose.around(PersonPose.AROUND_SITS, PersonPose.high((WHEEL.y + _hands.x - BuildingModels.FLOOR_Y - SEAT_HIGH) / 1.04), palms(_hands.y))


var _arms: ThrownPot
var _arms_of := -1


func show_carried(body: Transform3D) -> void:
	if building:
		return
	var has := _mode.sim.governor.potter
	if has.count <= 0:
		if _arms:
			_arms = null
			_mode.figure.around = 0.0
		view.hide()
		return
	if _arms == null or _arms_of != has.made:
		_arms_of = has.made
		_arms = ThrownPot.from_dict(has.look)
		view.finished(_arms)
		_mode.figure.around = palms(_arms.radius(HELD))
	view.show()
	view.transform = in_arms(body, _arms)


func offer() -> void:
	var c := _mode.controls
	if _choosing:
		c.offer("")
		c.step_word("")
		return
	match work.stage:
		Throwing.Stage.CENTRE:
			c.offer("Trzymaj", UiTheme.symbol("wave"), false, true)
			c.step_word("")
			c.task("Trzymaj dłoń na glinie i nie ruszaj. Jeszcze trochę bije na boki." if work.askew < 0.6 else "Połóż dłoń na glinie i trzymaj spokojnie.")
		Throwing.Stage.THROW:
			c.offer("Zwilż", UiTheme.symbol("rain"), work.wet < Throwing.DRY + 0.1, true)
			c.step_word("Maluj", work.pot.likeness() > 0.78)
			c.task("Złap brzeg i ciągnij w górę, a ściankę odginaj na boki." if work.pot.kind == ThrownPot.OWN else "Ciągnij brzeg i ścianki do złotych linii. Kształt: %d%%" % roundi(work.pot.likeness() * 100.0))
		Throwing.Stage.PAINT:
			c.offer("")
			c.step_word("Do pieca", work.pot.painted() > 60)
			c.task("Maluj, jak chcesz. Tego nikt nie ocenia!")
		Throwing.Stage.KILN:
			var ready := work.baked >= Throwing.BAKES
			c.offer("Otwórz" if ready else "Dorzuć", UiTheme.symbol("crate") if ready else UiTheme.icon("good_wood"), ready, true)
			c.step_word("")
			c.task("Wypalone! Otwórz piec." if ready else "Trzymaj żar w złotej ramce. Wypał: %d%%" % roundi(work.baked / Throwing.BAKES * 100.0))
		Throwing.Stage.SHOWN:
			c.offer("Zabierz", UiTheme.symbol("crate"))
			c.step_word("")
			c.task("")
