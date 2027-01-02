class_name BakerWork
extends CraftWork
## The governor at the baker's table (StrollMode): pushes the dough about, waits until it has risen, lays ropes where the finger
## goes or cuts a loaf, strews something on it, bakes it from both sides and carries it away. The baker makes room meanwhile.
## Baking knows how dough behaves, LoafView and Bakery draw it, BakerPanel shows the rest; here they meet.

const TABLE := Vector3(-1.42, Bakery.TABLE, -1.56)
## Behind the table, as seen from the door.
const STANDS := Vector3(TABLE.x, TABLE.z - 0.56, 0.0)
const SHOWS := Vector3(0.1, -0.7, 0.0)
## Where the rest of the dough lies while ropes are made.
const REST := Vector2(-0.42, 0.02)
const LUMP := Vector2(0.14, 0.125)
## [eye, where it looks] of each Baking.Stage, in the building before it is turned; then how much narrower the view is.
const LOOKS: Array[Array] = [
	[TABLE + Vector3(0.1, 0.95, 1.3), TABLE + Vector3(0, 0.12, -0.08), -14.0],
	[TABLE + Vector3(0.1, 0.8, 1.35), TABLE + Vector3(0, 0.18, -0.05), -14.0],
	[TABLE + Vector3(0.0, 1.05, 0.85), TABLE + Vector3(0, 0.02, 0.0), -14.0],
	[TABLE + Vector3(0.0, 0.95, 0.72), TABLE + Vector3(0, 0.02, 0.0), -14.0],
	[Vector3(-0.3, 1.74, -0.92), Vector3(1.0, 1.06, -1.56), -14.0],
	[Vector3(-0.15, 1.75, 1.35), Vector3(0.1, 1.28, -0.5), -14.0]]
const WELL: Array[String] = ["Kaczki będą zachwycone. Ludzie też zjedzą!", "Chrupiące i pachnące. Kolejka już się ustawia.", "Piekarz pyta o przepis, a mewy krążą nad dachem!"]
const STEAMS := 3.5
## The fist is so far behind what the knife cuts.
const KNIFE := 0.15

var work := Baking.new()
var view := LoafView.new()
var panel := BakerPanel.new()
var _rest := LoafView.new()
var _knife := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _glow := OmniLight3D.new()
var _changed := true
var _finger := Vector2.INF
var _drawn := -1
var _points := 0
var _shown := 0.0
var _slid := 0.0
## Where the hands are on the table.
var _hand := Vector2.ZERO
var _side := 1
var _steam := MultiMesh.new()
var _steam_node := MultiMeshInstance3D.new()
var _arms: BakedLoaf
var _arms_of := -1


func _init(mode: StrollMode) -> void:
	_mode = mode
	work.told.connect(mode.controls.note)
	work.pushed.connect(func(good: bool) -> void:
		_mode._hear(&"dough_slap" if good else &"dough", 0.8)
		if work.pushes % 6 == 3:
			_mode.say_near(14.0, &"hail_bake"))
	work.floured.connect(func() -> void: _mode._hear(&"flour"))
	work.laid.connect(func(_stays: bool) -> void:
		_changed = true
		_mode._hear(&"dough", 0.8))
	work.turned_round.connect(func() -> void: _mode._hear(&"peel"))
	work.turned.connect(func() -> void: _mode.say_near(14.0, &"hail_bake"))
	work.done.connect(_done)
	panel.chosen.connect(_start)


func works_at() -> StringName:
	return GovernorLoaves.WORKS


