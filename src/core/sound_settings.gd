class_name SoundSettings
extends RefCounted
## How loud everything is: one slider for all of it and one for each kind (an audio bus). Kept on the device, not in the
## saved game. The buses are made here, in code, so the project settings stay as they are.

const MUSIC := &"Music"
const NATURE := &"Nature"
const WORK := &"Work"
const INTERFACE := &"Interface"
const ALL := &"Master"
## In the order of the sliders.
const BUSES: Array[StringName] = [ALL, MUSIC, NATURE, WORK, INTERFACE]
const START: Dictionary[StringName, int] = {ALL: 80, MUSIC: 70, NATURE: 80, WORK: 80, INTERFACE: 70}

## Tests use their own file.
static var file := "user://settings.cfg"
## In percent.
static var volumes: Dictionary[StringName, int] = {}


## Makes the buses and reads the settings, once.
static func prepare() -> void:
	if not volumes.is_empty():
		return
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, ALL)
	var config := ConfigFile.new()
	config.load(file)  # none yet = the starting volumes
	for bus: StringName in BUSES:
		var saved: Variant = config.get_value("sound", String(bus), START[bus])
		_apply(bus, clampi(int(saved), 0, 100) if saved is int or saved is float else START[bus])


static func volume(bus: StringName) -> int:
	prepare()
	return volumes[bus]


static func set_volume(bus: StringName, percent: int) -> void:
	prepare()
	_apply(bus, clampi(percent, 0, 100))


static func save() -> void:
	prepare()
	var config := ConfigFile.new()
	config.load(file)  # keeps what others have there
	for bus: StringName in BUSES:
		config.set_value("sound", String(bus), volumes[bus])
	config.save(file)


static func _apply(bus: StringName, percent: int) -> void:
	volumes[bus] = percent
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, percent == 0)
	# squared: half way on the slider also sounds like half
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pow(percent / 100.0, 2.0), 0.0001)))
