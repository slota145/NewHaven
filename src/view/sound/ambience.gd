class_name Ambience
extends Node
## The sound of a place: sea, river, harbour, wood, meadow, night, winter wind and the murmur of a village, mixed after
## what lies around the point the camera looks at.

const REACH := 26
const STEP := 4
## Seconds a sound takes to come up or go.
const SLOW := 2.0
const ORDER: Array[StringName] = [&"sea", &"harbour", &"river", &"forest", &"meadow", &"night", &"winter", &"rain", &"village"]


## What lies around a point.
class Around:
	## Shares of the area, 0..1.
	var sea := 0.0
	var river := 0.0
	var trees := 0.0
	## 0..1: how much of a village, and of a port.
	var houses := 0.0
	var port := 0.0
	var night := 0.0
	var season := 0
	var rain := 0.0
	var gale := 0.0
	## Distance of the camera (m).
	var distance := 40.0


## Volumes wanted and shown (0..1).
var wanted: Dictionary[StringName, float] = {}
var levels: Dictionary[StringName, float] = {}
var _players: Dictionary[StringName, Array] = {}


func _ready() -> void:
	SoundSettings.prepare()
	for key: StringName in ORDER:
		levels[key] = 0.0
		var players: Array[AudioStreamPlayer] = []
		for recording: String in SoundBook.LOOPS[key][0]:
			var p := AudioStreamPlayer.new()
			p.stream = SoundBook.stream(recording, true)
			p.bus = SoundBook.LOOPS[key][2]
			add_child(p)
			players.append(p)
		_players[key] = players


func _process(delta: float) -> void:
	for key: StringName in ORDER:
		var level := move_toward(levels[key], wanted.get(key, 0.0), delta / SLOW)
		levels[key] = level
		for p: AudioStreamPlayer in _players[key]:
			if level <= 0.0:
				if p.playing:
					p.stop()
				continue
			p.volume_db = float(SoundBook.LOOPS[key][1]) + linear_to_db(level)
			if not p.playing:
				p.play(randf() * p.stream.get_length() * 0.9)


## How loud each sound is in such a place.
static func mix(a: Around) -> Dictionary[StringName, float]:
	var high := smoothstep(35.0, 160.0, a.distance)
	var day := 1.0 - a.night
	var warm: float = [1.0, 1.0, 0.45, 0.0][a.season]
	var sea := smoothstep(0.0, 0.4, a.sea)
	var wood := smoothstep(0.02, 0.14, a.trees)
	var out: Dictionary[StringName, float] = {}
	out[&"sea"] = sea * (1.0 - 0.45 * high) * (1.0 - 0.4 * a.port)
	out[&"harbour"] = a.port * smoothstep(0.0, 0.1, a.sea + a.river) * (1.0 - 0.8 * high)
	out[&"river"] = smoothstep(0.0, 0.14, a.river) * (1.0 - 0.7 * sea) * (1.0 - 0.8 * high)
	out[&"forest"] = wood * day * (0.25 + 0.75 * warm if a.season != 3 else 0.12) * (1.0 - 0.6 * high)
	out[&"meadow"] = (1.0 - sea) * (1.0 - 0.6 * wood) * day * (0.3 + 0.7 * warm if a.season != 3 else 0.0) * (1.0 - 0.3 * high)
	out[&"night"] = a.night * warm * (1.0 - 0.75 * sea) * (1.0 - 0.5 * high)
	out[&"winter"] = [0.0, 0.0, 0.3, 0.9][a.season] * (1.0 - 0.4 * sea) + high * 0.25 * (1.0 - sea)
	out[&"village"] = a.houses * day * (1.0 - high)
	# birds and crickets are silent in the rain
	for key: StringName in [&"forest", &"meadow", &"night"]:
		out[key] *= 1.0 - 0.75 * a.rain
	out[&"rain"] = sqrt(a.rain) * (1.0 - 0.45 * high)
	# in a storm the wind howls and the sea is heard far inland
	out[&"winter"] = maxf(out[&"winter"], a.gale)
	out[&"sea"] = maxf(out[&"sea"], a.gale * (0.35 + 0.65 * smoothstep(0.0, 0.12, a.sea)))
	for key: StringName in out:
		out[key] = clampf(out[key], 0.0, 1.0)
	return out


## Looks at the land around a point.
static func look(sim: Simulation, at: Vector2) -> Around:
	var a := Around.new()
	var map := sim.region
	var n := 0
	var trees := 0
	for dz: int in range(-REACH, REACH + 1, STEP):
		for dx: int in range(-REACH, REACH + 1, STEP):
			if dx * dx + dz * dz > REACH * REACH:
				continue
			n += 1
			var x := floori(at.x) + dx
			var z := floori(at.y) + dz
			if z >= map.size:
				a.sea += 1.0  # the open sea past the edge of the map
			elif not map.in_bounds(x, z):
				n -= 1
			elif map.is_water(x, z):
				if _wide(map, x, z):
					a.sea += 1.0
				else:
					a.river += 1.0
			else:
				for k: int in 9:
					@warning_ignore("integer_division")
					var p := Vector2i(x + k % 3 - 1, z + k / 3 - 1)
					trees += 1 if map.in_bounds(p.x, p.y) and map.has_tree(map.index(p.x, p.y)) else 0
	var all := maxf(n, 1.0)
	a.sea /= all
	a.river /= all
	a.trees = trees / all / 9.0
	var houses := 0
	for b: Building in sim.buildings.buildings.values():
		if b.done and b.cells.is_empty() and b.middle().distance_to(at) < REACH + 4.0:
			houses += 1
	a.houses = smoothstep(0.0, 7.0, houses)
	a.season = sim.calendar.season(sim.tick)
	a.rain = sim.weather.level
	a.gale = sim.weather.gale_at(sim.tick)
	a.night = PortLifeView.night_of(sim)
	return a


## Water much wider than the river.
static func _wide(map: RegionMap, x: int, z: int) -> bool:
	return map.is_water(clampi(x - 16, 0, map.size - 1), z) or map.is_water(clampi(x + 16, 0, map.size - 1), z)
