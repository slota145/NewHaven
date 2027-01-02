class_name SmithWork
extends RefCounted
## The governor at the anvil of a forge (StrollMode): chooses a piece, works the bellows, hammers where the finger points, goes
## to the barrel and to the grindstone, and carries the piece away. The smiths make room meanwhile and have opinions.
## Smithing knows how iron behaves, SmithView and ForgeWork draw it, SmithPanel shows marks and heat; here they meet.

## So near to its plot (m).
const AT := 1.7
## [eye, where it looks] of each Smithing.Stage, in the building before it is turned.
const LOOKS: Array[Array] = [
	[Vector3(-3.55, 2.0, 3.35), Vector3(-3.95, 1.0, 0.2)],
	[ForgeModels.ANVIL + Vector3(0.25, 0.95, 1.3), ForgeModels.ANVIL + Vector3(0.0, 0.16, -0.15)],
	[ForgeModels.BARREL + Vector3(0.55, 1.75, 1.75), ForgeModels.BARREL + Vector3(-0.2, 0.85, 0.0)],
	[ForgeModels.WHEEL + Vector3(1.25, 1.1, 0.3), ForgeModels.WHEEL + Vector3(0.0, 0.3, -0.3)],
	[ForgeModels.ANVIL + Vector3(0.3, 0.85, 1.55), ForgeModels.ANVIL + Vector3(0.12, 0.56, -0.7)]]
const CLOSER: Array[float] = [-8.0, -10.0, -8.0, -10.0, -6.0]
## From the anvil to where the hammer falls: so far before the feet, and to the side.
const BEFORE := 0.8
const ASIDE := 0.0
const NEAR_FINGER := 150.0
const WELL: Array[String] = ["Kowal mruczy, że sam zaczynał gorzej. Dużo gorzej.", "Porządna rzecz, nikt się nie będzie wstydził.", "Kowal zdjął czapkę. Takie rzeczy robi się raz na rok!"]

var work := Smithing.new()
var view := SmithView.new()
var panel := SmithPanel.new()
var building: Building
var _choosing := false
var _mode: StrollMode
var _came := Vector2.ZERO
var _pitch := 0.0
var _eye := Vector3.ZERO
var _kick := 0.0
var _changed := true
var _shift := 0.0
## The finger on the stone: where it was, and where the piece touches.
var _finger := Vector2.INF
var _along := 0.5
var _sweep := 0.0
var _nudged := false
var _grinds := 0.0
var _shown := 0.0


func _init(mode: StrollMode) -> void:
	_mode = mode
	work.told.connect(mode.controls.note)
	work.struck.connect(_struck)
	work.pumped.connect(_pumped)
	work.quenched.connect(_quenched)
	work.turned.connect(func() -> void: _mode.say_near(14.0, &"hail_forge"))
	work.done.connect(_done)
	panel.chosen.connect(_start)


func setup(world: Node3D, ui: CanvasLayer, wood: Material) -> void:
	view.setup(wood)
	world.add_child(view)
	ui.add_child(panel)
	ui.move_child(panel, _mode.controls.get_index() + 1)


func on() -> bool:
	return building != null


func carried() -> int:
	return _mode.sim.governor.smith.count


## The forge they stand at (null = none).
func near() -> Building:
	var at := _mode.walker.at
	for dz: int in [0, -1, 1]:
		for dx: int in [0, -1, 1]:
			var cell := Vector2i((at + Vector2(dx, dz) * AT).floor())
			var b: Building = _mode.sim.buildings.buildings.get(_mode.sim.buildings.at(cell))
			if b and b.done and b.def_id == GovernorForge.FORGE and absf(BuildingModels.within(b, Transform3D.IDENTITY).origin.y - _mode.walker.height) < 3.0:
				return b
	return null


func half_done(b: Building) -> bool:
	return work.piece != null and work.stage != Smithing.Stage.SHOWN and ForgeWork.cold == b.id


func begin(b: Building) -> void:
	building = b
	_came = _mode.walker.at
	_pitch = _mode.rig.walk_pitch
	_eye = _mode.rig.camera.global_position
	_mode.walker.speed = 0.0
	_mode.walker.running = false
	_finger = Vector2.INF
	_sweep = 0.0
	_changed = true
	ForgeWork.lent = b.id
	_mode.controls.smith(true)
	if half_done(b):
		_choosing = false
		panel.begin()
		if work.stage == Smithing.Stage.ANVIL:
			work.to_fire()
		return
	_choosing = true
	work.piece = null
	panel.choose(_mode.sim.governor.smith.iron(b.id), _mode.sim.governor.smith.best)
	_mode.controls.task("")