func setup(world: Node3D, ui: CanvasLayer, wood: Material) -> void:
	for one: LoafView in [view, _rest] as Array[LoafView]:
		world.add_child(one)
		one.hide()
	var m := MeshBuilder.new()
	# along z, its point at the end
	m.box(Vector3(-0.011, -0.011, 0.0), Vector3(0.011, 0.011, 0.1), WorkshopModels.WOOD, true)
	m.box(Vector3(-0.004, -0.016, 0.1), Vector3(0.004, 0.014, 0.2), ForgedPiece.STEEL, true)
	m.box(Vector3(-0.003, -0.016, 0.2), Vector3(0.003, 0.002, 0.24), ForgedPiece.STEEL, true)
	_knife.mesh = m.build()
	_knife.material_override = wood
	world.add_child(_knife)
	_knife.hide()
	var cloud := BoxMesh.new()
	cloud.size = Vector3.ONE
	_steam.transform_format = MultiMesh.TRANSFORM_3D
	_steam.mesh = cloud
	_steam.instance_count = 7
	_steam_node.multimesh = _steam
	_steam_node.material_override = SmithView._bright(Color("#eef2f4"), 0.15, 0.22)
	_steam_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam_node.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	world.add_child(_steam_node)
	_steam_node.hide()
	_lamp.light_color = Color(1.0, 0.8, 0.55)
	_lamp.omni_range = 5.0
	_lamp.shadow_enabled = false
	world.add_child(_lamp)
	_lamp.hide()
	_glow.light_color = Color(1.0, 0.55, 0.2)
	_glow.omni_range = 1.5
	_glow.shadow_enabled = false
	world.add_child(_glow)
	_glow.hide()
	ui.add_child(panel)
	ui.move_child(panel, _mode.controls.get_index() + 1)
	panel.work = work


func carried() -> int:
	return _mode.sim.governor.baker.count


func title() -> String:
	return BakedLoaf.TITLES[maxi(_mode.sim.governor.baker.kind, 0)]


func half_done(b: Building) -> bool:
	return work.loaf != null and work.stage != Baking.Stage.SHOWN and Bakery.cold == b.id


func begin(b: Building) -> void:
	_arrive(b)
	Bakery.lent = b.id
	if _mode.citizens.buildings:
		_mode.citizens.buildings.open(b.id)
	_finger = Vector2.INF
	_changed = true
	_drawn = -1
	if half_done(b):
		_choosing = false
		panel.begin()
		return
	_choosing = true
	work.loaf = null
	panel.ask(_mode.sim.governor.baker.stock(b.id), _mode.sim.governor.baker.best)
	_mode.controls.task("")


func _start(kind: int) -> void:
	UiSound.tap()
	_choosing = false
	work.start(kind)
	Bakery.cold = building.id
	_changed = true
	_drawn = -1
	_slid = 0.0
	panel.begin()
	_mode.controls.note("Złap ciasto i odepchnij daleko. Potem z innej strony!")


func leave() -> void:
	if building == null:
		return
	work.let_go()
	if work.stage == Baking.Stage.SHOWN:
		work.loaf = null
	Bakery.lent = 0
	Bakery.peel = -1.0
	if _mode.citizens.buildings:
		_mode.citizens.buildings.open(0)
	view.hide()
	_rest.hide()
	_knife.hide()
	_steam_node.hide()
	_lamp.hide()
	_glow.hide()
	panel.close()
	_arms = null
	_depart()


# --- fingers and keys -------------------------------------------------------------------------------------------

func act() -> void:
	if _choosing:
		return
	match work.stage:
		Baking.Stage.KNEAD:
			work.flour()
		Baking.Stage.RISE:
			work.to_shape()
		Baking.Stage.SHAPE:
			if not work.loaf.strokes.is_empty():
				_mode._hear(&"dough", 0.6)
			work.undo()
			_changed = true
		Baking.Stage.OVEN:
			work.turn_round()
		Baking.Stage.SHOWN:
			_take()


func let_up() -> void:
	_finger = Vector2.INF
	work.let_go()


func finger(at: Vector2, how: int) -> void:
	if _choosing or work.loaf == null or work.stage not in [Baking.Stage.KNEAD, Baking.Stage.SHAPE, Baking.Stage.TOP]:
		return
	if how == 2:
		let_up()
	elif how == 0 and panel.covers(at):
		_finger = Vector2.INF
	elif how == 0 or _finger != Vector2.INF:
		var p := on_table(at)
		if how == 0 and (absf(p.x) > 0.55 or absf(p.y) > 0.4):
			return
		_finger = at
		work.hold(p)
		_changed = true


func nudge(by: int) -> void:
	if not _choosing and work.stage == Baking.Stage.TOP:
		work.what = wrapi(work.what + by, 0, LoafView.BITS.size())


