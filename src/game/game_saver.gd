class_name GameSaver
extends Node
## Saves the running game: by hand under a name, and by itself every few minutes, on leaving the game and
## when the phone puts it aside (it may never come back from there).

const AUTOSAVE_SECONDS := 300.0
const PICTURE := Vector2i(256, 144)

var runner: SimRunner
var rig: CameraRig
var game_id := SaveFiles.new_game_id()
## The last picture taken; used when a new one cannot be made.
var picture := PackedByteArray()
## Off in the performance test.
var enabled := true
var _since := 0.0


func _process(delta: float) -> void:
	if runner.clock.paused or not enabled:
		return
	_since += delta
	if _since >= AUTOSAVE_SECONDS:
		take_picture()
		autosave()


## A small picture of the middle of the screen (between the bars).
func take_picture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	var size := Vector2(image.get_size())
	var h := size.y * 0.66
	var w := minf(h * PICTURE.x / PICTURE.y, size.x)
	image = image.get_region(Rect2i(Vector2i(((size - Vector2(w, h)) * 0.5).floor()), Vector2i(floori(w), floori(h))))
	image.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	picture = image.save_jpg_to_buffer(0.8)


## over: the file to replace, or "" for a new one.
func save(title: String, over := "") -> Error:
	return SaveFiles.write(_info(title), _state(), picture, over)


func autosave() -> Error:
	_since = 0.0
	if not enabled:
		return OK
	var error := SaveFiles.write_auto(_info(runner.simulation.setup.settlement_name), _state(), picture)
	if error != OK:
		push_warning("Autosave failed: %s" % error_string(error))
	return error


## Puts the camera where it was when the game was saved.
func restore_view(view: Dictionary) -> void:
	if view.is_empty():
		return
	rig.target = Vector3(float(view.get("x", rig.target.x)), 0.0, float(view.get("z", rig.target.z)))
	rig.yaw = float(view.get("yaw", rig.yaw))
	rig.distance = float(view.get("distance", rig.distance))
	rig.snap()


func _state() -> Dictionary:
	runner.simulation.apply_commands()  # orders given in this very frame belong to the save
	return {"game": game_id, "sim": runner.simulation.to_dict(), "realm": runner.realm.to_dict(), "view": view()}


func view() -> Dictionary:
	return {"x": rig.target.x, "z": rig.target.z, "yaw": rig.yaw, "distance": rig.ground_distance()}


func _info(title: String) -> SaveFiles.Info:
	var sim := runner.simulation
	var i := SaveFiles.Info.new()
	i.title = title
	i.game = game_id
	i.tick = sim.tick
	i.date = sim.calendar.format(sim.tick)
	i.people = 0
	for one: Simulation in runner.realm.all:
		i.people += one.population.count() + one.fleet.ferries.people_at_sea()
	return i