func _start(kind: int) -> void:
	UiSound.tap()
	_choosing = false
	work.start(kind)
	ForgeWork.cold = building.id
	_changed = true
	_along = 0.5
	panel.begin()


func leave() -> void:
	if building == null:
		return
	if work.stage == Smithing.Stage.SHOWN:
		work.piece = null
	work.held = false
	work.touch(-1.0)
	building = null
	_choosing = false
	ForgeWork.lent = 0
	ForgeWork.pull = 1.0
	view.hide_all()
	panel.close()
	_mode.controls.smith(false)
	_mode.controls.task("")
	_mode.figure.work = -1.0
	_mode.figure.hold(&"axe")
	_mode.rig.eye_part = 0.0
	_mode.rig.wider = 0.0
	_mode.rig.walk_pitch = _pitch
	_mode.walker.start(_came)


# --- fingers and keys -------------------------------------------------------------------------------------------

## The round button, pressed and let go; the finger on the iron itself: 0 = down, 1 = moves, 2 = up.
func act() -> void:
	if _choosing:
		return
	match work.stage:
		Smithing.Stage.FIRE:
			work.pump()
		Smithing.Stage.ANVIL:
			work.hold(work.aim if _nudged else work.piece.neediest())
		Smithing.Stage.WHEEL:
			_sweep = 1.0 if _sweep == 0.0 else _sweep
			_finger = Vector2.ZERO
		Smithing.Stage.SHOWN:
			_take()


func let_up() -> void:
	work.let_fall()
	_finger = Vector2.INF
	_sweep = 0.0


func nudge(by: int) -> void:
	if _choosing or work.piece == null:
		return
	if work.stage == Smithing.Stage.ANVIL:
		work.aim = clampf((work.piece.index(work.aim) + by + 0.5) / ForgedPiece.COUNT[work.piece.kind], 0.0, 1.0)
		_nudged = true
	elif work.stage == Smithing.Stage.WHEEL:
		_along = clampf(_along + by * 0.08, 0.0, 1.0)


func finger(at: Vector2, how: int) -> void:
	if _choosing or work.piece == null:
		return
	if how == 2:
		let_up()
		return
	match work.stage:
		Smithing.Stage.FIRE:
			if how == 0:
				work.pump()
		Smithing.Stage.ANVIL:
			var u := _under(at)
			if u >= 0.0:
				_nudged = false
				if how == 0:
					work.hold(u)
				elif work.held:
					work.aim = u
		Smithing.Stage.WHEEL:
			if how == 1 and _finger != Vector2.INF:
				_along = clampf(_along - (at.x - _finger.x) / 420.0, 0.0, 1.0)
			_finger = at


## Where on the iron a finger is (below 0 = beside it).
func _under(at: Vector2) -> float:
	var n := ForgedPiece.COUNT[work.piece.kind]
	var best := -1.0
	var least := NEAR_FINGER
	for i: int in n:
		var d := _on_screen(view.iron.transform * work.piece.at_share((i + 0.5) / n)).distance_to(at)
		if d < least:
			least = d
			best = (i + 0.5) / n
	return best


func _on_screen(at: Vector3) -> Vector2:
	return _mode.rig.camera.unproject_position(at) * (panel.size / _mode.rig.camera.get_viewport().get_visible_rect().size)


## The other button: to the next place.
func next() -> void:
	if _choosing:
		return
	match work.stage:
		Smithing.Stage.FIRE:
			if work.shaped():
				work.to_water()
			else:
				work.to_anvil()
				_nudged = false
		Smithing.Stage.ANVIL:
			if work.shaped() and work.heat >= Smithing.HARD.x - 30.0:
				work.to_water()
			else:
				work.to_fire()
		Smithing.Stage.WHEEL:
			work.finish()


func _take() -> void:
	var has := carried() > 0
	leave()
	_mode.controls.note("Zanieś swoje dzieło do składu, niech się nim nacieszą." if has else "Złom wraca do skrzyni, a wprawa zostaje.")


# --- what happens -----------------------------------------------------------------------------------------------

func _struck(at: float, force: float, cold: bool) -> void:
	_changed = true
	_kick = force
	var there := view.iron.transform * work.piece.at_share(at) + Vector3(0, 0.02, 0)
	view.burst(there, roundi(4.0 + (26.0 * force if not cold else 0.0)), 2.2 + 1.6 * force, Vector3(0, 0.5, 0.2), 1.1)
	_mode._hear(&"anvil_cold" if cold else &"anvil", 0.45 + 0.55 * force)