## Where a finger on the screen is on the table: to the right and away, as BakedLoaf has it.
func on_table(at: Vector2) -> Vector2:
	var cam := _mode.rig.camera
	var p := at * cam.get_viewport().get_visible_rect().size / panel.size
	var from := cam.project_ray_origin(p)
	var way := cam.project_ray_normal(p)
	var table := _frame(TABLE, 0.0)
	var high := 0.07 if work.stage == Baking.Stage.KNEAD else BakedLoaf.THICK if work.loaf == null or work.loaf.kind != BakedLoaf.LOAF else BakedLoaf.HIGH * 0.9
	var d := (table.origin.y + high - from.y) / minf(way.y, -0.05)
	var hit := table.affine_inverse() * (from + way * d)
	return Vector2(hit.x, -hit.z)


## And where a place on the table is on the screen.
func on_screen(p: Vector2, high: float) -> Vector2:
	var cam := _mode.rig.camera
	return cam.unproject_position(_frame(TABLE, 0.0) * Vector3(p.x, high, -p.y)) * panel.size / cam.get_viewport().get_visible_rect().size


func next() -> void:
	if _choosing:
		return
	match work.stage:
		Baking.Stage.KNEAD:
			work.to_rise()
		Baking.Stage.SHAPE:
			work.to_top()
		Baking.Stage.TOP:
			_slid = 0.0
			work.to_oven()
			_mode._hear(&"peel")
		Baking.Stage.OVEN:
			work.take_out()
	_changed = true


func _take() -> void:
	var has := carried() > 0
	leave()
	_mode.controls.note("Zanieś do składu, póki ciepłe. I nie podjadaj po drodze!" if has else "Wypiek zostaje w piekarni, a wprawa w rękach.")


func _done() -> void:
	var s := _mode.sim
	var all := work.all_marks()
	var practice := s.governor.baker.stock(building.id) <= 0
	s.submit(GovernorLoavesCommand.new(building.id, work.loaf.kind, all, work.loaf.to_dict()))
	_shown = 0.0
	_changed = true
	var good := GovernorForge.grade(all)
	panel.tell(BakedLoaf.TITLES[work.loaf.kind], all, work.marks(), WELL[good] + (" (Mąki nie było, więc tylko dla wprawy.)" if practice else ""))
	_mode._hear(&"peel")
	_mode._hear(&"done")
	if good == 2:
		_mode._hear(&"cheer", 0.5)
	_mode.say_near(16.0, &"hail_baked")


func store() -> String:
	var n := carried()
	_mode.sim.submit(GovernorLoavesCommand.new())
	return "%s +%d. %s" % [_mode.goods[GovernorLoaves.GOOD].display_name.to_lower(), n, "Mistrzowska robota liczy się za dwie!" if n > 1 else "Dziękujemy!"]


# --- every frame ------------------------------------------------------------------------------------------------

func stage() -> int:
	return Baking.Stage.KNEAD if _choosing else work.stage


func step(delta: float) -> void:
	if building == null:
		return
	if not _mode.sim.buildings.buildings.has(building.id):
		leave()
		return
	if not _choosing:
		work.step(delta)
		if work.stage == Baking.Stage.SHOWN:
			_shown += delta
		elif work.stage == Baking.Stage.OVEN:
			_slid = minf(_slid + delta / Baking.SLIDES, 1.0)
	var to := work.at if work.held else Vector2(0.0, 0.0)
	_hand = _hand.lerp(to, 1.0 - exp(-delta * 16.0))
	if absf(_hand.x) > 0.05:
		# his right hand is on the left of the one who looks at him
		_side = 1 if _hand.x > 0.0 else -1
	Bakery.peel = _reach() if stage() == Baking.Stage.OVEN else -1.0
	_stand()
	var look: Array = LOOKS[stage()]
	_lamp.position = _watch(look[0], look[1], look[2], 0.0, delta)
	var night := PortLifeView.night_of(_mode.sim)
	# by day too: under a roof the sky alone makes dough look grey
	_lamp.show()
	_lamp.light_energy = lerpf(0.55, 0.3 if stage() == Baking.Stage.OVEN else 0.9, night)
	var opened: OpenedBuilding = _mode.citizens.buildings._opened.get(building.id) if _mode.citizens.buildings else null
	if opened:
		# it hangs right before the oven: bread would look white in the evening
		opened.dim = lerpf(1.0, 0.25, night) if stage() == Baking.Stage.OVEN else 1.0
	_glow.visible = stage() == Baking.Stage.OVEN
	_glow.position = _frame(Vector3(1.28, 1.24, -1.55), 0.0).origin
	_glow.light_energy = lerpf(0.8, 0.4, night) + 0.12 * sin(_mode._time * 9.0) + 0.08 * sin(_mode._time * 23.0)
	_show()


