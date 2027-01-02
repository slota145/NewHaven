class_name PersonMeshes
extends RefCounted
## The figures of people after assets/concepts/people: a body with a face in the clothes of a trade, hair and beards that
## can be combined with any of them, and tools for the hand. About 1.7 m tall, looking towards +z.
## Everything is made of boxes measured in cubes of 5 cm. The vertices tell citizen.gdshader what they are:
## UV.x = where the colour comes from (Tint), UV.y = the bone that moves them (Bone), COLOR = the colour or its shade.
## The simple form (detail = false) is one mesh with its hair, for people far from the camera.

enum Tint { FIXED, SHIRT, LOWER, SKIN, HAIR, EYE_WHITE, EYE, SHOE, SHAFT, COAT, GLOW }
enum Bone { TORSO, HEAD, UPPER_ARM_L, UPPER_ARM_R, FOREARM_L, FOREARM_R, THIGH_L, THIGH_R, SHIN_L, SHIN_R, SKIRT, TOOL, SAW, _FREE, ARROW }

const CUBE := 0.05
## Clothes by the building somebody works in; without work PLAIN.
const PLAIN := &"plain"
## Without a vest and an apron, so that not everybody looks the same.
const PLAIN_LIGHT := &"plain_light"
const CHILD := &"child"
const ELDER := &"elder"
const SAILOR := &"sailor"
## Not a trade: whoever lights the lanterns puts it on for the round.
const LAMPLIGHTER := &"lamplighter"
## Guests of the bathhouse: a long robe of linen, a towel around the head and wooden shoes.
const ROBE := &"robe"
## Whoever digs a moat: an old shirt, boots up to the knees and a knotted cloth on the head.
const DIGGER := &"digger"
## At the engines of a castle: blue, a leather apron, thick gloves and a padded cap with flaps.
const ENGINEER := &"engineer"
## The first of the guards.
const SERGEANT := &"sergeant"
## The castle (Garrison): a bucket until there is a helmet, a helmet without a coat, a coat without a helmet, both, and who leads.
const RECRUIT := &"recruit"
const RECRUIT_HELMET := &"recruit_helmet"
const PADDED := &"padded"
const SOLDIER := &"soldier"
const CASTLE_SERGEANT := &"castle_sergeant"
## What soldiers become (SoldierCrafts), and the old one the king has sent.
const ARCHER := &"archer"
const GUNNER := &"gunner"
const VETERAN := &"veteran"
const PADDING := Color("#dcc595")
const CASTLE_BLUE := Color("#2c4f96")
const TRADES: Array[StringName] = [&"woodcutter", &"sawmill", &"quarry", &"field", &"fisher_hut", &"mill", &"bakery", &"storehouse", &"cart_shed", &"shipyard", &"net_house", &"hunter_lodge", &"gatherer_hut", &"tannery", &"shoemaker", &"tailor", &"garden", &"granary", &"coop", &"sheep_pasture", &"pig_pen", &"cow_pasture", &"dairy", &"big_shipyard", &"harbour_store", &"harbour_crane", &"orchard", &"hop_garden", &"brewery", &"tavern", &"inn", &"fish_market", &"harbour_office", &"apiary", &"salt_works", &"pottery", &"tar_yard", &"ore_mine", &"iron_works", &"forge", &"vineyard", &"winery", &"olive_grove", &"oil_mill", &"spice_garden", &"spice_house", &"woad_field", &"dye_house", &"stud", &"bathhouse", &"watch_house", &"powder_mill", &"battery", &"castle_kitchen"]
## All clothes; the number of an entry is used as a key by CitizensView.
const OUTFITS: Array[StringName] = [PLAIN, PLAIN_LIGHT, CHILD, ELDER, SAILOR,
	&"woodcutter", &"sawmill", &"quarry", &"field", &"fisher_hut", &"mill", &"bakery", &"storehouse", &"cart_shed", &"shipyard", &"net_house", &"hunter_lodge", &"gatherer_hut", &"tannery", &"shoemaker", &"tailor", &"garden", &"granary", &"coop", &"sheep_pasture", &"pig_pen", &"cow_pasture", &"dairy", &"big_shipyard", &"harbour_store", &"harbour_crane", &"orchard", &"hop_garden", &"brewery", &"tavern", &"inn", LAMPLIGHTER, &"fish_market", &"harbour_office", &"apiary", &"salt_works", &"pottery", &"tar_yard", &"ore_mine", &"iron_works", &"forge", &"vineyard", &"winery", &"olive_grove", &"oil_mill", &"spice_garden", &"spice_house", &"woad_field", &"dye_house", &"stud", &"bathhouse", ROBE, &"watch_house", SERGEANT, &"powder_mill", &"battery", DIGGER, ENGINEER, RECRUIT, RECRUIT_HELMET, PADDED, SOLDIER, CASTLE_SERGEANT, &"castle_kitchen", ARCHER, GUNNER, VETERAN]
const TOOLS: Array[StringName] = [&"axe", &"axe_back", &"saw", &"hoe", &"scythe", &"seed_bag", &"pickaxe", &"crowbar", &"chisel", &"stick", &"net", &"frame", &"scarf", &"scarf_green",
	&"mallet", &"caulking", &"brush", &"adze", &"sledge", &"pole", &"bow", &"bow_arrow", &"arm_basket", &"arm_truffles", &"fiddle", &"flute", &"drum", &"mug", &"mug_red",
	&"scraper", &"cobbler_hammer", &"paddle", &"shears", &"trowel", &"watering_can", &"grain_shovel", &"pitchfork", &"crook", &"pail", &"pail_full", &"pail_pour", &"stool", &"smith_hammer", &"forge_hammer", &"ladle", &"iron_ladle", &"lamp_pole", &"mop", &"smoker", &"salt_rake", &"skimmer", &"spade", &"horse_brush", &"halberd", &"halberd_lean", &"halberd_lamp", &"wood_sword", &"wood_sword_only", &"shield_rag", &"rammer", &"linstock", &"rag", &"duel_ladle", &"gold_ladle", &"spear", &"spear_lamp", &"spear_lean", &"spear_wood", &"cards", &"spoon", &"sword_whet", &"boot_rag", &"helmet_rag", &"knife", &"bow_rest", &"bow_lamp", &"sponge_rest", &"sponge_lamp", &"fletch"]
## What is put on over the clothes for the winter (winter_piece); after these one piece for each entry of OUTFITS: the
## apron, the scarf or the cape that shows the trade.
const WINTER: Array[StringName] = [&"coat_m", &"coat_f", &"kid_m", &"kid_f", &"old_cloak", &"hat_flaps", &"hat_cap", &"hat_hood", &"shawl", &"rain_cape", &"rain_hood"]
const OVER := 20
const FUR := Color("#e9dcc0")
## Hairstyles; the last of each fit under a hat.
const HAIR_M: Array[StringName] = [&"short", &"curly", &"parted", &"bald", &"under"]
const HAIR_F: Array[StringName] = [&"bun", &"braid", &"long", &"curls", &"under_bun"]
const HAIR_GIRL := &"tails"
const BEARDS: Array[StringName] = [&"", &"beard", &"moustache", &"big_moustache"]

const LEATHER := Color("#6b4527")
const LEATHER_DARK := Color("#4a3020")
const LEATHER_LIGHT := Color("#8a5c36")
const LINEN := Color("#e6dcc3")
const WHITE := Color("#f4f0e6")
## What the player's own figure wears; not a trade, so not among OUTFITS.
const GOVERNOR := &"governor"
## Of the Raven Brotherhood: green vest, green kerchief; not a trade either.
const CORSAIR := &"corsair"
## Their captains: a long green coat, and a pot on the head (one never knows).
const CORSAIR_CAPTAIN := &"corsair_captain"
const IRON := Color("#8f9498")
const IRON_LIGHT := Color("#c3c8ca")
const HANDLE := Color("#9a6b3e")
const GOLD := Color("#d2a03a")
const STRAW := Color("#dcb556")
const STRAW_DARK := Color("#b98d3a")
const RED := Color("#b5412f")
const NAVY := Color("#2f3f63")
const MINER := Color("#6b4a30")
const CLOAK := Color("#4c7a3a")
## The guards: coat, its edges, steel.
const GUARD := Color("#23345f")
const GUARD_GOLD := Color("#e3b23f")
const STEEL := Color("#8d979f")
const CAPE := Color("#e9dfc6")
const ONE := Color.WHITE

static var _kept: Dictionary[StringName, ArrayMesh] = {}

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()
var _detail := true


## Colours and pieces of one set of clothes.
## The colours the governor has chosen, while the figure is being made.
static var _coat := NAVY
static var _hat_color := NAVY
static var _feather := WHITE


class Clothes:
	extends RefCounted
	var shirt := Tint.SHIRT
	var shirt_color := ONE
	var lower := Tint.LOWER
	var lower_color := ONE
	var vest := Color.TRANSPARENT
	var apron := Color.TRANSPARENT
	var bib := false
	var coat := Color.TRANSPARENT
	var gloves := Color.TRANSPARENT
	var boots := LEATHER
	var bare_arms := false
	var hat := &""
	var spots := Color.TRANSPARENT


## What somebody wears: hats leave no room for full hair.
static func has_hat(outfit: StringName) -> bool:
	return clothes(outfit, false).hat not in [&"", &"band"]


## A hood has no room for a bun either.
static func hooded(outfit: StringName) -> bool:
	return clothes(outfit, false).hat in [&"hood", &"miner_hood", &"blue_hood"]


static func body(outfit: StringName, female: bool) -> ArrayMesh:
	return _keep(StringName("body %s %s" % [outfit, female]), func(p: PersonMeshes) -> void: p._body(outfit, female))


static func hair(style: StringName) -> ArrayMesh:
	return _keep(StringName("hair " + style), func(p: PersonMeshes) -> void: p._hair(style))


## The player's own figure, all in one.
static func governor(female: bool, hair_style: StringName, beard_style: StringName, coat: Color, hat: Color, feather: Color) -> ArrayMesh:
	_coat = coat
	_hat_color = hat
	_feather = feather
	var p := PersonMeshes.new()
	p._body(GOVERNOR, female)
	p._hair(hair_style)
	if beard_style != &"":
		p._beard(beard_style)
	return p._build()


## Only the hat, for the button.
static func governor_hat(hat: Color, feather: Color) -> ArrayMesh:
	_hat_color = hat
	_feather = feather
	var p := PersonMeshes.new()
	p._hat(GOVERNOR)
	return p._build()


static func beard(style: StringName) -> ArrayMesh:
	return _keep(StringName("beard " + style), func(p: PersonMeshes) -> void: p._beard(style))


static func tool(what: StringName) -> ArrayMesh:
	return _keep(StringName("tool " + what), func(p: PersonMeshes) -> void: p._tool(what))


## One of WINTER, or from OVER on what goes over the coat in that trade (null = nothing).
static func winter_piece(number: int, female := false, detail := true) -> ArrayMesh:
	return _keep(StringName("winter %d %s %s" % [number, female, detail]), func(p: PersonMeshes) -> void:
		p._detail = detail
		if number < OVER:
			p._winter(WINTER[number])
		else:
			p._over(OUTFITS[number - OVER]))


static func goes_over(outfit: StringName) -> bool:
	return outfit in [&"watch_house", SERGEANT, SOLDIER, CASTLE_SERGEANT, ARCHER, GUNNER, VETERAN, &"woodcutter", &"field", &"fisher_hut", &"net_house", &"storehouse", &"mill", &"quarry", &"sheep_pasture"] or clothes(outfit, false).bib


## Body and hair in one: simple, for the distance, or with everything (the crew of a ship).
static func whole(outfit: StringName, female: bool, detail := false) -> ArrayMesh:
	return _keep(StringName("whole %s %s %s" % [outfit, female, detail]), func(p: PersonMeshes) -> void:
		p._detail = detail
		p._body(outfit, female)
		var under := has_hat(outfit)
		if female:
			p._hair(&"under" if hooded(outfit) else &"under_bun" if under else HAIR_GIRL if outfit == CHILD else &"bun")
		else:
			p._hair(&"under" if under else &"short"))


static func _keep(key: StringName, make: Callable) -> ArrayMesh:
	if not _kept.has(key):
		var p := PersonMeshes.new()
		make.call(p)
		_kept[key] = p._build()
	return _kept[key]


static func clothes(outfit: StringName, female: bool) -> Clothes:
	var c := Clothes.new()
	match outfit:
		PLAIN:
			c.vest = Color("#7d3428") if female else Color("#5d4430")
			c.shirt = Tint.FIXED if female else Tint.SHIRT
			c.shirt_color = LINEN if female else ONE
			if female:
				c.vest = ONE  # the bodice takes the colour of the shirt
				c.apron = LINEN
		PLAIN_LIGHT:
			c.boots = LEATHER_LIGHT
		CHILD:
			c.boots = LEATHER_LIGHT
			if female:
				c.apron = LINEN
		ELDER:
			c.coat = Color("#66564a") if not female else Color.TRANSPARENT
			c.apron = Color("#5c5a5c") if female else Color.TRANSPARENT
			c.shirt_color = Color(0.8, 0.8, 0.8)
		SAILOR:
			c.shirt = Tint.FIXED
			c.shirt_color = WHITE
			c.lower = Tint.FIXED
			c.lower_color = Color("#d9cba8")
			c.coat = NAVY
			c.hat = &"sailor"
		CORSAIR:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e4d9bd")
			c.vest = Color("#2f5a3a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5b4c3b")
			c.boots = Color("#4a3322")
			c.hat = CORSAIR
		CORSAIR_CAPTAIN:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e4d9bd")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3b3a38")
			c.coat = Color("#1f4f33")
			c.boots = Color("#2c211a")
			c.hat = CORSAIR_CAPTAIN
		LAMPLIGHTER:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe5cd")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4038")
			c.coat = Color("#2f5a5e")
			c.boots = Color("#33261b")
			c.hat = LAMPLIGHTER
		&"woodcutter":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#a8402f")
			c.spots = Color("#6e2a24")
			c.vest = Color("#5d4430")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4b4038") if female else Color("#3d4a5c")
			c.apron = Color("#9b7f5d") if female else Color.TRANSPARENT
			c.hat = &"knitted"
		&"sawmill":
			c.shirt = Tint.FIXED
			c.shirt_color = LINEN
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d4430")
			c.apron = Color("#80502f")
			c.bib = true
			c.hat = &"band"
		&"quarry":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#9c9b98")
			c.lower = Tint.FIXED
			c.lower_color = Color("#45484d")
			c.apron = Color("#66503f")
			c.bib = true
			c.gloves = Color("#5b4030")
			c.hat = &"kerchief"
		&"field":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#d9a93f")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6d7038") if female else Color("#69492f")
			c.apron = WHITE if female else Color.TRANSPARENT
			c.hat = &"white_scarf" if female else &"straw"
		DIGGER:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#c9b48c")
			c.vest = Color("#7d5a3a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d6b57")
			c.gloves = Color("#6b4a2e")
			c.boots = Color("#4a3626")
			c.hat = &"kerchief"
		ENGINEER:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#3a66a6")
			c.vest = Color("#8a6238")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4b443c")
			c.apron = Color("#7a5230")
			c.gloves = Color("#5a3a22")
			c.boots = Color("#41301f")
			c.hat = &"ochre_scarf"
		RECRUIT, RECRUIT_HELMET:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e9dcbf")
			c.vest = Color("#7c5a3a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5b5a4c")
			c.boots = Color("#5a3a22")
			c.hat = &"bucket" if outfit == RECRUIT else &"kettle_plain"
		ARCHER:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e3d3b0")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d4a35")
			c.vest = Color("#d8c69e")
			c.boots = Color("#5a3a22")
			c.gloves = Color("#6b4527")
			c.hat = &"blue_hood"
		GUNNER:
			# sleeves rolled up, a leather apron with the marks of many barrels
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe6cf")
			c.lower = Tint.FIXED
			c.lower_color = Color("#34507f")
			c.apron = Color("#7c5130")
			c.bib = true
			c.boots = Color("#4a3020")
			c.hat = &"blue_scarf"
		VETERAN:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#9aa2aa")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4038")
			c.coat = Color("#a3abb2")
			c.boots = Color("#3f2b1c")
			c.gloves = Color("#5f4028")
			c.hat = &"visor"
		PADDED, SOLDIER, CASTLE_SERGEANT:
			c.shirt = Tint.FIXED
			c.shirt_color = PADDING if outfit != CASTLE_SERGEANT else Color("#9aa2aa")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6e5a40") if outfit == PADDED else Color("#54503f")
			c.coat = PADDING if outfit == PADDED else CASTLE_BLUE if outfit == SOLDIER else Color("#8d979f")
			c.boots = Color("#4f3420")
			c.gloves = Color("#7a5232")
			c.hat = &"padded_cap" if outfit == PADDED else &"kettle_plain" if outfit == SOLDIER else &"kettle"
		&"garden":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e8dcbf")
			c.lower = Tint.FIXED
			c.lower_color = Color("#544639") if female else Color("#3f4147")
			c.apron = Color("#587a3a")
			c.bib = true
			c.boots = Color("#5b3b22")
			c.hat = &"straw_green"
		&"orchard":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4c8")
			c.vest = Color("#6f8238")
			c.lower = Tint.FIXED
			c.lower_color = Color("#7a4f35") if female else Color("#5f452f")
			c.apron = Color("#d8c08f") if female else Color.TRANSPARENT
			c.boots = Color("#6a3f24")
			c.hat = &"straw_band"
		&"hop_garden":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4c8")
			c.vest = Color("#6d4429")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5a3d28") if female else Color("#56442f")
			c.apron = Color("#d8c08f") if female else Color.TRANSPARENT
			c.gloves = Color("#7a5530")
			c.boots = Color("#6a4326")
			c.hat = &"ochre_scarf" if female else &"ochre_cap"
		&"coop":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4cb")
			c.lower = Tint.FIXED
			c.lower_color = Color("#7a5a3c") if female else Color("#5a4632")
			c.apron = Color("#6f7f45")
			c.bib = true
			c.hat = &"yellow_scarf"
		&"pig_pen":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#d8c9a4")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d4431") if female else Color("#6b5138")
			c.apron = Color("#a8743c")
			c.bib = true
			c.boots = Color("#4a3020")
			c.hat = &"red_cap"
		&"cow_pasture":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f0e8d6")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3c5878") if female else Color("#4a4f5a")
			c.apron = Color("#4577a8")
			c.bib = true
			c.boots = Color("#54371f")
			c.hat = &"blue_scarf" if female else &"white_cap"
		&"stud":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f0e6cc")
			c.vest = Color("#5f7140")
			c.lower = Tint.FIXED
			c.lower_color = Color("#54483a") if female else Color("#4a4238")
			c.gloves = Color("#8a5c36")
			c.boots = Color("#5a3a22")
			c.hat = &"moss_cap"
		&"bathhouse":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#a9b98c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#8fa077") if female else Color("#8a7a5c")
			c.apron = WHITE
			c.bib = true
			c.boots = Color("#b98a4c")
			c.bare_arms = true
			c.hat = &"cream_scarf"
		ROBE:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f1e8d2")
			c.lower = Tint.FIXED
			c.lower_color = Color("#ece1c7")
			c.boots = Color("#cfa368")
			c.hat = &"towel"
		&"tavern":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f1e6cc")
			c.vest = Color("#3f5c3a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5c4330") if female else Color("#4a3a2d")
			c.apron = WHITE
			c.boots = Color("#43301f")
		&"fish_market":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f1ead8")
			c.lower = Tint.FIXED
			c.lower_color = Color("#46586a") if female else Color("#3f4a58")
			c.apron = Color("#2f7f7b")
			c.bib = true
			c.gloves = Color("#c77f4a")
			c.boots = Color("#2f2a26")
			c.hat = &"coral_scarf" if female else &"straw_sea"
		&"watch_house", SERGEANT:
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe3c6")
			c.lower = Tint.FIXED
			c.lower_color = Color("#d8c7a0")
			c.coat = GUARD
			c.boots = Color("#5a3a22")
			c.gloves = Color("#7a5232")
			c.hat = &"kettle" if outfit != SERGEANT else SERGEANT
		&"harbour_office":
			# the best coat of the settlement, in its own blue and gold
			c.shirt = Tint.FIXED
			c.shirt_color = WHITE
			c.lower = Tint.FIXED
			c.lower_color = Color("#34466e") if female else Color("#e9dfc6")
			c.coat = Color("#2b4a88")
			c.boots = Color("#25211f")
			c.hat = &"captain"
		GOVERNOR:
			c.shirt = Tint.FIXED
			c.shirt_color = WHITE
			c.lower = Tint.FIXED
			c.lower_color = _light(_coat, 1.25) if female else Color("#e9dfc6")
			c.coat = _coat
			c.boots = Color("#2c2320")
			c.hat = GOVERNOR
		&"inn":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f4ecd8")
			c.vest = Color("#c9932f")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6b4a32")
			c.apron = WHITE
			c.boots = Color("#4a3322")
		&"brewery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe5cd")
			c.lower = Tint.FIXED
			c.lower_color = Color("#66703a") if female else Color("#54412f")
			c.apron = Color("#a8602f")
			c.bib = true
			c.boots = Color("#3d2c20")
			c.hat = &"copper_cap"
		&"apiary":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f3ecda")
			c.lower = Tint.FIXED
			c.lower_color = Color("#8a7a4e") if female else Color("#6d5f43")
			c.apron = Color("#e0a22e")
			c.bib = true
			c.boots = Color("#5a3f28")
			c.hat = &"straw_veil"
		&"pottery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#a8452f")
			c.lower = Tint.FIXED
			c.lower_color = Color("#57564f") if female else Color("#5c5a55")
			c.apron = Color("#b8afa0") if female else Color("#aea596")
			c.bib = true
			c.boots = Color("#6b4429")
			c.hat = &"green_scarf" if female else &"brown_cap"
		&"vineyard", &"winery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4c8")
			c.vest = Color("#6b3550")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5a5638") if female else Color("#4d4a33")
			c.apron = Color("#e6dabd") if female or outfit == &"winery" else Color.TRANSPARENT
			c.boots = Color("#6a3f24")
			c.hat = &"straw_vine"
		&"olive_grove", &"oil_mill":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#7d8a45")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d6a34") if female else Color("#5e4630")
			c.apron = Color("#ece0c2") if female else Color.TRANSPARENT
			c.boots = Color("#9a6a40")
			c.hat = &"straw"
		&"spice_garden", &"spice_house":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#dfa02c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#8a2b33") if female else Color("#5a4030")
			c.apron = Color("#efe3c4") if female else Color.TRANSPARENT
			c.boots = Color("#6a4226")
			c.hat = &"wound"
		&"woad_field", &"dye_house":
			# once it was all white
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe6d0")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a5a6c") if female else Color("#5a4a3c")
			c.apron = Color("#4a72ad") if outfit == &"dye_house" else Color("#6f9a86")
			c.boots = Color("#5a3f2c")
			if outfit == &"dye_house":
				c.bib = true
				c.bare_arms = true
				c.gloves = Color("#2f55a4")
				c.hat = &"blue_scarf" if female else &"blue_cap"
			else:
				c.hat = &"straw"
		&"ore_mine":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#6d7148")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5c4632") if female else Color("#54402e")
			c.apron = Color("#7a5a3a") if female else Color.TRANSPARENT
			c.boots = Color("#33261d")
			c.hat = &"miner_hood"
		&"iron_works":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e9dcbc")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4038") if female else Color("#54463a")
			c.apron = Color("#4b4a4d") if female else Color("#7a4d2c")
			c.gloves = Color("#6b4527")
			c.boots = Color("#2b231e")
			c.hat = &"brown_felt"
		&"forge":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#ece0c4")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6b6a48") if female else Color("#5b4a38")
			c.apron = Color("#5a3a26")
			c.boots = Color("#4a3020")
		&"battery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#3b6a9f")
			c.lower = Tint.FIXED
			c.lower_color = Color("#7d8086") if female else Color("#8b8e93")
			c.vest = Color("#2c4f7c")
			c.boots = Color("#4a3323")
			c.gloves = Color("#7a5232")
			c.hat = &"blue_scarf"
		&"powder_mill":
			# linen and an apron, no nail and no buckle anywhere, and shoes of felt
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e4dac2")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3f6b41") if female else Color("#7a6248")
			c.apron = Color("#ece3cb") if female else Color("#3c6a3f")
			c.bib = true
			c.boots = Color("#9a8468")
			c.hat = &"powder_pale" if female else &"powder_green"
		&"tar_yard":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#6f6d6a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a423c") if female else Color("#453c35")
			c.vest = Color("#4b3222")
			c.apron = Color("#5d4230") if female else Color.TRANSPARENT
			c.boots = Color("#26201d")
			c.hat = &"felt"
		&"salt_works":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4c8")
			c.lower = Tint.FIXED
			c.lower_color = Color("#8d7a5e") if female else Color("#6b5943")
			c.vest = Color("#5f86a3") if female else Color.TRANSPARENT
			c.apron = Color("#dbe6ea") if female else Color("#6890aa")
			c.bib = not female
			c.boots = Color("#c79a62")
			c.hat = &"white_scarf" if female else &"straw"
		&"dairy":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f4ecda")
			c.vest = Color("#8a5230")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5d4a3c") if female else Color("#3f4c66")
			c.apron = WHITE
			c.boots = Color("#4a3020")
			c.hat = &"white_cap"
		&"sheep_pasture":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#a9835a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6f5b45") if female else Color("#5b4735")
			c.apron = Color("#e2d8c0") if female else Color.TRANSPARENT
			c.boots = Color("#4f3522")
			c.hat = &"grey_felt"
		&"granary":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4cb")
			c.vest = Color("#c08a35")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5a4434") if female else Color("#4d3b2e")
			c.apron = WHITE if female else Color.TRANSPARENT
			c.boots = Color("#4a3020")
			c.hat = &"brown_cap"
		&"fisher_hut":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#456c9c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4d52") if female else Color("#6b5a48")
			c.boots = Color("#4b4744")
			c.hat = &"souwester"
		&"mill":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#ece2cb")
			c.lower = Tint.FIXED
			c.lower_color = Color("#a9ab90") if female else Color("#80674f")
			c.apron = Color("#f1ebdc")
			c.boots = Color("#8d7560")
			c.hat = &"flat"
		&"castle_kitchen":
			# white with blue stripes, a red neckerchief and a tall hat one sees over every kettle
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f2eee2")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3d5a86") if female else Color("#4c5568")
			c.apron = Color("#dfe6ee")
			c.bib = true
			c.boots = Color("#5a3b25")
			c.hat = &"cook"
		&"bakery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#ead9b6")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4540")
			c.apron = Color("#fbfaf6")
			c.bib = true
			c.hat = &"baker"
		&"storehouse":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#80562f")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4b4440")
			c.bare_arms = not female
		&"cart_shed":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#a5803c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4b4846")
			c.coat = Color("#3f6141")
			c.gloves = Color("#5b4030")
			c.hat = &"felt"
		&"shipyard", &"big_shipyard":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e3d6b8")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3f5878")
			c.apron = Color("#4b3a30")
			c.bib = true
			c.hat = &"linen_scarf"
		&"harbour_store":
			# dockers: rolled-up sleeves, a leather vest and a blue neckerchief
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#e6d9bd")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3e5a52")
			c.vest = Color("#7a4a28")
			c.gloves = Color("#5b4030")
			c.boots = Color("#3d2a1e")
			c.bare_arms = not female
			c.hat = &"flat"
		&"harbour_crane":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#6f8fae")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6a4a30")
			c.apron = Color("#8a6a42")
			c.bare_arms = not female
			c.hat = &"linen_scarf" if female else &"brown_cap"
		&"guest_spice":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f3e2b8")
			c.lower = Tint.FIXED
			c.lower_color = Color("#6d2743")
			c.vest = Color("#d9822b")
			c.boots = Color("#7a4a28")
			c.hat = &"yellow_scarf"
		&"guest_glass":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#f1f4ee")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4b5a5e")
			c.vest = Color("#2d9a9c")
			c.gloves = Color("#e9dcc0")
			c.hat = &"white_cap"
		&"guest_garden":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efd9df")
			c.lower = Tint.FIXED
			c.lower_color = Color("#7b6a94")
			c.apron = Color("#7fa66b")
			c.bib = true
			c.hat = &"straw_green"
		&"guest_north":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#8ea4b5")
			c.lower = Tint.FIXED
			c.lower_color = Color("#4a4038")
			c.coat = Color("#5c5148")
			c.gloves = Color("#e9dcc0")
			c.boots = Color("#3d2f26")
			c.hat = &"knitted"
		&"net_house":
			# yellow oilskins
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#34507a")
			c.lower = Tint.FIXED
			c.lower_color = Color("#d9a92c")
			c.coat = Color("#eab93a")
			c.boots = Color("#3c4148")
			c.hat = &"souwester"
		&"hunter_lodge":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#cbb48c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#465061")
			c.vest = Color("#7a5232")
			c.hat = &"hood"
		&"gatherer_hut":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe4c8")
			c.lower = Tint.FIXED
			c.lower_color = Color("#7a5236") if female else Color("#6a5a3c")
			c.apron = WHITE if female else Color.TRANSPARENT
			c.vest = Color("#6f4a2e") if female else Color("#5f7a3f")
			c.hat = &"white_scarf" if female else &"straw"
		&"tannery":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#c2622c")
			c.lower = Tint.FIXED
			c.lower_color = Color("#5a3b2a") if female else Color("#45423f")
			c.apron = Color("#6e4129")
			c.bib = true
			c.hat = &"khaki_scarf"
		&"shoemaker":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#3f8088")
			c.lower = Tint.FIXED
			c.lower_color = Color("#34475e")
			c.apron = Color("#b39a70")
			c.bib = true
			c.hat = &"khaki_cap"
		&"tailor":
			c.shirt = Tint.FIXED
			c.shirt_color = Color("#efe6d0")
			c.vest = Color("#7a3550")
			c.lower = Tint.FIXED
			c.lower_color = Color("#3b3a40")
			c.apron = LINEN if female else Color.TRANSPARENT
	return c


