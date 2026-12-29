class_name SiteScreen
extends Control
## Choosing where to settle: the map of the coast on the captain's table, with a pin at each of its five sites. The coast is
## the one the seed gives (CoastChart); the card shows the true land of the chosen place and what it has. A gull keeps
## the player company. Everything that belongs to the picture lies on _stage, in pixels of the concept picture.

signal chosen(world_seed: int, land: StringName)
signal back_pressed

const PICTURE := Vector2(2576, 1449)
## The picture has more wood on both sides.
const SIDE := 340.0
## Corners of the free paper: top left, top right, bottom right, bottom left.
const SHEET: Array[Vector2] = [Vector2(198, 291), Vector2(1675, 180), Vector2(1996, 1274), Vector2(206, 1414)]
const SHEET_SIZE := Vector2(1630, 1140)
const CARD_PICTURE := Rect2(1986, 420, 480, 296)
const ROWS: Array[Rect2] = [Rect2(2090, 740, 354, 58), Rect2(2090, 820, 354, 58), Rect2(2090, 899, 354, 58), Rect2(2090, 979, 354, 58), Rect2(2090, 1059, 354, 58)]
const BUTTONS := Rect2(2000, 1136, 458, 208)
const LANTERN := Vector2(1590, 205)
## Height of a drawn thing on the table (pixels of the picture).
const TALL: Dictionary[StringName, float] = {&"mountain": 76.0, &"leafy": 25.0, &"conifer": 28.0, &"rock": 26.0, &"camp": 62.0}
const PARTS: Dictionary[StringName, Array] = {&"mountain": ["mountain_a", "mountain_b", "mountain_c"], &"leafy": ["leafy_a", "leafy_b", "leafy_c"],
	&"conifer": ["conifer_a", "conifer_b"], &"rock": ["rock"], &"camp": ["camp"]}
const KINDS: Array[String] = ["kraina zwyczajna", "kraina kamienista", "pojezierze", "kraina wysp", "puszcza"]
const NAMES: Array[Array] = [
	["Zielona Zatoka", "Łagodny Brzeg", "Zatoka Koniczyny", "Słoneczny Brzeg", "Zatoka Skowronków"],
	["Kamienny Próg", "Zatoka Siwych Skał", "Twardy Brzeg", "Zatoka Jaszczurek", "Skalisty Brzeg"],
	["Żabi Brzeg", "Zatoka Stu Oczek", "Srebrne Wody", "Zatoka Ważek", "Brzeg Czapli"],
	["Zatoka Okruszków", "Mewi Brzeg", "Rozsypany Brzeg", "Zatoka Fok", "Zatoka Kamyków"],
	["Szumiący Brzeg", "Zatoka Dębów", "Brzeg Dzięciołów", "Cienista Zatoka", "Mszysty Brzeg"],
]

var world_seed := 1
var region_size := 128
## The chosen site, 0..4 from west to east.
var site := 0
var gull: CabinGull

var _stage: Control
var _chart: TextureRect
var _things: Control
var _glow: TextureRect
var _picture: TextureRect
var _details: Control
var _region: CoastChart
## The part of the region the card shows, in metres.
var _window := Rect2()
var _pins: Array[Button] = []
var _texts: Array[Label] = []
var _kind: Label
var _gifts: PanelContainer
var _buttons: VBoxContainer
var _drawing: Label
var _coast: CoastChart
var _places: Array[Vector2] = []
var _to_table: Array[float] = []
var _task := -1
var _wanted := Vector3i(-1, -1, -1)
var _running := Vector3i(-1, -1, -1)
var _shown := Vector3i(-1, -1, -1)
var _new_coast: CoastChart
var _new_places: Array[Vector2] = []
var _new_region: CoastChart
var _new_facts: Dictionary[StringName, float] = {}
var _time := 0.0
static var _grain: ImageTexture
var _textures: Dictionary[String, Texture2D] = {}


