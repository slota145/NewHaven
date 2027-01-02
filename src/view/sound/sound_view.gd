class_name SoundView
extends Node3D
## Everything heard in the region. Work sounds come from the very moment the tool hits in the picture (CitizensView tells
## the pose of everybody it draws); birds call from where they are; mills, fires, ships and carts sound as long as they move.
## The ear is not in the camera but most of the way to what it looks at, so the settlement is heard also from above.
## Only decoration: the simulation knows nothing of it.

const VOICES := 14
## Farther from the ear nothing is heard (m), and how far a sound keeps its full volume.
const REACH := 62.0
const NEAR := 13.0
## How far the ear is from the camera towards its target.
const EAR := 0.72
## The same sound is not begun twice within so many ms.
const GAP := 45
## Work gets quieter when the game runs faster: 1×, 2×, 4×, 8×.
const BY_SPEED: Array[float] = [1.0, 0.6, 0.28, 0.0]
## Pause between two pieces of calm music (s).
const QUIET_MIN := 70.0
const QUIET_MAX := 170.0
## The music of the feast is heard this far (m).
const FEAST_REACH := 110.0
const TAVERN_REACH := 70.0

var rig: CameraRig
var birds: BirdsView
var port_life: PortLifeView
var buildings: BuildingsView
var citizens: CitizensView
var ships: ShipView
var fleet: FleetView
## On the open sea only the sea and the ships are heard.
var at_sea := false
var stormy_sea := false
var feast: FeastView
var fireworks: FireworkView
var tavern: TavernView
var bath: BathView
## What was played, newest last (for the tests).
var heard: Array[StringName] = []
var ambience := Ambience.new()
var battle := BattleMusic.new()

var _sim: Simulation
var _clock: SimClock
var _ear := AudioListener3D.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _loops: Array[Loop] = []
var _last: Dictionary[StringName, int] = {}
## Next recording of the sounds that take turns.
var _turns: Dictionary[StringName, int] = {}
var _poses: Dictionary[int, float] = {}
var _rests: Dictionary[int, float] = {}
## Trees that have begun to fall (1) and landed (2), by cell.
var _falls: Dictionary[int, int] = {}
var _around := Ambience.Around.new()
var _look_timer := 0.0
var _looked_at := Vector2(-999, -999)
var _looked_for := 99.0
var _next_gull := 3.0
var _next_song := 5.0
var _next_crow := 9.0
var _next_hammer := 1.0
var _calm := AudioStreamPlayer.new()
var _next_calm := 9.0
var _calm_no := 0
var _dance := AudioStreamPlayer3D.new()
var _dance_no := -1
## The songs at the tavern: which one, how loud, and the quiet until the next (s).
var _shanty := AudioStreamPlayer3D.new()
var _shanty_no := 0
var _songs: Array[Array] = SoundBook.SHANTIES
var _shanty_level := 0.0
var _next_shanty := 0.0
var _dance_level := 0.0
var _rng := RandomNumberGenerator.new()


## A sound that goes on as long as something works; it fades out before it moves to another place.
class Loop:
	var what: StringName
	var player := AudioStreamPlayer3D.new()
	## The thing that sounds (0 = none).
	var source := 0
	var level := 0.0


func _ready() -> void:
	SoundSettings.prepare()
	add_child(_ear)
	_ear.make_current()
	add_child(ambience)
	add_child(battle)
	for i: int in VOICES:
		_voices.append(_speaker())
	for what: StringName in [&"mill", &"mill", &"fire", &"fire", &"ship", &"ship", &"cart", &"cart", &"crane", &"crane", &"tavern"]:
		var l := Loop.new()
		l.what = what
		_set_up(l.player)
		l.player.stream = SoundBook.stream(SoundBook.LOOPS[what][0][0], true)
		l.player.bus = SoundBook.LOOPS[what][2]
		_loops.append(l)
	_calm.bus = SoundSettings.MUSIC
	_calm.volume_db = -5.0
	add_child(_calm)
	_calm.finished.connect(func() -> void: _next_calm = _rng.randf_range(QUIET_MIN, QUIET_MAX))
	_calm_no = _rng.randi() % SoundBook.CALM.size()
	_set_up(_dance)
	_dance.bus = SoundSettings.MUSIC
	_dance.max_distance = FEAST_REACH
	_dance.unit_size = 24.0
	_set_up(_shanty)
	_shanty.bus = SoundSettings.MUSIC
	_shanty.max_distance = TAVERN_REACH
	_shanty.unit_size = 13.0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	sim.events.building_placed.connect(func(_id: int) -> void: UiSound.play(&"place", 250))
	sim.events.building_completed.connect(func(_id: int) -> void: UiSound.play(&"done", 4000))
	sim.events.building_changed.connect(func(id: int) -> void:
		if sim.buildings.buildings[id].adding:
			UiSound.play(&"place", 250)
		else:
			UiSound.play(&"done", 4000))
	sim.events.chronicle_added.connect(_on_chronicle)