# --- pieces ------------------------------------------------------------------------------------------------

## A box from (x0, y0, z0) to (x1, y1, z1) in cubes. fine: only close to the camera.
func _b(bone: Bone, tint: Tint, c: Color, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, fine := true) -> void:
	if fine and not _detail:
		return
	var lo := Vector3(x0, y0, z0) * CUBE
	var hi := Vector3(x1, y1, z1) * CUBE
	for axis: int in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis + 1) % 3] = hi[(axis + 1) % 3] - lo[(axis + 1) % 3]
		v[(axis + 2) % 3] = hi[(axis + 2) % 3] - lo[(axis + 2) % 3]
		for way: int in 2:
			var from := lo
			var n := Vector3.ZERO
			n[axis] = 1.0 if way else -1.0
			if way:
				from[axis] = hi[axis]
			var start := _vertices.size()
			_vertices.append_array([from, from + u, from + u + v, from + v])
			for i: int in 4:
				_normals.append(n)
				_colors.append(c)
				_uv.append(Vector2(tint, bone))
			if way:
				_indices.append_array([start, start + 2, start + 1, start, start + 3, start + 2])
			else:
				_indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])


## Half of a bow's string: the first end belongs to the bow, the second to the arrow.
func _string(from: Vector3, to: Vector3) -> void:
	for side: Vector3 in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0)]:
		var start := _vertices.size()
		_vertices.append_array([(from + side) * CUBE, (from - side) * CUBE, (to - side) * CUBE, (to + side) * CUBE])
		for i: int in 4:
			_normals.append(Vector3.UP)
			_colors.append(LINEN)
			_uv.append(Vector2(Tint.FIXED, Bone.FOREARM_L if i < 2 else Bone.ARROW))
		_indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])


func _build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _dark(c: Color, k := 0.82) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


func _body(outfit: StringName, female: bool) -> void:
	var c := clothes(outfit, female)
	_legs(c, outfit, female and outfit not in [&"hunter_lodge", &"watch_house", SERGEANT, RECRUIT, RECRUIT_HELMET, PADDED, SOLDIER, CASTLE_SERGEANT, ARCHER, GUNNER, VETERAN] or outfit == ROBE)
	_torso(c, outfit, female)
	for side: int in 2:
		_arm(c, side, outfit)
	_face(female, outfit)
	if c.hat != &"":
		_hat(c.hat)


func _legs(c: Clothes, outfit: StringName, female: bool) -> void:
	for side: int in 2:
		var x := -4.6 if side == 0 else 0.6
		var shin: Bone = [Bone.SHIN_L, Bone.SHIN_R][side]
		var thigh: Bone = [Bone.THIGH_L, Bone.THIGH_R][side]
		var tint := Tint.SKIN if female else c.lower
		var color := ONE if female else c.lower_color
		if female:
			_b(shin, tint, color, x + 0.6, 2.0, -1.4, x + 3.4, 7.5, 1.4)
			_b(shin, Tint.SHAFT, c.boots, x + 0.2, 0.6, -1.9, x + 3.8, 2.8, 2.0, false)
			_b(shin, Tint.SHOE, _dark(c.boots), x + 0.2, 0.0, -1.9, x + 3.8, 0.6, 3.6)
			_b(shin, Tint.SHOE, c.boots, x + 0.4, 0.6, 2.0, x + 3.6, 1.7, 3.4)
			continue
		_b(thigh, tint, color, x, 6.6, -2.1, x + 4.0, 13.2, 2.1, false)
		if outfit == CHILD:
			_b(shin, Tint.SKIN, ONE, x + 0.4, 2.0, -1.7, x + 3.6, 7.0, 1.7, false)
			_b(shin, tint, color, x - 0.1, 5.6, -2.15, x + 4.1, 7.6, 2.15)
		else:
			_b(shin, tint, color, x + 0.05, 5.0, -2.05, x + 3.95, 7.6, 2.05, false)
			_b(shin, Tint.SHAFT, _light(c.boots), x - 0.2, 4.4, -2.35, x + 4.2, 5.6, 2.35)
			_b(shin, Tint.SHAFT, c.boots, x + 0.1, 1.0, -2.0, x + 3.9, 4.6, 2.0, false)
		_b(shin, Tint.SHOE, _dark(c.boots, 0.7), x, 0.0, -2.1, x + 4.0, 0.6, 4.1)
		_b(shin, Tint.SHOE, c.boots, x + 0.1, 0.6, -2.0, x + 3.9, 2.0, 2.9)
		_b(shin, Tint.SHOE, c.boots, x + 0.4, 0.6, 2.9, x + 3.6, 1.4, 3.9)
	if female:
		# a skirt in rings that get wider, open below
		var top := 14.6
		if not _detail:
			_b(Bone.SKIRT, c.lower, c.lower_color, -5.0, 8.6, -3.7, 5.0, 14.6, 3.7, false)
			_b(Bone.SKIRT, c.lower, _dark(c.lower_color, 0.95), -6.6, 3.2, -4.9, 6.6, 8.8, 4.9, false)
		for i: int in 4 if _detail else 0:
			var half := 4.6 + i * 0.7
			var low := 3.2 + (3 - i) * 2.9
			_b(Bone.SKIRT, c.lower, c.lower_color if i % 2 == 0 else _dark(c.lower_color, 0.95), -half, low, -half * 0.74, half, top, half * 0.74)
			top = low + 0.2
		# folds
		for i: int in 5:
			var fx := -5.6 + i * 2.6
			_b(Bone.SKIRT, c.lower, _dark(c.lower_color, 0.8), fx, 3.3, -5.12, fx + 0.6, 8.6, -5.0)
			if c.apron.a == 0.0:
				_b(Bone.SKIRT, c.lower, _dark(c.lower_color, 0.8), fx, 3.3, 5.0, fx + 0.6, 8.6, 5.12)
		_b(Bone.SKIRT, c.lower, _dark(c.lower_color, 0.85), -6.75, 3.1, -5.05, 6.75, 3.8, 5.05)
	elif c.apron.a > 0.0:
		# hangs over the thighs
		_b(Bone.SKIRT, Tint.FIXED, c.apron, -4.4, 6.8, 2.5, 4.4, 13.6, 3.2, false)
		_b(Bone.SKIRT, Tint.FIXED, _dark(c.apron, 0.88), -4.4, 6.8, 3.2, 4.4, 7.4, 3.3)
	if female and c.apron.a > 0.0:
		_b(Bone.SKIRT, Tint.FIXED, c.apron, -3.4, 9.0, 3.6, 3.4, 14.8, 4.1, false)
		_b(Bone.SKIRT, Tint.FIXED, c.apron, -3.9, 5.2, 4.5, 3.9, 9.0, 5.3, false)
		_b(Bone.SKIRT, Tint.FIXED, _dark(c.apron, 0.88), -3.9, 5.2, 5.3, 3.9, 5.8, 5.4)
		_b(Bone.SKIRT, Tint.FIXED, _dark(c.apron, 0.9), -1.4, 6.0, 5.3, -0.9, 9.0, 5.38)
		_b(Bone.SKIRT, Tint.FIXED, _dark(c.apron, 0.9), 1.6, 6.8, 5.3, 2.0, 9.0, 5.38)


static func _light(c: Color, k := 1.22) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))


