class_name UiStyle
extends RefCounted
## Shared look of the code-built UI (big buttons for fingers).

const GOLD := Color("#ffd98a")
const BAD := Color("#ff8a7a")


static func button(text: String, min_size := Vector2(64, 48), font_size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(UiSound.tap)
	return b


static func label(text: String, font_size := 18) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


static func margin(child: Control, size := 8) -> MarginContainer:
	var m := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, size)
	m.add_child(child)
	return m


## "8 drewna, 4 deski" style cost text: "Drewno 8 · Deski 4".
static func cost_text(cost: Dictionary[StringName, int], goods: Dictionary[StringName, GoodDef]) -> String:
	var parts: PackedStringArray = []
	for good: StringName in cost:
		if cost[good] == 0:
			continue
		var def: GoodDef = goods.get(good)
		parts.append("%s %d" % [def.display_name if def else String(good), cost[good]])
	return " · ".join(parts)


## The same with pictures, for UiTheme.lines.
static func goods_text(cost: Dictionary[StringName, int], goods: Dictionary[StringName, GoodDef], names := false) -> String:
	var parts: PackedStringArray = []
	for good: StringName in cost:
		if cost[good] == 0:
			continue
		var def: GoodDef = goods.get(good)
		var name_ := (def.display_name if def else String(good)) + " " if names else ""
		parts.append("%s %s%d" % [UiTheme.inline("icons/good_" + good, 26), name_, cost[good]])
	return "  ".join(parts)