func _speaker() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	_set_up(p)
	return p


func _set_up(p: AudioStreamPlayer3D) -> void:
	p.unit_size = NEAR
	p.max_distance = REACH
	p.max_db = 0.0
	p.attenuation_filter_cutoff_hz = 20500.0  # off: one filter less for each voice
	p.panning_strength = 0.7
	add_child(p)


func _on_chronicle(entry: Dictionary) -> void:
	match String(entry.get("k", "")):
		"ship_sighted", "ship_moored", "ship_launched", "mail_back", "guest_moored":
			UiSound.play(&"bell", 5000)
		"first_harvest", "first_vegetables", "first_apples", "first_hops", "first_grapes", "first_olives", "first_fresh_spices", "first_woad", "first_bath", "first_watch", "first_powder", "first_cannon", "first_soldier_f", "first_soldier_m", "battery_full", "tavern_gold", "feast_today":
			UiSound.play(&"done", 4000)


# --- what the views tell --------------------------------------------------------------------------------------

## Somebody is drawn in this pose at this place: is there a hit just now?
func hear(id: int, pose: float, at: Vector3) -> void:
	if pose < 3.0:
		_poses.erase(id)
		return
	var before: float = _poses.get(id, -1.0)
	_poses[id] = pose
	var what := SoundBook.strike(before, pose)
	if what != &"":
		play(what, at + Vector3(0, 1, 0), work_volume())


## A tree of the woodcutters: ticks since it began to fall, and where it stood.
func tree(cell: int, since: float, at: Vector3) -> void:
	var stage: int = _falls.get(cell, 0)
	if stage == 2 and since < 2.0:
		stage = 0  # another tree has grown there since
	if stage < 1 and since < 3.0:
		_falls[cell] = 1
		play(&"tree_falls", at, work_volume())
	if stage < 2 and since >= FellingView.FALL_TICKS - 0.8:
		_falls[cell] = 2
		if since < FellingView.FALL_TICKS + 8.0:
			play(&"tree_lands", at, work_volume())


## A fish on the hook of somebody: ticks until it is in.
func fish(id: int, rest: float, at: Vector3) -> void:
	if _rests.get(id, 99.0) > 9.0 and rest <= 9.0:
		play(&"fish", at, work_volume())
	_rests[id] = rest


## Birds have burst out of a tree.
func fly_out(at: Vector3, count: int) -> void:
	if count > 0:
		play(&"flock" if count > 2 else &"wings", at)


## How loud work is at this game speed (0..1).
func work_volume() -> float:
	if _clock == null:
		return 1.0
	return 0.0 if _clock.paused else BY_SPEED[_clock.speed_index]


## Plays a sound at a place, if it is near enough and a voice is free.
func play(what: StringName, at: Vector3, strength := 1.0) -> void:
	if strength <= 0.0 or not is_inside_tree() or at.distance_to(_ear.global_position) > SoundBook.FAR_AWAY.get(what, REACH):
		return
	var now := Time.get_ticks_msec()
	if now - _last.get(what, -100000) < GAP:
		return
	for v: AudioStreamPlayer3D in _voices:
		if v.playing:
			continue
		_last[what] = now
		var entry := SoundBook.SOUNDS[what]
		var recordings: Array = entry[0]
		var number := _rng.randi() % recordings.size()
		if SoundBook.IN_TURN.has(what):
			number = _turns.get(what, 0) % recordings.size()
			_turns[what] = number + 1
		v.stream = SoundBook.stream(recordings[number])
		v.bus = entry[2]
		v.volume_db = float(entry[1]) + linear_to_db(strength) + _rng.randf_range(-2.0, 0.5)
		v.pitch_scale = (1.0 if what == &"chapel_bell" else _rng.randf_range(0.93, 1.07)) * SoundBook.DEEP.get(what, 1.0)
		v.global_position = at
		v.max_distance = SoundBook.FAR_AWAY.get(what, REACH)
		v.unit_size = NEAR * (3.0 if SoundBook.FAR_AWAY.has(what) else 1.0)
		v.play()
		heard.append(what)
		if heard.size() > 200:
			heard = heard.slice(100)
		return