func _pumped(strength: float) -> void:
	_mode._hear(&"bellows", 0.3 + 0.7 * strength)
	view.burst(view.iron.transform.origin + Vector3(0, 0.1, 0), roundi(9.0 * strength), 1.6, Vector3(0, 1.4, 0.3), 0.5)


func _quenched() -> void:
	_mode._hear(&"quench")


func _done() -> void:
	var s := _mode.sim
	var all := work.all_marks()
	var practice := s.governor.smith.iron(building.id) <= 0
	s.submit(GovernorForgesCommand.new(building.id, work.piece.kind, all))
	_shown = 0.0
	var good := GovernorForge.grade(all)
	view.show_extras(work.piece)
	panel.tell(work.piece.kind, all, work.marks(), WELL[good] + (" (Ze złomu, więc tylko dla wprawy.)" if practice else ""))
	_mode._hear(&"done")
	if good == 2:
		_mode._hear(&"cheer", 0.5)
	_mode.say_near(16.0, &"hail_forged")


# --- every frame ------------------------------------------------------------------------------------------------

## A place at the forge, looking somewhere; never mirrored, even when the building is.
func _frame(at: Vector3, degrees: float) -> Transform3D:
	var t := BuildingModels.within(building, Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at))
	return Transform3D(Basis(Vector3.UP, atan2(t.basis.z.x, t.basis.z.z)), t.origin)


func step(delta: float) -> void:
	if building == null:
		return
	if not _mode.sim.buildings.buildings.has(building.id):
		leave()
		return
	if not _choosing:
		if work.stage == Smithing.Stage.WHEEL:
			_grind(delta)
		work.step(delta)
		if work.stage == Smithing.Stage.SHOWN:
			_shown += delta
	ForgeWork.pull = work.pull if not _choosing and work.stage == Smithing.Stage.FIRE else 1.0
	ForgeWork.blast = work.blast if not _choosing else 0.2
	ForgeWork.turns = not _choosing and work.stage == Smithing.Stage.WHEEL
	view.step(delta)
	_stand(delta)
	_look(delta)
	_show()


func _grind(delta: float) -> void:
	if _sweep != 0.0:
		_along += _sweep * delta * 0.4
		if _along >= 1.0 or _along <= 0.0:
			_sweep = -_sweep
			_along = clampf(_along, 0.0, 1.0)
	work.touch(_along if _finger != Vector2.INF else -1.0)
	_grinds -= delta
	if work.touches < 0.0:
		return
	_changed = true
	var touch := _touch()
	view.burst(touch.origin, 2, 3.4, touch.basis.z * 1.3 + Vector3(0, 0.55, 0), 0.4)
	if _grinds <= 0.0:
		_grinds = 1.1
		_mode._hear(&"grindstone")


func _touch() -> Transform3D:
	return _frame(ForgeModels.WHEEL + Vector3(0, 0.35, -0.16), 0.0)


func stage() -> int:
	return Smithing.Stage.SHOWN if _choosing else work.stage


func _stand(delta: float) -> void:
	var w := _mode.walker
	var spot := Vector3.ZERO
	match stage():
		Smithing.Stage.FIRE:
			spot = ForgeWork.AT_LEVER
		Smithing.Stage.ANVIL:
			# beside the anvil so that the hammer falls where it shall
			var to := (view.iron.transform * work.piece.at_share(work.aim) - _frame(ForgeModels.ANVIL, 0.0).origin).dot(_frame(ForgeModels.ANVIL, 0.0).basis.x) - ASIDE
			_shift = lerpf(_shift, clampf(to, -0.5, 0.5), 1.0 - exp(-delta * 16.0))
			spot = Vector3(ForgeModels.ANVIL.x, ForgeModels.ANVIL.z - BEFORE, 0.0)
		Smithing.Stage.WATER:
			spot = ForgeWork.AT_BARREL
		Smithing.Stage.WHEEL:
			spot = Vector3(ForgeModels.WHEEL.x, ForgeModels.WHEEL.z + SawWork.AT_STONE.y - SawmillModels.STONE.z, 0.0)
		Smithing.Stage.SHOWN:
			spot = Vector3(ForgeModels.ANVIL.x, ForgeModels.ANVIL.z - BEFORE, 0.0)
	var t := _frame(Vector3(spot.x, BuildingModels.FLOOR_Y, spot.y), spot.z)
	if stage() == Smithing.Stage.ANVIL:
		t.origin += t.basis.x * _shift
	elif stage() == Smithing.Stage.WHEEL:
		t.origin.y += SawWork.STUMP - CitizensView.SITTING
	w.at = Vector2(t.origin.x, t.origin.z)
	w.height = t.origin.y
	w.yaw = atan2(t.basis.z.x, t.basis.z.z)
	w.speed = 0.0


