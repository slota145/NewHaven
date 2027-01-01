extends Control
## Main menu on the author's picture of a harbour (it lives: menu_picture.gdshader, MenuGulls). On the left a sign on two
## ropes and the buttons: Continue (the newest save), New game, Load, Settings, Quit; below them music and all sound on
## or off. In the corner a parchment with the version and the update.
## Updating works only in an exported game (Updater.enabled): the menu checks for a new build
## by itself, and the button downloads the game pack (a few MB instead of the whole app).
## Updates work the same way as in Voxel RPG (src/core/updater.gd).

const PICTURE := preload("res://assets/ui/menu_back.jpg")
const MASK := preload("res://assets/ui/menu_mask.png")
const PICTURE_SHADER := preload("res://assets/shaders/menu_picture.gdshader")
const BEAM := preload("res://assets/ui/menu_beam.png")
const SIGN := preload("res://assets/ui/menu_sign.png")
## The author's screen (2576 × 1159) is the pattern for the places.
const TALL := 1159.0
const SIGN_TOP := 48.0
## Where the ropes hold on to the beam.
const HOOK := Vector2(400, 60)
const BUTTONS := Rect2(180, 476, 437, 80)

var _continue: Button
var _new_game: Button
var _load: Button
var _trial: Button
var _settings: Button
var _quit: Button
var _version: Label
var _update_note: Label
var _update_button: Button

## The screen covering the menu (new game, saves), or null.
var _screen: Control
var _shade := ColorRect.new()
var _picture := TextureRect.new()
var _gulls := MenuGulls.new()
## Everything in front of the picture.
var _front := Control.new()
var _beam := TextureRect.new()
var _sign := TextureRect.new()
var _title: Label
var _tagline: Label
var _column := VBoxContainer.new()
var _rounds := HBoxContainer.new()
var _paper := PanelContainer.new()
var _music := AudioStreamPlayer.new()
var _time := 0.0
## Volumes from before the sound was turned off here.
static var _before: Dictionary[StringName, int] = {}


func _init() -> void:
	UiTheme.apply()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	SoundSettings.prepare()
	_build()
	_continue.pressed.connect(_on_continue)
	_new_game.pressed.connect(open_new_game)
	_load.pressed.connect(open_saves)
	_trial.pressed.connect(open_trial)
	_settings.pressed.connect(open_sound)
	_quit.pressed.connect(get_tree().quit)
	_update_button.pressed.connect(_on_update_pressed)
	_version.text = version_label()
	Updater.state_changed.connect(_on_update_state)
	_on_update_state(Updater.state)
	if Updater.enabled and Updater.state == "idle":
		Updater.check()
	_refresh_saves()
	_music.stream = SoundBook.stream(SoundBook.MENU)
	_music.bus = SoundSettings.MUSIC
	_music.volume_db = -5.0
	add_child(_music)
	_music.play()
	_music.finished.connect(_music.play)
	resized.connect(_place)
	_place()
	if GameLaunch.benchmark_report != "":
		GameLaunch.benchmark_report = ""
		open_benchmark()


func _build() -> void:
	clip_contents = true
	_picture.texture = PICTURE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var alive := ShaderMaterial.new()
	alive.shader = PICTURE_SHADER
	alive.set_shader_parameter("mask", MASK)
	_picture.material = alive
	add_child(_picture)
	add_child(_gulls)
	add_child(_front)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part: Array in [[_sign, SIGN], [_beam, BEAM]]:
		var r: TextureRect = part[0]
		r.texture = part[1]
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_front.add_child(r)
	# burnt into the wood: dark, with a light lower edge
	_title = Label.new()
	_title.text = "NewHaven"
	_title.add_theme_font_override("font", UiTheme.title_font)
	_tagline = Label.new()
	_tagline.text = "Nowy kontynent czeka na osadników"
	for l: Label in [_title, _tagline]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Color("#3f210e"))
		l.add_theme_color_override("font_shadow_color", Color(1.0, 0.84, 0.58, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		_sign.add_child(l)
	_front.add_child(_column)
	_continue = _plank("Continue", "Kontynuuj")
	_new_game = _plank("NewGame", "Nowa gra")
	_load = _plank("Load", "Wczytaj grę")
	_trial = _plank("Trial", "Bitwa próbna")
	_settings = _plank("Settings", "Ustawienia")
	_quit = _plank("Quit", "Wyjdź")
	_rounds.add_theme_constant_override("separation", 22)
	_front.add_child(_rounds)
	for kind: Array in [["note", SoundSettings.MUSIC, "Muzyka: włącz albo wyłącz"], ["speaker", SoundSettings.ALL, "Wszystkie dźwięki: włącz albo wyłącz"]]:
		_rounds.add_child(_sound_button(kind[0], kind[1], kind[2]))
	_paper.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(22, 12)))
	_front.add_child(_paper)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_paper.add_child(row)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	_version = UiTheme.ink("", 18)
	words.add_child(_version)
	_update_note = UiTheme.ink("", 16)
	_update_note.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	words.add_child(_update_note)
	_update_button = UiStyle.button("", Vector2(0, 46), 18)
	_update_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(_update_button)
	var seal := UiTheme.picture(preload("res://assets/ui/seal.png"), 44)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(seal)
	_shade.color = Color(0.04, 0.07, 0.1, 0.5)
	_shade.visible = false
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _plank(id: String, text: String) -> Button:
	var b := UiStyle.button(text, Vector2.ZERO, 23)
	b.name = id
	b.focus_mode = Control.FOCUS_ALL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	_column.add_child(b)
	b.owner = self
	b.unique_name_in_owner = true
	return b