# --- every frame ----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _sim == null or rig == null:
		return
	var camera := rig.camera.global_transform
	_ear.global_transform = Transform3D(camera.basis, camera.origin - camera.basis.z * rig.distance * EAR)
	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = 0.25
		_look()
	_go_on(delta)
	_bangs()
	if not at_sea:
		_call(delta)
		_play_dance(delta)
		_play_shanty(delta)
	_play_calm(delta)


## What lies around, and what goes on sounding.
func _look() -> void:
	if at_sea:
		_looked_for = 99.0
		ambience.wanted = {&"sea": 1.0, &"winter": 0.3} as Dictionary[StringName, float]
		if stormy_sea:
			ambience.wanted = {&"sea": 1.0, &"winter": 0.8, &"rain": 0.8} as Dictionary[StringName, float]
		for what: StringName in [&"mill", &"cart", &"crane", &"fire", &"tavern"]:
			_choose(what, {} as Dictionary[int, Vector3])
		_choose(&"ship", fleet.hulls())
		return
	var at := Vector2(rig.target.x, rig.target.z)
	_looked_for += 0.25
	if at.distance_squared_to(_looked_at) > 9.0 or _looked_for > 3.0:
		_looked_at = at
		_looked_for = 0.0
		_around = Ambience.look(_sim, at)
		_around.port = port_life.how_near(Vector3(at.x, 0, at.y)) if port_life else 0.0
	_around.distance = rig.distance
	ambience.wanted = Ambience.mix(_around)
	var work := work_volume()
	var mills: Dictionary[int, Vector3] = {}
	var wheels: Dictionary[int, Vector3] = {}
	var cranes: Dictionary[int, Vector3] = {}
	if work > 0.0 and buildings:
		mills = buildings.turning_mills()
		cranes = buildings.turning_cranes()
		for at_deck: Vector3 in buildings.loads_down():
			play(&"load_down", at_deck, work)
	if work > 0.0 and citizens:
		wheels = citizens.rolling
	_choose(&"mill", mills)
	_choose(&"cart", wheels)
	_choose(&"crane", cranes)
	var fires: Dictionary[int, Vector3] = {}
	if feast and _sim.feast.burning():
		fires[1] = feast.fire_at()
	if citizens and citizens.has_campfire():
		fires[2] = citizens.campfire_at()
	if Bakery.peel >= 0.0 and _sim.buildings.buildings.has(Bakery.lent):
		fires[3] = BuildingModels.within(_sim.buildings.buildings[Bakery.lent], Transform3D(Basis.IDENTITY, Vector3(1.2, 1.2, -1.55))).origin
	_choose(&"fire", fires)
	var talk := tavern.murmur() if tavern else ({} as Dictionary[int, Vector3])
	if bath:
		talk.merge(bath.murmur())
	_choose(&"tavern", talk)
	var hulls: Dictionary[int, Vector3] = {}
	if ships and ships.visible:
		hulls[1] = ships.hull_at()
	if fleet:
		var own := fleet.hulls()
		for id: int in own:
			hulls[id + 1] = own[id]
	_choose(&"ship", hulls)


## Gives the loops of one kind to the nearest sources; one that has a source keeps it.
func _choose(what: StringName, sources: Dictionary[int, Vector3]) -> void:
	var taken: Dictionary[int, bool] = {}
	for l: Loop in _loops:
		if l.what != what or l.source == 0:
			continue
		if sources.has(l.source) and sources[l.source].distance_to(_ear.global_position) < REACH:
			taken[l.source] = true
			l.player.global_position = sources[l.source]
		else:
			l.source = 0
	for l: Loop in _loops:
		if l.what != what or l.source != 0 or l.level > 0.0:
			continue
		var best := 0
		var near := REACH * 0.9
		for id: int in sources:
			var d := sources[id].distance_to(_ear.global_position)
			if d < near and not taken.has(id):
				best = id
				near = d
		if best:
			l.source = best
			taken[best] = true
			l.player.global_position = sources[best]