func _torso(c: Clothes, outfit: StringName, female: bool) -> void:
	var t := Bone.TORSO
	var wide := 4.5 if female else 5.0
	var low := 13.6 if female else 12.6
	# the shirt; shoulders a little rounded
	_b(t, c.shirt, c.shirt_color, -wide, low, -2.7, wide, 22.6, 2.7, false)
	_b(t, c.shirt, c.shirt_color, -wide + 0.7, 22.6, -2.3, wide - 0.7, 23.4, 2.3)
	_b(t, c.shirt, _dark(c.shirt_color, 0.92), -2.2, 23.0, -2.2, 2.2, 23.9, 2.2)
	# open at the neck
	if outfit != &"fisher_hut":
		_b(t, Tint.SKIN, ONE, -1.4, 22.4, 2.0, 1.4, 23.45, 2.75)
		_b(t, Tint.SKIN, ONE, -0.8, 21.4, 2.0, 0.8, 22.4, 2.76)
	else:
		# a thick sweater with ribs and a high collar
		_b(t, c.shirt, _light(c.shirt_color, 1.12), -2.6, 22.9, -2.6, 2.6, 24.4, 2.6)
		for i: int in 4:
			_b(t, c.shirt, _dark(c.shirt_color, 0.86), -wide - 0.05, 14.6 + i * 2.0, -2.78, wide + 0.05, 15.0 + i * 2.0, 2.78)
		_b(t, c.shirt, _light(c.shirt_color, 1.12), -wide - 0.2, low, -2.9, wide + 0.2, 13.8, 2.9)
	if c.spots.a > 0.0:
		for i: int in 3:
			_b(t, Tint.FIXED, c.spots, -1.9 + i * 1.5, 14.0, 2.7, -1.5 + i * 1.5, 22.0, 2.74)
		for i: int in 4:
			_b(t, Tint.FIXED, c.spots, -1.9, 15.0 + i * 2.0, 2.7, 1.9, 15.4 + i * 2.0, 2.75)
	if female:
		_b(t, c.shirt if c.vest.a == 0.0 else Tint.SHIRT if outfit == PLAIN else Tint.FIXED, c.shirt_color if c.vest.a == 0.0 else c.vest,
			-3.9, 18.4, 2.6, 3.9, 21.2, 3.5)
	if c.vest.a > 0.0:
		var tint := Tint.SHIRT if female and outfit == PLAIN else Tint.FIXED
		if female:
			# a laced bodice
			_b(t, tint, c.vest, -4.75, 14.4, -2.95, 4.75, 21.6, 2.95, false)
			_b(t, tint, c.vest, -4.7, 21.6, -2.9, -2.6, 23.2, 2.9)
			_b(t, tint, c.vest, 2.6, 21.6, -2.9, 4.7, 23.2, 2.9)
			for i: int in 4:
				_b(t, Tint.FIXED, GOLD, -0.7, 15.2 + i * 1.5, 2.95, 0.7, 15.6 + i * 1.5, 3.1 if i < 2 else 3.6)
			_b(t, tint, _dark(c.vest, 0.6), -0.3, 14.6, 2.9, 0.3, 21.2, 3.02)
		else:
			_b(t, tint, c.vest, -5.25, 12.2, -2.95, 5.25, 23.0, 2.0, false)
			for s: int in [-1, 1]:
				_b(t, tint, c.vest, minf(s * 1.9, s * 5.25), 12.2, 1.9, maxf(s * 1.9, s * 5.25), 23.1, 2.98, false)
				_b(t, tint, _dark(c.vest), minf(s * 1.9, s * 2.3), 12.2, 2.95, maxf(s * 1.9, s * 2.3), 22.4, 3.08)
				_b(t, tint, _dark(c.vest), minf(s * 3.0, s * 4.6), 16.2, 2.95, maxf(s * 3.0, s * 4.6), 16.8, 3.08)
	if c.bib:
		_b(t, Tint.FIXED, c.apron, -3.2, 13.6, 2.6, 3.2, 20.8, 3.15, false)
		_b(t, Tint.FIXED, _dark(c.apron, 0.88), -3.2, 20.2, 3.1, 3.2, 20.8, 3.25)
		for s: int in [-1, 1]:
			_b(t, Tint.FIXED, _dark(c.apron), minf(s * 2.4, s * 3.2), 20.6, 2.6, maxf(s * 2.4, s * 3.2), 23.5, 2.85)
			_b(t, Tint.FIXED, _dark(c.apron), minf(s * 2.4, s * 3.2), 22.9, -2.4, maxf(s * 2.4, s * 3.2), 23.55, 2.8)
			# tied behind
			_b(t, Tint.FIXED, _dark(c.apron), s * 0.9 - 0.7, 13.6, -3.15, s * 0.9 + 0.7, 14.8, -2.7)
			_b(t, Tint.FIXED, _dark(c.apron), s * 0.8 - 0.25, 11.6, -3.3, s * 0.8 + 0.25, 13.8, -3.0)
		_b(t, Tint.FIXED, _dark(c.apron), -wide - 0.12, 13.9, -2.82, wide + 0.12, 14.6, 2.82)
		_b(t, Tint.FIXED, _light(c.apron, 1.12), -1.4, 15.4, 3.1, 1.4, 17.2, 3.25)
	elif c.apron.a > 0.0:
		_b(t, Tint.FIXED, _dark(c.apron, 0.9), -wide - 0.3, 14.0, -3.0, wide + 0.3, 14.9, 3.05)
		_b(t, Tint.FIXED, _dark(c.apron, 0.9), -1.3, 13.4, -3.4, 1.3, 15.2, -2.9)
	elif outfit == ROBE:
		# crossed over in front, a cord with its ends hanging down
		for i: int in 5:
			_b(t, Tint.FIXED, _dark(c.shirt_color, 0.86), -2.6 + i * 1.0, 21.6 - i * 1.5, 2.7, -1.2 + i * 1.0, 23.4 - i * 1.5, 2.95 if not female or i > 2 else 3.7)
		_b(t, Tint.FIXED, Color("#7f9fb5"), -wide - 0.3, 14.0, -3.0, wide + 0.3, 14.8, 3.05)
		for x: float in [0.4, 1.5]:
			_b(Bone.SKIRT, Tint.FIXED, Color("#7f9fb5"), x, 8.8, 5.0, x + 0.6, 14.4, 5.35)
	elif outfit != &"fisher_hut":
		_b(t, Tint.FIXED, LEATHER_DARK, -wide - 0.3, 13.8, -3.0, wide + 0.3, 14.8, 3.05, false)
		_b(t, Tint.FIXED, GOLD, -0.9, 13.7, 3.0, 0.9, 14.9, 3.2)
	if outfit == &"tavern" or outfit == &"inn":
		# a towel over the left shoulder
		_b(t, Tint.FIXED, WHITE, -4.6, 23.0, -2.9, -2.4, 23.7, 3.0)
		_b(t, Tint.FIXED, WHITE, -4.6, 18.6, 2.9, -2.4, 23.4, 3.5)
		_b(t, Tint.FIXED, WHITE, -4.6, 19.4, -3.4, -2.4, 23.4, -2.8)
		_b(t, Tint.FIXED, Color("#7fa3c4"), -4.62, 19.2, 3.48, -2.38, 19.8, 3.56)
	if c.coat.a > 0.0:
		_b(t, Tint.FIXED, c.coat, -5.3, 11.6, -3.05, 5.3, 23.1, 1.9, false)
		var hem := 12.4 if outfit == SAILOR else 9.4
		for s: int in [-1, 1]:
			_b(t, Tint.FIXED, c.coat, minf(s * 2.2, s * 5.3), 11.6, 1.8, maxf(s * 2.2, s * 5.3), 23.15, 3.1, false)
			_b(t, Tint.FIXED, _light(c.coat, 1.2), minf(s * 1.6, s * 2.9), 18.6, 2.9, maxf(s * 1.6, s * 2.9), 23.2, 3.3)
			for i: int in 3:
				_b(t, Tint.FIXED, GOLD, s * 3.4 - 0.25, 13.6 + i * 1.8, 3.05, s * 3.4 + 0.25, 14.1 + i * 1.8, 3.25)
			if hem < 12.0:
				_b(Bone.SKIRT, Tint.FIXED, c.coat, minf(s * 1.8, s * 5.35), 8.0, 2.2, maxf(s * 1.8, s * 5.35), 13.0, 3.15 if not female else 5.1)
		if hem < 12.0:
			_b(Bone.SKIRT, Tint.FIXED, _dark(c.coat, 0.94), -5.4, 7.6, -3.2 if not female else -5.0, 5.4, 13.4, -2.0, false)
	match outfit:
		&"field", PLAIN_LIGHT when not female or outfit == &"field":
			# braces
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, LEATHER_DARK, s * 2.7 - 0.45, 14.4, 2.65, s * 2.7 + 0.45, 23.5, 2.85 if not female else 3.6)
				_b(t, Tint.FIXED, LEATHER_DARK, s * 2.7 - 0.45, 23.0, -2.4, s * 2.7 + 0.45, 23.6, 2.8)
				for i: int in 5:
					var bx := s * (2.7 - i * 1.3)
					_b(t, Tint.FIXED, LEATHER_DARK, bx - 0.7, 21.4 - i * 1.8, -2.85, bx + 0.7, 23.4 - i * 1.8, -2.65)
		&"battery":
			# brass buttons in two rows, a white belt across, a horn of powder at the hip
			for s: int in [-1, 1]:
				for i: int in 3:
					_b(t, Tint.FIXED, GUARD_GOLD, s * 2.4 - 0.4, 15.6 + i * 2.4, 2.9, s * 2.4 + 0.4, 16.4 + i * 2.4, 3.6)
			for i: int in 5:
				_b(t, Tint.FIXED, WHITE, -3.6 + i * 1.5, 14.4 + i * 1.75, 3.0, -1.9 + i * 1.5, 16.6 + i * 1.75, 3.45)
			_b(t, Tint.FIXED, LEATHER, -5.3, 12.8, -3.1, 5.3, 13.9, 3.3)
			_b(t, Tint.FIXED, Color("#e6d8b4"), 5.0, 11.0, -0.6, 6.4, 14.6, 1.6)
			_b(t, Tint.FIXED, GUARD_GOLD, 5.1, 10.2, 0.2, 6.3, 11.0, 1.9)
		&"watch_house", SERGEANT:
			_guard(outfit == SERGEANT, female)
		RECRUIT, RECRUIT_HELMET:
			# a blue cloth around the neck, so that one sees whose side the bucket is on
			_b(t, Tint.FIXED, CASTLE_BLUE, -3.6, 21.8, -3.4, 3.6, 23.8, 3.7)
			_b(t, Tint.FIXED, _light(CASTLE_BLUE, 1.15), -1.3, 18.8, 3.0 if not female else 3.5, 1.3, 22.0, 3.8)
			_b(t, Tint.FIXED, LEATHER, -5.2, 12.6, -3.2, 5.2, 13.8, 3.3)
			_b(t, Tint.FIXED, GUARD_GOLD, -0.9, 12.5, 3.3, 0.9, 13.9, 3.6)
		PADDED, SOLDIER, CASTLE_SERGEANT:
			_soldier(outfit, female)
		ARCHER:
			_archer(female)
		GUNNER:
			_gunner(female)
		VETERAN:
			_veteran(female)
		&"harbour_office":
			# a white cravat, golden shoulders and cuffs, a sash
			_b(t, Tint.FIXED, WHITE, -1.5, 20.2, 2.9, 1.5, 23.6, 3.7)
			_b(t, Tint.FIXED, _dark(WHITE, 0.9), -1.0, 18.6, 2.9, 1.0, 20.4, 3.5)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, GOLD, minf(s * 3.6, s * 6.3), 23.0, -1.8, maxf(s * 3.6, s * 6.3), 23.9, 1.8)
				_b(t, Tint.FIXED, _dark(GOLD, 0.85), minf(s * 5.9, s * 6.6), 22.0, -1.7, maxf(s * 5.9, s * 6.6), 23.2, 1.7)
			_b(t, Tint.FIXED, Color("#e3b23f"), -5.4, 12.9, -3.15, 5.4, 14.0, 3.35)
		GOVERNOR:
			# lace at the neck, a golden sash across the chest, braid on the shoulders and along the coat
			_b(t, Tint.FIXED, WHITE, -1.7, 20.4, 2.9, 1.7, 23.7, 3.8 if not female else 4.2)
			_b(t, Tint.FIXED, _dark(WHITE, 0.9), -1.2, 18.4, 2.9, 1.2, 20.6, 3.6 if not female else 4.0)
			var sash := Color("#e3b23f")
			for i: int in 7:
				_b(t, Tint.FIXED, sash if i % 2 else _light(sash, 1.08), 3.0 - i * 1.15, 21.6 - i * 1.35, 3.0, 5.2 - i * 1.15, 23.4 - i * 1.35, 3.45 if not female or i > 2 else 4.0)
				_b(t, Tint.FIXED, sash if i % 2 else _light(sash, 1.08), 3.0 - i * 1.15, 21.6 - i * 1.35, -3.4, 5.2 - i * 1.15, 23.4 - i * 1.35, -3.0)
			_b(t, Tint.FIXED, sash, -5.9, 10.4, -1.2, -5.1, 14.6, 1.6)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, GOLD, minf(s * 3.8, s * 6.6), 23.0, -1.9, maxf(s * 3.8, s * 6.6), 24.0, 1.9)
				for i: int in 4:
					_b(t, Tint.FIXED, _dark(GOLD, 0.85 + 0.1 * (i % 2)), minf(s * 6.0, s * 7.0), 21.8, -1.9 + i * 0.98, maxf(s * 6.0, s * 7.0), 23.2, -1.1 + i * 0.98)
				_b(Bone.SKIRT, Tint.FIXED, GOLD, minf(s * 1.7, s * 2.3), 7.9, 2.4, maxf(s * 1.7, s * 2.3), 13.2, 3.3 if not female else 5.25)
				_b(Bone.SKIRT, Tint.FIXED, GOLD, minf(s * 1.7, s * 5.45), 7.8, 2.4, maxf(s * 1.7, s * 5.45), 8.5, 3.3 if not female else 5.25)
			_b(Bone.SKIRT, Tint.FIXED, GOLD, -5.5, 7.5, -3.32 if not female else -5.12, 5.5, 8.2, -2.0)
			_b(t, Tint.FIXED, _dark(_coat, 0.8), -0.25, 11.6, -3.15, 0.25, 22.8, -3.0)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, GOLD, s * 1.2 - 0.4, 13.6, -3.3, s * 1.2 + 0.4, 14.4, -3.0)
		&"fish_market":
			# a striped shirt under the apron, and a small wooden fish on a string
			for i: int in 3:
				for s: int in [-1, 1]:
					_b(t, Tint.FIXED, Color("#5b83ad"), minf(s * 3.0, s * 4.75), 15.6 + i * 2.6, -2.75, maxf(s * 3.0, s * 4.75), 16.5 + i * 2.6, 2.72)
			_b(t, Tint.FIXED, Color("#f3c75a"), -1.0, 19.2, 3.1, 0.8, 20.0, 3.6)
			_b(t, Tint.FIXED, Color("#d9a63c"), 0.8, 18.9, 3.1, 1.4, 20.3, 3.5)
		&"cart_shed":
			_b(t, Tint.FIXED, RED, -2.7, 22.7, -2.7, 2.7, 24.0, 3.1, false)
			_b(t, Tint.FIXED, _dark(RED), -1.0, 20.6, 2.9, 1.0, 22.9, 3.5)
		&"storehouse":
			# a strap across the chest
			for i: int in 7:
				_b(t, Tint.FIXED, LEATHER_DARK, -4.6 + i * 1.3, 21.2 - i, 2.65, -2.9 + i * 1.3, 22.6 - i, 2.9 if not female or i > 3 else 3.7)
		&"harbour_store":
			_b(t, Tint.FIXED, Color("#34609c"), -2.8, 22.6, -2.8, 2.8, 23.9, 3.2, false)
			_b(t, Tint.FIXED, Color("#294d80"), -1.0, 20.4, 2.95, 1.0, 22.8, 3.5)
			# leather on the shoulder that carries
			_b(t, Tint.FIXED, LEATHER_DARK, 2.2, 22.6, -2.9, 5.4, 23.7, 2.9)
		SAILOR:
			for i: int in 4:
				_b(t, Tint.FIXED, Color("#5b83ad"), -2.3, 15.4 + i * 1.7, 2.7, 2.3, 16.1 + i * 1.7, 2.85)
			_b(t, Tint.FIXED, RED, -2.8, 22.6, -2.8, 2.8, 23.8, 3.3)
			_b(t, Tint.FIXED, _dark(RED), -0.8, 20.4, 3.0, 0.8, 22.8, 3.6)
		ELDER:
			if female:
				# a shawl over the shoulders
				_b(t, Tint.SHIRT, ONE, -5.6, 19.6, -3.3, 5.6, 23.3, 3.3, false)
				_b(t, Tint.SHIRT, _dark(ONE, 0.85), -3.4, 17.4, 3.0, 3.4, 19.8, 3.5)
				_b(t, Tint.SHIRT, _dark(ONE, 0.85), -4.0, 16.6, -3.4, 4.0, 19.8, -2.8)
		&"ore_mine":
			# the cape of the hood over the shoulders, a belt with a lantern
			_b(t, Tint.FIXED, MINER, -6.5, 20.4, -3.4, 6.5, 23.4, 3.4, false)
			_b(t, Tint.FIXED, _light(MINER, 1.12), -4.6, 23.0, -3.3, 4.6, 24.4, 3.5)
			for i: int in 5 if _detail else 0:
				_b(t, Tint.FIXED, _dark(MINER, 0.85), -5.9 + i * 2.5, 19.6, -3.3, -4.4 + i * 2.5, 20.5, 3.35)
			_b(t, Tint.FIXED, LEATHER_DARK, -4.7, 13.4, -3.0, 4.7, 14.5, 3.3)
			if _detail:
				_b(t, Tint.FIXED, IRON, 4.5, 10.8, 0.4, 6.1, 11.3, 2.4)
				_b(t, Tint.GLOW, Color("#ffc04a"), 4.7, 11.3, 0.6, 5.9, 12.8, 2.2)
				_b(t, Tint.FIXED, IRON, 4.5, 12.8, 0.4, 6.1, 13.4, 2.4)
		&"forge":
			# the bib of the apron, its straps, and soot
			var bib := Color("#5a3a26")
			_b(t, Tint.FIXED, bib, -3.0, 13.6, 3.0, 3.0, 21.4, 3.35)
			_b(t, Tint.FIXED, _dark(bib), -4.7, 13.6, -3.05, 4.7, 14.6, 3.4)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, _dark(bib), minf(s * 2.0, s * 3.0), 21.0, -3.1, maxf(s * 2.0, s * 3.0), 24.2, 3.3)
			for i: int in 4 if _detail else 0:
				_b(t, Tint.FIXED, Color("#33231a"), -2.4 + (i * 5) % 5, 15.4 + (i * 7) % 5, 3.33, -1.7 + (i * 5) % 5, 16.0 + (i * 7) % 5, 3.4)
		&"iron_works":
			# a scarf against the sparks, and what the sparks have done to the apron
			_b(t, Tint.FIXED, Color("#a8452f"), -3.4, 22.0, -3.2, 3.4, 23.9, 3.5)
			for i: int in 5 if _detail else 0:
				_b(t, Tint.FIXED, Color("#2c2624"), -2.7 + (i * 5) % 6, 14.6 + (i * 7) % 6, 3.15, -2.2 + (i * 5) % 6, 15.1 + (i * 7) % 6, 3.22)
		&"hunter_lodge":
			# a cloak over the shoulders and down the back, a belt across the chest, the quiver
			_b(t, Tint.FIXED, CLOAK, -6.6, 21.6, -3.4, 6.6, 23.5, 3.3, false)
			_b(t, Tint.FIXED, _light(CLOAK, 1.12), -4.4, 23.0, -3.3, 4.4, 24.5, 3.5)
			_b(t, Tint.FIXED, CLOAK, -5.6, 12.6 if _detail else 6.0, -4.0, 5.6, 22.0, -3.2, false)
			_b(Bone.SKIRT, Tint.FIXED, _dark(CLOAK, 0.92), -5.9, 5.4, -4.3, 5.9, 13.2, -3.3)
			for i: int in 3 if _detail else 0:
				_b(Bone.SKIRT, Tint.FIXED, _dark(CLOAK, 0.78), -4.2 + i * 3.8, 5.5, -4.42, -3.6 + i * 3.8, 13.0, -4.2)
			for i: int in 7 if _detail else 0:
				_b(t, Tint.FIXED, LEATHER_DARK, -4.6 + i * 1.3, 20.2 - i, 2.9, -2.9 + i * 1.3, 21.6 - i, 3.16 if not female or i > 3 else 3.75)
			for i: int in 5 if _detail else 0:
				_b(t, Tint.FIXED, LEATHER, 0.2 + i * 0.65, 14.6 + i * 1.9, -6.3, 3.0 + i * 0.65, 17.0 + i * 1.9, -4.0, i % 2 == 0)
			for i: int in 5 if _detail else 0:
				var ax := 3.0 + (i % 3) * 0.75
				_b(t, Tint.FIXED, HANDLE, ax, 24.0, -5.9 + i * 0.3, ax + 0.35, 27.4 + (i % 2) * 0.8, -5.5 + i * 0.3)
				_b(t, Tint.FIXED, WHITE, ax - 0.15, 26.4 + (i % 2) * 0.8, -6.0 + i * 0.3, ax + 0.5, 28.2 + (i % 2) * 0.8, -5.4 + i * 0.3)
		&"orchard":
			# the picking bag at the left hip, its strap across the chest and the back
			var bag := Color("#c9a56a")
			for i: int in 4:
				var x := 2.4 - i * 2.2
				var y := 20.6 - i * 2.05
				_b(t, Tint.FIXED, _dark(bag, 0.72), x, y, 2.95, x + 2.3, y + 2.3, 3.2 if not female or i > 2 else 3.75)
				_b(t, Tint.FIXED, _dark(bag, 0.72), x, y, -3.2, x + 2.3, y + 2.3, -2.9)
			_b(t, Tint.FIXED, _dark(bag, 0.72), 2.6, 22.9, -3.0, 4.6, 23.8, 3.1)
			_b(t, Tint.FIXED, bag, -7.6, 8.8, -0.6, -4.2, 14.2, 4.6, false)
			_b(t, Tint.FIXED, _light(bag, 1.1), -7.9, 13.6, -0.9, -3.9, 14.8, 4.9)
			for i: int in 3:
				_b(t, Tint.FIXED, [RED, GOLD, RED][i] as Color, -7.4 + (i % 2) * 1.7, 14.4, -0.4 + floorf(i / 2.0) * 2.4, -6.0 + (i % 2) * 1.7, 15.7, 1.5 + floorf(i / 2.0) * 2.4)
		&"hop_garden":
			# the hooked knife at the belt
			_b(t, Tint.FIXED, HANDLE, 4.6, 12.6, 1.8, 5.8, 15.4, 2.9)
			_b(t, Tint.FIXED, IRON_LIGHT, 4.9, 9.4, 2.0, 5.5, 12.6, 2.8)
			_b(t, Tint.FIXED, IRON_LIGHT, 4.9, 8.8, 2.8, 5.5, 9.8, 4.4)
		&"sheep_pasture":
			_cape(female)
		&"gatherer_hut":
			# the big basket on the back, with its straps
			_b(t, Tint.FIXED, Color("#c39a5c"), -3.9, 12.8, -8.4, 3.9, 22.4, -3.4, false)
			for i: int in 3 if _detail else 0:
				_b(t, Tint.FIXED, Color("#a67c42"), -4.1, 14.0 + i * 3.0, -8.6, 4.1, 15.2 + i * 3.0, -3.2)
			_b(t, Tint.FIXED, Color("#dab877"), -4.3, 22.0, -8.8, 4.3, 23.2, -3.2)
			_b(t, Tint.FIXED, Color("#5d4326"), -3.4, 23.2, -7.9, 3.4, 23.3, -4.1)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, LEATHER, s * 3.3 - 0.5, 15.0, 2.7, s * 3.3 + 0.5, 23.7, 2.95 if not female else 3.7)
				_b(t, Tint.FIXED, LEATHER, s * 3.3 - 0.5, 23.3, -3.4, s * 3.3 + 0.5, 23.8, 2.9)
		&"tannery":
			# stains of the liquor
			for i: int in 6:
				_b(t, Tint.FIXED, _dark(c.apron, 0.72 if i % 2 else 1.25), -2.8 + (i * 5) % 6, 14.4 + (i * 7) % 6, 3.15, -1.9 + (i * 5) % 6, 15.2 + (i * 7) % 6, 3.2)
		&"dye_house":
			# splashes on the apron and on what was a white shirt
			for i: int in 11:
				var u := (i * 7) % 11
				var v := (i * 5) % 11
				_b(t, Tint.FIXED, [Color("#24427f"), Color("#7fa3d6"), Color("#2f55a4")][i % 3], -4.0 + u * 0.7, 13.4 + v * 0.9, 2.7, -3.1 + u * 0.7, 14.3 + v * 0.9, 3.3 if not female else 3.9)
		&"spice_garden", &"spice_house":
			# crossed at the front, a dark red sash with its ends hanging, pale cuffs at the neck
			var sash := Color("#96262f")
			var edge := Color("#f3e2b4")
			for i: int in 5:
				_b(t, Tint.FIXED, edge, -2.9 + i * 0.95, 23.2 - i * 1.6, 2.75, -1.5 + i * 0.95, 24.6 - i * 1.6, 3.4 if not female else 3.95)
			for i: int in 2:
				_b(t, Tint.FIXED, edge, 1.5 - i * 0.8, 23.2 - i * 1.5, 2.75, 2.9 - i * 0.8, 24.6 - i * 1.5, 3.3 if not female else 3.85)
			_b(t, Tint.FIXED, sash, -4.35, 13.4, -3.45, 4.35, 15.7, 3.5)
			_b(t, Tint.FIXED, _dark(sash, 0.85), 1.4, 9.6, 3.2, 2.7, 15.2, 4.0)
			_b(t, Tint.FIXED, sash, 2.5, 10.4, 3.2, 3.6, 15.2, 3.9)
		&"olive_grove", &"oil_mill":
			# a linen cloth over one shoulder, knotted at the hip
			var linen := Color("#efe4c8")
			for i: int in 6:
				_b(t, Tint.FIXED, _dark(linen, 0.94) if i % 2 else linen, -3.4 + i * 1.05, 14.2 + i * 1.6, 2.7, -0.9 + i * 1.05, 16.2 + i * 1.6, 3.35 if not female else 3.95)
				_b(t, Tint.FIXED, _dark(linen, 0.94) if i % 2 else linen, -3.4 + i * 1.05, 14.2 + i * 1.6, -3.35, -0.9 + i * 1.05, 16.2 + i * 1.6, -2.7)
			_b(t, Tint.FIXED, linen, 1.9, 23.4, -3.3, 4.5, 24.1, 3.3)
			_b(t, Tint.FIXED, _dark(linen, 0.9), -4.6, 11.0, 0.4, -3.7, 15.2, 2.2)
		&"winery":
			# what splashed out of the tub
			for i: int in 7:
				_b(t, Tint.FIXED, Color("#9a5a7c") if i % 2 else Color("#c79ab0"), -2.9 + (i * 5) % 6, 14.4 + (i * 7) % 6, 3.15, -2.1 + (i * 5) % 6, 15.3 + (i * 7) % 6, 3.2)
		&"shoemaker":
			# tools in the pocket
			for i: int in 3:
				_b(t, Tint.FIXED, IRON if i != 1 else HANDLE, -1.2 + i * 0.9, 16.8, 3.2, -0.8 + i * 0.9, 18.4 - 0.5 * (i % 2), 3.4)
		&"tailor":
			# the measuring tape around the neck, a pincushion at the wrist
			var tape := Color("#e8bf3e")
			_b(t, Tint.FIXED, tape, -2.9, 22.9, -2.9, 2.9, 23.7, -2.3)
			for s: int in [-1, 1]:
				_b(t, Tint.FIXED, tape, s * 2.5 - 0.4, 16.2 if s > 0 else 17.6, 2.9, s * 2.5 + 0.4, 23.7, 3.2 if not female else 3.75)
				_b(t, Tint.FIXED, tape, s * 2.5 - 0.4, 23.2, -2.6, s * 2.5 + 0.4, 23.75, 3.1)
			_b(Bone.FOREARM_L, Tint.FIXED, RED, -8.6, 13.0, -1.0, -7.4, 14.6, 1.0)
			_b(Bone.FOREARM_L, Tint.FIXED, IRON_LIGHT, -8.9, 13.6, -0.2, -8.6, 13.9, 0.1)
		&"mill":
			# flour everywhere
			for i: int in 9:
				_b(t, Tint.FIXED, WHITE, -4.4 + (i * 7) % 9, 15.0 + (i * 5) % 8, 2.68, -3.7 + (i * 7) % 9, 15.6 + (i * 5) % 8, 2.78)


