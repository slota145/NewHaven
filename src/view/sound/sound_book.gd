class_name SoundBook
extends RefCounted
## Every sound of the game: its recordings (assets/audio, all brought to the same loudness), how loud it is among the others,
## and to which slider it belongs. To drop a recording take its name out of the list.

const FOLDER := "res://assets/audio/"

## The two meows of a tapped cat (purr_a, purr_b) are heard one after the other, not by chance.
const IN_TURN: Array[StringName] = [&"purr"]

## name: [recordings, volume (dB), bus]
const SOUNDS: Dictionary[StringName, Array] = {
	&"axe": [["axe_a", "axe_b", "axe_c"], -1.0, SoundSettings.WORK],
	&"split": [["split_a", "split_b"], -4.0, SoundSettings.WORK],
	&"saw": [["saw_a", "saw_b"], -13.0, SoundSettings.WORK],
	&"scythe": [["scythe_a", "scythe_b", "scythe_c"], -13.0, SoundSettings.WORK],
	&"pick": [["pick_a"], -4.0, SoundSettings.WORK],
	&"chisel": [["chisel_a"], -12.0, SoundSettings.WORK],
	&"mallet": [["mallet_b", "mallet_c"], -5.0, SoundSettings.WORK],
	&"caulking": [["mallet_b"], -14.0, SoundSettings.WORK],
	&"hammer": [["hammer_b"], -9.0, SoundSettings.WORK],
	&"anvil": [["anvil_a", "anvil_b", "anvil_c"], -4.0, SoundSettings.WORK],
	&"anvil_cold": [["anvil_cold_a"], -6.0, SoundSettings.WORK],
	&"bellows": [["bellows_a"], -9.0, SoundSettings.WORK],
	&"quench": [["quench_a"], -5.0, SoundSettings.WORK],
	&"grindstone": [["grindstone_a"], -11.0, SoundSettings.WORK],
	&"potters_wheel": [["grindstone_a"], -25.0, SoundSettings.WORK],
	&"wet_clay": [["mud_a"], -24.0, SoundSettings.WORK],
	&"dough": [["load_down_a"], -19.0, SoundSettings.WORK],
	&"dough_slap": [["thud_a"], -15.0, SoundSettings.WORK],
	&"flour": [["rustle_a", "rustle_b"], -19.0, SoundSettings.WORK],
	&"peel": [["hoe_a", "hoe_b"], -15.0, SoundSettings.WORK],
	&"hoe": [["hoe_a", "hoe_b"], -12.0, SoundSettings.WORK],
	&"scrape": [["hoe_a", "hoe_b"], -19.0, SoundSettings.WORK],
	&"cobbler": [["mallet_b", "mallet_c"], -16.0, SoundSettings.WORK],
	&"stir": [["oar_a", "oar_b", "oar_c"], -20.0, SoundSettings.WORK],
	&"oar": [["oar_a", "oar_b", "oar_c"], -13.0, SoundSettings.WORK],
	&"fish": [["fish_a"], -10.0, SoundSettings.WORK],
	&"bow": [["bow_a"], -8.0, SoundSettings.WORK],
	&"rustle": [["rustle_a", "rustle_b"], -16.0, SoundSettings.WORK],
	&"tree_falls": [["tree_a"], -3.0, SoundSettings.WORK],
	&"tree_lands": [["tree_b"], 0.0, SoundSettings.WORK],
	&"hull_hit": [["hit_a", "hit_b", "hit_c", "hit_d"], 0.0, SoundSettings.WORK],
	&"mast_breaks": [["mast_a"], 0.0, SoundSettings.WORK],
	&"sail_torn": [["sail_a"], -9.0, SoundSettings.WORK],
	&"ball_splash": [["water_a", "water_b"], -7.0, SoundSettings.NATURE],
	&"anchor": [["anchor_a", "anchor_b"], -6.0, SoundSettings.WORK],
	&"portcullis": [["portcullis_a"], -8.0, SoundSettings.WORK],
	&"ballista": [["ballista_a"], -4.0, SoundSettings.WORK],
	&"mangonel": [["mangonel_a"], -3.0, SoundSettings.WORK],
	&"trebuchet": [["trebuchet_a"], -4.0, SoundSettings.WORK],
	&"winch": [["winch_a"], -15.0, SoundSettings.WORK],
	&"thud": [["thud_a"], -4.0, SoundSettings.WORK],
	&"dig": [["dig_a"], -15.0, SoundSettings.WORK],
	&"quack": [["quack_a"], -16.0, SoundSettings.NATURE],
	&"splash_small": [["splash_a", "splash_b"], -16.0, SoundSettings.NATURE],
	&"gush": [["water_a", "water_b"], -17.0, SoundSettings.NATURE],
	&"gate_door": [["gate_door_a"], -14.0, SoundSettings.WORK],
	&"gust": [["gust_a", "gust_b"], -8.0, SoundSettings.NATURE],
	&"ram": [["ram_a", "ram_b"], 2.0, SoundSettings.WORK],
	&"thunder": [["thunder_a"], -3.0, SoundSettings.NATURE],
	&"bonk": [["bonk_a"], -4.0, SoundSettings.WORK],
	&"clack": [["clack_a"], -7.0, SoundSettings.WORK],
	&"load_down": [["load_down_a"], -10.0, SoundSettings.WORK],
	&"boom": [["boom_a"], 0.0, SoundSettings.WORK],
	&"big_boom": [["boom_a"], 3.0, SoundSettings.WORK],
	&"poof": [["boom_a"], -15.0, SoundSettings.WORK],
	&"rocket": [["rocket_a", "rocket_b"], -9.0, SoundSettings.WORK],
	&"cheer": [["cheer_a"], -8.0, SoundSettings.WORK],
	&"purr": [["purr_a", "purr_b"], -7.0, SoundSettings.NATURE],
	&"flock": [["wings_a"], -9.0, SoundSettings.NATURE],
	&"wings": [["wings_b"], -15.0, SoundSettings.NATURE],
	&"gull": [["gull_a", "gull_b", "gull_c", "gull_d"], -11.0, SoundSettings.NATURE],
	&"crow": [["crow_a"], -13.0, SoundSettings.NATURE],
	&"rooster": [["rooster_a"], -13.0, SoundSettings.NATURE],
	&"hens": [["hens_a", "hens_b"], -20.0, SoundSettings.NATURE],
	&"sheep": [["sheep_a", "sheep_b"], -14.0, SoundSettings.NATURE],
	&"lamb": [["lamb_a"], -16.0, SoundSettings.NATURE],
	&"pig": [["pig_a", "pig_b"], -15.0, SoundSettings.NATURE],
	&"piglet": [["piglet_a"], -17.0, SoundSettings.NATURE],
	&"cow": [["cow_a", "cow_b"], -14.0, SoundSettings.NATURE],
	&"calf": [["calf_a"], -16.0, SoundSettings.NATURE],
	&"cowbell": [["cowbell_a"], -19.0, SoundSettings.NATURE],
	&"milking": [["milking_a"], -17.0, SoundSettings.WORK],
	&"splash": [["splash_a", "splash_b"], -13.0, SoundSettings.NATURE],
	&"mud": [["mud_a"], -15.0, SoundSettings.NATURE],
	&"shears": [["shears_a"], -15.0, SoundSettings.WORK],
	&"song": [["song_a", "song_b"], -16.0, SoundSettings.NATURE],
	&"parrot": [["parrot_a"], -12.0, SoundSettings.NATURE],
	&"parrot_chat": [["parrot_b"], -17.0, SoundSettings.NATURE],
	&"mugs": [["mugs_a"], -13.0, SoundSettings.WORK],
	&"bell": [["bell_a"], -10.0, SoundSettings.INTERFACE],
	&"chapel_bell": [["bell_a"], -7.0, SoundSettings.WORK],
	&"guard_drum": [["guard_drum_a"], -9.0, SoundSettings.WORK],
	&"torch": [["torch_a"], -13.0, SoundSettings.WORK],
	&"tap": [["tap_a", "tap_b"], -16.0, SoundSettings.INTERFACE],
	&"seal": [["rustle_a", "rustle_b"], -7.0, SoundSettings.INTERFACE],
	&"place": [["place_a"], -9.0, SoundSettings.INTERFACE],
	&"done": [["done_b", "done_c"], -11.0, SoundSettings.INTERFACE],
}
## Played slower and so deeper: the one big gun of a gunboat.
const DEEP: Dictionary[StringName, float] = {&"big_boom": 0.6, &"chapel_bell": 0.62}
## What is heard much farther than everything else (m).
const FAR_AWAY: Dictionary[StringName, float] = {&"boom": 190.0, &"big_boom": 230.0, &"rocket": 170.0, &"hull_hit": 170.0, &"mast_breaks": 170.0, &"ram": 170.0, &"sail_torn": 110.0, &"ball_splash": 130.0, &"chapel_bell": 150.0}
## Sounds without an end: [recordings, volume (dB), bus]. Several recordings of different length play together, so that
## the ear does not find where they begin again.
const LOOPS: Dictionary[StringName, Array] = {
	&"sea": [["amb_sea_a", "amb_sea_b"], -5.0, SoundSettings.NATURE],
	&"harbour": [["amb_harbour_a"], -4.0, SoundSettings.NATURE],
	&"river": [["amb_river_a"], -7.0, SoundSettings.NATURE],
	&"forest": [["amb_forest_a", "amb_forest_b"], -5.0, SoundSettings.NATURE],
	&"meadow": [["amb_meadow_a"], -10.0, SoundSettings.NATURE],
	&"night": [["amb_night_a", "amb_night_b"], -9.0, SoundSettings.NATURE],
	&"winter": [["amb_winter_a"], -7.0, SoundSettings.NATURE],
	&"rain": [["amb_rain_a", "amb_rain_b"], -4.0, SoundSettings.NATURE],
	&"village": [["amb_village_a"], -9.0, SoundSettings.WORK],
	&"mill": [["loop_mill_a"], -3.0, SoundSettings.WORK],
	&"fire": [["loop_fire_a"], -3.0, SoundSettings.WORK],
	&"ship": [["loop_ship_a"], -7.0, SoundSettings.WORK],
	&"cart": [["loop_cart_a"], -7.0, SoundSettings.WORK],
	&"crane": [["loop_crane_a"], -9.0, SoundSettings.WORK],
	&"tavern": [["loop_tavern_a"], -7.0, SoundSettings.WORK],
}
const CALM: Array[String] = ["med_meadow", "med_tavern", "med_fantasy", "med_harbour", "med_meadow_2", "med_tavern_2", "med_fantasy_2", "med_harbour_2"]
const MENU := "med_fantasy"
## Battles on the open sea (BattleMusic): while the ships look for each other, in the fight, and afterwards.
const NEAR_BATTLE: Array[String] = ["bat_horizon_a", "bat_horizon_b"]
const BATTLE: Array[String] = ["bat_broadside_a", "bat_fiddle_a", "bat_broadside_b", "bat_fiddle_b"]
const VICTORY := "bat_victory"
const RETREAT := "bat_retreat"