## Before it is added to the screen.
func show_coast(p_seed: int, p_size: int, land: StringName) -> void:
	world_seed = maxi(p_seed, 1)
	region_size = p_size
	site = CoastSites.site_with(world_seed, land)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_to_table = _projection(SHEET)
	var dark := ColorRect.new()
	dark.color = Color("#1d110b")
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = PICTURE
	add_child(_stage)
	var cabin := load("res://assets/ui/map/cabin.jpg") as Texture2D
	var wide := Rect2(-SIDE, 0, PICTURE.x + 2.0 * SIDE, PICTURE.y)
	_lay(cabin, wide)
	_chart = _lay(_white(), Rect2(Vector2.ZERO, PICTURE))
	_chart.material = _ink(PICTURE, SHEET_SIZE, CoastChart.COAST.size.x / SHEET_SIZE.x)
	(_chart.material as ShaderMaterial).set_shader_parameter("to_map", _inverse(_to_table))
	(_chart.material as ShaderMaterial).set_shader_parameter("known", CoastChart.KNOWN)
	_chart.visible = false
	_things = Control.new()
	_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_things.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_things.size = PICTURE
	_things.draw.connect(_draw_things)
	_stage.add_child(_things)
	var top := _lay(cabin, wide)
	var hole := ShaderMaterial.new()
	hole.shader = load("res://assets/shaders/table_top.gdshader")
	hole.set_shader_parameter("paper", load("res://assets/ui/map/paper.png"))
	hole.set_shader_parameter("from_at", Vector2(SIDE / wide.size.x, 0.0))
	hole.set_shader_parameter("part", Vector2(PICTURE.x / wide.size.x, 1.0))
	top.material = hole
	_glow = _lay(_light(), Rect2(LANTERN - Vector2.ONE * 330.0, Vector2.ONE * 660.0))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_picture = _lay(_white(), CARD_PICTURE)
	_picture.visible = false
	gull = CabinGull.new()
	gull.size = PICTURE
	_stage.add_child(gull)
	_build_card()
	_build_pins()
	resized.connect(_place)
	_place()
	pick(site)


func _build_card() -> void:
	_details = Control.new()
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.clip_contents = true
	_details.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_details.position = CARD_PICTURE.position
	_details.size = CARD_PICTURE.size
	_details.draw.connect(_draw_details)
	_stage.add_child(_details)
	_kind = UiTheme.title("", 21)
	_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kind)
	_gifts = PanelContainer.new()
	_gifts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := StyleBoxFlat.new()
	band.bg_color = Color("#f3e6c8e0")
	band.border_color = Color(UiTheme.OUTLINE, 0.6)
	band.border_width_top = 2
	_gifts.add_theme_stylebox_override("panel", band)
	_gifts.add_child(GiftRow.new(24.0))
	add_child(_gifts)
	for i: int in ROWS.size():
		var l := UiTheme.ink("", 17)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_texts.append(l)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	add_child(_buttons)
	var settle := UiStyle.button("Tu osiądziemy!", Vector2(0, 54), 22)
	for state: String in ["normal", "hover"]:
		settle.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(10, 4)))
	settle.pressed.connect(func() -> void: chosen.emit(world_seed, land()))
	_buttons.add_child(settle)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_buttons.add_child(row)
	var back := UiStyle.button("Wróć", Vector2(78, 44), 17)
	back.pressed.connect(back_pressed.emit)
	row.add_child(back)
	var other := UiStyle.button("Inny brzeg", Vector2(0, 44), 17)
	other.tooltip_text = "Losuje nowe ziarno mapy"
	other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	other.pressed.connect(func() -> void: another_coast(randi_range(1, GameSetup.MAX_SEED)))
	row.add_child(other)
	_drawing = UiTheme.title("Kartograf macza pióro…", 26)
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drawing)


func _build_pins() -> void:
	for i: int in CoastChart.SITES:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(84, 84)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void:
			UiSound.tap()
			if i != site:
				gull.come_closer()
			pick(i))
		b.visible = false
		add_child(b)
		_pins.append(b)