func _go_on(delta: float) -> void:
	for l: Loop in _loops:
		var target := 1.0 if l.source else 0.0
		if l.what in [&"mill", &"cart", &"crane"]:
			target *= work_volume()
		l.level = move_toward(l.level, target, delta * 1.4)
		if l.level <= 0.0:
			if l.player.playing:
				l.player.stop()
			continue
		l.player.volume_db = float(SoundBook.LOOPS[l.what][1]) + linear_to_db(l.level)
		if not l.player.playing:
			l.player.play(_rng.randf() * l.player.stream.get_length() * 0.9)


## A blast in a quarry, a puff at the powder mill, the rockets of the feast: loud at every speed. Birds do not like it.
func _bangs() -> void:
	var strength := 0.0 if _clock and _clock.paused else maxf(work_volume(), 0.45)
	if citizens:
		for at: Vector3 in citizens.bangs:
			play(&"boom", at, strength)
			if birds:
				birds.startle(Vector2(at.x, at.z), 60.0)
		for at: Vector3 in citizens.puffs:
			play(&"poof", at, strength)
			if birds:
				birds.startle(Vector2(at.x, at.z), 22.0)
		for at: Vector3 in citizens.big_bangs:
			play(&"big_boom", at, strength)
			if birds:
				birds.startle(Vector2(at.x, at.z), 90.0)
		citizens.big_bangs.clear()
		citizens.bangs.clear()
		citizens.puffs.clear()
	if fireworks:
		for at: Vector3 in fireworks.pops:
			play(&"rocket", at, strength)
		fireworks.pops.clear()


## Birds call from where they are, and builders hammer on a construction site.
func _call(delta: float) -> void:
	var day := 1.0 - PortLifeView.night_of(_sim)
	_next_gull -= delta
	if _next_gull <= 0.0:
		_next_gull = _rng.randf_range(3.5, 11.0)
		if port_life and day > 0.5 and not port_life.gulls.is_empty():
			play(&"gull", port_life.gulls[_rng.randi() % port_life.gulls.size()].at)
		elif day > 0.5 and _around.sea > 0.25 and _rng.randf() < 0.4:
			# one far over the bay
			var way := _rng.randf() * TAU
			play(&"gull", _ear.global_position + Vector3(cos(way), 0.3, sin(way)) * 34.0)
	_next_song -= delta
	if _next_song <= 0.0:
		_next_song = _rng.randf_range(4.0, 12.0) * (3.0 if _around.season == 3 or _around.rain > 0.1 else 1.0)
		if day > 0.5:
			_bird(false)
	_next_crow -= delta
	if _next_crow <= 0.0:
		_next_crow = _rng.randf_range(9.0, 26.0)
		if day > 0.3:
			_bird(true)
	_next_hammer -= delta
	if _next_hammer <= 0.0:
		_next_hammer = _rng.randf_range(0.45, 0.7) if _rng.randf() < 0.75 else _rng.randf_range(1.5, 4.0)
		if day > 0.5 and work_volume() > 0.0:
			_hammer()


func _bird(crow: bool) -> void:
	if birds == null:
		return
	var some: Array[Vector3] = []
	for b: BirdsView.Bird in birds.birds:
		if b.state == BirdsView.State.SIT and (b.kind == BirdMeshes.Kind.CROW) == crow:
			some.append(b.at)
	if not some.is_empty():
		play(&"crow" if crow else &"song", some[_rng.randi() % some.size()])


func _hammer() -> void:
	var best := Vector3.INF
	for b: Building in _sim.buildings.buildings.values():
		if b.done or not b.cells.is_empty():
			continue
		var centre := b.middle()
		var at := Vector3(centre.x, b.base_height * RegionMap.HEIGHT_STEP + 1.5, centre.y)
		if at.distance_squared_to(_ear.global_position) < best.distance_squared_to(_ear.global_position):
			best = at
	if best != Vector3.INF:
		play(&"hammer", best, work_volume())


# --- music ----------------------------------------------------------------------------------------------------