func _look(delta: float) -> void:
	var rig := _mode.rig
	_kick = maxf(_kick - delta * 7.0, 0.0)
	var eye := BuildingModels.within(building, Transform3D(Basis.IDENTITY, LOOKS[stage()][0])).origin
	var to := BuildingModels.within(building, Transform3D(Basis.IDENTITY, LOOKS[stage()][1])).origin
	var way := eye - to
	var k := 1.0 - exp(-delta * 5.0)
	_eye = _eye.lerp(eye, k)
	rig.eye = _eye + Vector3(0, -0.012 * _kick * absf(sin(_kick * 9.0)), 0)
	rig.eye_part = 1.0
	rig.wider = lerpf(rig.wider, CLOSER[stage()], k)
	view.light_up(to.lerp(eye, 0.75) + Vector3(0, 0.7, 0), PortLifeView.night_of(_mode.sim))
	var yaw := atan2(way.x, way.z)
	rig._shown_yaw = yaw + lerpf(wrapf(rig._shown_yaw - yaw, -PI, PI), 0.0, k)
	rig.yaw = yaw + wrapf(rig._shown_yaw - yaw, -PI, PI) * 0.5
	rig.walk_pitch = lerpf(rig.walk_pitch, atan2(way.y, Vector2(way.x, way.z).length()), k)


## Where the iron is now.
func _iron_at() -> Transform3D:
	var p := work.piece
	match work.stage:
		Smithing.Stage.FIRE:
			var h := ForgeModels.HEARTH
			return _frame(Vector3(h.get_center().x, ForgeModels.FIRE_Y + 0.1, h.position.y + 0.66), 0.0)
		Smithing.Stage.WATER:
			var deep := smoothstep(0.0, 0.25, work.sunk) * (1.0 - smoothstep(Smithing.SINKS - 0.35, Smithing.SINKS, work.sunk))
			var high := 0.72 + 0.12 + p.length() * 0.5 - deep * (p.length() * 0.85 + 0.05)
			return _frame(ForgeModels.BARREL + Vector3(0, high, 0), 90.0) * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO)
		Smithing.Stage.WHEEL:
			var free := 0.0 if work.touches >= 0.0 else 0.07
			return _touch() * Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 0.015 + free, -0.015 - free * 0.5)) * Transform3D(Basis.IDENTITY, -p.at_share(_along))
		Smithing.Stage.SHOWN:
			var body := _frame(Vector3(ForgeModels.ANVIL.x, BuildingModels.FLOOR_Y, ForgeModels.ANVIL.z - BEFORE), 0.0)
			var hand := PersonPose.hand(1, PersonPose.proud(_proud())) * 1.04
			# held up beside the face: a blade and a hook by their end, an axe by its handle, a shoe by its rim
			var upright := Basis(Vector3.RIGHT, PI * 0.5)
			var grip := Vector3(0, 0, 0.42)
			if p.kind == 1:
				grip = Vector3(0, 0, 0.15)
			elif p.kind != 2:
				upright = Basis(Vector3.BACK, PI * 0.5) * upright
				grip = p.at_share(0.0) + Vector3(-0.02, 0, 0)
			return body * Transform3D(Basis(Vector3.BACK, -0.25 if p.kind == 1 else -0.85) * Basis(Vector3.UP, 0.35 * sin(_shown * 1.3)) * upright, hand + Vector3(0.05, 0.0, 0.07)) * Transform3D(Basis.IDENTITY, -grip)
	return _frame(ForgeModels.ANVIL, 0.0)


func _proud() -> float:
	return minf(_shown / 2.4, 0.5)


