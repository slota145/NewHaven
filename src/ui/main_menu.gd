extends Control
## Main menu: Continue (the newest save), New game, Load, Quit; version in the corner and the update bar.
## The update bar works only in an exported game (Updater.enabled): the menu checks for a new build
## by itself, and the button downloads the game pack (a few MB instead of the whole app).
## Updates work the same way as in Voxel RPG (src/core/updater.gd).

@onready var _continue: Button = %Continue
@onready var _new_game: Button = %NewGame
@onready var _load: Button = %Load
@onready var _quit: Button = %Quit
@onready var _version: Label = %Version
@onready var _update_bar: Control = %UpdateBar
@onready var _update_note: Label = %UpdateNote
@onready var _update_button: Button = %UpdateButton

## The screen covering the menu (new game, saves), or null.
var _screen: Control
var _test: Button
var _sound: Button
var _music := AudioStreamPlayer.new()


func _init() -> void:
	UiTheme.apply()


func _ready() -> void:
	($Center/Column/Title as Label).add_theme_font_override("font", UiTheme.title_font)
	get_tree().quit_on_go_back = false
	_continue.pressed.connect(_on_continue)
	_new_game.pressed.connect(open_new_game)
	_load.pressed.connect(open_saves)
	_quit.pressed.connect(get_tree().quit)
	_update_button.pressed.connect(_on_update_pressed)
	_version.text = version_label()
	Updater.state_changed.connect(_on_update_state)
	_on_update_state(Updater.state)
	if Updater.enabled and Updater.state == "idle":
		Updater.check()
	_refresh_saves()
	_test = UiStyle.button("Test wydajności", Vector2(170, 44), 16)
	add_child(_test)
	_test.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_test.pressed.connect(open_benchmark)
	_sound = UiStyle.button("Ustawienia", Vector2(120, 44), 16)
	add_child(_sound)
	_sound.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_sound.position.x += 182.0
	_sound.pressed.connect(open_sound)
	for b: Button in [_continue, _new_game, _load, _quit, _update_button]:
		b.pressed.connect(UiSound.tap)
	SoundSettings.prepare()
	_music.stream = SoundBook.stream(SoundBook.MENU)
	_music.bus = SoundSettings.MUSIC
	_music.volume_db = -5.0
	add_child(_music)
	_music.play()
	_music.finished.connect(_music.play)
	if GameLaunch.benchmark_report != "":
		GameLaunch.benchmark_report = ""
		open_benchmark()


## The performance test, with the last report.
func open_benchmark() -> BenchmarkScreen:
	var screen := BenchmarkScreen.new()
	screen.report = FileAccess.get_file_as_string(Benchmark.FILE) if FileAccess.file_exists(Benchmark.FILE) else ""
	screen.back_pressed.connect(_close_screen)
	screen.start_pressed.connect(func() -> void:
		GameLaunch.benchmark = true
		get_tree().change_scene_to_file.call_deferred(GameLaunch.GAME_SCENE))
	_cover(screen)
	return screen


## Volumes.
func open_sound() -> SoundScreen:
	var screen := SoundScreen.new()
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
		if _screen:
			_close_screen()
		else:
			get_tree().quit()


func _cover(screen: Control) -> void:
	_screen = screen
	$Center.visible = false
	_version.visible = false
	if _test:
		_test.visible = false
		_sound.visible = false
	add_child(screen)


func _close_screen() -> void:
	_screen.queue_free()
	_screen = null
	$Center.visible = true
	_version.visible = true
	_test.visible = true
	_sound.visible = true
	_refresh_saves()


## Continue and Load only when there is something to load.
func _refresh_saves() -> void:
	var newest := SaveFiles.newest()
	_continue.visible = newest != null
	_load.visible = not SaveFiles.list().is_empty()
	if newest:
		_continue.text = "Kontynuuj: %s" % newest.title
	(_continue if newest else _new_game).grab_focus.call_deferred()


func _on_continue() -> void:
	var newest := SaveFiles.newest()
	if newest == null or not _open_save(newest.path):
		open_saves().show_note("Ostatniego zapisu nie da się wczytać. Wybierz inny.", true)


func _open_save(path: String) -> bool:
	if not GameLaunch.open_save(path):
		return false
	get_tree().change_scene_to_file.call_deferred(GameLaunch.GAME_SCENE)
	return true


func _process(_delta: float) -> void:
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
	_update_bar.visible = Updater.enabled and state != "idle"
	_update_button.visible = state not in ["checking", "downloading"]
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
			_update_note.text = "Aktualizacja pobrana. Uruchom grę ponownie, aby ją wczytać."
			_update_button.text = "Zamknij grę"
		"need_full":
			_update_note.text = "Ta wersja wymaga pobrania całej gry."
			_update_button.text = "Pobierz pełną wersję"
		"error":
			_update_note.text = "Nie udało się sprawdzić aktualizacji."
			_update_button.text = "Spróbuj ponownie"
		_:
			_update_note.text = ""