func land() -> StringName:
	return GameSetup.LANDS[CoastSites.land_of(world_seed, site)]


func name_of(which: int) -> String:
	return bay_name(world_seed, which)


## What the mapmakers call a place on the coast.
static func bay_name(coast_seed: int, which: int) -> String:
	var kind := CoastSites.land_of(coast_seed, which)
	return NAMES[kind][floori(RegionGenerator.hash01(coast_seed + 63, which, kind) * NAMES[kind].size())]


func pick(which: int) -> void:
	site = clampi(which, 0, CoastChart.SITES - 1)
	_wanted = Vector3i(world_seed, site, region_size)
	_kind.text = KINDS[CoastSites.land_of(world_seed, site)]
	(_gifts.get_child(0) as GiftRow).show_land(land(), LandGifts.fertile_at(world_seed, site))
	_things.queue_redraw()


func another_coast(p_seed: int) -> void:
	var kept := land()
	world_seed = p_seed
	pick(CoastSites.site_with(world_seed, kept))


## Is everything drawn?
func is_current() -> bool:
	return _task < 0 and _shown == _wanted


func _process(delta: float) -> void:
	_time += delta
	_glow.modulate = Color(1.0, 0.72, 0.36) * (0.17 + 0.02 * sin(_time * 7.3) * sin(_time * 3.1) + 0.015 * sin(_time * 11.7))
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_take()
	if _task < 0 and _wanted != _shown:
		_running = _wanted
		_task = WorkerThreadPool.add_task(_work.bind(_running, _coast == null or _running.x != _shown.x))
	var other := _shown.x != _wanted.x
	_drawing.visible = other
	_chart.modulate.a = 1.0
	_things.modulate.a = 0.35 if other else 1.0
	_picture.modulate.a = 0.45 if _shown != _wanted else 1.0
	_details.modulate.a = _picture.modulate.a
	for l: Label in _texts:
		l.modulate.a = _picture.modulate.a


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## On a worker thread.
func _work(what: Vector3i, whole: bool) -> void:
	if whole:
		_new_coast = CoastChart.coast(what.x)
		_new_places.clear()
		for i: int in CoastChart.SITES:
			_new_places.append(CoastChart.place_of(what.x, i))
	_new_region = CoastChart.region(what.x, what.y, what.z)
	_new_facts = CoastChart.facts(_new_region, what.x, what.y, what.z)


func _take() -> void:
	_shown = _running
	if _new_coast:
		_coast = _new_coast
		_new_coast = null
		_places = _new_places.duplicate()
		(_chart.material as ShaderMaterial).set_shader_parameter("field", numbers(_coast.field))
		_chart.visible = true
		_things.queue_redraw()
	# the part of the region with the camp and the sea in it
	var m := _ink(CARD_PICTURE.size, CARD_PICTURE.size, region_size / CARD_PICTURE.size.x)
	var part := CARD_PICTURE.size.y / CARD_PICTURE.size.x
	var low := minf(CoastShape.COAST_AT + 0.19, 1.0)
	var image := _new_region.field
	var from := Vector2i(0, roundi((low - part) * image.get_height()))
	image = image.get_region(Rect2i(from, Vector2i(image.get_width(), roundi(part * image.get_height()))))
	_region = _new_region
	_window = Rect2(_region.rect.position + Vector2(from) * _region.step, Vector2(image.get_size()) * _region.step)
	_details.queue_redraw()
	m.set_shader_parameter("field", numbers(image))
	m.set_shader_parameter("known", 99999.0)
	m.set_shader_parameter("top_fade", 0.2)
	_picture.material = m
	_picture.visible = true
	_write(_new_facts)
	_place()