## With the shovel into the oven and back without the dough; in again to turn it.
func _reach() -> float:
	if _slid < 1.0:
		return sin(_slid * PI)
	return sin(work.spin * PI)


func _stand() -> void:
	var w := _mode.walker
	# a step to the side with the dough
	var t := _frame(Vector3(STANDS.x, BuildingModels.FLOOR_Y, STANDS.y), STANDS.z).translated_local(Vector3(_hand.x * 0.5 if stage() == Baking.Stage.KNEAD else 0.0, 0, 0))
	match stage():
		Baking.Stage.OVEN:
			t = _frame(Bakery.OVEN_AT + Vector3(-Bakery.back(Bakery.peel), BuildingModels.FLOOR_Y, 0), 90.0)
		Baking.Stage.SHOWN:
			t = _frame(Vector3(SHOWS.x, BuildingModels.FLOOR_Y, SHOWS.y), SHOWS.z)
	w.at = Vector2(t.origin.x, t.origin.z)
	w.height = t.origin.y
	w.yaw = atan2(t.basis.z.x, t.basis.z.z)
	w.speed = 0.0


func _body() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _mode.walker.yaw), Vector3(_mode.walker.at.x, _mode.walker.height, _mode.walker.at.y))


## Between both hands, leaning back so that everybody can see its top.
static func in_arms(body: Transform3D, turn := 0.0) -> Transform3D:
	return body * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.95), Vector3(0, PersonPose.AROUND_HIGH * 1.04, PersonPose.AHEAD * 1.04 - 0.02))


static func wide_of(loaf: BakedLoaf) -> float:
	var far := BakedLoaf.ROUND
	if loaf.kind != BakedLoaf.LOAF:
		far = 0.05
		for s: PackedVector2Array in loaf.strokes:
			for p: Vector2 in s:
				if absf(p.y) < 0.09:
					far = maxf(far, absf(p.x) + BakedLoaf.THICK)
	return minf((far + 0.02) / 1.04, 0.235)


func _show() -> void:
	_knife.hide()
	_rest.hide()
	_steam_node.hide()
	panel.goals.clear()
	panel.stage = -1 if _choosing or work.loaf == null else work.stage
	if _choosing or work.loaf == null:
		view.hide()
		return
	view.show()
	var fresh := _drawn != work.stage
	_drawn = work.stage
	var loaf := work.loaf
	var table := _frame(TABLE, 0.0)
	match work.stage:
		Baking.Stage.KNEAD:
			view.transform = table
			view.state(Vector2.ZERO, 0.0, 0.1 + 0.5 * maxf(0.3 - work.sticks, 0.0) + 0.3 * work.dry)
			view.lump(LUMP.x, LUMP.y, 1.0 - work.smooth, work.pull, 0.12 if work.held else 0.0)
		Baking.Stage.RISE:
			var k := sqrt(work.size)
			view.transform = table
			view.state(Vector2.ZERO, 0.0, 0.25)
			view.lump(LUMP.x * k, LUMP.y * k * (1.0 + 0.02 * sin(_mode._time * 3.0)) * (1.0 if work.size < 2.3 else 0.85), 0.15 * (1.0 - work.smooth), Vector2.ZERO)
		Baking.Stage.SHAPE, Baking.Stage.TOP:
			view.transform = table
			if fresh:
				view.still()
				view.state(Vector2.ZERO, 0.0, 0.2)
			if _changed or fresh:
				view.shape(loaf)
			view.strew(loaf)
			if work.stage == Baking.Stage.SHAPE:
				_ropes_to_come(table)
		Baking.Stage.OVEN:
			if fresh or _changed:
				view.still()
				view.shape(loaf)
				_points = -1
			# it stays inside when the shovel comes back
			var r := Bakery.peel if _slid < 0.5 else 1.0
			view.transform = _frame_of(Bakery.shovel_at(Bakery.back(r), r) * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.012, 1.0)))
			view.transform.basis = view.transform.basis * Basis(Vector3.UP, (PI if work.swapped else 0.0) + PI * (smoothstep(0.0, 1.0, work.spin) - 1.0))
			view.state(loaf.brown, 0.8 + 0.2 * sin(_mode._time * 7.0), 0.15)
			var swell := LoafView.swells(loaf.brown)
			if roundi(swell * 2000.0) != _points:
				_points = roundi(swell * 2000.0)
				view.strew(loaf, swell)
		Baking.Stage.SHOWN:
			if fresh or _changed:
				view.finished(loaf)
			view.transform = in_arms(_body(), 0.25 * sin(_shown * 0.8))
			_steams()
	_changed = false


