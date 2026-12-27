class_name LoadingScreen
extends CanvasLayer
## Covers the screen while a settlement is founded or loaded: the menu's picture, a bar (LoadProgress) and a few words about
## what is going on behind it.

const PICTURE := preload("res://assets/ui/menu_back.jpg")
## Seconds one saying stays.
const STAY := 2.6
const SAYINGS: Array[String] = [
	"Mewy sprawdzają, czy morze jest na swoim miejscu…",
	"Kartograf ostrzy pióro i prosi o ciszę…",
	"Sadzimy drzewa. Wszystkie. Po kolei…",
	"Wlewamy wodę do rzeki, ostrożnie, żeby nie chlapać…",
	"Układamy kamienie tak, żeby wyglądały na nieułożone…",
	"Kapitan twierdzi, że to już niedaleko…",
	"Dziki dostają instrukcje, gdzie wolno ryć…",
	"Osadnicy sprawdzają, kto zapomniał spakować garnek…",
	"Rozwieszamy chmury i liczymy fale…"]

var _bar := ProgressBar.new()
var _words := UiTheme.ink("", 20)
var _heading: Label
var _since := 0.0
## Goes on from one screen to the next: the menu shows the first, the game the second.
static var _said := -1


func _init(heading: String) -> void:
	layer = 20
	_heading = UiTheme.title(heading, 34)


func _ready() -> void:
	var back := TextureRect.new()
	back.texture = PICTURE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(34, 20)))
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	paper.grow_horizontal = Control.GROW_DIRECTION_BOTH
	paper.grow_vertical = Control.GROW_DIRECTION_BEGIN
	paper.offset_bottom = -44
	paper.custom_minimum_size = Vector2(620, 0)
	add_child(paper)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	paper.add_child(stack)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_heading)
	_bar.custom_minimum_size = Vector2(0, 30)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	stack.add_child(_bar)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.custom_minimum_size = Vector2(0, 30)
	stack.add_child(_words)
	if _said < 0:
		_said = randi() % SAYINGS.size()
	_words.text = SAYINGS[_said]


func _process(delta: float) -> void:
	# creeps on towards the end of the running part, so that it never looks stuck
	var goal := lerpf(LoadProgress.done, LoadProgress.next, 0.5)
	if LoadProgress.done >= 1.0:
		goal = 1.0
	_bar.value = maxf(_bar.value, lerpf(_bar.value, goal, 1.0 - exp(-5.0 * delta)))
	_since += delta
	if _since > STAY:
		_since = 0.0
		_said = (_said + 1) % SAYINGS.size()
		_words.text = SAYINGS[_said]