## Hangs down when the left forearm points ahead: down is -z here.
func _hand_lamp(x0: float, y0: float) -> void:
	var l := Bone.FOREARM_L
	var f := Tint.FIXED
	_b(l, f, IRON, x0 - 0.25, y0 - 0.25, -2.6, x0 + 0.25, y0 + 0.25, -0.6)
	_b(l, f, _dark(IRON, 0.7), x0 - 1.6, y0 - 1.6, -3.4, x0 + 1.6, y0 + 1.6, -2.6)
	_b(l, f, _dark(IRON, 0.7), x0 - 1.0, y0 - 1.0, -2.8, x0 + 1.0, y0 + 1.0, -2.0)
	_b(l, Tint.GLOW, Color("#ffc65a"), x0 - 1.05, y0 - 1.05, -6.8, x0 + 1.05, y0 + 1.05, -3.4, false)
	for x: float in [-1.35, 1.0]:
		for y: float in [-1.35, 1.0]:
			_b(l, f, _dark(IRON, 0.7), x0 + x, y0 + y, -6.8, x0 + x + 0.35, y0 + y + 0.35, -3.4)
	_b(l, f, _dark(IRON, 0.7), x0 - 1.6, y0 - 1.6, -7.6, x0 + 1.6, y0 + 1.6, -6.8)