## Songs of the harvest festival: [recording, where it starts (s), its first beat (s), seconds of one beat]. Each is as long
## as FeastView.SONG; the later ones run to the last chord.
const DANCES: Array[Array] = [
	["music_feast", 0.0, 0.45, 60.0 / 116.25],
	["music_feast_2", 40.87, 0.17, 60.0 / 117.95],
	["music_feast_2", 0.0, 0.17, 60.0 / 117.95],
	["music_feast", 41.74, 0.45, 60.0 / 116.25],
]

## Songs of the tavern: [recording, its first beat (s), seconds of one beat].
const SHANTIES: Array[Array] = [["music_shanty", 0.46, 60.0 / 112.25], ["music_shanty_2", 0.01, 60.0 / 113.9]]

## Songs for the dances at the inn, the same way.
const INN_SONGS: Array[Array] = [["music_feast", 0.45, 60.0 / 116.25], ["music_feast_2", 0.17, 60.0 / 117.95]]

## What is heard at which moment of a pose: [phases, sound]. The poses are those of citizen.gdshader.
const STRIKES: Dictionary[int, Array] = {
	3: [[0.79], &"split"],
	5: [[0.25, 0.75], &"saw"],  # there and back; the other sawyer is silent
	13: [[0.77], &"hoe"],
	19: [[0.3], &"oar"],
	24: [[0.79], &"axe"],
	30: [[0.42], &"scythe"],
	34: [[0.79], &"pick"],
	38: [[0.78], &"chisel"],
	40: [[0.78], &"mallet"],
	42: [[0.78], &"caulking"],
	46: [[0.78], &"split"],
	50: [[0.79], &"mallet"],
	58: [[0.99], &"bow"],
	62: [[0.99], &"bow"],
	64: [[0.4], &"rustle"],
	66: [[0.4], &"rustle"],
	108: [[0.3], &"scrape"],
	110: [[0.78], &"cobbler"],
	118: [[0.25], &"stir"],
	126: [[0.15, 0.45], &"rustle"],
	138: [[0.08, 0.18, 0.28], &"scrape"],
	140: [[0.2, 0.7], &"stir"],
	142: [[0.2, 0.68], &"rustle"],
	144: [[0.2, 0.3, 0.4, 0.5], &"rustle"],
	146: [[0.15, 0.62], &"rustle"],
	198: [[0.87], &"split"],  # the ball among the pins
	148: [[0.3], &"scrape"],
	152: [[0.45, 0.6, 0.72], &"rustle"],
	156: [[0.2, 0.7], &"scrape"],
	190: [[0.3], &"mugs"],
	162: [[0.7], &"chisel"],
	252: [[0.08, 0.23, 0.39, 0.54], &"cobbler"],
	132: [[0.1, 0.3, 0.5, 0.7], &"rustle"],
}