## The first button shines.
func _shine() -> void:
	var first := _continue if _continue.visible else _new_game
	for b: Button in [_continue, _new_game, _load, _trial, _settings, _quit]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var golden := b == first or state in ["pressed", "hover_pressed", "focus"]
			b.add_theme_stylebox_override(state, UiTheme.box("menu_button_gold" if golden else "menu_button", 24, Vector2(28, 4)))


## Turns one kind of sound off and back on; crossed out while off.
func _sound_button(symbol: String, bus: StringName, tip: String) -> Button:
	var b := UiTheme.badge(UiTheme.ROUND, 64, symbol)
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", UiTheme.box("round", 0, Vector2(15, 15)))
	b.add_theme_stylebox_override("hover", UiTheme.box("round", 0, Vector2(15, 15)))
	b.add_theme_stylebox_override("pressed", UiTheme.box("round_gold", 0, Vector2(15, 15)))
	b.pressed.connect(func() -> void:
		if SoundSettings.volume(bus) > 0:
			_before[bus] = SoundSettings.volume(bus)
			SoundSettings.set_volume(bus, 0)
		else:
			SoundSettings.set_volume(bus, _before.get(bus, SoundSettings.START[bus]))
		SoundSettings.save()
		b.queue_redraw())
	b.draw.connect(func() -> void:
		if SoundSettings.volume(bus) == 0:
			var r := b.size * 0.24
			for line: Array in [[UiTheme.OUTLINE, 9.0], [Color("#d8402f"), 5.0]]:
				b.draw_line(r, b.size - r, line[0], line[1], true))
	return b


## Everything as on the author's screen, for any shape of the screen. The picture fills it; when it has to lose
## something at the sides, then mostly the forest on the left.
func _place() -> void:
	var k := size.y / TALL
	var zoom := maxf(size.y / PICTURE.get_height(), size.x / PICTURE.get_width())
	_picture.size = PICTURE.get_size() * zoom
	_picture.position = Vector2((size.x - _picture.size.x) * 0.9, (size.y - _picture.size.y) * 0.5)
	_gulls.zoom = zoom
	_gulls.position = _picture.position
	_gulls.size = _picture.size
	for r: TextureRect in [_beam, _sign]:
		r.size = r.texture.get_size() * k
		r.position = Vector2(0, SIGN_TOP * k)
	_beam.position.x = -6.0 * k  # out of the edge of the screen
	_sign.pivot_offset = (HOOK - Vector2(0, SIGN_TOP)) * k
	_title.position = Vector2(140, 160) * k
	_title.size = Vector2(516, 130) * k
	_title.add_theme_font_size_override("font_size", roundi(106 * k))
	_tagline.position = Vector2(140, 288) * k
	_tagline.size = Vector2(516, 50) * k
	_tagline.add_theme_font_size_override("font_size", roundi(30 * k))
	_column.position = BUTTONS.position * k
	_column.size = Vector2(BUTTONS.size.x, BUTTONS.size.y * 6.0 + 5.0 * 11.0) * k
	_column.add_theme_constant_override("separation", roundi(11 * k))
	_rounds.position = Vector2(BUTTONS.get_center().x * k - 75.0, 1031 * k)
	_settle()


## The parchment in its corner, as small as what is on it.
func _settle() -> void:
	_paper.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_paper.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_paper.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_paper.offset_right = -UiTheme.side_margin(get_viewport()) - 8.0
	_paper.offset_left = _paper.offset_right
	_paper.offset_bottom = -16.0
	_paper.offset_top = -16.0


## The performance test, with the last report.
func open_benchmark() -> BenchmarkScreen:
	var screen := BenchmarkScreen.new()
	screen.report = FileAccess.get_file_as_string(Benchmark.FILE) if FileAccess.file_exists(Benchmark.FILE) else ""
	screen.back_pressed.connect(_close_screen)
	screen.start_pressed.connect(func(region: int) -> void:
		Benchmark.battle = false
		Benchmark.big = region > 0
		Benchmark.big_size = region if region else 512
		GameLaunch.benchmark = true
		GameLaunch.enter(get_tree()))
	screen.battle_pressed.connect(func() -> void:
		Benchmark.battle = true
		Benchmark.big = false
		GameLaunch.benchmark = true
		GameLaunch.enter(get_tree()))
	_cover(screen)
	return screen