## Never mirrored, although the place is.
func _frame_of(t: Transform3D) -> Transform3D:
	var placed := BuildingModels.within(building, t)
	return Transform3D(BuildingModels.place(building).basis * (Basis(Vector3.UP, PI) if building.flip else Basis.IDENTITY) * t.basis, placed.origin)


func _ropes_to_come(table: Transform3D) -> void:
	var loaf := work.loaf
	if loaf.kind == BakedLoaf.LOAF:
		if work.held:
			var tip := table * Vector3(_hand.x, loaf.surface(_hand) + 0.005, -_hand.y)
			# from the fist, which is behind it
			var from := tip + table.basis * Vector3(0.05 * _side, 0.13, -KNIFE)
			var way := (tip - from).normalized()
			_knife.show()
			_knife.transform = Transform3D(Basis.looking_at(way, Vector3.UP, true), tip - way * 0.23)
	else:
		var left := 1.0 - loaf.laid() / maxf(BakedLoaf.DOUGH if loaf.kind == BakedLoaf.OWN else _needs(loaf.kind), 0.1)
		if left > 0.03:
			_rest.show()
			_rest.transform = table.translated_local(Vector3(REST.x, 0, -REST.y))
			_rest.state(Vector2.ZERO, 0.0, 0.25)
			_rest.lump(0.12 * pow(left, 0.4), 0.1 * pow(left, 0.4), 0.1, Vector2.ZERO)
	var all := BakedLoaf.goals(loaf.kind)
	for i: int in all.size():
		if i in loaf.meant:
			continue
		var line := PackedVector2Array()
		for p: Vector2 in all[i]:
			line.append(on_screen(p, loaf.surface(p) + 0.01 if loaf.kind == BakedLoaf.LOAF else BakedLoaf.THICK))
		panel.goals.append(line)
		if loaf.kind == BakedLoaf.BRAID:
			break  # one after the other, or nobody knows which is which


static func _needs(kind: int) -> float:
	var sum := 0.0
	for g: PackedVector2Array in BakedLoaf.goals(kind):
		sum += BakedLoaf.length(g)
	return sum


func _steams() -> void:
	var much := 1.0 - smoothstep(STEAMS * 0.5, STEAMS * 2.0, _shown)
	_steam_node.visible = much > 0.02
	_steam_node.position = view.position
	for i: int in _steam.instance_count:
		var t := fposmod(_shown * 0.45 + i * 0.143, 1.0)
		var s := (0.02 + 0.06 * t) * (1.0 - t) * 1.6 * much
		_steam.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i + t * 2.0).scaled(Vector3.ONE * maxf(s, 0.001)), Vector3(0.12 * sin(i * 2.3) + 0.03 * sin(t * 6.0 + i), 0.08 + 0.45 * t, 0.06 * cos(i * 1.7))))