static var _streams: Dictionary[String, AudioStream] = {}


## Those being fetched beside the main thread.
static var _asked: Dictionary[String, bool] = {}


## Fetches every recording ahead of time: a long song read at the moment it starts would hold up the game.
static func fetch() -> void:
	for recording: String in recordings():
		if not _streams.has(recording) and not _asked.has(recording):
			_asked[recording] = ResourceLoader.load_threaded_request(FOLDER + recording + ".ogg") == OK


static func stream(recording: String, endless := false) -> AudioStream:
	if not _streams.has(recording):
		var path := FOLDER + recording + ".ogg"
		var s: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(path) if _asked.get(recording, false) else load(path)
		_asked.erase(recording)
		if s:
			s.loop = endless
		_streams[recording] = s
	return _streams[recording]


## The sound of a pose going from one moment to the next (&"" = none).
static func strike(before: float, now: float) -> StringName:
	var kind := floori(now)
	var phase := now - kind
	if kind == 59 or kind == 63:  # the arrow has just gone
		kind -= 1
		phase = 1.0
	if not STRIKES.has(kind) or floori(before) != kind:
		return &""
	var last := before - kind
	for hit: float in STRIKES[kind][0]:
		if last < hit and hit <= phase or phase < last and (hit > last or hit <= phase):
			return STRIKES[kind][1]
	return &""


## Every recording that is used, for the tests.
static func recordings() -> Array[String]:
	var out: Array[String] = []
	for table: Dictionary in [SOUNDS, LOOPS]:
		for key: StringName in table:
			for r: String in table[key][0]:
				out.append(r)
	out.append_array(CALM)
	out.append_array(NEAR_BATTLE)
	out.append_array(BATTLE)
	out.append_array([VICTORY, RETREAT])
	for songs: Array[Array] in [DANCES, SHANTIES, INN_SONGS] as Array[Array]:
		for d: Array in songs:
			if d[0] not in out:
				out.append(d[0])
	return out