func _write(facts: Dictionary[StringName, float]) -> void:
	var wood := facts[&"wood"]
	var fields := facts[&"fields"]
	_texts[0].text = "las, las i jeszcze las" if wood > 0.5 else "dużo lasu" if wood > 0.4 else "sporo lasu" if wood > 0.31 else "lasu w sam raz"
	var rocks := roundi(facts[&"rocks"])
	_texts[1].text = "jedna duża skała" if rocks == 1 else counted(rocks, "", "duże skały", "dużych skał")
	var lakes := roundi(facts[&"lakes"])
	if facts[&"river"] < 0.5:
		_texts[2].text = "bez rzeki, samo morze" if lakes == 0 else "bez rzeki, " + counted(lakes, "jezioro", "jeziora", "jezior")
	else:
		_texts[2].text = "morze i rzeka" if lakes == 0 else "morze, rzeka, jezioro" if lakes == 1 else "rzeka i " + counted(lakes, "", "jeziora", "jezior")
	_texts[3].text = "szerokie łąki na pola" if fields > 0.47 else "sporo miejsca na pola" if fields > 0.38 else "trochę miejsca na pola" if fields > 0.27 else "pola między drzewami"
	var bays := roundi(facts[&"bays"])
	var islands := roundi(facts[&"islands"])
	_texts[4].text = counted(bays, "zatoka", "zatoki", "zatok") + ("" if islands == 0 else ", " + counted(islands, "wyspa", "wyspy", "wysp"))


static func counted(n: int, one: String, few: String, many: String) -> String:
	var ones := n % 10
	var form := one if n == 1 else few if ones >= 2 and ones <= 4 and (n % 100 < 10 or n % 100 > 20) else many
	return "%d %s" % [n, form]


# --- the picture ---

