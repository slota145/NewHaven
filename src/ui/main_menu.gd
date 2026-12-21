extends Control
## Main menu: New game, Quit; version in the corner and the update bar.
## The update bar works only in an exported game (Updater.enabled): the menu checks for a new build
## by itself, and the button downloads the game pack (a few MB instead of the whole app).
## Updates work the same way as in Voxel RPG (src/core/updater.gd).

@onready var _new_game: Button = %NewGame
@onready var _quit: Button = %Quit
@onready var _version: Label = %Version
@onready var _update_bar: Control = %UpdateBar
@onready var _update_note: Label = %UpdateNote
@onready var _update_button: Button = %UpdateButton


func _ready() -> void:
	_new_game.pressed.connect(open_new_game)
	_quit.pressed.connect(get_tree().quit)
	_update_button.pressed.connect(_on_update_pressed)
	_version.text = version_label()
	Updater.state_changed.connect(_on_update_state)
	_on_update_state(Updater.state)
	if Updater.enabled and Updater.state == "idle":
		Updater.check()
	_new_game.grab_focus.call_deferred()


## The "New game" screen covers the menu until the player starts or goes back.
func open_new_game() -> NewGameScreen:
	var screen := NewGameScreen.new()
	$Center.visible = false
	_version.visible = false
	add_child(screen)
	screen.back_pressed.connect(func() -> void:
		screen.queue_free()
		$Center.visible = true
		_version.visible = true
		_new_game.grab_focus())
	return screen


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
