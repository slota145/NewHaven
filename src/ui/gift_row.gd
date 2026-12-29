class_name GiftRow
extends HBoxContainer
## What a kind of land is known for: pictures of its goods, each with how much more of it there is, and its treasure, which
## is found nowhere else.

const LANDS: Dictionary[StringName, String] = {&"plain": "zwyczajna kraina", &"stony": "kamienista kraina", &"lakes": "pojezierze",
	&"islands": "kraina wysp", &"woods": "puszcza"}
const GREEN := Color("#3f7a2c")
const GOLD := Color("#a8691a")

var _land: StringName = &""
var _tall := 26.0
var _color := GREEN


func _init(tall := 26.0, color := GREEN) -> void:
	_tall = tall
	_color = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 3)


func show_land(land: StringName) -> void:
	if land == _land:
		return
	_land = land
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for one: Array in LandGifts.KNOWN_FOR[land]:
		add_child(UiTheme.picture(UiTheme.icon("good_" + one[0]), _tall))
		var more := UiTheme.ink("+%d%%" % LandGifts.percent_in(land, one[1]), roundi(_tall * 0.62))
		more.add_theme_color_override("font_color", _color)
		add_child(more)
	var treasure := LandGifts.treasure_of(land)
	if treasure != &"":
		add_child(UiTheme.picture(UiTheme.icon("good_" + treasure), _tall))
		var only := UiTheme.ink("skarb!", roundi(_tall * 0.62))
		only.add_theme_color_override("font_color", GOLD if _color == GREEN else Color("#ffd76a"))
		add_child(only)


## "Pojezierze słynie z:" and the row, for a card about a place.
static func line(land: StringName) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", 10)
	var name_ := LANDS[land]
	out.add_child(UiTheme.ink(name_[0].to_upper() + name_.substr(1) + " słynie z:", 18))
	var row := GiftRow.new(30.0)
	row.show_land(land)
	out.add_child(row)
	return out


## For the card of a building the land is good to ("" = nothing special here).
static func text(sim: Simulation, def_id: StringName) -> String:
	var def: BuildingDef = sim.building_defs.get(def_id)
	if def and def.land != &"":
		return UiTheme.colored("Skarb tej krainy (%s): nigdzie indziej go nie ma" % LANDS[def.land], GOLD)
	var percent := sim.gifts.percent(def_id)
	if percent == 0:
		return ""
	return UiTheme.colored("Dar tej krainy (%s): +%d%%" % [LANDS[sim.gifts.land], percent], GREEN)
