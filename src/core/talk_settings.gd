class_name TalkSettings
extends RefCounted
## How often the people talk by themselves. Kept on the device next to the volumes; a tap on somebody always works.

enum Mode { OFTEN, SOMETIMES, TAP_ONLY }
const NAMES: Array[String] = ["Często", "Czasami", "Tylko po tapnięciu"]

static var _mode := -1


static func mode() -> Mode:
	if _mode < 0:
		var config := ConfigFile.new()
		config.load(SoundSettings.file)  # none yet = often
		var saved: Variant = config.get_value("people", "talk", Mode.OFTEN)
		_mode = clampi(int(saved), 0, NAMES.size() - 1) if saved is int else int(Mode.OFTEN)
	return _mode as Mode


static func set_mode(m: Mode) -> void:
	_mode = m
	var config := ConfigFile.new()
	config.load(SoundSettings.file)  # keeps what others have there
	config.set_value("people", "talk", _mode)
	config.save(SoundSettings.file)


## Reads it again (tests).
static func forget() -> void:
	_mode = -1
