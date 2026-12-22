class_name SaveFiles
extends RefCounted
## Saved games on disk (M9): any number of saves named by the player, and for every game a few autosaves
## that take turns. One file = one save: a mark, one line of JSON about the save (enough to list it without
## reading the rest), the compressed state (JSON as well: loading can never run code) and a small picture.
## A file is first written aside and then swapped in, so a crash never leaves half a save.

enum Problem { NONE, DAMAGED, TOO_NEW }

## What the list shows about one save.
class Info:
	extends RefCounted
	var path: String
	var title: String
	var auto := false
	## The game this belongs to: autosaves take turns within one game.
	var game: String
	var saved_at := 0.0
	var tick := 0
	## Date in the game, as text.
	var date: String
	var people := 0
	var problem := Problem.NONE

const MARK := "NEWHAVEN-SAVE"
const EXTENSION := "nhsave"
## Version of the format; older ones must stay readable, newer ones are refused.
const VERSION := 1
const AUTOSAVES := 3
const MAX_STATE_BYTES := 256 * 1024 * 1024

## Tests use their own folder.
static var folder := "user://saves"


## An id for a new game.
static func new_game_id() -> String:
	return "%08x%08x" % [randi(), randi()]


## All saves, the newest first.
static func list() -> Array[Info]:
	var out: Array[Info] = []
	if not DirAccess.dir_exists_absolute(folder):
		return out
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == EXTENSION:
			out.append(info(folder.path_join(file)))
	out.sort_custom(func(a: Info, b: Info) -> bool:
		return a.saved_at > b.saved_at if a.saved_at != b.saved_at else a.path < b.path)
	return out


## The newest save that can be loaded, or null.
static func newest() -> Info:
	for i: Info in list():
		if i.problem == Problem.NONE:
			return i
	return null


static func info(path: String) -> Info:
	var f := FileAccess.open(path, FileAccess.READ)
	return _info(path, _header(f), f)


## Writes a save of the player's: a new file, or over an existing one. Fills in the save's path.
static func write(save: Info, state: Dictionary, picture: PackedByteArray, over := "") -> Error:
	save.auto = false
	save.path = over
	if over == "":
		var n := 1
		while FileAccess.file_exists(_path("save_%d" % n)):
			n += 1
		save.path = _path("save_%d" % n)
	return _write(save, state, picture)


## Writes an autosave: over the oldest one of this game, or over the newest when no time has passed.
static func write_auto(save: Info, state: Dictionary, picture: PackedByteArray) -> Error:
	save.auto = true
	var mine: Array[Info] = []
	for i: Info in list():
		if i.auto and i.game == save.game and i.problem == Problem.NONE:
			mine.append(i)
	if not mine.is_empty() and mine[0].tick == save.tick:
		save.path = mine[0].path
	elif mine.size() >= AUTOSAVES:
		save.path = mine[-1].path
	else:
		var n := 1
		while FileAccess.file_exists(_path("auto_%s_%d" % [save.game, n])):
			n += 1
		save.path = _path("auto_%s_%d" % [save.game, n])
	return _write(save, state, picture)


## The saved state; empty when the file is damaged or from a newer game.
static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var head := _header(f)
	if _info(path, head, f).problem != Problem.NONE:
		return {}
	var packed := f.get_buffer(int(head["state"]))
	var raw := int(head["raw"])
	if packed.size() != int(head["state"]) or raw <= 0 or raw > MAX_STATE_BYTES or _sum(packed) != str(head["sum"]):
		return {}
	var json := JSON.new()
	if json.parse(packed.decompress(raw, FileAccess.COMPRESSION_ZSTD).get_string_from_utf8()) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


## The small picture of a save, or null.
static func picture(path: String) -> Image:
	var f := FileAccess.open(path, FileAccess.READ)
	var head := _header(f)
	if _info(path, head, f).problem != Problem.NONE or int(head.get("picture", 0)) <= 0:
		return null
	f.seek(f.get_position() + int(head["state"]))
	var image := Image.new()
	return image if image.load_jpg_from_buffer(f.get_buffer(int(head["picture"]))) == OK else null


static func delete(path: String) -> Error:
	return DirAccess.remove_absolute(path)


static func _path(file: String) -> String:
	return folder.path_join(file + "." + EXTENSION)


static func _sum(data: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(data)
	return h.finish().hex_encode()


## The line about the save; leaves the file at the start of the state.
static func _header(f: FileAccess) -> Dictionary:
	if f == null or f.get_length() < MARK.length() + 1:
		return {}
	if f.get_buffer(MARK.length() + 1) != (MARK + "\n").to_utf8_buffer():
		return {}
	var json := JSON.new()
	if json.parse(f.get_line()) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func _info(path: String, head: Dictionary, f: FileAccess) -> Info:
	var i := Info.new()
	i.path = path
	if head.is_empty():
		i.problem = Problem.DAMAGED
		i.title = path.get_file().get_basename()
		i.saved_at = float(FileAccess.get_modified_time(path))
		return i
	i.title = str(head.get("title", ""))
	i.auto = bool(head.get("auto", false))
	i.game = str(head.get("game", ""))
	i.saved_at = float(head.get("time", 0.0))
	i.tick = int(head.get("tick", 0))
	i.date = str(head.get("date", ""))
	i.people = int(head.get("people", 0))
	if int(head.get("version", 0)) > VERSION:
		i.problem = Problem.TOO_NEW
	elif not head.has_all(["state", "raw", "sum"]) \
			or f.get_length() != f.get_position() + int(head["state"]) + int(head.get("picture", 0)):
		i.problem = Problem.DAMAGED
	return i


static func _write(save: Info, state: Dictionary, picture_jpg: PackedByteArray) -> Error:
	DirAccess.make_dir_recursive_absolute(folder)
	save.saved_at = Time.get_unix_time_from_system()
	var raw := JSON.stringify(state, "", false, true).to_utf8_buffer()
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var head := {"version": VERSION, "title": save.title, "auto": save.auto, "game": save.game,
		"time": save.saved_at, "tick": save.tick, "date": save.date, "people": save.people,
		"state": packed.size(), "raw": raw.size(), "sum": _sum(packed), "picture": picture_jpg.size()}
	var aside := save.path + ".tmp"
	var f := FileAccess.open(aside, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer((MARK + "\n" + JSON.stringify(head) + "\n").to_utf8_buffer())
	f.store_buffer(packed)
	f.store_buffer(picture_jpg)
	f.flush()
	var error := f.get_error()
	f.close()
	if error == OK and info(aside).problem != Problem.NONE:
		error = ERR_FILE_CORRUPT  # a full disk
	if error == OK:
		error = DirAccess.rename_absolute(aside, save.path)
	if error != OK:
		DirAccess.remove_absolute(aside)
	return error