func pose() -> float:
	match stage():
		Baking.Stage.OVEN:
			return 28.0 + 0.9 * Bakery.peel
		Baking.Stage.SHOWN:
			return PersonPose.around(PersonPose.AROUND_STANDS, PersonPose.high(PersonPose.AROUND_HIGH), wide_of(work.loaf))
		Baking.Stage.KNEAD, Baking.Stage.RISE:
			var far := (STANDS.y - TABLE.z) * -1.0 - _hand.y
			return PersonPose.over(0, far / 1.04, 0.11 if stage() == Baking.Stage.KNEAD else 0.22)
	if not work.held:
		return PersonPose.over(0, 0.36, 0.23)
	var cuts := KNIFE - 0.02 if work.stage == Baking.Stage.SHAPE and work.loaf.kind == BakedLoaf.LOAF else 0.0
	return PersonPose.over(_side, (TABLE.z - STANDS.y - _hand.y - cuts) / 1.04, _hand.x / 1.04)


func show_carried(body: Transform3D) -> void:
	if building:
		return
	var has := _mode.sim.governor.baker
	if has.count <= 0:
		if _arms:
			_arms = null
			_mode.figure.around = 0.0
		view.hide()
		return
	if _arms == null or _arms_of != has.made:
		_arms_of = has.made
		_arms = BakedLoaf.from_dict(has.look)
		view.finished(_arms)
		_mode.figure.around = wide_of(_arms)
	view.show()
	view.transform = in_arms(body)


func offer() -> void:
	var c := _mode.controls
	if _choosing:
		c.offer("")
		c.step_word("")
		return
	match work.stage:
		Baking.Stage.KNEAD:
			c.offer("Podsyp", UiTheme.icon("good_flour"), work.sticks >= Baking.STICKY - 0.05, true)
			c.step_word("Odstaw" if work.smooth >= Baking.SMOOTH else "", work.smooth > 0.95)
			c.task("Gładkie jak jedwab! Odstaw do wyrośnięcia." if work.smooth > 0.95 else "Złap ciasto, odepchnij daleko i puść. Za każdym razem z innej strony.")
		Baking.Stage.RISE:
			var right := work.size >= Baking.RIGHT.x and work.size <= Baking.RIGHT.y
			c.offer("Już!", UiTheme.symbol("wheat"), right, true)
			c.step_word("")
			c.task("Teraz!" if right else "Rośnie… Poczekaj na złotą ramkę.")
		Baking.Stage.SHAPE:
			c.offer("Cofnij" if not work.loaf.strokes.is_empty() else "", UiTheme.symbol("wave"), false, true)
			c.step_word("Posyp" if work.loaf.complete() else "", true)
			c.task("Nacięcia: %d z %d" % [work.loaf.strokes.size(), BakedLoaf.goals(0).size()] if work.loaf.kind == BakedLoaf.LOAF else \
					"Układaj, co chcesz. Ciasta zostało na %d cm." % roundi((BakedLoaf.DOUGH - work.loaf.laid()) * 100.0) if work.loaf.kind == BakedLoaf.OWN else \
					"Zacznij w kółku i prowadź palcem po złotej linii." if not work.loaf.complete() else "Jak z obrazka! Teraz posypka.")
		Baking.Stage.TOP:
			c.offer("")
			c.step_word("Do pieca", not work.loaf.strewn.is_empty())
			c.task("Przytrzymaj palec nad ciastem i posyp.")
		Baking.Stage.OVEN:
			var b := work.loaf.brown
			var ready := minf(b.x, b.y) >= Baking.GOLDEN.x
			c.offer("Obróć", UiTheme.symbol("wave"), absf(b.x - b.y) > 0.3 and maxf(b.x, b.y) > 0.5, true)
			c.step_word("Wyjmij" if work.baked > Baking.SLIDES + 1.0 else "", ready)
			c.task("Złociste z obu stron. Wyjmuj!" if ready else "Niech obie strony będą złociste. Obróć, gdy jedna ucieka drugiej.")
		Baking.Stage.SHOWN:
			c.offer("Zabierz", UiTheme.symbol("crate"))
			c.step_word("")
			c.task("")