## The padded coat with its seams; over it the blue of the castle with a golden sun; who leads has a breastplate and a cloak.
func _soldier(outfit: StringName, female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.15 if not female else 3.7
	var deep := 3.3 if not female else 5.25
	var seam := _dark(PADDING, 0.82)
	for s: int in [-1, 1]:
		# padded sleeves below the blue
		for y: float in ([15.6, 17.4] if outfit != CASTLE_SERGEANT else []) as Array[float]:
			_b(Bone.FOREARM_L if s < 0 else Bone.FOREARM_R, f, seam, minf(s * 4.9, s * 8.25), y - 2.2, -1.92, maxf(s * 4.9, s * 8.25), y - 1.8, 1.92)
		if outfit == CASTLE_SERGEANT:
			_b(Bone.UPPER_ARM_L if s < 0 else Bone.UPPER_ARM_R, f, _light(STEEL, 1.1), minf(s * 4.7, s * 8.9), 20.6, -2.4, maxf(s * 4.7, s * 8.9), 23.9, 2.4)
			_b(Bone.UPPER_ARM_L if s < 0 else Bone.UPPER_ARM_R, f, GUARD_GOLD, minf(s * 4.7, s * 9.0), 20.2, -2.45, maxf(s * 4.7, s * 9.0), 20.8, 2.45)
	_b(t, f, LEATHER, -5.5, 13.1, -3.3, 5.5, 14.4, front + 0.25)
	_b(t, f, IRON_LIGHT, -0.9, 12.9, front + 0.1, 0.9, 14.6, front + 0.5)
	if outfit == PADDED:
		for i: int in 5:
			_b(t, f, seam, -3.95 + i * 1.9, 14.6, front - 0.2, -3.6 + i * 1.9, 22.6, front + 0.1)
			_b(t, f, seam, -3.95 + i * 1.9, 14.6, -3.15, -3.6 + i * 1.9, 22.6, -2.9)
			_b(Bone.SKIRT, f, seam, -3.95 + i * 1.9, 7.4, 2.2, -3.6 + i * 1.9, 13.0, deep)
		_b(Bone.SKIRT, f, seam, -5.45, 7.1, 2.2, 5.45, 7.7, deep)
		_b(t, f, _dark(PADDING, 0.9), -3.5, 22.0, -3.3, 3.5, 23.8, 3.5)
		return
	_b(Bone.SKIRT, f, GUARD_GOLD, -5.5, 7.1, 2.2, 5.5, 7.9, deep)
	if outfit != CASTLE_SERGEANT:
		# under the cloak nobody sees it
		_b(Bone.SKIRT, f, GUARD_GOLD, -5.5, 7.1, -3.32 if not female else -5.12, 5.5, 7.9, -2.0)
		_b(t, f, PADDING, -3.4, 21.9, -3.3, 3.4, 23.8, 3.4)
	# the sun: on the chest, or golden on steel
	for d: Vector2 in [Vector2(0, 2.6), Vector2(0, -2.6), Vector2(2.6, 0), Vector2(-2.6, 0), Vector2(1.9, 1.9), Vector2(-1.9, 1.9), Vector2(1.9, -1.9), Vector2(-1.9, -1.9)]:
		_b(t, f, GUARD_GOLD, d.x - 0.45, 18.3 + d.y - 0.45, front - 0.1, d.x + 0.45, 18.3 + d.y + 0.45, front + 0.2)
	_b(t, f, _light(GUARD_GOLD, 1.08), -1.3, 17.0, front - 0.1, 1.3, 19.6, front + 0.35)
	if outfit == CASTLE_SERGEANT:
		# a long blue cloak with a golden hem, and the sword at the left side
		_b(t, f, CASTLE_BLUE, -5.9, 13.6, -4.5, 5.9, 23.4, -3.3, false)
		_b(Bone.SKIRT, f, _dark(CASTLE_BLUE, 0.92), -6.1, 4.6, -5.2, 6.1, 14.2, -4.0)
		_b(Bone.SKIRT, f, GUARD_GOLD, -6.15, 4.3, -5.3, 6.15, 5.2, -3.95)
		_b(t, f, CASTLE_BLUE, -5.6, 22.2, -4.0, 5.6, 24.0, 2.6)
		_b(t, f, GUARD_GOLD, -4.4, 22.3, 2.4, -3.0, 23.7, 3.3)
		_b(t, f, LEATHER_DARK, -6.5, 3.6, -2.9, -5.7, 13.6, -1.2)
		_b(t, f, GUARD_GOLD, -7.0, 13.4, -2.9, -5.2, 14.2, 0.4)
		_b(t, f, GUARD_GOLD, -6.5, 14.2, -1.8, -5.7, 16.6, -1.0)


## The short cape of the hood with a golden brooch, a belt, and a quiver over the right shoulder.
func _archer(female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.15 if not female else 3.7
	_b(t, f, CASTLE_BLUE, -6.5, 19.8, -3.6, 6.5, 23.5, front + 0.3, false)
	_b(t, f, _light(CASTLE_BLUE, 1.14), -4.6, 23.0, -3.4, 4.6, 24.4, front + 0.4)
	_b(t, f, GUARD_GOLD, -6.55, 19.4, -3.65, 6.55, 20.1, front + 0.35)
	_b(t, f, _light(GUARD_GOLD, 1.1), -1.0, 21.2, front + 0.2, 1.0, 23.2, front + 0.75)
	_b(t, f, _dark(CASTLE_BLUE, 0.9), -5.4, 9.0, -4.0, 5.4, 20.4, -3.2, false)
	_b(t, f, LEATHER, -5.4, 13.1, -3.25, 5.4, 14.3, front + 0.2)
	_b(t, f, IRON_LIGHT, -0.9, 12.9, front + 0.1, 0.9, 14.5, front + 0.45)
	# the quiver leans a little, so that a hand finds the arrows
	for i: int in 5:
		_b(t, f, LEATHER if i != 3 else GUARD_GOLD, -0.6 + i * 0.75, 12.0 + i * 2.3, -6.4, 2.4 + i * 0.75, 14.4 + i * 2.3, -3.9)
	for i: int in 4 if _detail else 2:
		var x := 3.0 + (i % 2) * 1.5
		var z := -5.9 + floori(i / 2.0) * 1.2
		_b(t, f, HANDLE, x, 23.4, z, x + 0.35, 27.0 + i % 3, z + 0.35)
		_b(t, f, WHITE if i != 1 else _light(CASTLE_BLUE, 1.5), x - 0.45, 25.6 + i % 3, z - 0.05, x + 0.8, 28.4 + i % 3, z + 0.4)
	for s: int in [-1, 1]:
		_b(Bone.FOREARM_L if s < 0 else Bone.FOREARM_R, f, LEATHER_LIGHT, minf(s * 4.95, s * 8.25), 12.9, -1.9, maxf(s * 4.95, s * 8.25), 16.2, 1.9)


## Soot on the apron, a belt with a horn of powder and a little hammer.
func _gunner(female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.3 if not female else 3.85
	var soot := Color("#3a2c22")
	for p: Vector3 in [Vector3(-2.2, 18.4, 1.5), Vector3(0.9, 16.2, 2.1), Vector3(1.6, 20.0, 1.0)]:
		_b(t, f, soot, p.x, p.y, front - 0.1, p.x + p.z, p.y + p.z * 0.8, front + 0.2)
	_b(t, f, LEATHER_DARK, -5.4, 13.0, -3.25, 5.4, 14.2, front + 0.2)
	_b(t, f, GUARD_GOLD, -0.9, 12.8, front + 0.1, 0.9, 14.4, front + 0.45)
	_b(t, f, Color("#e6d8b4"), 5.0, 10.4, -0.8, 6.5, 14.2, 1.4)
	_b(t, f, GUARD_GOLD, 5.1, 9.6, 0.0, 6.4, 10.5, 1.7)
	_b(t, f, HANDLE, -6.1, 8.0, -0.4, -5.3, 13.4, 0.4)
	_b(t, f, IRON, -6.6, 12.6, -1.2, -4.9, 14.0, 1.2)
	_b(t, f, CASTLE_BLUE, -3.5, 22.0, -3.3, 3.5, 23.8, 3.5)
	for s: int in [-1, 1]:
		_b(Bone.UPPER_ARM_L if s < 0 else Bone.UPPER_ARM_R, f, _dark(Color("#efe6cf"), 0.9), minf(s * 4.9, s * 8.35), 16.3, -1.95, maxf(s * 4.9, s * 8.35), 17.8, 1.95)


## Old steel with a dent, a cloak down to the heels with a grey collar, a golden brooch and three honours on the chest.
func _veteran(female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.15 if not female else 3.7
	var deep := 3.3 if not female else 5.25
	var cloak := Color("#1f3260")
	for s: int in [-1, 1]:
		_b(Bone.UPPER_ARM_L if s < 0 else Bone.UPPER_ARM_R, f, _light(STEEL, 1.12), minf(s * 4.7, s * 9.1), 19.6, -2.5, maxf(s * 4.7, s * 9.1), 23.4, 2.5)
		_b(Bone.FOREARM_L if s < 0 else Bone.FOREARM_R, f, STEEL, minf(s * 4.9, s * 8.35), 12.9, -1.95, maxf(s * 4.9, s * 8.35), 15.8, 1.95)
	_b(Bone.SKIRT, f, _dark(STEEL, 0.9), -5.5, 7.1, 2.2, 5.5, 8.2, deep)
	_b(t, f, LEATHER_DARK, -5.5, 13.1, -3.3, 5.5, 14.4, front + 0.25)
	_b(t, f, GUARD_GOLD, -1.0, 12.9, front + 0.1, 1.0, 14.6, front + 0.5)
	_b(t, f, _light(STEEL, 1.2), -0.4, 14.6, front - 0.1, 0.4, 21.8, front + 0.35)
	_b(t, f, _dark(STEEL, 0.62), 2.0, 15.6, front - 0.1, 3.6, 17.0, front + 0.12)
	for i: int in 3:
		_b(t, f, [GUARD_GOLD, CASTLE_BLUE, WHITE][i] as Color, -4.0 + i * 1.15, 18.4, front, -3.2 + i * 1.15, 20.2, front + 0.35)
	_b(t, f, cloak, -6.2, 13.6, -4.7, 6.2, 23.4, -3.3, false)
	_b(Bone.SKIRT, f, _dark(cloak, 0.92), -6.4, 2.6, -5.4, 6.4, 14.2, -4.1)
	# folds
	for i: int in 2 if _detail else 0:
		_b(t, f, _light(cloak, 1.16), -4.2 + i * 5.4, 13.9, -5.05, -1.2 + i * 5.4, 22.6, -4.6)
		_b(Bone.SKIRT, f, _light(cloak, 1.1), -4.4 + i * 5.4, 3.0, -5.8, -1.0 + i * 5.4, 14.0, -5.3)
	_b(Bone.SKIRT, f, GUARD_GOLD, -6.45, 2.2, -5.5, 6.45, 3.0, -4.05)
	_b(t, f, Color("#b9b6ae"), -5.9, 22.0, -4.3, 5.9, 24.3, 2.2)
	_b(t, f, _light(GUARD_GOLD, 1.1), -4.9, 21.6, 2.1, -3.1, 23.4, 3.5)
	_b(t, f, LEATHER_DARK, -6.6, 3.4, -2.9, -5.8, 13.6, -1.2)
	_b(t, f, GUARD_GOLD, -7.1, 13.4, -2.9, -5.3, 14.2, 0.4)
	_b(t, f, GUARD_GOLD, -6.6, 14.2, -1.8, -5.8, 16.6, -1.0)


## What belongs to the coat of a guard: steel shoulders, golden edges, a belt; and of the sergeant a sash and a sword.
func _guard(leads: bool, female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.15 if not female else 3.7
	var deep := 3.3 if not female else 5.25
	for s: int in [-1, 1]:
		# golden edges from the neck down to the hem
		_b(Bone.SKIRT, f, GUARD_GOLD, minf(s * 1.6, s * 2.3), 7.9, 2.4, maxf(s * 1.6, s * 2.3), 13.2, deep)
		_b(Bone.SKIRT, f, GUARD_GOLD, minf(s * 1.6, s * 5.45), 7.5, 2.2, maxf(s * 1.6, s * 5.45), 8.3, deep)
		_b(t, f, GUARD_GOLD, minf(s * 1.4, s * 2.0), 14.6, front - 0.1, maxf(s * 1.4, s * 2.0), 22.8, front + 0.2)
		_b(Bone.UPPER_ARM_L if s < 0 else Bone.UPPER_ARM_R, f, STEEL if not leads else GUARD_GOLD, minf(s * 4.9, s * 8.5), 20.9, -2.1, maxf(s * 4.9, s * 8.5), 23.7, 2.1)
		_b(Bone.FOREARM_L if s < 0 else Bone.FOREARM_R, f, GUARD_GOLD, minf(s * 4.9, s * 8.3), 14.2, -1.95, maxf(s * 4.9, s * 8.3), 14.9, 1.95)
	_b(Bone.SKIRT, f, GUARD_GOLD, -5.5, 7.1, -3.32 if not female else -5.12, 5.5, 7.9, -2.0)
	_b(t, f, LEATHER, -5.5, 13.3, -3.3, 5.5, 14.7, front + 0.25)
	_b(t, f, GUARD_GOLD, -1.0, 13.1, front + 0.1, 1.0, 14.9, front + 0.5)
	if not leads:
		return
	for i: int in 5:
		_b(t, f, GUARD_GOLD if i % 2 else _light(GUARD_GOLD, 1.1), 2.6 - i * 1.6, 21.0 - i * 1.75, 3.0, 5.0 - i * 1.6, 23.4 - i * 1.75, front + 0.35)
	_b(t, f, GUARD_GOLD, -4.6, 16.4, -3.5, 4.6, 18.6, -3.0)
	# the sword at the left side
	_b(t, f, LEATHER_DARK, -6.5, 3.6, -2.9, -5.7, 13.6, -1.2)
	_b(t, f, GUARD_GOLD, -7.0, 13.4, -2.9, -5.2, 14.2, 0.4)
	_b(t, f, GUARD_GOLD, -6.5, 14.2, -1.8, -5.7, 16.6, -1.0)


func _arm(c: Clothes, side: int, outfit: StringName) -> void:
	var upper: Bone = [Bone.UPPER_ARM_L, Bone.UPPER_ARM_R][side]
	var fore: Bone = [Bone.FOREARM_L, Bone.FOREARM_R][side]
	var x := -8.1 if side == 0 else 5.1
	var sleeve := c.coat if c.coat.a > 0.0 else c.shirt_color
	var tint := Tint.FIXED if c.coat.a > 0.0 else c.shirt
	if c.bare_arms:
		tint = Tint.SKIN
		sleeve = ONE
	_b(upper, tint, sleeve, x, 16.6, -1.7, x + 3.0, 22.8, 1.7, false)
	_b(upper, tint, sleeve, x + (0.6 if side == 0 else 0.0), 22.8, -1.4, x + (3.0 if side == 0 else 2.4), 23.3, 1.4)
	if c.spots.a > 0.0:
		for i: int in 3:
			_b(upper, Tint.FIXED, c.spots, x - 0.04, 18.0 + i * 1.7, -1.74, x + 3.04, 18.4 + i * 1.7, 1.74)
	var long := c.coat.a > 0.0 or outfit == &"fisher_hut" or outfit == ELDER
	if long:
		_b(fore, tint, sleeve, x + 0.05, 12.6, -1.65, x + 2.95, 17.2, 1.65, false)
		_b(fore, tint, _light(sleeve, 1.15), x - 0.15, 12.6, -1.85, x + 3.15, 13.8, 1.85)
	else:
		# rolled up to the elbow
		if not c.bare_arms:
			_b(upper, tint, _light(sleeve, 1.08) if tint == Tint.FIXED else _dark(ONE, 0.88), x - 0.25, 16.3, -1.95, x + 3.25, 17.6, 1.95)
		_b(fore, Tint.SKIN, ONE, x + 0.2, 12.6, -1.4, x + 2.8, 17.0, 1.4, false)
	if outfit == &"hunter_lodge":
		_b(fore, Tint.FIXED, LEATHER, x - 0.1, 12.8, -1.7, x + 3.1, 16.2, 1.7)
		_b(fore, Tint.FIXED, LEATHER_DARK, x - 0.2, 14.2, -1.8, x + 3.2, 14.8, 1.8)
	var hand := Tint.SKIN if c.gloves.a == 0.0 else Tint.FIXED
	var skin := ONE if c.gloves.a == 0.0 else c.gloves
	_b(fore, hand, skin, x + 0.1, 10.6, -1.5, x + 2.9, 12.9, 1.5, false)
	_b(fore, hand, _dark(skin, 0.93), x + (2.6 if side == 0 else -0.4), 11.2, 0.3, x + (3.4 if side == 0 else 0.4), 12.6, 1.5)
	if c.gloves.a > 0.0:
		_b(fore, hand, _light(skin), x - 0.15, 12.7, -1.75, x + 3.15, 14.2, 1.75)
	if c.bare_arms and outfit == &"dye_house":
		# as far as the vat is deep
		_b(fore, Tint.FIXED, _light(c.gloves, 1.12), x + 0.1, 12.8, -1.5, x + 2.9, 15.2, 1.5)
		_b(fore, Tint.FIXED, _light(c.gloves, 1.25), x + 0.4, 15.0, -1.45, x + 1.6, 16.0, 1.45)
	elif c.bare_arms:
		_b(fore, Tint.FIXED, LEATHER_DARK, x, 12.8, -1.6, x + 3.0, 14.4, 1.6)


func _face(female: bool, outfit: StringName) -> void:
	var h := Bone.HEAD
	_b(h, Tint.SKIN, _dark(ONE, 0.9), -1.7, 22.5, -1.7, 1.7, 25.7, 1.6, false)
	_b(h, Tint.SKIN, ONE, -4.0, 25.6, -3.8, 4.0, 33.4, 3.8, false)
	_b(h, Tint.SKIN, ONE, -3.2, 24.8, -3.0, 3.2, 25.6, 3.5)
	for s: int in [-1, 1]:
		_b(h, Tint.SKIN, _dark(ONE, 0.94), minf(s * 4.0, s * 4.6), 28.0, -0.9, maxf(s * 4.0, s * 4.6), 30.0, 0.7)
		# eye: white outside, dark towards the nose
		_b(h, Tint.EYE_WHITE, ONE, minf(s * 2.0, s * 2.7), 28.6, 3.7, maxf(s * 2.0, s * 2.7), 30.0, 3.86)
		_b(h, Tint.EYE, ONE, minf(s * 1.1, s * 2.0), 28.6, 3.7, maxf(s * 1.1, s * 2.0), 30.0, 3.88, false)
		_b(h, Tint.HAIR, _dark(ONE, 0.75 if not female else 1.0), minf(s * 0.9, s * 2.9), 30.6 if not female else 30.8, 3.7, maxf(s * 0.9, s * 2.9), 31.2, 4.0)
		if female or outfit in [CHILD, &"bakery"]:
			_b(h, Tint.SKIN, Color(1.12, 0.84, 0.8), minf(s * 2.2, s * 3.5), 27.1, 3.7, maxf(s * 2.2, s * 3.5), 28.1, 3.84)
	_b(h, Tint.SKIN, Color(1.05, 0.9, 0.86), -0.65, 27.4, 3.7, 0.65, 29.0, 4.6)
	_b(h, Tint.SKIN, Color(1.0, 0.62, 0.58) if female else Color(0.92, 0.66, 0.6), -1.1, 26.0, 3.7, 1.1, 26.5, 3.86)
	if outfit == &"shoemaker" and not female:
		# round glasses
		for s: int in [-1, 1]:
			for r: Array in [[0.7, 3.0, 28.0, 28.35], [0.7, 3.0, 30.25, 30.6], [0.7, 1.0, 28.35, 30.25], [2.7, 3.0, 28.35, 30.25]]:
				_b(h, Tint.FIXED, GOLD, minf(s * float(r[0]), s * float(r[1])), r[2], 3.9, maxf(s * float(r[0]), s * float(r[1])), r[3], 4.25)
			_b(h, Tint.FIXED, GOLD, minf(s * 3.0, s * 4.2), 29.6, 3.7, maxf(s * 3.0, s * 4.2), 29.9, 4.1)
		_b(h, Tint.FIXED, GOLD, -0.7, 29.5, 4.0, 0.7, 29.85, 4.25)
	for s: int in [-1, 1]:  # the corners go up: a friendly face
		_b(h, Tint.SKIN, Color(1.0, 0.62, 0.58) if female else Color(0.92, 0.66, 0.6), minf(s * 1.1, s * 1.6), 26.3, 3.7, maxf(s * 1.1, s * 1.6), 26.8, 3.86)


# --- hair --------------------------------------------------------------------------------------------------

func _hair(style: StringName) -> void:
	var h := Bone.HEAD
	var t := Tint.HAIR
	var shade := _dark(ONE, 0.9)
	if style == &"bald":
		for s: int in [-1, 1]:
			_b(h, t, ONE, minf(s * 3.8, s * 4.5), 28.6, -4.0, maxf(s * 3.8, s * 4.5), 31.4, 0.4)
		_b(h, t, shade, -4.2, 27.4, -4.4, 4.2, 31.4, -3.6)
		return
	if style in [&"under", &"under_bun"]:
		_b(h, t, ONE, -4.3, 27.4 if style == &"under" else 26.4, -4.3, 4.3, 32.0, -2.4, false)
		for s: int in [-1, 1]:
			_b(h, t, shade, minf(s * 3.8, s * 4.75), 28.4 if style == &"under" else 26.2, -3.0, maxf(s * 3.8, s * 4.75), 32.0, 2.4 if style == &"under_bun" else 1.4)
		if style == &"under_bun":
			_b(h, t, ONE, -4.2, 30.6, 3.4, 4.2, 32.0, 4.1)
			_b(h, t, shade, -1.7, 26.2, -6.2, 1.7, 29.2, -4.2)
		return
	# a cap of hair, in steps towards the top
	_b(h, t, ONE, -4.5, 30.6, -4.5, 4.5, 33.6, 3.9, false)
	_b(h, t, ONE, -4.0, 33.6, -4.0, 4.0, 34.5, 3.6)
	_b(h, t, ONE, -3.0, 34.5, -3.0, 3.0, 35.0, 2.6)
	_b(h, t, shade, -4.4, 27.2, -4.6, 4.4, 31.0, -3.0, false)
	for s: int in [-1, 1]:
		_b(h, t, shade, minf(s * 3.9, s * 4.55), 28.8 if style != &"long" else 24.4, -3.4, maxf(s * 3.9, s * 4.55), 31.0, -0.6)
	match style:
		&"short":
			_b(h, t, ONE, -4.2, 31.8, 3.6, 0.6, 33.8, 4.5)
			_b(h, t, ONE, 0.6, 32.4, 3.6, 4.2, 34.0, 4.4)
			_b(h, t, shade, -4.55, 29.6, -0.6, -3.9, 31.4, 1.6)
			_b(h, t, shade, 3.9, 29.6, -0.6, 4.55, 31.4, 1.6)
		&"parted":
			_b(h, t, ONE, -4.4, 31.4, 3.4, -1.0, 34.2, 4.6)
			_b(h, t, shade, -4.9, 30.6, -3.0, -4.3, 33.4, 3.4)
			_b(h, t, ONE, 0.0, 34.0, -2.6, 3.8, 35.2, 3.8)
			_b(h, t, shade, -4.0, 26.4, -4.8, 4.0, 28.0, -3.2)
		&"curly", &"curls":
			for i: int in 15:
				var x := -4.4 + (i % 5) * 1.9
				@warning_ignore("integer_division")
				var row := i / 5
				_b(h, t, ONE if (i + row) % 2 else shade, x - 0.6, 33.2 + 0.7 * ((i * 3) % 2), -4.4 + row * 3.0, x + 1.6, 35.3 + 0.5 * ((i + row) % 2), -1.6 + row * 3.0)
			for i: int in 5:
				_b(h, t, ONE if i % 2 else shade, -4.8 + i * 1.95, 31.4 + 0.5 * (i % 2), 3.4, -3.0 + i * 1.95, 33.8, 4.7)
				_b(h, t, shade if i % 2 else ONE, -4.8 + i * 1.95, 27.0 + 0.6 * (i % 2), -5.4, -3.0 + i * 1.95, 32.6, -4.2)
			for s: int in [-1, 1]:
				for i: int in 3:
					_b(h, t, shade if i % 2 else ONE, minf(s * 4.2, s * 5.2), 29.0 + 0.5 * (i % 2), -4.0 + i * 2.2, maxf(s * 4.2, s * 5.2), 33.0, -2.0 + i * 2.2)
			if style == &"curls":
				_b(h, Tint.SHIRT, ONE, -4.7, 32.4, -1.0, 4.7, 34.9, 0.8)
				_b(h, Tint.SHIRT, ONE, -5.35, 29.4, -1.0, 5.35, 32.6, 0.8)
				_b(h, t, shade, -3.6, 24.8, -5.6, 3.6, 28.0, -3.4)
		_:
			# women and girls: parted in the middle, falling to the sides
			for s: int in [-1, 1]:
				_b(h, t, ONE, minf(s * 0.3, s * 4.4), 32.2, 3.4, maxf(s * 0.3, s * 4.4), 33.9, 4.3)
				_b(h, t, ONE, minf(s * 2.4, s * 4.4), 31.0, 3.4, maxf(s * 2.4, s * 4.4), 32.2, 4.2)
				_b(h, t, shade, minf(s * 3.9, s * 4.6), 27.0, -1.0, maxf(s * 3.9, s * 4.6), 32.0, 2.6)
	match style:
		&"bun":
			_b(h, t, ONE, -1.9, 27.4, -7.0, 1.9, 31.2, -4.5, false)
			_b(h, t, shade, -1.4, 26.9, -6.5, 1.4, 31.7, -4.6)
		&"braid":
			_b(h, t, shade, -4.2, 25.6, -4.9, 4.2, 28.0, -3.0)
			for i: int in 5:
				var half := 1.15 if i % 2 else 0.85
				_b(h, t, ONE if i % 2 else shade, 3.6 - half, 24.6 - i * 1.7, -1.4 + i * 0.9, 3.6 + half, 26.4 - i * 1.7, 0.6 + i * 0.9 if i < 3 else 2.4 + i * 0.4)
			_b(h, Tint.FIXED, RED, 2.7, 17.0, 2.0, 4.5, 17.7, 4.1)
		&"long":
			_b(h, t, ONE, -4.4, 20.6, -5.0, 4.4, 28.4, -3.2, false)
			_b(h, t, shade, -3.6, 19.4, -5.1, 3.6, 21.0, -3.4)
			for i: int in 3:
				_b(h, t, shade, -3.4 + i * 2.8, 20.0, -5.12, -2.7 + i * 2.8, 29.0, -4.9)
		&"tails":
			for s: int in [-1, 1]:
				_b(h, Tint.FIXED, RED, minf(s * 4.4, s * 5.4), 28.2, -2.4, maxf(s * 4.4, s * 5.4), 29.2, -1.0)
				_b(h, t, ONE, minf(s * 4.6, s * 6.4), 25.0, -2.8, maxf(s * 4.6, s * 6.4), 28.4, -0.6, false)
				_b(h, t, shade, minf(s * 4.9, s * 6.1), 24.0, -2.4, maxf(s * 4.9, s * 6.1), 25.0, -1.0)


func _beard(style: StringName) -> void:
	var h := Bone.HEAD
	var t := Tint.HAIR
	var shade := _dark(ONE, 0.88)
	_b(h, t, ONE, -1.8, 26.75, 3.6, 1.8, 27.4, 4.35)
	if style == &"big_moustache":
		# it arrives a little before its owner
		for s: int in [-1, 1]:
			_b(h, t, ONE, minf(s * 0.1, s * 2.6), 26.5, 3.7, maxf(s * 0.1, s * 2.6), 27.8, 5.0)
			_b(h, t, shade, minf(s * 2.4, s * 4.2), 26.3, 3.6, maxf(s * 2.4, s * 4.2), 27.3, 4.8)
			_b(h, t, ONE, minf(s * 3.9, s * 5.1), 26.7, 3.4, maxf(s * 3.9, s * 5.1), 28.5, 4.5)
		return
	if style == &"moustache":
		for s: int in [-1, 1]:
			_b(h, t, ONE, minf(s * 1.2, s * 2.6), 26.3, 3.6, maxf(s * 1.2, s * 2.6), 27.1, 4.25)
		return
	for s: int in [-1, 1]:
		_b(h, t, shade, minf(s * 3.4, s * 4.3), 25.0, -0.6, maxf(s * 3.4, s * 4.3), 29.4, 3.6)
		_b(h, t, ONE, minf(s * 1.5, s * 4.2), 24.6, 3.0, maxf(s * 1.5, s * 4.2), 27.2, 4.3)
	_b(h, t, ONE, -3.8, 23.9, 1.6, 3.8, 25.8, 4.35)
	_b(h, t, shade, -2.6, 22.9, 2.2, 2.6, 24.2, 4.2)


# --- hats --------------------------------------------------------------------------------------------------

## A round hat's piece: a box and a smaller one across it, so that its corners are cut.
func _round(tint: Tint, c: Color, half: float, y0: float, y1: float, cut := 1.0, z := 0.0, fine := true) -> void:
	_b(Bone.HEAD, tint, c, -half, y0, -half + cut + z, half, y1, half - cut + z, fine)
	_b(Bone.HEAD, tint, c, -half + cut, y0, -half + z, half - cut, y1, half + z)


func _hat(hat: StringName) -> void:
	var h := Bone.HEAD
	var f := Tint.FIXED
	match hat:
		&"knitted":
			var red := Color("#b34a30")
			_round(f, _light(red, 1.12), 5.0, 31.2, 33.0, 0.8, -0.1, false)
			_round(f, red, 4.7, 33.0, 35.0, 0.9, -0.1, false)
			_round(f, red, 3.7, 35.0, 36.2, 1.0, -0.2)
			for i: int in 5:
				_b(h, f, _dark(red), -4.0 + i * 1.9, 31.3, 4.85, -3.5 + i * 1.9, 34.8, 5.0)
				_b(h, f, _dark(red), -4.0 + i * 1.9, 31.3, -5.2, -3.5 + i * 1.9, 34.8, -5.0)
			_b(h, f, _light(red, 1.2), -1.2, 36.0, -1.4, 1.2, 38.0, 1.0)
		&"band":
			_b(h, f, LINEN, -4.75, 31.0, -4.8, 4.75, 32.3, 4.75)
			_b(h, f, LINEN, -1.0, 30.6, -5.6, 1.0, 32.4, -4.8)
			_b(h, f, _dark(LINEN, 0.92), 0.4, 28.2, -5.5, 1.5, 30.8, -5.0)
			_b(h, f, _dark(LINEN, 0.92), -1.5, 28.8, -5.5, -0.4, 30.8, -5.0)
		&"kerchief", &"white_scarf", &"linen_scarf", &"khaki_scarf", &"yellow_scarf", &"blue_scarf", &"ochre_scarf", &"coral_scarf", &"green_scarf", &"cream_scarf":
			var c := Color("#f0e4c4") if hat == &"cream_scarf" else Color("#d9694f") if hat == &"coral_scarf" else Color("#5f7f4a") if hat == &"green_scarf" else Color("#e0a92f") if hat == &"yellow_scarf" else Color("#c98a35") if hat == &"ochre_scarf" else Color("#4274a6") if hat == &"blue_scarf" else Color("#8d8a86") if hat == &"kerchief" else WHITE if hat == &"white_scarf" else Color("#a3936c") if hat == &"khaki_scarf" else Color("#b3a488")
			_round(f, c, 4.9, 31.0, 34.0, 0.7, -0.2, false)
			_round(f, _light(c, 1.06), 4.2, 34.0, 35.2, 0.9, -0.2)
			_b(h, f, _dark(c, 0.9), -4.9, 31.0, 4.4, 4.9, 31.8, 4.95)
			if hat == &"white_scarf":
				_b(h, f, c, -4.8, 26.4, -5.1, 4.8, 31.4, -2.6, false)
				for s: int in [-1, 1]:
					_b(h, f, _dark(c, 0.95), minf(s * 4.2, s * 4.95), 27.0, -3.0, maxf(s * 4.2, s * 4.95), 31.4, 1.4)
				_b(h, f, _dark(c, 0.9), -2.0, 24.6, -5.4, 2.0, 26.8, -3.8)
			else:
				_b(h, f, _dark(c, 0.85), -1.1, 29.8, -5.9, 1.1, 31.6, -4.8)
				for s: int in [-1, 1]:
					_b(h, f, c, s * 1.2 - 0.7, 27.2, -5.8, s * 1.2 + 0.7, 30.2, -5.2)
		&"wound":
			# a long cloth, round and round and once across
			var linen := Color("#efe2bf")
			_round(f, linen, 5.2, 31.0, 32.6, 0.8, -0.2, false)
			_round(f, _dark(linen, 0.93), 5.6, 32.3, 34.0, 1.0, -0.2)
			_round(f, linen, 5.1, 33.7, 35.2, 1.1, -0.3)
			_round(f, _dark(linen, 0.95), 3.7, 35.0, 36.3, 1.1, -0.4)
			for i: int in 5:
				_b(h, f, _dark(linen, 0.86), -4.4 + i * 1.7, 31.4 + i * 0.75, 4.9, -2.9 + i * 1.7, 32.3 + i * 0.75, 5.6)
			_b(h, f, _dark(linen, 0.88), 2.4, 26.6, -5.7, 4.4, 32.6, -4.7)
		&"towel":
			# wound round and round, the end tucked in at the side
			var linen := Color("#f6f0e0")
			_round(f, linen, 5.3, 31.0, 33.0, 0.8, -0.2, false)
			_round(f, _dark(linen, 0.92), 5.5, 32.6, 34.2, 0.9, -0.2)
			_round(f, linen, 4.7, 34.0, 35.4, 1.0, -0.4)
			_round(f, _dark(linen, 0.94), 3.2, 35.2, 36.2, 1.0, -0.8)
			_b(h, f, _dark(linen, 0.88), 4.2, 30.2, -2.6, 5.7, 34.4, 0.2)
			_b(h, f, _dark(linen, 0.9), -5.0, 31.0, 4.5, 5.0, 31.7, 5.2)
		&"straw", &"straw_green", &"straw_band", &"straw_sea", &"straw_veil", &"straw_vine":
			_round(f, STRAW, 8.0, 31.6, 32.3, 2.2, 0.0, false)
			_round(f, STRAW_DARK, 7.0, 31.3, 31.6, 1.8)
			_round(f, LEATHER if hat == &"straw" else Color("#2f7f7b") if hat == &"straw_sea" else Color("#6b3550") if hat == &"straw_vine" else Color("#a8452f") if hat == &"straw_band" else Color("#587a3a"), 4.95, 32.3, 33.3, 0.8)
			_round(f, STRAW, 4.75, 32.3, 35.2, 0.9, 0.0, false)
			_round(f, _light(STRAW, 1.08), 3.8, 35.2, 35.9, 1.1)
			for i: int in 6:
				_b(h, f, STRAW_DARK, -6.6 + i * 2.5, 32.3, 5.2, -6.0 + i * 2.5, 32.42, 7.0)
				_b(h, f, STRAW_DARK, -6.6 + i * 2.5, 32.3, -7.0, -6.0 + i * 2.5, 32.42, -5.2)
			if hat == &"straw_vine" and _detail:
				# a vine leaf behind the band
				_b(h, f, Color("#5b8f3a"), 4.6, 32.6, -1.6, 6.4, 35.4, 0.6)
				_b(h, f, Color("#6ba244"), 5.0, 34.2, -2.4, 6.0, 36.4, -0.4)
			if hat == &"straw_veil" and _detail:
				# linen down to the shoulders, thrown open in front of the face
				var linen := Color("#efe6cc")
				_b(h, f, linen, -6.4, 24.4, -6.4, 6.4, 31.4, -5.7, false)
				for s: int in [-1, 1]:
					_b(h, f, _dark(linen, 0.95), minf(s * 5.7, s * 6.4), 24.4, -5.7, maxf(s * 5.7, s * 6.4), 31.4, 4.6, false)
		&"felt":
			# a wide black hat, and soot on nose and cheek
			var c := Color("#2b2725")
			_round(f, c, 7.6, 31.5, 32.2, 2.1, 0.0, false)
			_round(f, _dark(c, 0.8), 6.6, 31.2, 31.5, 1.7)
			_round(f, Color("#6b4a30"), 4.95, 32.2, 33.1, 0.8)
			_round(f, _light(c, 1.12), 4.75, 32.2, 34.9, 0.9, 0.0, false)
			_round(f, _light(c, 1.25), 3.6, 34.9, 35.5, 1.1)
			_b(h, f, Color("#57483f"), 1.6, 26.6, 4.2, 3.3, 27.9, 4.48)
			_b(h, f, Color("#57483f"), -3.4, 27.2, 4.2, -2.4, 28.0, 4.48)
		&"souwester":
			var c := Color("#e0b43c")
			_round(f, c, 6.6, 31.2, 32.0, 1.8, -0.5, false)
			_round(f, _dark(c, 0.88), 6.9, 30.5, 31.3, 1.9, -0.8)
			_round(f, _light(c, 1.06), 4.95, 32.0, 34.2, 0.8, 0.0, false)
			_round(f, c, 4.2, 34.2, 35.5, 1.0)
			_b(h, f, _dark(c, 0.85), -0.3, 32.0, -5.05, 0.3, 35.6, 5.05)
		&"flat", &"khaki_cap", &"brown_cap", &"red_cap", &"white_cap", &"ochre_cap", &"copper_cap", &"moss_cap", &"blue_cap":
			var c := Color("#2f55a0") if hat == &"blue_cap" else Color("#66783f") if hat == &"moss_cap" else Color("#c2673a") if hat == &"copper_cap" else Color("#b8472f") if hat == &"red_cap" else Color("#c98a35") if hat == &"ochre_cap" else Color("#f1ece0") if hat == &"white_cap" else Color("#e2d6ba") if hat == &"flat" else Color("#6e4a2e") if hat == &"brown_cap" else Color("#9c8b66")
			_round(f, _dark(c, 0.88), 4.8, 31.4, 32.6, 0.7, 0.0)
			_round(f, c, 5.6, 32.6, 34.4, 1.3, 0.2, false)
			_round(f, _light(c, 1.05), 4.5, 34.4, 35.2, 1.4, 0.0)
			_b(h, f, _dark(c, 0.8), -3.4, 31.4, 4.4, 3.4, 32.0, 6.2)
		&"powder_green", &"powder_pale":
			# soft and round, pulled a little to one side, without a peak
			var c := Color("#3f7043") if hat == &"powder_green" else Color("#e6dfcb")
			_round(f, _dark(c, 0.86), 4.8, 31.2, 32.4, 0.7, 0.0)
			_round(f, c, 5.7, 32.4, 34.2, 1.2, -0.1, false)
			_round(f, _light(c, 1.06), 4.7, 34.2, 35.3, 1.3, -0.1)
		&"visor":
			# a round helmet, its visor pushed up for good: it is rusty there
			_round(f, STEEL, 5.1, 30.9, 33.6, 0.9, 0.0, false)
			_round(f, _light(STEEL, 1.08), 4.7, 33.6, 35.3, 1.0, 0.0, false)
			_round(f, _light(STEEL, 1.16), 3.5, 35.3, 36.2, 1.0)
			_round(f, GUARD_GOLD, 5.25, 30.9, 31.6, 0.9)
			_b(h, f, _light(STEEL, 1.2), -4.4, 32.6, 3.6, 4.4, 35.4, 6.0)
			for i: int in 3:
				_b(h, f, _dark(STEEL, 0.5), -2.9 + i * 2.5, 33.3, 5.9, -2.1 + i * 2.5, 34.8, 6.1)
			for s: int in [-1, 1]:
				_b(h, f, _dark(STEEL, 0.86), minf(s * 4.4, s * 5.2), 26.4, -3.6, maxf(s * 4.4, s * 5.2), 31.4, 1.4)
				_b(h, f, GUARD_GOLD, minf(s * 4.6, s * 5.5), 32.4, 0.4, maxf(s * 4.6, s * 5.5), 33.8, 1.8)
		&"hood", &"miner_hood", &"blue_hood":
			var c := CLOAK if hat == &"hood" else CASTLE_BLUE if hat == &"blue_hood" else MINER
			_b(h, f, c, -4.9, 31.6, -5.0, 4.9, 34.6, 4.7, false)
			_b(h, f, _light(c, 1.1), -4.0, 34.6, -4.6, 4.0, 35.8, 3.4)
			_b(h, f, c, -5.0, 24.6, -5.5, 5.0, 33.6, -3.2 if _detail else 0.6, false)
			_b(h, f, _dark(c, 0.9), -2.2, 30.4, -6.6, 2.2, 34.4, -5.4)
			for s: int in [-1, 1]:
				_b(h, f, c, minf(s * 4.35, s * 5.1), 24.8, -3.4, maxf(s * 4.35, s * 5.1), 32.0, 3.6)
				_b(h, f, _light(c, 1.14), minf(s * 4.1, s * 5.2), 25.4, 3.4, maxf(s * 4.1, s * 5.2), 32.4, 4.6)
			_b(h, f, _light(c, 1.14), -5.0, 31.6, 4.4, 5.0, 33.0, 5.1)
		LAMPLIGHTER:
			# a tall hat with a copper band, dented by many low doors
			var c := Color("#37342f")
			_round(f, c, 6.0, 31.4, 32.2, 1.8, 0.0, false)
			_round(f, Color("#d08a3e"), 4.95, 32.2, 33.5, 1.0)
			_round(f, _light(c, 1.12), 4.8, 33.5, 37.6, 1.0, 0.0, false)
			_round(f, _light(c, 1.3), 4.3, 37.6, 38.2, 1.0, -0.4)
		&"cook":
			_round(f, Color("#2f5596"), 4.9, 31.4, 33.0, 0.7, 0.0, false)
			_round(f, WHITE, 4.6, 33.0, 36.8, 0.9, 0.0, false)
			_round(f, WHITE, 6.0, 36.8, 39.4, 1.5, -0.2)
			_b(Bone.TORSO, f, RED, -3.4, 22.8, -3.6, 3.4, 24.6, 4.2, false)
			_b(Bone.TORSO, f, _dark(RED, 0.9), -1.3, 19.6, 3.9, 1.3, 23.2, 4.8)
		&"baker":
			_round(f, _dark(WHITE, 0.93), 4.75, 31.4, 33.2, 0.7, 0.0, false)
			_round(f, WHITE, 5.7, 33.2, 35.6, 1.4, 0.0, false)
			_round(f, WHITE, 4.8, 35.6, 36.8, 1.5, -0.2)
			for i: int in 4:
				_b(h, f, _dark(WHITE, 0.88), -4.2 + i * 2.6, 33.3, 5.6, -3.7 + i * 2.6, 35.4, 5.8)
		&"grey_felt", &"brown_felt":
			# wide enough for rain and sun
			var c := Color("#7d7a74") if hat == &"grey_felt" else Color("#6a4a30")
			_round(f, c, 8.6, 31.4, 32.2, 2.4, 0.0, false)
			_round(f, _dark(c, 0.62), 5.1, 32.2, 33.2, 0.8)
			_round(f, _light(c, 1.1), 4.9, 32.2, 35.0, 1.0, 0.0, false)
			_round(f, c, 3.9, 35.0, 35.9, 1.0, -0.2)
		&"felt":
			var c := Color("#3d4f3c")
			_round(f, c, 7.8, 31.6, 32.4, 2.2, 0.0, false)
			_round(f, LEATHER, 5.0, 32.4, 33.4, 0.8)
			_round(f, _light(c, 1.1), 4.8, 32.4, 35.6, 0.9, 0.0, false)
			_b(h, f, _dark(c, 0.8), -1.0, 35.5, -3.4, 1.0, 35.7, 3.4)
		&"captain":
			# turned up on both sides, with golden braid and a cockade
			var c := Color("#25396b")
			_round(f, _dark(c, 0.85), 5.0, 31.4, 32.4, 0.8, 0.0)
			_round(f, _light(c, 1.12), 4.6, 32.4, 35.0, 1.0, 0.0, false)
			_b(h, f, c, -7.4, 32.0, 3.6, 7.4, 34.4, 5.4, false)
			_b(h, f, c, -7.4, 32.0, -5.4, 7.4, 34.8, -3.6, false)
			_b(h, f, c, -4.6, 34.0, 3.9, 4.6, 36.2, 5.2)
			_b(h, f, c, -4.6, 34.4, -5.2, 4.6, 36.6, -3.9)
			_b(h, f, GOLD, -7.5, 34.2, 3.5, 7.5, 34.8, 5.5)
			_b(h, f, GOLD, -4.7, 36.0, 3.8, 4.7, 36.6, 5.3)
			_b(h, f, GOLD, -4.7, 36.4, -5.3, 4.7, 37.0, -3.8)
			_b(h, f, WHITE, 1.4, 32.8, 5.4, 3.6, 35.0, 5.7)
			_b(h, f, Color("#e3b23f"), 2.0, 33.4, 5.7, 3.0, 34.4, 5.95)
		GOVERNOR:
			# a broad brim turned up at one side, a golden band, and a feather that says who is in charge
			var c := _hat_color
			_round(f, _dark(c, 0.85), 8.4, 31.5, 32.3, 2.6, 0.0, false)
			_round(f, c, 8.0, 32.3, 32.8, 2.6, 0.0)
			_round(f, GOLD, 5.0, 32.6, 33.9, 0.8, 0.0)
			_round(f, _light(c, 1.15), 4.8, 32.8, 36.6, 1.0, 0.0, false)
			_round(f, _light(c, 1.25), 4.0, 36.6, 37.2, 1.2, 0.0)
			_b(h, f, c, 6.6, 32.4, -4.2, 7.7, 35.6, 4.2, false)
			_b(h, f, c, 6.8, 35.4, -2.6, 7.6, 36.6, 2.6)
			_b(h, f, GOLD, 6.5, 35.3, -4.3, 7.8, 35.8, -2.5)
			_b(h, f, GOLD, 6.5, 35.3, 2.5, 7.8, 35.8, 4.3)
			_b(h, f, GOLD, 6.5, 36.4, -2.7, 7.8, 36.9, 2.7)
			# the feather rises from the band, bends back and hangs over the brim behind
			var points: Array[Vector3] = [Vector3(5.6, 34.2, 1.6), Vector3(5.8, 36.0, 0.6), Vector3(5.7, 37.6, -0.8), Vector3(5.4, 38.7, -2.5), Vector3(5.0, 39.1, -4.4),
				Vector3(4.5, 38.7, -6.2), Vector3(4.0, 37.6, -7.6), Vector3(3.6, 36.2, -8.5), Vector3(3.3, 34.9, -8.8)]
			for i: int in points.size():
				var w := [0.5, 0.8, 1.1, 1.3, 1.4, 1.3, 1.1, 0.8, 0.5][i] as float
				var p := points[i]
				_b(h, f, _feather if i % 2 else _light(_feather, 1.08), p.x - w * 0.75, p.y - 1.0, p.z - 1.15, p.x + w * 0.75, p.y + 0.9, p.z + 1.15, i % 2 == 0)
				_b(h, f, _dark(_feather, 0.86), p.x - w, p.y - 0.8, p.z - 0.5, p.x + w, p.y - 0.1, p.z + 0.5)
			_b(h, f, Color("#e3b23f"), 4.6, 32.9, 2.4, 6.2, 34.7, 4.2)
			_b(h, f, Color("#7fc4e8"), 5.0, 33.3, 4.0, 5.8, 34.3, 4.4)
		&"kettle_plain":
			_round(f, _dark(STEEL, 0.8), 6.6, 31.3, 31.9, 1.9, 0.0, false)
			_round(f, STEEL, 5.6, 31.9, 32.5, 1.3)
			_round(f, _light(STEEL, 1.06), 4.8, 32.3, 34.8, 0.9, 0.0, false)
			_round(f, _light(STEEL, 1.14), 3.7, 34.8, 35.9, 1.0)
			_b(h, f, _light(STEEL, 1.2), -0.4, 32.3, -5.0, 0.4, 36.3, 5.0)
			for s: int in [-1, 1]:
				_b(h, f, LEATHER, s * 4.3 - 0.3, 25.6, -0.6, s * 4.3 + 0.3, 31.6, 0.6)
			_b(h, f, LEATHER, -4.3, 24.6, -0.6, 4.3, 25.3, 0.9)
		&"bucket":
			# upside down, with iron hoops, and the handle under the chin: it was made for this, somehow
			_round(f, _dark(HANDLE, 0.92), 5.5, 30.8, 33.4, 1.0, 0.0, false)
			_round(f, HANDLE, 5.1, 33.4, 36.2, 1.0, 0.0, false)
			_round(f, _light(HANDLE, 1.1), 4.7, 36.2, 36.9, 1.0)
			_round(f, IRON, 5.75, 31.3, 32.1, 1.0, 0.0, false)
			_round(f, IRON, 5.3, 34.9, 35.6, 1.0, 0.0, false)
			for s: int in [-1, 1]:
				_b(h, f, IRON, s * 5.6 - 0.3, 26.2, -0.35, s * 5.6 + 0.3, 31.8, 0.35)
				_b(h, f, IRON, minf(s * 3.4, s * 5.8), 24.6, -0.35, maxf(s * 3.4, s * 5.8), 26.3, 0.35)
			_b(h, f, HANDLE, -3.4, 23.9, -0.5, 3.4, 24.8, 0.9)
		&"padded_cap":
			_round(f, PADDING, 5.0, 30.9, 34.4, 0.9, 0.0, false)
			_round(f, _light(PADDING, 1.06), 4.0, 34.4, 35.3, 1.0)
			for i: int in 3:
				_b(h, f, _dark(PADDING, 0.84), -3.3 + i * 3.0, 31.0, -5.15, -2.9 + i * 3.0, 35.5, 5.15)
			for s: int in [-1, 1]:
				_b(h, f, _dark(PADDING, 0.95), minf(s * 4.3, s * 5.1), 25.8, -2.4, maxf(s * 4.3, s * 5.1), 31.2, 1.6)
				_b(h, f, _dark(PADDING, 0.8), s * 2.2 - 0.25, 23.6, 1.2, s * 2.2 + 0.25, 26.0, 1.7)
		&"kettle":
			# steel with a brim all around, a ridge over the crown and a golden feather
			_round(f, _dark(STEEL, 0.8), 6.6, 31.3, 31.9, 1.9, 0.0, false)
			_round(f, STEEL, 5.6, 31.9, 32.5, 1.3)
			_round(f, _light(STEEL, 1.06), 4.8, 32.3, 34.8, 0.9, 0.0, false)
			_round(f, _light(STEEL, 1.14), 3.7, 34.8, 35.9, 1.0)
			_b(h, f, _light(STEEL, 1.2), -0.4, 32.3, -5.0, 0.4, 36.3, 5.0)
			_round(f, GUARD_GOLD, 4.95, 32.3, 32.8, 0.8)
			for i: int in 6:
				var w := [0.45, 0.7, 0.85, 0.9, 0.75, 0.45][i] as float
				var y: float = 33.4 + [0.0, 1.6, 3.0, 3.9, 4.1, 3.6][i]
				var z := 0.6 - i * 1.45
				_b(h, f, GUARD_GOLD if i % 2 else _light(GUARD_GOLD, 1.12), 4.9 - w, y - 0.9, z - 1.0, 4.9 + w, y + 0.9, z + 1.0)
		SERGEANT:
			# wide and blue, turned up at one side
			_round(f, _dark(GUARD, 0.8), 8.0, 31.4, 32.2, 2.5, 0.0, false)
			_round(f, GUARD, 5.0, 32.2, 35.4, 1.0, 0.0, false)
			_round(f, GUARD_GOLD, 5.2, 32.2, 33.1, 0.9)
			_b(h, f, GUARD, 6.6, 32.0, -4.0, 7.6, 35.2, 4.0)
			_b(h, f, GUARD_GOLD, 6.5, 35.0, -4.1, 7.7, 35.6, 4.1)
			for i: int in 6:
				var w := [0.5, 0.9, 1.2, 1.25, 1.0, 0.6][i] as float
				var y: float = 33.8 + [0.0, 1.8, 3.1, 3.6, 3.0, 1.7][i]
				var z := 1.4 - i * 1.9
				_b(h, f, GUARD_GOLD if i % 2 else _light(GUARD_GOLD, 1.12), 5.3 - w, y - 1.0, z - 1.2, 5.3 + w, y + 1.0, z + 1.2)
		CORSAIR:
			var green := Color("#2f6a3e")
			_round(f, green, 4.9, 31.8, 34.6, 0.8, -0.1, false)
			_round(f, _light(green, 1.12), 3.9, 34.6, 35.7, 1.0, -0.2)
			_b(h, f, _dark(green), -4.9, 31.6, -4.6, 4.9, 32.5, 5.2)
			_b(h, f, green, 3.6, 29.2, -6.0, 5.2, 32.2, -4.6)
			_b(h, f, _dark(green), 4.6, 27.6, -6.4, 5.8, 30.4, -5.4)
		CORSAIR_CAPTAIN:
			# a soup pot, upside down, one handle at each ear, and a feather somebody has found
			var iron := Color("#4b5058")
			_round(f, _dark(iron, 0.8), 5.6, 31.2, 32.2, 1.0, 0.0)
			_round(f, iron, 5.2, 32.2, 36.4, 1.0, 0.0, false)
			_round(f, _light(iron, 1.18), 4.6, 36.4, 37.2, 1.2, 0.0)
			for s: int in [-1, 1]:
				_b(h, f, _dark(iron, 0.7), 5.0 if s > 0 else -6.6, 33.6, -1.4, 6.6 if s > 0 else -5.0, 34.5, 1.4)
			for i: int in 4:
				_b(h, f, Color("#2b2b33") if i % 2 == 0 else Color("#3c3c48"), 3.0 + i * 0.5, 36.4 + i * 1.5, -2.2 - i * 0.7, 4.0 + i * 0.5, 38.2 + i * 1.5, -0.6 - i * 0.7)
		&"sailor":
			_round(f, _dark(NAVY, 0.8), 4.8, 31.4, 32.6, 0.7, 0.0)
			_round(f, NAVY, 5.5, 32.6, 34.6, 1.2, 0.0, false)
			_b(h, f, _dark(NAVY, 0.7), -3.6, 31.3, 4.2, 3.6, 31.9, 6.2)


# --- for the winter ----------------------------------------------------------------------------------------

func _winter(what: StringName) -> void:
	var t := Bone.TORSO
	var h := Bone.HEAD
	var f := Tint.FIXED
	match what:
		&"coat_m", &"coat_f", &"kid_m", &"kid_f":
			var kid := what == &"kid_m" or what == &"kid_f"
			var skirt := what == &"coat_f" or what == &"kid_f"
			var front := 3.95 if skirt else 3.45
			_b(t, Tint.COAT, ONE, -5.75, 12.6, -3.45, 5.75, 23.5, front, false)
			_b(t, f, FUR, -4.3, 22.7, -4.0, 4.3, 24.7, 4.2, false)
			_b(t, f, FUR, -0.9, 14.8, front, 0.9, 22.8, front + 0.25)
			_b(t, f, LEATHER_DARK, -5.9, 14.0, -3.6, 5.9, 15.0, front + 0.15)
			_b(t, f, GOLD, -0.9, 13.8, front + 0.1, 0.9, 15.2, front + 0.35)
			# below the belt
			if skirt:
				_b(Bone.SKIRT, Tint.COAT, ONE, -6.0, 9.6, -4.5, 6.0, 13.8, 4.7, false)
				_b(Bone.SKIRT, Tint.COAT, _dark(ONE, 0.94), -6.8, 6.8, -5.2, 6.8, 9.8, 5.6, false)
				_b(Bone.SKIRT, f, FUR, -7.0, 6.2, -5.4, 7.0, 7.3, 5.8, false)
				_b(Bone.SKIRT, f, FUR, -0.9, 7.0, 5.5, 0.9, 9.8, 5.85)
				_b(Bone.SKIRT, f, FUR, -0.9, 9.6, 4.6, 0.9, 13.8, 4.95)
			else:
				_b(Bone.SKIRT, Tint.COAT, _dark(ONE, 0.96), -5.8, 7.4, -3.5, 5.8, 13.8, 3.6, false)
				_b(Bone.SKIRT, f, FUR, -6.0, 6.7, -3.7, 6.0, 7.9, 3.8, false)
				_b(Bone.SKIRT, f, FUR, -0.9, 7.6, 3.5, 0.9, 13.8, 3.85)
				for side: int in 2:
					var x := -4.6 if side == 0 else 0.6
					_b([Bone.SHIN_L, Bone.SHIN_R][side] as Bone, f, FUR, x - 0.4, 4.5, -2.5, x + 4.4, 5.8, 2.5)
			for side: int in 2:
				var x := -8.1 if side == 0 else 5.1
				var upper: Bone = [Bone.UPPER_ARM_L, Bone.UPPER_ARM_R][side]
				var fore: Bone = [Bone.FOREARM_L, Bone.FOREARM_R][side]
				_b(upper, Tint.COAT, ONE, x - 0.35, 16.2, -2.1, x + 3.35, 23.5, 2.1, false)
				_b(fore, Tint.COAT, _dark(ONE, 0.95), x - 0.3, 13.2, -2.05, x + 3.3, 17.6, 2.05, false)
				_b(fore, f, FUR, x - 0.5, 12.5, -2.3, x + 3.5, 13.9, 2.3)
				# mittens
				_b(fore, f, LEATHER_LIGHT, x - 0.1, 10.3, -1.75, x + 3.1, 12.7, 1.75)
				_b(fore, f, LEATHER_LIGHT, x + (2.6 if side == 0 else -0.6), 11.0, 0.3, x + (3.6 if side == 0 else 0.4), 12.6, 1.8)
			if kid:
				# a scarf that is a little too big
				var wool := Color("#b8432f") if skirt else Color("#c2a070")
				_b(t, f, wool, -4.6, 22.4, -4.3, 4.6, 25.2, 4.6)
				_b(t, f, _dark(wool, 0.86), 0.8, 14.6, front + 0.1, 3.4, 22.8, front + 0.9)
		&"old_cloak":
			# from the voyage: faded, with patches
			var c := Color("#7d7466")
			_b(t, f, c, -6.7, 20.4, -3.6, 6.7, 23.6, 3.7, false)
			_b(t, f, _light(c, 1.1), -4.2, 23.0, -3.6, 4.2, 24.6, 3.9)
			_b(t, f, c, -6.0, 12.8, -4.1, 6.0, 21.0, -3.2, false)
			_b(Bone.SKIRT, f, _dark(c, 0.92), -6.4, 6.0, -5.3, 6.4, 13.4, -4.2, false)
			_b(t, f, Color("#94614a"), 1.4, 15.0, -4.25, 4.4, 18.4, -4.05)
			_b(Bone.SKIRT, f, Color("#5f6f7a"), -4.6, 7.6, -5.45, -1.8, 10.4, -5.25)
			_b(t, f, GOLD, -0.7, 21.4, 3.6, 0.7, 22.8, 3.95)
		&"hat_flaps":
			var c := Color("#7a4e2c")
			_round(f, c, 5.1, 31.0, 34.8, 0.8, -0.1, false)
			_round(f, _light(c, 1.12), 4.2, 34.8, 35.9, 1.0, -0.2)
			_b(h, f, FUR, -4.5, 31.2, 4.5, 4.5, 34.2, 5.6, false)
			_b(h, f, FUR, -4.4, 30.4, -5.6, 4.4, 33.4, -4.8)
			for s: int in [-1, 1]:
				_b(h, f, c, minf(s * 4.5, s * 5.6), 26.2, -2.6, maxf(s * 4.5, s * 5.6), 31.8, 2.2)
				_b(h, f, FUR, minf(s * 4.3, s * 5.3), 25.8, -2.9, maxf(s * 4.3, s * 5.3), 31.0, 2.6)
		&"hat_cap":
			_round(Tint.COAT, _light(ONE, 1.0), 5.2, 30.8, 32.8, 0.8, -0.1, false)
			_round(Tint.COAT, _dark(ONE, 0.86), 4.9, 32.8, 35.2, 0.9, -0.1, false)
			_round(Tint.COAT, _dark(ONE, 0.86), 3.8, 35.2, 36.4, 1.0, -0.2)
			_b(h, f, FUR, -1.5, 36.2, -1.7, 1.5, 38.8, 1.3)
			for i: int in 5:
				_b(h, Tint.COAT, _dark(ONE, 0.75), -4.1 + i * 1.9, 30.9, 5.05, -3.6 + i * 1.9, 32.7, 5.2)
		&"hat_hood":
			_b(h, Tint.COAT, ONE, -5.3, 32.0, -5.4, 5.3, 35.0, 4.4, false)
			_b(h, Tint.COAT, ONE, -4.4, 35.0, -4.8, 4.4, 36.0, 3.4)
			_b(h, Tint.COAT, ONE, -5.4, 24.6, -5.9, 5.4, 34.0, -3.4, false)
			for s: int in [-1, 1]:
				_b(h, Tint.COAT, ONE, minf(s * 4.5, s * 5.5), 24.8, -3.6, maxf(s * 4.5, s * 5.5), 32.4, 3.6)
				_b(h, f, FUR, minf(s * 4.3, s * 5.8), 25.2, 3.4, maxf(s * 4.3, s * 5.8), 33.0, 4.9)
			_b(h, f, FUR, -5.8, 32.2, 3.8, 5.8, 34.4, 5.2)
		&"rain_cape":
			# waxed cloth: over the shoulders, open at the front, down to the knees behind
			var light := _light(ONE, 1.12)
			_b(t, Tint.COAT, ONE, -7.0, 20.0, -4.2, 7.0, 23.8, 4.2, false)
			_b(t, Tint.COAT, light, -4.8, 23.4, -4.0, 4.8, 25.0, 4.3)
			_b(t, Tint.COAT, _dark(ONE, 0.92), -6.6, 12.8, -4.7, 6.6, 21.0, -3.3, false)
			_b(Bone.SKIRT, Tint.COAT, _dark(ONE, 0.84), -7.0, 5.0, -5.7, 7.0, 13.4, -4.3, false)
			for s: int in [-1, 1]:
				_b(t, Tint.COAT, _dark(ONE, 0.95), minf(s * 1.6, s * 5.0), 15.4, 3.6, maxf(s * 1.6, s * 5.0), 20.6, 4.5)
			_b(t, f, GOLD, -0.8, 21.4, 4.1, 0.8, 22.9, 4.5)
		&"rain_hood":
			_b(h, Tint.COAT, ONE, -5.5, 32.0, -5.5, 5.5, 35.0, 5.6, false)
			_b(h, Tint.COAT, _light(ONE, 1.12), -4.4, 35.0, -4.8, 4.4, 36.2, 3.8)
			_b(h, Tint.COAT, _dark(ONE, 0.92), -5.6, 24.6, -6.0, 5.6, 34.0, -3.4, false)
			_b(h, Tint.COAT, _dark(ONE, 0.86), -2.4, 30.6, -7.2, 2.4, 34.6, -5.9)
			for s: int in [-1, 1]:
				_b(h, Tint.COAT, ONE, minf(s * 4.5, s * 5.6), 24.8, -3.6, maxf(s * 4.5, s * 5.6), 32.4, 4.4)
		&"shawl":
			var c := Color("#8a7a5c")
			_b(t, f, c, -6.4, 19.4, -3.9, 6.4, 23.8, 4.3, false)
			_b(t, f, _light(c, 1.1), -4.6, 22.8, -4.3, 4.6, 25.0, 4.7)
			_b(t, f, _dark(c, 0.86), -3.2, 15.6, 3.8, 0.4, 19.8, 4.6)
			_b(t, f, _dark(c, 0.86), -4.0, 16.0, -4.2, 4.0, 19.8, -3.5)
			for i: int in 4:
				_b(t, f, _light(c, 1.25), -3.1 + i * 0.95, 14.8, 4.0, -2.7 + i * 0.95, 15.7, 4.4)


## What goes over the coat, so that the trade can still be told from far away.
func _over(outfit: StringName) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var c := clothes(outfit, false)
	match outfit:
		&"woodcutter", &"storehouse", &"quarry":
			var wool := RED if outfit == &"woodcutter" else Color("#3f6f9a") if outfit == &"storehouse" else Color("#8d8a86")
			_b(t, f, wool, -4.7, 22.4, -4.4, 4.7, 25.1, 4.6, false)
			_b(t, f, _dark(wool, 0.86), 0.9, 15.2, 3.9, 3.5, 22.8, 4.7)
			_b(t, f, LINEN, 0.9, 16.0, 4.7, 3.5, 16.8, 4.78)
		&"watch_house", SERGEANT, SOLDIER, CASTLE_SERGEANT, ARCHER, GUNNER, VETERAN:
			# a cloak with white fur, down to the knees behind
			var fur := Color("#efe8da")
			_b(t, f, GUARD, -6.9, 18.2, -4.3, 6.9, 23.6, 4.4, false)
			_b(t, f, _dark(GUARD, 0.92), -6.0, 12.8, -5.0, 6.0, 21.6, -3.9, false)
			_b(Bone.SKIRT, f, _dark(GUARD, 0.86), -6.2, 5.6, -5.2, 6.2, 13.4, -4.0, false)
			_b(Bone.SKIRT, f, fur, -6.4, 4.9, -5.4, 6.4, 5.9, -3.9)
			_b(t, f, fur, -7.0, 17.5, -4.4, 7.0, 18.5, 4.6)
			_b(t, f, fur, -5.0, 22.6, -4.6, 5.0, 25.2, 4.8, false)
			_b(t, f, GUARD_GOLD, -1.0, 21.4, 4.6, 1.0, 23.0, 5.1)
		&"field":
			_b(t, f, STRAW, -6.4, 19.8, -3.9, 6.4, 23.8, 4.3, false)
			_b(t, f, _light(STRAW, 1.08), -4.6, 22.8, -4.3, 4.6, 25.0, 4.7)
			_b(t, f, STRAW_DARK, -2.6, 16.4, 3.8, 1.2, 20.0, 4.6)
		&"sheep_pasture":
			_b(t, f, CAPE, -6.7, 18.4, -4.2, 6.7, 23.8, 4.5, false)
			_b(t, f, _light(CAPE, 1.05), -4.6, 23.0, -4.3, 4.6, 25.0, 4.7)
			_b(t, f, _dark(CAPE, 0.86), -6.8, 18.0, -4.3, 6.8, 18.8, 4.6)
		&"fisher_hut", &"net_house":
			var c2 := Color("#eab93a")
			_b(t, f, c2, -6.6, 19.0, -3.9, 6.6, 23.8, 4.3, false)
			_b(t, f, _light(c2, 1.08), -4.5, 23.0, -4.2, 4.5, 25.0, 4.5)
			_b(t, f, _dark(c2, 0.85), -6.7, 18.6, -4.0, 6.7, 19.4, 4.4)
	if c.bib or outfit == &"mill":
		_b(t, f, c.apron, -3.8, 13.4, 3.4, 3.8, 21.0, 4.25, false)
		_b(Bone.SKIRT, f, c.apron, -4.9, 7.8, 3.5, 4.9, 13.8, 4.2 if outfit != &"bakery" else 5.9, false)
		_b(t, f, _dark(c.apron, 0.86), -6.0, 13.8, -3.7, 6.0, 14.8, 4.35)
		for s: int in [-1, 1]:
			_b(t, f, _dark(c.apron), s * 3.2 - 0.5, 20.8, 3.4, s * 3.2 + 0.5, 23.7, 3.9)


## The shepherd's cape: over the shoulders and down the back, with a fringe of wool at the neck and the hem.
func _cape(female: bool) -> void:
	var t := Bone.TORSO
	var f := Tint.FIXED
	var front := 3.8 if female else 3.3
	_b(t, f, CAPE, -6.5, 19.0, -3.6, 6.5, 23.4, front, false)
	_b(t, f, _light(CAPE, 1.06), -4.2, 22.8, -3.4, 4.2, 24.5, front + 0.3)
	_b(t, f, CAPE, -5.7, 12.4 if _detail else 7.0, -4.2, 5.7, 21.6, -3.2, false)
	_b(Bone.SKIRT, f, _dark(CAPE, 0.94), -5.9, 6.8, -4.5, 5.9, 13.0, -3.4)
	if not _detail:
		return
	for i: int in 4:
		_b(Bone.SKIRT, f, _dark(CAPE, 0.82), -4.6 + i * 2.9, 7.0, -4.62, -4.1 + i * 2.9, 12.8, -4.4)
		_b(t, f, _dark(CAPE, 0.84), -5.6 + i * 3.2, 18.5, front - 0.4, -4.0 + i * 3.2, 19.4, front + 0.12)
	_b(t, f, LEATHER, -0.8, 21.6, front, 0.8, 23.0, front + 0.4)


# --- things in the hand ------------------------------------------------------------------------------------

## Tools point forwards from the hand of an arm hanging down (y 11.6); the shader turns them.
## A round shield around `at`, its face towards -x (axis 0) or +z (axis 2): blue, a golden rim and sun.
func _shield(bone: Bone, at: Vector3, axis: int) -> void:
	var rows := ["..#####..", ".#bbbbb#.", "#bbbgbbb#", "#bgbgbgb#", "#bbgggbb#", "#bgggggb#", "#bbgggbb#", "#bgbgbgb#", "#bbbgbbb#", ".#bbbbb#.", "..#####.."]
	for r: int in rows.size():
		var i := 0
		while i < 9:
			var what: String = rows[r][i]
			var k := i + 1
			while k < 9 and rows[r][k] == what:
				k += 1
			if what != ".":
				var c := GUARD if what == "b" else GUARD_GOLD
				var u0 := (i - 4.5) * 1.05
				var u1 := (k - 4.5) * 1.05
				var y := (5.5 - r) * 0.95
				var thick := 0.55 if what == "b" else 0.75
				if axis == 0:
					_b(bone, Tint.FIXED, c, at.x - thick, at.y + y - 0.95, at.z + u0, at.x + 0.3, at.y + y, at.z + u1, false)
				else:
					_b(bone, Tint.FIXED, c, at.x + u0, at.y + y - 0.95, at.z - 0.3, at.x + u1, at.y + y, at.z + thick, false)
			i = k


func _tool(what: StringName) -> void:
	var f := Tint.FIXED
	var t := Bone.TOOL
	const X := 6.6
	const Y := 11.7
	match what:
		&"axe":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -5.0, X + 0.4, Y + 0.4, 13.0)
			_b(t, f, IRON, X - 0.6, Y - 3.2, 10.6, X + 0.6, Y + 1.0, 13.2)
			_b(t, f, IRON_LIGHT, X - 0.35, Y - 4.6, 9.9, X + 0.35, Y - 3.2, 13.9)
		&"axe_back":
			var c := Bone.TORSO
			for i: int in 9:
				_b(c, f, HANDLE, -4.6 + i * 0.95, 12.4 + i * 1.05, -4.0, -3.4 + i * 0.95, 13.9 + i * 1.05, -3.1)
			_b(c, f, IRON, 3.4, 21.6, -4.2, 6.6, 24.0, -3.0)
			_b(c, f, IRON_LIGHT, 6.4, 20.8, -4.0, 7.5, 24.4, -3.2)
		&"saw":
			_b(Bone.SAW, f, IRON_LIGHT, -0.3, 20.2, 7.0, 0.3, 23.2, 33.0)
			for i: int in 13:
				_b(Bone.SAW, f, IRON, -0.32, 19.6, 7.0 + i * 2.0, 0.32, 20.3, 8.1 + i * 2.0)
			for z: float in [6.2, 33.0]:
				_b(Bone.SAW, f, HANDLE, -0.5, 17.8, z, 0.5, 25.0, z + 1.0)
		&"hoe":
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -8.0, X + 0.35, Y + 0.35, 20.0)
			_b(t, f, IRON, X - 1.8, Y - 4.2, 18.8, X + 1.8, Y + 0.5, 19.6)
		&"scythe":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 21.0)
			_b(t, f, HANDLE, X - 0.4, Y + 0.4, 5.0, X + 0.4, Y + 3.0, 5.8)
			# the blade to the left, thinner and thinner, bent forwards
			for i: int in 6:
				var w := 2.4 - i * 0.32
				var z := 19.6 + i * (0.75 - i * 0.12)
				_b(t, f, IRON if i < 2 else IRON_LIGHT, X - 2.6 - i * 2.4, Y - 0.35, z, X - 0.2 - i * 2.4, Y + 0.05, z + w)
		&"seed_bag":
			# a sack slung over the right shoulder, open at the left hip
			for i: int in 7:
				_b(Bone.TORSO, f, LINEN, -4.3 + i * 1.2, 14.0 + i * 1.45, 2.5, -2.9 + i * 1.2, 15.9 + i * 1.45, 3.3)
			_b(Bone.TORSO, f, LINEN, -6.4, 10.2, 1.6, -1.4, 14.6, 5.0)
			_b(Bone.TORSO, f, WHITE, -6.7, 14.4, 1.3, -1.1, 15.2, 5.3)
			_b(Bone.TORSO, f, Color("#e8c76a"), -6.0, 15.0, 2.0, -1.8, 15.5, 4.6)
		&"trowel":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -1.0, X + 0.4, Y + 0.4, 2.2)
			_b(t, f, IRON, X - 0.2, Y - 0.2, 2.2, X + 0.2, Y + 0.2, 3.4)
			_b(t, f, IRON_LIGHT, X - 0.8, Y - 0.15, 3.4, X + 0.8, Y + 0.15, 6.2)
		&"watering_can":
			# hangs from the hand, the spout ahead
			var tin := Color("#a08f7c")
			_b(t, f, tin, X - 0.3, Y - 0.3, -1.8, X + 0.3, Y + 0.3, 1.8)
			for z: float in [-1.8, 1.4]:
				_b(t, f, tin, X - 0.3, Y - 2.4, z, X + 0.3, Y, z + 0.5)
			_b(t, f, tin, X - 1.9, Y - 6.2, -2.2, X + 1.9, Y - 2.2, 2.2)
			_b(t, f, _dark(tin), X - 2.0, Y - 5.2, -2.3, X + 2.0, Y - 4.8, 2.3)
			for i: int in 5:
				_b(t, f, tin, X - 0.4, Y - 5.4 + i * 0.75, 2.2 + i * 0.75, X + 0.4, Y - 4.6 + i * 0.75, 3.1 + i * 0.75)
			_b(t, f, _dark(tin), X - 0.9, Y - 2.4, 5.8, X + 0.9, Y - 0.9, 6.5)
		&"stool":
			# carried by one leg
			for k: int in 2:
				var x := 2.9 - k * 0.8
				_b(t, f, HANDLE if k else _light(HANDLE), X - x, Y - 6.6, -4.9 + x, X + x, Y - 5.4, 4.9 - x)
			for p: Vector2 in [Vector2(0, 0), Vector2(-1.7, 1.9), Vector2(1.6, 2.0)]:
				_b(t, f, _dark(HANDLE, 0.8), X + p.x - 0.4, Y - 5.4, p.y - 0.4, X + p.x + 0.4, Y + 0.7, p.y + 0.4)
		&"pail", &"pail_full", &"pail_pour":
			# hangs from the hand by its handle, or is tipped over ahead
			var wood := Color("#a87a4c")
			var pours := what == &"pail_pour"
			for i: int in 5:
				var low := Y - 7.2 + i * 1.1
				var out := 1.75 + i * 0.1
				var z := (3.2 - i * -1.35) if pours else 0.0
				var up := low + (4.0 - i * 0.75 if pours else 0.0)
				_b(t, f, wood if i % 2 == 0 else _dark(wood, 0.9), X - out, up, z - out, X + out, up + 1.12, z + out)
				if i in [1, 3]:
					_b(t, f, IRON, X - out - 0.08, up + 0.3, z - out - 0.08, X + out + 0.08, up + 0.7, z + out + 0.08)
			if not pours:
				for s: int in [-1, 1]:
					_b(t, f, IRON, X + s * 1.95 - 0.15, Y - 1.8, -0.2, X + s * 1.95 + 0.15, Y - 0.2, 0.2)
				_b(t, f, HANDLE, X - 2.0, Y - 0.35, -0.3, X + 2.0, Y + 0.25, 0.3)
			if what == &"pail_full":
				var scraps: Array[Color] = [Color("#e07a2c"), Color("#7fa63f"), Color("#d9cfae"), Color("#b3476b")]
				for i: int in 7:
					var a := Vector2(X - 1.7 + (i * 5 % 7) * 0.45, -1.7 + (i * 3 % 7) * 0.45)
					_b(t, f, scraps[i % 4], a.x, Y - 1.9, a.y, a.x + 0.9, Y - 1.2 + 0.25 * (i % 3), a.y + 0.8)
		&"crowbar":
			_b(t, f, IRON, X - 0.35, Y - 0.35, -5.0, X + 0.35, Y + 0.35, 19.0)
			_b(t, f, IRON_LIGHT, X - 0.55, Y - 0.1, 19.0, X + 0.55, Y + 0.7, 21.0)
		&"chisel":
			# a hammer in the right hand, the chisel in the left
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -1.5, X + 0.35, Y + 0.35, 6.0)
			_b(t, f, IRON, X - 1.0, Y - 1.8, 5.2, X + 1.0, Y + 1.8, 7.4)
			_b(Bone.FOREARM_L, f, IRON_LIGHT, -X - 0.35, Y - 5.0, 0.6, -X + 0.35, Y + 1.8, 1.3)
			_b(Bone.FOREARM_L, f, IRON, -X - 0.55, Y + 1.8, 0.4, -X + 0.55, Y + 2.5, 1.5)
		&"mallet":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -2.0, X + 0.4, Y + 0.4, 7.0)
			_b(t, f, LEATHER_LIGHT, X - 1.3, Y - 2.6, 5.8, X + 1.3, Y + 2.6, 8.4)
		&"smith_hammer":
			# a heavy hammer in the right hand, tongs with glowing iron in the left
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -1.5, X + 0.4, Y + 0.4, 6.4)
			_b(t, f, IRON, X - 1.2, Y - 2.4, 5.2, X + 1.2, Y + 2.0, 7.6)
			_b(Bone.FOREARM_L, f, IRON, -X - 0.4, Y - 7.5, -0.4, -X + 0.4, Y + 1.0, 0.4)
			_b(Bone.FOREARM_L, Tint.GLOW, Color("#ff9a3c"), -X - 0.6, Y - 10.5, -0.6, -X + 0.6, Y - 7.0, 0.6)
		&"forge_hammer":
			# as above, without the tongs: these hold real iron (SmithView)
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -1.5, X + 0.4, Y + 0.4, 6.4)
			_b(t, f, IRON, X - 1.2, Y - 2.4, 5.2, X + 1.2, Y + 2.0, 7.6)
		&"caulking":
			# a mallet in the right hand, the iron with a strand of oakum in the left
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -1.5, X + 0.35, Y + 0.35, 5.6)
			_b(t, f, LEATHER_LIGHT, X - 1.1, Y - 2.2, 4.8, X + 1.1, Y + 2.2, 7.0)
			_b(Bone.FOREARM_L, f, IRON, -X - 0.35, Y - 4.4, -0.35, -X + 0.35, Y + 1.0, 0.35)
			_b(Bone.FOREARM_L, f, STRAW, -X - 0.6, Y - 3.6, -0.6, -X + 0.6, Y - 2.4, 0.6)
		&"horse_brush":
			_b(t, f, HANDLE, X - 1.5, Y - 1.5, -1.6, X + 1.5, Y - 0.6, 2.6)
			_b(t, f, STRAW_DARK, X - 1.3, Y - 2.7, -1.3, X + 1.3, Y - 1.5, 2.3)
			_b(t, f, LEATHER, X - 1.7, Y - 1.4, 0.0, X + 1.7, Y + 0.7, 1.0)
		&"brush":
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -8.0, X + 0.35, Y + 0.35, 15.0)
			_b(t, f, LEATHER_DARK, X - 1.2, Y - 0.7, 15.0, X + 1.2, Y + 0.7, 16.2)
			_b(t, f, Color("#1d1a19"), X - 1.2, Y - 0.9, 16.2, X + 1.2, Y + 0.9, 18.4)
		&"adze":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -4.0, X + 0.4, Y + 0.4, 13.0)
			_b(t, f, IRON, X - 0.7, Y - 1.0, 12.0, X + 0.7, Y + 1.0, 13.6)
			_b(t, f, IRON_LIGHT, X - 1.5, Y - 4.6, 11.4, X + 1.5, Y - 1.0, 12.2)
		&"sledge":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -5.0, X + 0.4, Y + 0.4, 13.5)
			_b(t, f, IRON, X - 1.4, Y - 3.2, 12.0, X + 1.4, Y + 3.2, 15.0)
		&"smoker":
			# a little tin with a spout and bellows
			_b(t, f, Color("#8b9096"), X - 1.3, Y - 1.6, 1.4, X + 1.3, Y + 1.9, 4.2)
			_b(t, f, Color("#6d7278"), X - 0.8, Y + 1.9, 2.4, X + 0.8, Y + 2.7, 5.2)
			_b(t, f, Color("#a8602f"), X - 1.2, Y - 1.4, -0.6, X + 1.2, Y + 1.4, 1.4)
		&"rammer":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -12.0, X + 0.4, Y + 0.4, 22.0)
			_b(t, f, Color("#e8dcc0"), X - 1.3, Y - 1.3, 21.0, X + 1.3, Y + 1.3, 25.0)
			_b(t, f, _dark(HANDLE), X - 1.0, Y - 1.0, -13.4, X + 1.0, Y + 1.0, -11.8)
		&"linstock":
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -6.0, X + 0.35, Y + 0.35, 9.0)
			_b(t, f, IRON, X - 1.0, Y - 0.3, 8.6, X + 1.0, Y + 0.3, 9.6)
			_b(t, f, Color("#d8c9a2"), X - 0.35, Y - 1.4, 9.4, X + 0.35, Y + 0.4, 10.4)
			_b(t, Tint.GLOW, Color("#ff9b3a"), X - 0.4, Y - 0.2, 10.2, X + 0.4, Y + 0.6, 11.2)
		&"rag":
			_b(t, f, LINEN, X - 1.8, Y - 1.7, -1.0, X + 1.8, Y - 0.3, 1.8)
		&"spade":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 12.0)
			_b(t, f, _dark(HANDLE), X - 1.4, Y - 0.5, -10.0, X + 1.4, Y + 0.5, -9.0)
			_b(t, f, IRON, X - 1.7, Y - 0.3, 12.0, X + 1.7, Y + 0.3, 17.0)
			_b(t, f, IRON, X - 1.1, Y - 0.29, 17.0, X + 1.1, Y + 0.29, 17.9)
		&"salt_rake":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 20.0)
			_b(t, f, _dark(HANDLE), X - 4.6, Y - 1.9, 19.6, X + 4.6, Y + 1.2, 20.5)
			_b(t, f, WHITE, X - 4.4, Y - 2.1, 19.4, X + 4.4, Y - 1.2, 19.8)
		&"skimmer":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 14.0)
			_b(t, f, IRON, X - 1.9, Y - 0.4, 14.0, X + 1.9, Y + 0.4, 18.6)
			_b(t, f, IRON, X - 1.2, Y - 0.38, 13.4, X + 1.2, Y + 0.38, 19.2)
			for i: int in 4:
				_b(t, f, _dark(IRON, 0.5), X - 1.2 + (i % 2) * 1.5, Y - 0.5, 14.8 + i * 0.9, X - 0.7 + (i % 2) * 1.5, Y + 0.5, 15.3 + i * 0.9)
		&"iron_ladle":
			_b(t, f, IRON, X - 0.3, Y - 0.3, -6.0, X + 0.3, Y + 0.3, 11.0)
			_b(t, f, _light(IRON, 1.3), X - 1.7, Y - 1.6, 10.6, X + 1.7, Y + 0.6, 14.0)
			_b(t, Tint.GLOW, Color("#ffb347"), X - 1.3, Y + 0.5, 11.0, X + 1.3, Y + 0.8, 13.6)
		&"ladle":
			_b(t, f, HANDLE, X - 0.3, Y - 0.3, -2.0, X + 0.3, Y + 0.3, 6.4)
			_b(t, f, _dark(HANDLE), X - 1.0, Y - 0.7, 6.2, X + 1.0, Y + 0.7, 8.6)
			_b(t, f, Color("#e0a23a"), X - 0.7, Y + 0.6, 6.6, X + 0.7, Y + 0.8, 8.2)
		&"duel_ladle", &"gold_ladle":
			# as long as an arm and a half, for soup for a whole crew
			var gold := what == &"gold_ladle"
			var stem := Color("#d9a437") if gold else HANDLE
			var bowl := Color("#efc35a") if gold else _light(HANDLE, 1.1)
			_b(t, f, stem, X - 0.45, Y - 0.45, -4.0, X + 0.45, Y + 0.45, 14.0)
			_b(t, f, _dark(stem, 0.75), X - 0.65, Y - 0.65, -1.6, X + 0.65, Y + 0.65, 1.6)
			_b(t, f, _dark(stem, 0.8), X - 0.7, Y - 0.7, -4.8, X + 0.7, Y + 0.7, -3.8)
			_b(t, f, bowl, X - 2.4, Y - 1.6, 14.0, X + 2.4, Y - 0.6, 19.4)
			for s: int in [-1, 1]:
				_b(t, f, _dark(bowl, 0.9), X + s * 2.4 - 0.5, Y - 1.2, 14.2, X + s * 2.4 + 0.5, Y + 1.5, 19.2)
				var z := 16.7 + s * 2.6
				_b(t, f, _dark(bowl, 0.94), X - 2.2, Y - 1.2, z - 0.5, X + 2.2, Y + 1.5, z + 0.5)
		&"pole":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 16.0)
		&"lamp_pole":
			# upright in the hand, a small flame behind tin at the top
			_b(t, f, HANDLE, X - 0.4, 0.4, 1.4, X + 0.4, 31.0, 2.2)
			_b(t, f, IRON, X - 0.6, 30.0, 1.2, X + 0.6, 31.6, 2.4)
			_b(t, f, IRON, X - 1.0, 31.6, 0.8, X + 1.0, 32.0, 2.8)
			_b(t, Tint.GLOW, Color("#ffc04a"), X - 0.6, 32.0, 1.2, X + 0.6, 33.6, 2.4)
			_b(t, Tint.GLOW, Color("#fff0b0"), X - 0.3, 33.4, 1.5, X + 0.3, 34.4, 2.1)
			_b(t, f, LEATHER, X - 0.55, 10.4, 1.25, X + 0.55, 13.0, 2.35)
		&"mop":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 18.5)
			_b(t, f, _dark(HANDLE), X - 1.8, Y - 0.7, 18.0, X + 1.8, Y + 0.7, 19.2)
			for i: int in 6:
				_b(t, f, LINEN if i % 2 else WHITE, X - 2.6 + i * 0.9, Y - 1.3, 18.8, X - 1.8 + i * 0.9, Y + 1.1, 22.0 + 0.6 * (i % 3))
		&"paddle":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -9.0, X + 0.4, Y + 0.4, 14.0)
			_b(t, f, _light(HANDLE), X - 1.8, Y - 0.4, 13.0, X + 1.8, Y + 0.4, 19.0)
		&"grain_shovel":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -7.0, X + 0.4, Y + 0.4, 12.0)
			_b(t, f, _light(HANDLE), X - 1.6, Y - 0.5, -8.0, X + 1.6, Y + 0.5, -7.0)
			_b(t, f, _light(HANDLE), X - 3.0, Y - 0.9, 12.0, X + 3.0, Y - 0.3, 19.5)
			for side: float in [-3.2, 2.6]:
				_b(t, f, _light(HANDLE, 1.2), X + side, Y - 0.9, 12.0, X + side + 0.6, Y + 0.9, 19.0)
		&"pitchfork":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -8.0, X + 0.4, Y + 0.4, 13.0)
			_b(t, f, _dark(HANDLE), X - 2.6, Y - 0.6, 12.6, X + 2.6, Y + 0.2, 13.6)
			for i: int in 4:
				var x := X - 2.6 + i * 1.6
				_b(t, f, _light(HANDLE, 1.15), x, Y - 0.6, 13.4, x + 0.4, Y - 0.1, 20.0)
				_b(t, f, _light(HANDLE, 1.15), x, Y - 0.3, 19.0, x + 0.4, Y + 0.5, 21.4)
		&"crook":
			# taller than the hat, bent at the top
			_b(t, f, HANDLE, X - 0.4, 0.2, 1.4, X + 0.4, 34.0, 2.2)
			_b(t, f, HANDLE, X - 0.4, 33.4, 1.8, X + 0.4, 36.4, 2.6)
			_b(t, f, HANDLE, X - 0.4, 35.8, 2.4, X + 0.4, 36.8, 5.0)
			_b(t, f, HANDLE, X - 0.4, 33.8, 4.6, X + 0.4, 36.2, 5.4)
			_b(t, f, HANDLE, X - 0.4, 33.2, 3.9, X + 0.4, 34.0, 5.0)
			_b(t, f, LEATHER, X - 0.55, 13.0, 1.25, X + 0.55, 15.4, 2.35)
		&"halberd", &"halberd_lamp", &"halberd_lean":
			# taller than its owner; asleep both hands hold it higher up
			# a little outside of the fist, clear of the brim of a hat
			const H := X + 1.0
			var low := -8.6 if what == &"halberd_lean" else -0.6
			var wood := _dark(HANDLE, 0.8)
			_b(t, f, wood, H - 0.42, low, 1.3, H + 0.42, low + 40.0, 2.2, false)
			_b(t, f, IRON, H - 0.55, low, 1.2, H + 0.55, low + 1.2, 2.3)
			_b(t, f, GUARD_GOLD, H - 0.6, low + 34.0, 1.15, H + 0.6, low + 34.8, 2.35)
			_b(t, f, STEEL, H - 0.3, low + 36.0, 2.0, H + 0.3, low + 41.4, 4.4, false)
			_b(t, f, _light(STEEL, 1.15), H - 0.22, low + 35.2, 4.2, H + 0.22, low + 42.2, 5.2)
			_b(t, f, STEEL, H - 0.3, low + 37.6, -0.4, H + 0.3, low + 39.4, 1.4)
			_b(t, f, _light(STEEL, 1.15), H - 0.22, low + 37.0, -1.6, H + 0.22, low + 38.6, -0.2)
			_b(t, f, STEEL, H - 0.35, low + 40.0, 1.35, H + 0.35, low + 44.0, 2.15)
			_b(t, f, _light(STEEL, 1.2), H - 0.2, low + 44.0, 1.55, H + 0.2, low + 46.6, 1.95)
			if what == &"halberd_lamp":
				_hand_lamp(-X, Y)
		&"spear", &"spear_lamp", &"spear_lean", &"spear_wood":
			const S := X + 1.0
			var foot := -8.6 if what == &"spear_lean" else -0.6
			var shaft := _light(HANDLE, 1.04) if what != &"spear_wood" else _light(HANDLE, 1.25)
			_b(t, f, shaft, S - 0.38, foot, 1.35, S + 0.38, foot + 41.0, 2.1, false)
			if what == &"spear_wood":
				# a stick with a point somebody has cut, and a rag
				_b(t, f, _light(HANDLE, 1.45), S - 0.28, foot + 41.0, 1.45, S + 0.28, foot + 43.2, 2.0)
				_b(t, f, _dark(RED, 0.9), S - 0.6, foot + 36.0, 1.1, S + 0.6, foot + 37.2, 2.4)
			else:
				_b(t, f, IRON, S - 0.5, foot, 1.2, S + 0.5, foot + 1.2, 2.3)
				_b(t, f, CASTLE_BLUE, S - 0.3, foot + 33.4, 2.0, S + 0.3, foot + 38.4, 6.6)
				_b(t, f, GUARD_GOLD, S - 0.34, foot + 35.0, 3.2, S + 0.34, foot + 36.8, 5.0)
				_b(t, f, STEEL, S - 0.5, foot + 40.4, 1.2, S + 0.5, foot + 41.4, 2.3)
				_b(t, f, _light(STEEL, 1.15), S - 0.3, foot + 41.4, 0.8, S + 0.3, foot + 44.2, 2.7)
				_b(t, f, _light(STEEL, 1.25), S - 0.22, foot + 44.2, 1.3, S + 0.22, foot + 46.2, 2.2)
			if what == &"spear_lamp":
				_hand_lamp(-X, Y)
		&"bow_rest", &"bow_lamp":
			# unstrung for nobody: it stands beside them like a spear
			for i: int in 10:
				var y0 := Y - 8.0 + i * 2.6
				var middle := absf(y0 + 1.3 - Y - 5.0) / 13.0
				var z := 1.0 + 4.6 * middle * middle
				_b(t, f, HANDLE if i in [4, 5] else LEATHER_LIGHT, X + 0.6, y0 - 0.1, z - 0.5, X + 1.4, y0 + 2.7, z + 0.7 + 0.7 * middle)
			_b(t, f, WHITE, X + 0.92, Y - 7.0, 5.3, X + 1.08, Y + 17.4, 5.46)
			if what == &"bow_lamp":
				_hand_lamp(-X, Y)
		&"sponge_rest", &"sponge_lamp":
			_b(t, f, HANDLE, X + 0.62, -0.6, 1.35, X + 1.38, 33.0, 2.1, false)
			_b(t, f, Color("#e8dcc0"), X - 0.4, 32.0, 0.3, X + 2.4, 36.4, 3.1, false)
			_b(t, f, Color("#4a4038"), X - 0.45, 34.6, 0.25, X + 2.45, 36.0, 3.15)
			_b(t, f, IRON, X + 0.4, 31.2, 1.1, X + 1.6, 32.2, 2.3)
			if what == &"sponge_lamp":
				_hand_lamp(-X, Y)
		&"fletch":
			# an arrow across the left hand, a white feather in the right one
			_b(Bone.FOREARM_L, f, HANDLE, -X - 0.25, Y - 13.0, -0.25, -X + 0.25, Y + 4.0, 0.25)
			_b(Bone.FOREARM_L, f, IRON, -X - 0.5, Y + 4.0, -0.5, -X + 0.5, Y + 5.6, 0.5)
			_b(Bone.FOREARM_L, f, WHITE, -X - 1.0, Y - 12.8, -0.15, -X + 1.0, Y - 9.6, 0.15)
			_b(t, f, WHITE, X - 0.5, Y - 1.4, 0.0, X + 0.5, Y - 1.1, 3.6)
		&"cards":
			# a fan in the left hand, one in the right
			for i: int in 4:
				_b(Bone.FOREARM_L, f, WHITE if i % 2 else _dark(WHITE, 0.92), -X - 1.9 + i * 0.8, 9.4 - 0.25 * absf(i - 1.5), 1.2 + i * 0.12, -X - 0.3 + i * 0.8, 11.9, 1.34 + i * 0.12)
			_b(t, f, WHITE, X - 0.8, Y - 2.6, 0.9, X + 0.8, Y - 0.2, 1.05)
			_b(t, f, CASTLE_BLUE, X - 0.3, Y - 1.8, 1.05, X + 0.3, Y - 1.1, 1.1)
		&"boot_rag":
			# a boot over the left hand, a cloth in the right one
			_b(Bone.FOREARM_L, f, LEATHER_DARK, -X - 1.3, Y - 1.2, -0.6, -X + 1.3, Y + 4.4, 2.2)
			_b(Bone.FOREARM_L, f, LEATHER_DARK, -X - 1.3, Y - 2.6, -0.6, -X + 1.3, Y - 1.0, 4.8)
			_b(Bone.FOREARM_L, f, _light(LEATHER_DARK, 0.7), -X - 1.4, Y - 3.0, -0.8, -X + 1.4, Y - 2.5, 4.9)
			_b(t, f, LINEN, X - 1.6, Y - 1.6, -1.0, X + 1.6, Y - 0.2, 1.8)
		&"helmet_rag":
			# a helmet over the left hand, its front to the face, a cloth in the right one
			for p: Array in [[3.9, -2.2, -1.5, 0.88], [3.1, -3.9, -2.2, 1.04], [2.3, -4.8, -3.9, 1.16]]:
				var r: float = p[0]
				_b(Bone.FOREARM_L, f, _light(STEEL, p[3]), -X - r, Y + float(p[1]), -r * 0.7, -X + r, Y + float(p[2]), r * 0.7)
				_b(Bone.FOREARM_L, f, _light(STEEL, p[3]), -X - r * 0.7, Y + float(p[1]), -r, -X + r * 0.7, Y + float(p[2]), r)
			_b(t, f, LINEN, X - 1.6, Y - 1.6, -1.0, X + 1.6, Y - 0.2, 1.8)
		&"knife":
			_b(t, f, HANDLE, X - 0.4, Y - 0.5, -1.2, X + 0.4, Y + 0.5, 1.8)
			_b(t, f, _light(STEEL, 1.15), X - 0.2, Y - 1.5, 1.8, X + 0.2, Y + 0.5, 7.0)
		&"spoon":
			_b(t, f, _light(HANDLE, 1.2), X - 0.25, Y - 0.6, -1.0, X + 0.25, Y - 0.1, 3.6)
			_b(t, f, _light(HANDLE, 1.3), X - 0.6, Y - 0.8, 3.6, X + 0.6, Y + 0.1, 5.0)
		&"sword_whet":
			# across the knees, a stone goes along it
			_b(Bone.FOREARM_L, f, LEATHER, -X - 0.4, Y - 3.6, -0.5, -X + 0.4, Y - 0.6, 0.4)
			_b(Bone.FOREARM_L, f, GUARD_GOLD, -X - 0.5, Y - 0.6, -2.0, -X + 0.5, Y, 2.0)
			_b(Bone.FOREARM_L, f, _light(STEEL, 1.2), -X - 0.25, Y - 16.0, -0.7, -X + 0.25, Y - 3.6, 0.7)
			_b(t, f, IRON, X - 0.7, Y - 1.8, -0.8, X + 0.7, Y - 0.8, 2.6)
		&"wood_sword", &"wood_sword_only":
			_b(t, f, LEATHER, X - 0.4, Y - 0.4, -2.0, X + 0.4, Y + 0.4, 1.2)
			_b(t, f, HANDLE, X - 0.5, Y - 1.9, 1.2, X + 0.5, Y + 1.9, 2.0)
			_b(t, f, _light(HANDLE, 1.3), X - 0.35, Y - 0.75, 2.0, X + 0.35, Y + 0.75, 15.5, false)
			_b(t, f, _light(HANDLE, 1.4), X - 0.25, Y - 0.4, 15.5, X + 0.25, Y + 0.4, 17.0)
			if what == &"wood_sword":
				_shield(Bone.FOREARM_L, Vector3(-X - 2.4, 13.4, 0.0), 0)
		&"shield_rag":
			_shield(Bone.TORSO, Vector3(-0.6, 16.4, 8.6), 2)
			_b(t, f, LINEN, X - 1.7, Y - 1.6, -1.0, X + 1.7, Y - 0.2, 1.6)
		&"scraper":
			# a bent blade between both hands
			for i: int in 6:
				var a := -4.8 + i * 1.6
				var z := 1.5 - absf(i - 2.5) * 0.5
				_b(t, f, IRON_LIGHT if i % 2 else _light(IRON), a, Y - 0.9, z, a + 1.65, Y + 0.2, z + 1.0)
			for s: int in [-1, 1]:
				_b(t, f, HANDLE, minf(s * 4.8, s * 8.0), Y - 0.5, -0.1, maxf(s * 4.8, s * 8.0), Y + 0.5, 0.9)
		&"shears":
			for s: int in [-1, 1]:
				_b(t, f, IRON_LIGHT, X - 0.35 + s * 0.35, Y - 0.2, 2.0, X + 0.35 + s * 0.35, Y + 0.3, 9.4)
				_b(t, f, IRON, X - 0.4 + s * 1.5, Y - 0.3, -2.6, X + 0.4 + s * 1.5, Y + 0.4, 1.6)
			_b(t, f, IRON, X - 1.9, Y - 0.3, -3.2, X + 1.9, Y + 0.4, -2.4)
			_b(t, f, GOLD, X - 0.5, Y - 0.35, 1.6, X + 0.5, Y + 0.45, 2.6)
		&"cobbler_hammer":
			_b(t, f, HANDLE, X - 0.35, Y - 0.35, -1.5, X + 0.35, Y + 0.35, 6.4)
			_b(t, f, IRON, X - 0.8, Y - 2.4, 5.4, X + 0.8, Y + 1.4, 7.0)
			_b(t, f, IRON_LIGHT, X - 1.1, Y - 2.8, 5.1, X + 1.1, Y - 2.1, 7.3)
		&"pickaxe":
			_b(t, f, HANDLE, X - 0.4, Y - 0.4, -4.0, X + 0.4, Y + 0.4, 14.0)
			for i: int in 4:
				_b(t, f, IRON if i < 3 else IRON_LIGHT, X - 0.6, Y + 0.2 + i * 1.6, 12.6 - i * 0.5, X + 0.6, Y + 1.9 + i * 1.6, 13.8 - i * 0.5)
				_b(t, f, IRON if i < 3 else IRON_LIGHT, X - 0.6, Y - 1.9 - i * 1.6, 12.6 - i * 0.5, X + 0.6, Y - 0.2 - i * 1.6, 13.8 - i * 0.5)
		&"fiddle":
			var body := Color("#a4562a")
			_b(Bone.TORSO, f, body, -5.6, 22.6, 3.0, -2.4, 24.0, 6.0)
			_b(Bone.TORSO, f, _light(body), -5.1, 22.7, 6.0, -2.9, 23.9, 7.2)
			_b(Bone.TORSO, f, body, -5.5, 22.6, 7.2, -2.5, 24.0, 9.2)
			_b(Bone.TORSO, f, LEATHER_DARK, -4.4, 23.4, 6.6, -3.6, 24.3, 14.4)
			_b(Bone.TORSO, f, WHITE, -4.2, 24.2, 4.0, -3.8, 24.4, 13.6)
			# the bow in the right hand
			_b(t, f, HANDLE, X - 0.25, Y - 0.3, -1.0, X + 0.25, Y + 0.2, 12.0)
			_b(t, f, WHITE, X - 0.15, Y - 0.8, 0.0, X + 0.15, Y - 0.5, 11.6)
		&"flute":
			for i: int in 5:
				_b(Bone.HEAD, f, HANDLE if i % 2 else _light(HANDLE), -0.45, 26.4 - i * 1.0, 4.0 + i * 1.6, 0.45, 27.3 - i * 1.0, 5.8 + i * 1.6)
		&"drum":
			_b(Bone.TORSO, f, RED, -4.0, 13.4, 3.4, 4.0, 18.0, 10.6)
			for y: float in [13.2, 17.4]:
				_b(Bone.TORSO, f, GOLD, -4.2, y, 3.2, 4.2, y + 0.8, 10.8)
			_b(Bone.TORSO, f, WHITE, -3.8, 18.0, 3.6, 3.8, 18.4, 10.4)
			_b(Bone.TORSO, f, LEATHER, -4.6, 17.6, -3.2, -3.4, 23.8, 3.4)
			_b(t, f, HANDLE, X - 0.3, Y - 0.4, 0.0, X + 0.3, Y + 0.2, 5.0)
		&"mug_red":
			_b(t, f, RED, X - 1.1, Y - 1.2, -0.6, X + 1.1, Y + 1.0, 2.2)
			_b(t, f, _dark(RED, 0.6), X - 0.9, Y - 1.0, 2.2, X + 0.9, Y + 0.8, 2.35)
			_b(t, f, HANDLE, X - 0.2, Y - 0.5, 2.2, X + 0.3, Y + 0.0, 3.6)
		&"mug":
			_b(t, f, HANDLE, X - 1.1, Y - 1.2, -0.6, X + 1.1, Y + 1.0, 2.2)
			_b(t, f, WHITE, X - 0.9, Y - 1.0, 2.2, X + 0.9, Y + 0.8, 2.5)
		&"arm_basket", &"arm_truffles":
			# hangs from the left forearm
			var l := Bone.FOREARM_L
			_b(l, f, Color("#c39a5c"), -X - 2.6, 5.4, -3.4, -X + 2.6, 9.0, 3.4)
			_b(l, f, Color("#a67c42"), -X - 2.8, 6.6, -3.6, -X + 2.8, 7.6, 3.6)
			_b(l, f, Color("#dab877"), -X - 2.9, 9.0, -3.7, -X + 2.9, 9.8, 3.7)
			for z: float in [-3.3, 2.7]:
				_b(l, f, Color("#a67c42"), -X - 0.4, 9.8, z, -X + 0.4, 14.4, z + 0.6)
			_b(l, f, Color("#a67c42"), -X - 0.4, 14.2, -3.3, -X + 0.4, 14.9, 3.3)
			if what == &"arm_truffles":
				for i: int in 5:
					_b(l, f, TruffleWork.DARK if i % 2 else TruffleWork.LIGHT, -X - 2.0 + 2.1 * (i % 2), 9.4, -2.9 + i * 1.1, -X - 0.1 + 2.1 * (i % 2), 11.0 + 0.4 * (i % 3), -1.1 + i * 1.1)
		&"bow", &"bow_arrow":
			# in the left hand, across the forearm: upright when the arm points ahead. The string follows the arrow.
			var l := Bone.FOREARM_L
			for i: int in 10:
				var z0 := -13.0 + i * 2.6
				var middle := absf(z0 + 1.3) / 13.0
				var y := 10.2 + 5.4 * middle * middle
				_b(l, f, HANDLE if i in [4, 5] else LEATHER_LIGHT, -X - 0.4, y - 0.7 - 0.5 * middle, z0 - 0.1, -X + 0.4, y + 0.6 + 0.6 * middle, z0 + 2.7)
			for s: int in [-1, 1]:
				_string(Vector3(-X, 15.6, s * 12.8), Vector3(-X, 15.6, 0))
			if what == &"bow_arrow":
				_b(Bone.ARROW, f, HANDLE, -X - 0.2, 1.4, -0.2, -X + 0.2, 15.6, 0.2)
				_b(Bone.ARROW, f, IRON, -X - 0.35, 0.0, -0.35, -X + 0.35, 1.5, 0.35)
				_b(Bone.ARROW, f, WHITE, -X - 0.5, 13.0, -0.12, -X + 0.5, 15.2, 0.12)
		&"stick":
			# down to the ground along the arm
			_b(t, f, LEATHER, X - 0.4, 0.2, 1.2, X + 0.4, 14.6, 2.0)
			_b(t, f, _light(LEATHER), X - 0.55, 14.0, -0.4, X + 0.55, 15.0, 2.2)
		&"net":
			# folded over the shoulder
			var net := Color("#b9ab86")
			for i: int in 5:
				_b(Bone.TORSO, f, net if i % 2 else _dark(net), 2.2 + i * 0.55, 16.4 + i * 0.3, 2.7, 2.6 + i * 0.55, 23.4, 3.3)
				_b(Bone.TORSO, f, net if i % 2 else _dark(net), -3.0 + i * 1.4, 14.6 + absf(i - 1.5) * 0.9, -3.5, -2.5 + i * 1.4, 19.0 + i, -2.9)
			for i: int in 4:
				_b(Bone.TORSO, f, _dark(net, 0.9), -3.2 + i * 0.7, 15.0 + i * 1.9, -3.45, 3.2 + i * 0.4, 15.4 + i * 1.9, -2.95)
			_b(Bone.TORSO, f, net, 2.0, 23.2, -3.3, 5.0, 23.9, 3.3)
		&"frame":
			# a carrying frame on the back
			var c := Bone.TORSO
			for s: int in [-1, 1]:
				_b(c, f, HANDLE, s * 3.8 - 0.45, 12.0, -4.2, s * 3.8 + 0.45, 26.4, -3.2)
				_b(c, f, LEATHER_DARK, s * 3.6 - 0.5, 16.0, 2.7, s * 3.6 + 0.5, 23.6, 3.1)
				_b(c, f, LEATHER_DARK, s * 3.6 - 0.5, 23.2, -3.4, s * 3.6 + 0.5, 23.8, 3.0)
			for y: float in [13.0, 17.4, 21.8, 25.0]:
				_b(c, f, _light(HANDLE), -4.6, y, -4.6, 4.6, y + 0.8, -4.1)
			_b(c, f, HANDLE, -4.4, 12.0, -7.4, 4.4, 12.8, -4.0)
		&"scarf", &"scarf_green":
			# for the winter
			var wool := Color("#b8432f") if what == &"scarf" else Color("#5f8a4a")
			_b(Bone.TORSO, f, wool, -3.7, 22.5, -3.4, 3.7, 24.9, 3.9)
			_b(Bone.TORSO, f, _dark(wool, 0.85), 0.8, 15.6, 3.2, 3.2, 23.0, 4.2)
			for y: float in [16.0, 18.4, 20.8]:
				_b(Bone.TORSO, f, LINEN, 0.8, y, 4.2, 3.2, y + 0.9, 4.28)
