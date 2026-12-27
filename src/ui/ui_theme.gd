class_name UiTheme
extends RefCounted
## The look of the whole interface: oak planks, parchment and brass, cut from the author's pictures
## (tools/cut_interface.py), and our own fonts with Polish letters. Joined to the default theme of the engine, so every screen has it.

const PATH := "res://assets/ui/"
const TEXT_FILE := preload("res://assets/fonts/AlegreyaSans_700Bold.ttf")
const TITLE_FILE := preload("res://assets/fonts/Grenze_700Bold.ttf")
const CREAM := Color("#fff1d6")
const INK := Color("#4a2c1a")
## Less important words on parchment, and those that warn.
const SOFT_INK := Color("#8a5a30")
const RED := Color("#b3261a")
const OUTLINE := Color("#3a2114")
## Kinds of buttons (theme_type_variation).
const ROUND := &"RoundButton"
const RING := &"RingButton"
const CARD := &"CardButton"
const FLAT := &"FlatButton"
const SEAL := &"SealButton"
const TAB := &"TabButton"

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
	var seal := box("seal", 0, Vector2(8, 8))
	var held := box("seal", 0, Vector2(8, 8))
	held.modulate_color = Color(0.78, 0.7, 0.7)
	for state: String in ["normal", "hover", "disabled"]:
		t.set_stylebox(state, SEAL, seal)
		t.set_stylebox(state, TAB, _tab("tab"))
	for state: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, SEAL, held)
		t.set_stylebox(state, TAB, _tab("tab_gold"))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, SEAL, Color("#ffe3cf"))
		t.set_color(state, TAB, INK)
	t.set_color("font_outline_color", SEAL, Color("#5c0f12"))
	t.set_constant("outline_size", SEAL, 5)
	t.set_constant("outline_size", TAB, 0)
	for kind: StringName in [ROUND, RING, CARD, FLAT, SEAL, TAB]:
		t.set_type_variation(kind, "Button")
		t.set_stylebox("focus", kind, StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", wood())
	var bar := _bar("bar")
	var fill := _bar("bar_fill")
	t.set_stylebox("background", "ProgressBar", bar)
	t.set_stylebox("fill", "ProgressBar", fill)
	t.set_stylebox("slider", "HSlider", bar)
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(part, "HSlider", fill)
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(part, "HSlider", load(PATH + "knob.png"))
	for kind: String in ["CheckButton", "CheckBox"]:
		t.set_icon("checked", kind, load(PATH + "check_on.png"))
		t.set_icon("unchecked", kind, load(PATH + "check_off.png"))
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			t.set_stylebox(state, kind, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, kind, CREAM)
		t.set_constant("h_separation", kind, 10)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("#3b2415")
	groove.set_border_width_all(2)
	groove.border_color = Color("#c08a45")
	groove.set_corner_radius_all(5)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.23, 0.14, 0.08, 0.35)
	rail.set_corner_radius_all(4)
	rail.content_margin_left = 5
	rail.content_margin_right = 5
	t.set_stylebox("scroll", "VScrollBar", rail)
	var handle := StyleBoxFlat.new()
	handle.bg_color = Color("#c08a45")
	handle.set_corner_radius_all(4)
	for part: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(part, "VScrollBar", handle)
	var tip := StyleBoxFlat.new()
	tip.bg_color = Color("#f6e6c6")
	tip.set_border_width_all(2)
	tip.border_color = Color("#7a4a26")
	tip.set_corner_radius_all(5)
	tip.set_content_margin_all(8)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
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


static func _bar(file: String) -> StyleBoxTexture:
	var s := box(file, 0, Vector2.ZERO)
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.texture_margin_top = 13
	s.texture_margin_bottom = 13
	s.content_margin_top = 13.5
	s.content_margin_bottom = 13.5
	return s


static func _tab(file: String) -> StyleBoxTexture:
	var s := box(file, 0, Vector2(20, 6))
	s.texture_margin_left = 20
	s.texture_margin_right = 20
	s.texture_margin_top = 16
	s.texture_margin_bottom = 4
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


## A piece of the map of the coast (tools/cut_map.py).
static func map_part(id: String) -> Texture2D:
	return load(PATH + "map/" + id + ".png") as Texture2D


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


## A heading on parchment.
static func title(text: String, font_size := 28) -> Label:
	var l := ink(text, font_size)
	l.add_theme_font_override("font", title_font)
	return l


## A heading on a ribbon.
static func ribbon(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box("ribbon", 0, Vector2(84, 0))
	s.texture_margin_left = 80
	s.texture_margin_right = 80
	s.content_margin_top = 4
	s.content_margin_bottom = 26
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size = Vector2(320, 72)
	var l := title(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Lines of text on parchment, with pictures between the words (UiStyle.goods_text, UiTheme.inline).
static func lines(width: float, font_size := 18) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(width, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE  # the list around it scrolls
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.add_theme_font_size_override("normal_font_size", font_size)
	r.add_theme_color_override("default_color", INK)
	r.add_theme_constant_override("line_separation", 3)
	return r


## A list that is as tall as what is in it, at most `most`; then it scrolls.
static func fit(scroll: ScrollContainer, most: float) -> void:
	var tall := minf((scroll.get_child(0) as Control).get_combined_minimum_size().y, most)
	if not is_equal_approx(tall, scroll.custom_minimum_size.y):
		scroll.custom_minimum_size.y = tall


static func list() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return s


## A picture inside `lines`: "symbols/house" or "icons/good_wood".
static func inline(file: String, size := 24) -> String:
	return "[img=%dx%d]%s%s.png[/img]" % [size, size, PATH, file]


static func colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


## What a player wrote (names of ships) must not turn into a command of the text.
static func plain(text: String) -> String:
	return text.replace("[", "[lb]")


## The wax seal that closes a sheet of parchment.
static func seal_close(action: Callable) -> Button:
	var b := badge(SEAL, 52, "", "✕")
	b.tooltip_text = "Zamknij"
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	return b


## Everything written inside gets the colour for parchment.
static func to_ink(node: Node) -> void:
	for l: Node in node.find_children("*", "Label", true, false):
		(l as Label).add_theme_color_override("font_color", INK)
		(l as Label).add_theme_constant_override("outline_size", 0)
	var b := node as Button
	if b:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, INK)
		b.add_theme_constant_override("outline_size", 0)


## A board as big as the screen for the big menus.
static func board(root: Control, content: Control) -> void:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	root.add_child(p)
	p.add_child(UiStyle.margin(content, 12))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var side := side_margin(root.get_viewport())
	p.offset_left = side
	p.offset_right = -side


## A button with a symbol or a short text on it; kind = ROUND, RING or SEAL.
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
