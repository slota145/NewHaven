class_name GovernorLook
extends RefCounted
## How the player's own figure looks: chosen by the player, kept on the device next to the volumes, so the same governor
## walks through every settlement.

const SKINS: Array[Color] = [Color(0.97, 0.76, 0.60), Color(0.90, 0.67, 0.50), Color(0.71, 0.48, 0.34), Color(0.42, 0.28, 0.21)]
const HAIRS: Array[Color] = [Color(0.27, 0.17, 0.11), Color(0.44, 0.29, 0.19), Color(0.83, 0.66, 0.36), Color(0.62, 0.28, 0.14), Color(0.15, 0.13, 0.13), Color(0.74, 0.74, 0.73)]
const COATS: Array[Color] = [Color("#2b4a88"), Color("#2f6b4f"), Color("#7a3f6e"), Color("#7a4a2a"), Color("#34383f"), Color("#e6dcc3")]
const FEATHERS: Array[Color] = [Color("#f4f0e6"), Color("#e3b23f"), Color("#5fa3d6"), Color("#6fae4f"), Color("#d98aa8"), Color("#3a3a40")]
const HATS: Array[Color] = [Color("#27355c"), Color("#2b2724"), Color("#6b4527"), Color("#3f5a3c"), Color("#5a2f52"), Color("#d9cdb0")]
## [name, under the hat]
const STYLES_M: Array[Array] = [["Krótkie", &"under"], ["Długie", &"long"], ["Kitka", &"under_bun"]]
const STYLES_F: Array[Array] = [["Kok", &"under_bun"], ["Długie", &"long"], ["Warkocz", &"braid"]]
const BEARDS: Array[Array] = [["Bez", &""], ["Wąsy", &"moustache"], ["Broda", &"beard"]]
const SECTION := "governor"

var female := false
var skin := 0
var hair := 1
var style := 0
var beard := 1
var coat := 0
var hat := 0
var feather := 0
## The player has been in front of the wardrobe.
var chosen := false


## The settings in the order of the panel, with how many there are to choose from.
static func many(what: StringName) -> int:
	match what:
		&"skin":
			return SKINS.size()
		&"hair":
			return HAIRS.size()
		&"coat":
			return COATS.size()
		&"hat":
			return HATS.size()
		&"feather":
			return FEATHERS.size()
	return 3


func styles() -> Array[Array]:
	return STYLES_F if female else STYLES_M


static func read() -> GovernorLook:
	var g := GovernorLook.new()
	var config := ConfigFile.new()
	config.load(SoundSettings.file)  # none yet = as he comes
	g.female = config.get_value(SECTION, "female", g.female) == true
	g.chosen = config.get_value(SECTION, "chosen", false) == true
	for what: StringName in [&"skin", &"hair", &"style", &"beard", &"coat", &"hat", &"feather"]:
		var saved: Variant = config.get_value(SECTION, what, g.get(what))
		if saved is int:
			g.set(what, clampi(saved as int, 0, many(what) - 1))
	return g


func keep() -> void:
	chosen = true
	var config := ConfigFile.new()
	config.load(SoundSettings.file)  # keeps what others have there
	for what: StringName in [&"female", &"chosen", &"skin", &"hair", &"style", &"beard", &"coat", &"hat", &"feather"]:
		config.set_value(SECTION, what, get(what))
	config.save(SoundSettings.file)


func mesh() -> ArrayMesh:
	return PersonMeshes.governor(female, styles()[style][1], &"" if female else BEARDS[beard][1], COATS[coat], HATS[hat], FEATHERS[feather])


## As the shader of the people wants it (see citizen.gdshader), in this pose.
func colours(pose: float) -> Color:
	return Color(0.0, 16.0 * skin, float(hair), pose)
