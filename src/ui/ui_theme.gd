class_name UiTheme
extends RefCounted
## The look of the whole interface: oak planks, parchment and brass, cut from the author's pictures
## (tools/cut_interface.py), and our own fonts with Polish letters. Joined to the default theme of the engine, so every screen has it.

const PATH := "res://assets/ui/"
const TEXT_FILE := preload("res://assets/fonts/AlegreyaSans_700Bold.ttf")
const TITLE_FILE := preload("res://assets/fonts/Grenze_700Bold.ttf")
const CREAM := Color("#fff1d6")
const INK := Color("#4a2c1a")
const OUTLINE := Color("#3a2114")
## Kinds of buttons (theme_type_variation).
const ROUND := &"RoundButton"
const RING := &"RingButton"
const CARD := &"CardButton"
const FLAT := &"FlatButton"

static var text_font := _font(TEXT_FILE)
static var title_font := _font(TITLE_FILE)
static var _theme: Theme


## Called before the first screen is made.
static func apply() -> void:
	if _theme:
		return
	ThemeDB.get_default_theme().merge_with(make())


## Digits as tall as letters (this font's own ones look like letters: 0 like o). ⚓, ✕ and the like come from
## the engine's font or the system.
static func _font(file: FontFile) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = file
	f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	f.fallbacks = [ThemeDB.fallback_font]
	return f


static func make() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	_theme = t
	t.default_font = text_font
	t.default_font_size = 20
	_button(t, &"Button", "button", 14, Vector2(14, 6))
	# golden: held down or chosen
	for state: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, "Button", box("button_gold", 14, Vector2(14, 6)))
	_button(t, ROUND, "round", 0, Vector2(9, 9))
	t.set_stylebox("pressed", ROUND, box("round_gold", 0, Vector2(9, 9)))
	t.set_stylebox("hover_pressed", ROUND, box("round_gold", 0, Vector2(9, 9)))
	var ring := box("ring", 0, Vector2(17, 17))
	var golden := box("ring", 0, Vector2(17, 17))
	golden.modulate_color = Color(1.22, 1.06, 0.66)
	for state: String in ["normal", "hover", "disabled"]:
		t.set_stylebox(state, RING, ring)
	for state: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, RING, golden)
	for state: String in ["normal", "hover", "disabled"]:
		t.set_stylebox(state, CARD, box("card", 24, Vector2(12, 11)))
	for state: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, CARD, box("card_gold", 24, Vector2(12, 11)))
	for state: String in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		t.set_stylebox(state, FLAT, StyleBoxEmpty.new())
	for kind: StringName in [ROUND, RING, CARD, FLAT]:
		t.set_type_variation(kind, "Button")
		t.set_stylebox("focus", kind, StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", wood())
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("#3b2415")
	groove.set_border_width_all(2)
	groove.border_color = Color("#c08a45")
	groove.set_corner_radius_all(5)
	var fill := groove.duplicate() as StyleBoxFlat
	fill.bg_color = Color("#e3a63c")
	t.set_stylebox("background", "ProgressBar", groove)
	t.set_stylebox("fill", "ProgressBar", fill)
	var field := groove.duplicate() as StyleBoxFlat
	field.bg_color = Color("#f4e4c4")
	field.set_content_margin_all(8)
	for state: String in ["normal", "focus", "read_only"]:
		t.set_stylebox(state, "LineEdit", field)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.55))
	return t


static func _button(t: Theme, kind: StringName, file: String, edge: int, inside: Vector2) -> void:
	for state: String in ["normal", "hover"]:
		t.set_stylebox(state, kind, box(file, edge, inside))
	t.set_stylebox("hover_pressed", kind, box(file + "_pressed", edge, inside))
	t.set_stylebox("disabled", kind, box(file + "_off", edge, inside))
	# the chosen button for keys: a thin golden line
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = Color("#ffd98a")
	focus.set_corner_radius_all(10)
	t.set_stylebox("focus", kind, focus)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, kind, CREAM)
	t.set_color("font_disabled_color", kind, Color("#cfc3b0"))
	t.set_color("font_outline_color", kind, OUTLINE)
	t.set_constant("outline_size", kind, 5)


## A picture as a frame: its edges keep their size, the middle stretches.
static func box(file: String, edge: int, inside: Vector2) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(PATH + file + ".png")
	s.set_texture_margin_all(edge)
	s.content_margin_left = inside.x
	s.content_margin_right = inside.x
	s.content_margin_top = inside.y
	s.content_margin_bottom = inside.y
	return s


static func wood() -> StyleBoxTexture:
	var s := box("wood", 30, Vector2(12, 12))
	# more planks in a bigger panel, not wider ones
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


static func parchment(inside := Vector2(18, 10)) -> StyleBoxTexture:
	return box("parchment", 28, inside)


static func plank() -> StyleBoxTexture:
	var s := box("plank", 0, Vector2(48, 10))
	s.texture_margin_left = 48
	s.texture_margin_right = 48
	s.texture_margin_top = 16
	s.texture_margin_bottom = 16
	return s


static func symbol(id: String) -> Texture2D:
	return load(PATH + "symbols/" + id + ".png")


## The picture of a good or of a card ("good_wood", "build_mill", "road_dirt"); null when there is none.
static func icon(id: String) -> Texture2D:
	var path := PATH + "icons/" + id + ".png"
	return load(path) if ResourceLoader.exists(path) else null


static func picture(texture: Texture2D, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.custom_minimum_size = Vector2(size, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Dark text for parchment.
static func ink(text: String, font_size := 18) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	return l


## A button with a symbol or a short text on it; kind = ROUND or RING.
static func badge(kind: StringName, size: float, symbol_id := "", text := "") -> Button:
	var b := Button.new()
	b.theme_type_variation = kind
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	if symbol_id != "":
		b.icon = symbol(symbol_id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.pressed.connect(UiSound.tap)
	return b


## How far the interface stays from the left and the right edge (more where the phone has a camera hole).
static func side_margin(viewport: Viewport) -> float:
	var out := 10.0
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if safe.size.x > 0 and screen.x > 0.0:
			var hole := maxf(safe.position.x, screen.x - safe.end.x)
			out += clampf(hole, 0.0, screen.x * 0.08) * viewport.get_visible_rect().size.x / screen.x
	return out