func _show() -> void:
	if _choosing or work.piece == null:
		view.iron.hide()
		view.no_tongs()
		panel.heat = -1.0
		return
	var at := _iron_at()
	view.show_iron(work, at, _changed)
	_changed = false
	var body := Transform3D(Basis(Vector3.UP, _mode.walker.yaw), Vector3(_mode.walker.at.x, _mode.walker.height, _mode.walker.at.y))
	match work.stage:
		Smithing.Stage.ANVIL:
			view.show_tongs(body * (PersonPose.hand(0, PersonPose.strike(_lift())) * 1.04), at * work.piece.at_share(0.03))
		Smithing.Stage.WATER:
			view.show_tongs(body * Vector3(0.0, 1.02, 0.42), at * work.piece.at_share(0.03))
			if work.heat > 120.0:
				view.puff(_frame(ForgeModels.BARREL + Vector3(0, 0.75, 0), 0.0).origin, 1)
		_:
			view.no_tongs()
	if work.stage == Smithing.Stage.SHOWN:
		view.move_extras(at)
	elif work.heat > Smithing.BURNS:
		view.burst(at * work.piece.at_share(0.3 + 0.6 * fposmod(_mode._time * 7.3, 1.0)), 1, 1.8, Vector3.UP, 1.0)
	panel.heat = work.heat if work.stage in [Smithing.Stage.FIRE, Smithing.Stage.ANVIL] else -1.0
	panel.wanted = work.wanted()
	panel.spots = []
	panel.aim = Vector2.INF
	if work.stage == Smithing.Stage.ANVIL and not work.shaped():
		var n := ForgedPiece.COUNT[work.piece.kind]
		for i: int in n:
			if work.piece.share(i) >= 0.0:
				panel.spots.append([_on_screen(at * (work.piece.at_share((i + 0.5) / n) + Vector3(0, 0.03, 0))), work.piece.share(i)])
		if work.held or _nudged:
			panel.aim = _on_screen(at * work.piece.at_share(work.aim))
			panel.lift = work.lift


## The stroke of the shader: up until 0.55, down at 0.7.
func _lift() -> float:
	return work.lift * clampf(work.falling / Smithing.FALLS, 0.0, 1.0) if work.falling > 0.0 else work.lift


func pose() -> float:
	if _choosing:
		return 0.0
	match work.stage:
		Smithing.Stage.FIRE:
			return ForgeWork.PUMP + work.pull * 0.998
		Smithing.Stage.ANVIL:
			return ForgeWork.STRIKE + 0.55 * _lift_time(_lift())
		Smithing.Stage.WATER:
			return ForgeWork.HOLD + 0.35
		Smithing.Stage.WHEEL:
			return SawWork.GRIND + fposmod(_mode._time / 1.1, 1.0) * 0.998 if work.touches >= 0.0 else SawWork.GRIND + 0.25
	return ForgeWork.PROUD + _proud()


## The time at which a smoothstep is so far.
static func _lift_time(y: float) -> float:
	return 0.5 - sin(asin(1.0 - 2.0 * clampf(y, 0.0, 1.0)) / 3.0)


func show_carried(body: Transform3D) -> void:
	view.carry(_mode.sim.governor.smith.kind if building == null else -1, body * Transform3D(Basis(Vector3.RIGHT, 0.25), CitizensView.LOAD * 1.04 + Vector3(0, 0.06, 0.06)))


func offer() -> void:
	var c := _mode.controls
	if _choosing:
		c.offer("")
		c.step_word("")
		return
	var hammer := UiTheme.symbol("hammer")
	match work.stage:
		Smithing.Stage.FIRE:
			c.offer("Dmuchaj!", UiTheme.symbol("bellows"), false, true)
			var ready := work.heat >= work.wanted().x
			c.step_word("Do wody" if work.shaped() else "Na kowadło", ready)
			c.task("Żelazo ma być wiśniowe, nie jaśniejsze. Potem do wody!" if work.shaped() else "Dmuchaj równo, gdy miech się napełni. Czekaj na złotą ramkę." if not ready else "Dobry kolor! Na kowadło, zanim zacznie iskrzyć.")
		Smithing.Stage.ANVIL:
			c.offer("" if work.shaped() else "Kuj!", hammer, false, true)
			var water := work.shaped() and work.heat >= Smithing.HARD.x - 30.0
			c.step_word("Do wody" if water else "Do ognia", water or work.softness() < 0.25)
			if work.shaped():
				c.task("Kształt gotowy. Do wody, gdy kolor jest w złotej ramce.")
			elif work.softness() < 0.1:
				c.task("Wystygło. Włóż je z powrotem do ognia.")
			else:
				c.task("%s. Stukaj w kropki, przytrzymaj: mocniejszy cios." % ForgedPiece.PARTS[work.piece.kind][work.piece.part])
		Smithing.Stage.WATER:
			c.offer("")
			c.step_word("")
			c.task("")
		Smithing.Stage.WHEEL:
			c.offer("Szlifuj", UiTheme.symbol("grindstone"), false, true)
			c.step_word("Gotowe", work.piece.shine() > 0.8)
			c.task("Przytrzymaj i przesuwaj żelazo po kamieniu. Połysk: %d%%" % roundi(work.piece.shine() * 100.0))
		Smithing.Stage.SHOWN:
			c.offer("Zabierz", hammer)
			c.step_word("")
			c.task("")