## Two fleets to choose, then straight to the open sea.
func open_trial() -> TrialPanel:
	var screen := TrialPanel.new()
	screen.plan = TrialBattle.last_plan()
	screen.back_pressed.connect(_close_screen)
	screen.start_pressed.connect(func(plan: BattlePlan) -> void:
		TrialBattle.keep(plan)
		GameLaunch.trial = plan
		GameLaunch.enter(get_tree()))
	_cover(screen)
	return screen


## Settings.
func open_sound() -> SoundScreen:
	var screen := SoundScreen.new()
	screen.with_test = true
	screen.test_pressed.connect(func() -> void:
		_close_screen()
		open_benchmark())
	screen.back_pressed.connect(_close_screen)
	_cover(screen)
	return screen


## The "New game" screen covers the menu until the player starts or goes back.
func open_new_game() -> NewGameScreen:
	var screen := NewGameScreen.new()
	screen.back_pressed.connect(_close_screen)
	_cover(screen)
	return screen


func open_saves() -> SavesScreen:
	var screen := SavesScreen.new()
	screen.back_pressed.connect(_close_screen)
	screen.load_pressed.connect(func(path: String) -> void:
		if not _open_save(path):
			screen.show_note("Tego zapisu nie da się wczytać.", true))
	_cover(screen)
	return screen


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if _screen is NewGameScreen and (_screen as NewGameScreen).close_map():
			pass
		elif _screen:
			_close_screen()
		else:
			get_tree().quit()


func _cover(screen: Control) -> void:
	_screen = screen
	_front.visible = false
	_shade.visible = true
	add_child(screen)


func _close_screen() -> void:
	_screen.queue_free()
	_screen = null
	_front.visible = true
	_shade.visible = false
	_refresh_saves()


## Continue and Load only when there is something to load.
func _refresh_saves() -> void:
	var newest := SaveFiles.newest()
	_continue.visible = newest != null
	_load.visible = not SaveFiles.list().is_empty()
	if newest:
		_continue.text = "Kontynuuj: %s" % newest.title
		_continue.add_theme_font_size_override("font_size", 23 if _continue.text.length() < 20 else 19)
	_shine()
	for b: Node in _rounds.get_children():
		(b as Button).queue_redraw()
	(_continue if newest else _new_game).grab_focus.call_deferred()


func _on_continue() -> void:
	var newest := SaveFiles.newest()
	if newest == null or not _open_save(newest.path):
		open_saves().show_note("Ostatniego zapisu nie da się wczytać. Wybierz inny.", true)


func _open_save(path: String) -> bool:
	if not GameLaunch.open_save(path):
		return false
	GameLaunch.enter(get_tree())
	return true


func _process(delta: float) -> void:
	_time += delta
	_sign.rotation = sin(_time * 0.9) * 0.006 + sin(_time * 0.53) * 0.004  # a little wind
	if Updater.state == "downloading":
		_update_note.text = "Pobieranie aktualizacji… %d%%" % roundi(Updater.progress() * 100.0)


static func version_label() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	if Updater.build > 0:
		return "Wersja %s (kompilacja %d)" % [version, Updater.build]
	return "Wersja %s" % version


func _on_update_pressed() -> void:
	match Updater.state:
		"available":
			Updater.download()
		"ready":
			get_tree().quit()  # the new version loads on the next start
		"need_full":
			OS.shell_open(Updater.full_download_url())
		"error", "up_to_date":
			Updater.check()


func _on_update_state(state: String) -> void:
	_update_note.visible = Updater.enabled and state != "idle"
	_update_button.visible = _update_note.visible and state not in ["checking", "downloading"]
	var golden := state in ["available", "ready", "need_full"]
	for look: String in ["normal", "hover"]:
		_update_button.add_theme_stylebox_override(look, UiTheme.box("button_gold" if golden else "button", 14, Vector2(14, 6)))
	_settle.call_deferred()
	match state:
		"checking":
			_update_note.text = "Sprawdzanie aktualizacji…"
		"up_to_date":
			_update_note.text = "Masz najnowszą wersję."
			_update_button.text = "Sprawdź ponownie"
		"available":
			_update_note.text = "Dostępna nowa wersja (kompilacja %d)." % int(Updater.remote.get("build", 0))
			_update_button.text = "Aktualizuj"
		"ready":
			_update_note.text = "Aktualizacja pobrana.\nUruchom grę ponownie, aby ją wczytać."
			_update_button.text = "Zamknij grę"
		"need_full":
			_update_note.text = "Ta wersja wymaga pobrania całej gry."
			_update_button.text = "Pobierz pełną wersję"
		"error":
			_update_note.text = "Nie udało się sprawdzić aktualizacji."
			_update_button.text = "Spróbuj ponownie"
		_:
			_update_note.text = ""
