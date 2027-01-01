class_name Waves
extends RefCounted
## The waves of the sea. Three of them run in from the open sea, each at its own speed: long ones are faster, as in a real
## sea, only all of them slower than there. The water and the foam on it are bent by the same sum in their shaders
## (assets/shaders/waves.gdshaderinc); here ships, boats and crates learn where the water is under them.

## The time of the waves begins again after so many seconds; every wave then stands where it began.
const ROUND := 600.0
## Metres from crest to crest, height above the calm sea (m), direction (0 = towards the land, radians).
const SEA: Array[Vector3] = [Vector3(15.0, 0.18, 0.25), Vector3(9.0, 0.095, -0.46), Vector3(5.4, 0.045, 0.67)]
## On the open sea, where ships fight: long rollers that lift a whole ship.
const OPEN: Array[Vector3] = [Vector3(56.0, 1.4, 0.35), Vector3(31.0, 0.62, -0.4), Vector3(13.0, 0.17, 0.9)]
## How fast they are compared with real ones.
const PACE := 0.62

## Materials that need to know about them.
static var _looks: Array[ShaderMaterial] = []
static var _sea := PackedByteArray()
static var _size := 0
static var _texture: Texture2D
static var _waves: Array[Vector4] = []
static var now := 0.0
static var gale := 0.0
## Seconds the sea has been held back (hold).
static var _held := 0.0
static var _open := false
## Out there: how much higher than usual.
static var swell := 1.0


## x, y: radians per metre along x and z; z: radians per second; w: height.
static func numbers() -> Array[Vector4]:
	if _waves.is_empty():
		for s: Vector3 in OPEN if _open else SEA:
			var k := TAU / s.x
			# whole rounds in ROUND seconds
			var speed := roundf(sqrt(9.81 * k) * PACE * ROUND / TAU) * TAU / ROUND
			_waves.append(Vector4(sin(s.z) * k, -cos(s.z) * k, speed, s.y * (swell if _open else 1.0)))
	return _waves


## A new region: nobody of the last one is left.
static func begin(size: int) -> void:
	_looks.clear()
	_open = false
	_waves.clear()
	_sea = PackedByteArray()
	_size = size


static func join(look: ShaderMaterial) -> void:
	_looks.append(look)
	_tell(look)
	look.set_shader_parameter("sea_map", null if _open else _texture)
	look.set_shader_parameter("region_size", float(_size))
	look.set_shader_parameter("gale", gale)


static func _tell(look: ShaderMaterial) -> void:
	var all := numbers()
	for i: int in 3:
		look.set_shader_parameter(["wave_a", "wave_b", "wave_c"][i], all[i])
	look.set_shader_parameter("open_sea", 1.0 if _open else 0.0)


## Out to the open sea, with its big waves, or back.
static func open(yes: bool, much := 1.0) -> void:
	_open = yes
	swell = much
	_waves.clear()
	for look: ShaderMaterial in _looks:
		_tell(look)
		look.set_shader_parameter("sea_map", null if yes else _texture)


## sea: depth and way to the shore of every cell, as in the texture (RegionView.work_out_sea).
static func know(sea: PackedByteArray, size: int, texture: Texture2D) -> void:
	_sea = sea
	_size = size
	_texture = texture
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("sea_map", texture)
		look.set_shader_parameter("region_size", float(size))


static func blow(much: float) -> void:
	gale = much
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("gale", much)


## The clock of the sea and of what rocks on it (s).
static func clock() -> float:
	return Time.get_ticks_msec() / 1000.0 - _held


## Time goes slower for a moment: the sea stands still for so long (s).
static func hold(seconds: float) -> void:
	_held += seconds


static func roll() -> void:
	now = fposmod(clock(), ROUND)
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("sea_time", now)


## As wave_room in the shader; the open sea outside the region is flat.
static func room(x: float, z: float) -> float:
	if _open:
		return 1.0
	if _sea.is_empty() or x < 1.0 or z < 1.0 or x >= _size - 1.0 or z >= _size - 1.0:
		return 0.0
	# between the middles of four cells
	var cx := x - 0.5
	var cz := z - 0.5
	var i := (floori(cz) * _size + floori(cx)) * 2
	var u := cx - floorf(cx)
	var v := cz - floorf(cz)
	var row := _size * 2
	var deep := lerpf(lerpf(_sea[i], _sea[i + 2], u), lerpf(_sea[i + row], _sea[i + row + 2], u), v) / 255.0
	var way := lerpf(lerpf(_sea[i + 1], _sea[i + 3], u), lerpf(_sea[i + row + 1], _sea[i + row + 3], u), v) / 255.0
	var edge := clampf(minf(minf(x, z), minf(_size - x, _size - z)) / 6.0, 0.0, 1.0)
	return (0.22 + 0.78 * smoothstep(0.15, 1.0, way)) * smoothstep(0.02, 0.16, deep) * (1.0 + 1.7 * gale) * edge


## How high the water stands above the calm sea, with room for full waves.
static func full(x: float, z: float) -> float:
	var sum := 0.0
	for w: Vector4 in numbers():
		sum += sin(x * w.x + z * w.y - now * w.z) * w.w
	return sum


static func height(x: float, z: float) -> float:
	return full(x, z) * room(x, z)


## What the waves do to a hull (in its own space, bow towards +z) that lies there: it is lifted and leans as the water
## under its bow, stern and sides stands. long, wide: how far from its middle these are (m).
static func ride(x: float, z: float, yaw: float, long: float, wide: float) -> Transform3D:
	var much := room(x, z)
	if much <= 0.0:
		return Transform3D.IDENTITY
	var ahead := Vector2(sin(yaw), cos(yaw))
	var left := Vector2(ahead.y, -ahead.x)
	var bow := full(x + ahead.x * long, z + ahead.y * long) * much
	var stern := full(x - ahead.x * long, z - ahead.y * long) * much
	var one := full(x + left.x * wide, z + left.y * wide) * much
	var other := full(x - left.x * wide, z - left.y * wide) * much
	return Transform3D(Basis(Vector3.RIGHT, atan2(stern - bow, long * 2.0)) * Basis(Vector3.BACK, atan2(one - other, wide * 2.0)),
		Vector3(0, (bow + stern + one + other) * 0.25, 0))