func _lay(texture: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = rect.position
	t.size = rect.size
	_stage.add_child(t)
	return t


func _place() -> void:
	# as high as the screen; on wide ones a little is cut off above and below, on narrow ones all of it is shown
	var k := minf(maxf(size.y / PICTURE.y, minf(size.x / 2900.0, size.y / PICTURE.y * 1.08)), size.x / 2540.0)
	_stage.scale = Vector2(k, k)
	var spare := size - PICTURE * k
	_stage.position = Vector2(spare.x * 0.5, spare.y * (0.35 if spare.y < 0.0 else 0.5))
	_put(_kind, Rect2(CARD_PICTURE.position + Vector2(0, 4), Vector2(CARD_PICTURE.size.x, 50)))
	_put(_gifts, Rect2(CARD_PICTURE.position + Vector2(0, CARD_PICTURE.size.y - 72.0), Vector2(CARD_PICTURE.size.x, 72.0)))
	for i: int in ROWS.size():
		_put(_texts[i], ROWS[i])
	_put(_buttons, BUTTONS)
	_drawing.position = _on_screen(Vector2(860, 760))
	for i: int in _pins.size():
		_pins[i].visible = i < _places.size()
		if i < _places.size():
			_pins[i].position = _on_screen(_on_table(_places[i])) - Vector2(42, 58)


func _put(c: Control, rect: Rect2) -> void:
	c.position = _on_screen(rect.position)
	c.size = rect.size * _stage.scale


func _on_screen(at: Vector2) -> Vector2:
	return _stage.position + at * _stage.scale


## A place on the coast -> pixels of the picture.
func _on_table(place: Vector2) -> Vector2:
	var u := (place - CoastChart.COAST.position) / CoastChart.COAST.size
	var h := _to_table
	return Vector2(h[0] * u.x + h[1] * u.y + h[2], h[3] * u.x + h[4] * u.y + h[5]) / (h[6] * u.x + h[7] * u.y + 1.0)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if gull.gull_rect().has_point((click.position - _stage.position) / _stage.scale):
			gull.shoo()
			accept_event()


func _draw_things() -> void:
	if _coast == null:
		return
	for s: Array in _coast.stamps:
		var kind: StringName = s[0]
		var parts := PARTS[kind]
		_stamp(parts[mini(int(s[2]), parts.size() - 1)], _on_table(s[1]), TALL[kind] * float(s[3]), Color(1, 1, 1, 0.94))
	# the sea has its own inhabitants, wherever there is room for them
	var taken: Array[Vector2] = []
	var names := _places.map(func(p: Vector2) -> Vector2: return p + Vector2(0, 430))
	for guest: Array in [["rose", 190.0, 750.0, [Vector2(0.17, 0.84), Vector2(0.3, 0.86), Vector2(0.5, 0.86), Vector2(0.86, 0.82)]],
			["serpent", 104.0, 480.0, [Vector2(0.8, 0.84), Vector2(0.66, 0.87), Vector2(0.45, 0.88), Vector2(0.3, 0.86)]],
			["whale", 78.0, 330.0, [Vector2(0.52, 0.9), Vector2(0.36, 0.9), Vector2(0.64, 0.86), Vector2(0.72, 0.93), Vector2(0.86, 0.9), Vector2(0.2, 0.8), Vector2(0.27, 0.94)]],
			["cog", 96.0, 300.0, [Vector2(0.4, 0.78), Vector2(0.6, 0.76), Vector2(0.7, 0.72), Vector2(0.28, 0.74), Vector2(0.5, 0.7), Vector2(0.8, 0.8), Vector2(0.62, 0.93), Vector2(0.84, 0.92), Vector2(0.4, 0.93)]]]:
		for spot: Vector2 in guest[3]:
			var place := CoastChart.COAST.position + spot * CoastChart.COAST.size
			if _open_sea(place, guest[2]) and taken.all(func(p: Vector2) -> bool: return p.distance_to(place) > 1250.0) \
					and names.all(func(p: Vector2) -> bool: return absf(p.x - place.x) > 1100.0 or place.y - p.y > 330.0 + float(guest[1]) * 5.0):
				taken.append(place)
				_stamp(guest[0], _on_table(place), guest[1], Color(1, 1, 1, 0.92))
				break
	_stamp("puff", _on_table(CoastChart.COAST.position + Vector2(0.44, 0.17) * CoastChart.COAST.size), 120.0, Color(1, 1, 1, 0.55))
	_stamp("paws", _on_table(CoastChart.COAST.position + Vector2(0.68, 0.24) * CoastChart.COAST.size), 88.0, Color(1, 1, 1, 0.5))
	for i: int in _places.size():
		_draw_pin(i)


func _draw_details() -> void:
	if _region == null:
		return
	for s: Array in _region.stamps:
		var at := (Vector2(s[1]) - _window.position) / _window.size * CARD_PICTURE.size
		# towards the north it fades like the paint
		var clear := smoothstep(CARD_PICTURE.size.y * 0.16, CARD_PICTURE.size.y * 0.36, at.y)
		if clear > 0.0 and at.y < CARD_PICTURE.size.y + 40.0:
			var parts := PARTS[StringName(s[0])]
			_stamp(parts[mini(int(s[2]), parts.size() - 1)], at, TALL[StringName(s[0])] * float(s[3]), Color(1, 1, 1, clear), _details)


func _draw_pin(i: int) -> void:
	var at := _on_table(_places[i])
	var font := UiTheme.title_font
	var text := name_of(i)
	if i != site:
		_stamp("pin", at + Vector2(12, 0), 64.0, Color.WHITE)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var from := at + Vector2(-wide * 0.5, 66)
		from.x = maxf(from.x, 222.0)
		_things.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 9, Color("#f3e6c8d8"))
		_things.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UiTheme.INK)
		_draw_gifts(i, from + Vector2(wide * 0.5, 14))
		return
	var gold := Color("#c8962e")
	var half := Vector2(86, 80)
	for r: float in [150.0, 115.0, 85.0]:
		_things.draw_circle(at, r, Color(1.0, 0.86, 0.45, 0.10))
	_things.draw_rect(Rect2(at - half, half * 2.0), UiTheme.OUTLINE, false, 9.0)
	_things.draw_rect(Rect2(at - half, half * 2.0), gold, false, 5.0)
	_things.draw_rect(Rect2(at - half + Vector2(9, 9), half * 2.0 - Vector2(18, 18)), Color(gold, 0.8), false, 2.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_things.draw_circle(at + half * corner, 9.0, UiTheme.OUTLINE)
		_things.draw_circle(at + half * corner, 6.0, gold)
	_stamp("pin_gold", at + Vector2(15, 0), 84.0, Color.WHITE)
	var ribbon := _part("ribbon_long")
	var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var width := maxf(long / 0.60, 330.0)
	var band := Rect2(at + Vector2(-width * 0.5, 78), Vector2(width, 104))
	band.position.x = maxf(band.position.x, 214.0)
	_things.draw_texture_rect(ribbon, band, false)
	_things.draw_string(font, band.position + Vector2((width - long) * 0.5, 56), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiTheme.INK)
	_draw_gifts(i, band.position + Vector2(width * 0.5, 96))


## What the land there is known for, under its name.
func _draw_gifts(which: int, top: Vector2) -> void:
	var goods := LandGifts.signs_at(world_seed, which)
	for k: int in goods.size():
		var id := "good_" + String(goods[k])
		if not _textures.has(id):
			_textures[id] = UiTheme.icon(id)
		_things.draw_texture_rect(_textures[id], Rect2(top + Vector2((k - goods.size() * 0.5) * 60.0, 0), Vector2(56, 56)), false)


## A drawn thing standing at a place on the table.
func _stamp(part: String, foot: Vector2, tall: float, color: Color, on: Control = _things) -> void:
	var t := _part(part)
	var s := Vector2(tall * t.get_width() / t.get_height(), tall)
	on.draw_texture_rect(t, Rect2(foot - Vector2(s.x * 0.5, s.y), s), false, color)


## Kept here: a picture that is only drawn, not held, is gone before the screen shows it.
func _part(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = UiTheme.map_part(id)
	return _textures[id]


func _open_sea(place: Vector2, reach: float) -> bool:
	for way: Vector2 in [Vector2.ZERO, Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(0, 0.4)]:
		if _coast.at(place + way * reach).r > -60.0:
			return false
	return true


static func _ink(picture: Vector2, sheet: Vector2, metre: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/coast_chart.gdshader")
	m.set_shader_parameter("grain", noise_picture())
	m.set_shader_parameter("picture", picture)
	m.set_shader_parameter("sheet", sheet)
	m.set_shader_parameter("metre", metre)
	m.set_shader_parameter("to_map", Basis(Vector3(1.0 / picture.x, 0, 0), Vector3(0, 1.0 / picture.y, 0), Vector3(0, 0, 1)))
	return m


static func numbers(image: Image) -> ImageTexture:
	var half := image.duplicate() as Image
	half.convert(Image.FORMAT_RGBAH)
	return ImageTexture.create_from_image(half)


static func noise_picture() -> ImageTexture:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.02
		n.fractal_octaves = 3
		var image := n.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func _white() -> ImageTexture:
	var image := Image.create(4, 4, false, Image.FORMAT_RGB8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


static func _light() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.42))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## A square seen at a slant: [a, b, c, d, e, f, g, h], x = (a u + b v + c) / (g u + h v + 1), y = (d u + e v + f) / (the same).
static func _projection(corners: Array[Vector2]) -> Array[float]:
	var p := corners[0]
	var q := corners[1]
	var r := corners[2]
	var s := corners[3]
	var d1 := q - r
	var d2 := s - r
	var d3 := p - q + r - s
	var all := d1.x * d2.y - d1.y * d2.x
	var g := (d3.x * d2.y - d3.y * d2.x) / all
	var h := (d1.x * d3.y - d1.y * d3.x) / all
	return [q.x - p.x + g * q.x, s.x - p.x + h * s.x, p.x, q.y - p.y + g * q.y, s.y - p.y + h * s.y, p.y, g, h]


static func _inverse(h: Array[float]) -> Basis:
	return Basis(Vector3(h[0], h[3], h[6]), Vector3(h[1], h[4], h[7]), Vector3(h[2], h[5], 1.0)).inverse()