## The feast plays exactly as long as the musicians do, and tells the dancers the beat.
func _play_dance(delta: float) -> void:
	var on := feast != null and _sim.feast.begun and _sim.feast.burning()
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	var stopped := _clock != null and _clock.paused
	var playing := on and FeastView.music(time).x > 0.0
	_dance.stream_paused = stopped
	if feast:
		feast.song = -1.0
	if playing and not stopped:
		var whole := FeastView.SONG + FeastView.PAUSE
		var no := floori(time / whole)
		if no != _dance_no:
			_dance_no = no
			var song := SoundBook.DANCES[posmod(no, SoundBook.DANCES.size())]
			# somebody looks at a song that has begun already (a loaded game)
			var gone := fposmod(time, whole) / _clock.base_rate if _clock and _clock.speed() == 1 else 0.0
			_dance.stream = SoundBook.stream(song[0])
			_dance.global_position = feast.fire_at() + Vector3(0, 1.5, 0)
			_dance_level = 1.0 if gone < 1.0 else 0.0
			_dance.play(float(song[1]) + gone)
	elif _dance_no >= 0 and not stopped:
		_dance_no = -1
		if on:
			play(&"cheer", feast.fire_at())
	if stopped:
		return
	_dance_level = move_toward(_dance_level, 1.0 if playing else 0.0, delta / (0.6 if playing else 1.3))
	if _dance_level <= 0.0:
		if _dance.playing:
			_dance.stop()
		return
	_dance.volume_db = 2.0 + linear_to_db(_dance_level)
	if playing and _dance.playing:
		var song := SoundBook.DANCES[posmod(_dance_no, SoundBook.DANCES.size())]
		var at := _dance.get_playback_position() + AudioServer.get_time_since_last_mix()
		feast.song = maxf((at - float(song[2])) / float(song[3]), 0.0)


## As long as somebody plays at the tavern: one song after the other with a breath in between.
func _play_shanty(delta: float) -> void:
	var at := tavern.music_at(_ear.global_position) if tavern else Vector3.INF
	var songs := SoundBook.INN_SONGS if tavern and tavern.at_inn else SoundBook.SHANTIES
	if songs != _songs:
		# another house is nearer now
		_songs = songs
		_shanty.stop()
		_shanty_no = 0
		_next_shanty = 0.3
	var stopped := _clock != null and _clock.paused
	_shanty.stream_paused = stopped
	if stopped:
		return
	var on := at != Vector3.INF
	if tavern:
		tavern.song = -1.0
	_shanty_level = move_toward(_shanty_level, 1.0 if on else 0.0, delta / 1.2)
	if _shanty_level <= 0.0:
		_shanty.stop()
		return
	if on:
		_shanty.global_position = at
	_shanty.volume_db = linear_to_db(_shanty_level)
	var song := _songs[_shanty_no]
	if _shanty.playing:
		var heard := _shanty.get_playback_position() + AudioServer.get_time_since_last_mix()
		tavern.song = maxf((heard - float(song[1])) / float(song[2]), 0.0)
		_next_shanty = 4.0
		return
	_next_shanty -= delta
	if _next_shanty <= 0.0 and on:
		_shanty_no = (_shanty_no + 1) % _songs.size()
		_shanty.stream = SoundBook.stream(_songs[_shanty_no][0])
		_shanty.play()


## A quiet piece now and then, not while the feast or the music of the tavern is near.
func _play_calm(delta: float) -> void:
	var party := feast != null and _sim.feast.burning() and feast.fire_at().distance_to(_ear.global_position) < FEAST_REACH
	party = party or not battle.silent()
	party = party or _shanty.playing and _shanty.global_position.distance_to(_ear.global_position) < TAVERN_REACH
	if party:
		_next_calm = maxf(_next_calm, 40.0)
		if _calm.playing:
			_calm.volume_db -= delta * 12.0
			if _calm.volume_db < -50.0:
				_calm.stop()
		return
	if _calm.playing:
		return
	_next_calm -= delta
	if _next_calm > 0.0:
		return
	_calm_no = (_calm_no + 1) % SoundBook.CALM.size()
	_calm.stream = SoundBook.stream(SoundBook.CALM[_calm_no])
	_calm.volume_db = -5.0
	_calm.play()
	_next_calm = 60.0
