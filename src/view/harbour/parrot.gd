class_name Parrot
extends Node3D
## The innkeeper's parrot after assets/concepts/port/tavern_details_v01.jpg: green with a yellow belly and blue tips. It
## sits on its perch, looks around, preens and flaps; when somebody sits at a table it flies there, takes a piece of bread
## and eats it on the perch, and the robbed guest protests. At night it sleeps with the head in the feathers.
## Only a decoration: the bread is not taken from any store.

enum Does { SIT, FLAP, GO, GRAB, BACK, EAT, SLEEP }

const GREEN := Color("#4f9c33", 0.0)
const LIGHT := Color("#6fb83c", 0.0)
const DARK := Color("#37772a", 0.0)
const YELLOW := Color("#f0c63a", 0.0)
const BLUE := Color("#2f6fb5", 0.0)
const FACE := Color("#f4efdf", 0.0)
const BEAK := Color("#33302f", 0.0)
const SIZE := 1.6
const FLIGHT := 2.3

var does := Does.SIT
## Seconds since it began that.
var since := 0.0
var home := Vector3.ZERO
var yaw := 0.0
var goal := Vector3.ZERO
## The seat of whoever it robbed last, and how long that one still protests.
var victim := -1
var fuss := 0.0
var ears: SoundView
var _left := 6.0
var _rng := RandomNumberGenerator.new()
var _body := Node3D.new()
var _head := Node3D.new()
var _wings: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _bread := MeshInstance3D.new()
var _clock := 0.0


func setup(material: Material, at: Vector3, direction: float, salt: int) -> void:
	home = at
	yaw = direction
	_rng.seed = salt
	add_child(_body)
	_piece(_body, _body_mesh(), material)
	_head.position = Vector3(0, 0.3, 0.035)
	_body.add_child(_head)
	_piece(_head, _head_mesh(), material)
	for i: int in 2:
		_wings[i].position = Vector3((i * 2 - 1) * 0.075, 0.25, 0.0)
		_body.add_child(_wings[i])
		_piece(_wings[i], _wing_mesh(i * 2.0 - 1.0), material)
	var b := MeshBuilder.new()
	TavernWork.thing(b, &"bread_bit")
	_bread.mesh = b.build()
	_bread.material_override = material
	_bread.position = Vector3(0, -0.035, 0.17)
	_bread.visible = false
	_head.add_child(_bread)
	scale = Vector3.ONE * SIZE
	position = home
	rotation.y = yaw


static func _piece(to: Node3D, mesh: ArrayMesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	to.add_child(node)


## tables: where bread lies, by the seat of somebody who sits there. asleep: night.
func live(delta: float, tables: Dictionary[int, Vector3], asleep: bool) -> void:
	since += delta
	_clock += delta
	fuss = maxf(fuss - delta, 0.0)
	match does:
		Does.SLEEP:
			if not asleep:
				_begin(Does.FLAP)
		Does.SIT:
			_left -= delta
			if asleep:
				_begin(Does.SLEEP)
			elif _left <= 0.0:
				if not tables.is_empty() and _rng.randf() < 0.6:
					var seats := tables.keys()
					victim = seats[_rng.randi() % seats.size()]
					goal = tables[victim]
					_begin(Does.GO)
					_call(&"parrot")
				else:
					_begin(Does.FLAP)
					_call(&"parrot" if _rng.randf() < 0.5 else &"parrot_chat")
				_left = _rng.randf_range(9.0, 24.0)
		Does.FLAP:
			if since > 1.7:
				_begin(Does.SIT)
		Does.GO:
			if since > FLIGHT:
				_begin(Does.GRAB)
		Does.GRAB:
			if since > 1.3:
				fuss = 5.0
				_begin(Does.BACK)
				_call(&"parrot")
		Does.BACK:
			if since > FLIGHT:
				_begin(Does.EAT)
		Does.EAT:
			if since > 9.0:
				_begin(Does.SIT)
				_call(&"parrot_chat")
	_pose()


func _begin(what: Does) -> void:
	does = what
	since = 0.0


func _call(what: StringName) -> void:
	if ears:
		ears.play(what, global_position)


func _pose() -> void:
	var at := home
	var open := 0.0
	var beat := 0.0
	var lean := 0.0
	var nod := 0.0
	var turn := 0.0
	var way := yaw
	var t := _clock
	_bread.visible = does == Does.BACK or does == Does.EAT and since < 8.0
	match does:
		Does.SLEEP:
			# the head lies back in the feathers
			nod = 0.5
			turn = 2.5
			lean = 0.03 * sin(t * 1.4)
		Does.SIT:
			# looks here and there in little jerks, and bobs when it is pleased
			turn = 0.9 * sin(floorf(t * 0.7) * 2.4)
			nod = 0.2 * sin(floorf(t * 1.1) * 1.7)
			if fmod(t, 13.0) < 3.0:
				at.y += 0.03 * absf(sin(t * 7.0))
				nod = 0.35 * sin(t * 7.0)
		Does.FLAP:
			open = smoothstep(0.0, 0.2, since) * (1.0 - smoothstep(1.35, 1.7, since))
			beat = sin(t * 17.0)
			lean = 0.2 * open
			at.y += 0.05 * open
		Does.GO, Does.BACK:
			var u := smoothstep(0.0, 1.0, clampf(since / FLIGHT, 0.0, 1.0))
			var from := home if does == Does.GO else goal
			var to := goal if does == Does.GO else home
			at = from.lerp(to, u) + Vector3(0, 1.0 * sin(PI * u), 0)
			way = atan2(to.x - from.x, to.z - from.z)
			if does == Does.BACK:
				way = lerp_angle(way, yaw, smoothstep(0.85, 1.0, u))
			open = 1.0 - smoothstep(0.92, 1.0, u)
			beat = sin(t * 21.0)
			lean = 0.75 * open
		Does.GRAB:
			at = goal
			way = atan2(goal.x - home.x, goal.z - home.z)
			nod = 0.95 * absf(sin(since * 5.0))
			lean = 0.3
		Does.EAT:
			nod = 0.3 + 0.22 * sin(t * 9.0)
			turn = 0.25 * sin(t * 0.8)
	position = at
	rotation.y = way
	_body.rotation.x = lean
	_head.rotation = Vector3(nod, turn, 0)
	for i: int in 2:
		var s := i * 2.0 - 1.0
		# folded along the body, or spread and beating
		_wings[i].rotation = Vector3(lerpf(0.12, -1.35, open), 0, s * open * (1.25 + 0.75 * beat))
		_wings[i].scale = Vector3(1.0, lerpf(1.0, 1.35, open), 1.0)


static func _body_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for part: Array in [[0.02, 0.09, 0.05, -0.05, 0.05, GREEN], [0.09, 0.2, 0.068, -0.065, 0.07, GREEN], [0.2, 0.28, 0.06, -0.055, 0.062, LIGHT]]:
		m.box(Vector3(-part[2], part[0], part[3]), Vector3(part[2], part[1], part[4]), part[5], true)
	m.box(Vector3(-0.045, 0.04, 0.045), Vector3(0.045, 0.24, 0.082), YELLOW, true)
	# the tail hangs behind the perch
	m.box(Vector3(-0.035, -0.1, -0.09), Vector3(0.035, 0.08, -0.045), DARK, true)
	m.box(Vector3(-0.03, -0.22, -0.11), Vector3(0.0, -0.05, -0.07), BLUE, true)
	m.box(Vector3(0.0, -0.18, -0.11), Vector3(0.03, -0.05, -0.07), YELLOW, true)
	for x: float in [-0.035, 0.035]:
		m.box(Vector3(x - 0.015, -0.01, -0.02), Vector3(x + 0.015, 0.03, 0.05), BEAK, true)
	return m.build()


static func _head_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.058, -0.03, -0.055), Vector3(0.058, 0.085, 0.06), GREEN, true)
	m.box(Vector3(-0.045, 0.08, -0.05), Vector3(0.045, 0.105, 0.045), YELLOW, true)
	m.box(Vector3(-0.02, 0.1, -0.08), Vector3(0.02, 0.14, -0.02), LIGHT, true)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(minf(s * 0.05, s * 0.064), -0.01, -0.005), Vector3(maxf(s * 0.05, s * 0.064), 0.06, 0.066), FACE, true)
		m.box(Vector3(minf(s * 0.05, s * 0.07), 0.022, 0.02), Vector3(maxf(s * 0.05, s * 0.07), 0.044, 0.042), BEAK, true)
	m.box(Vector3(-0.03, 0.0, 0.06), Vector3(0.03, 0.06, 0.1), BEAK, true)
	m.box(Vector3(-0.022, -0.035, 0.075), Vector3(0.022, 0.035, 0.118), BEAK, true)
	return m.build()


## Hangs down from the shoulder: green, then yellow, with blue tips.
static func _wing_mesh(side: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var x0 := minf(0.0, side * 0.022)
	var x1 := maxf(0.0, side * 0.022)
	m.box(Vector3(x0, -0.09, -0.055), Vector3(x1, 0.02, 0.055), LIGHT, true)
	m.box(Vector3(x0, -0.16, -0.065), Vector3(x1, -0.09, 0.045), GREEN, true)
	m.box(Vector3(x0, -0.2, -0.065), Vector3(x1, -0.16, 0.03), YELLOW, true)
	m.box(Vector3(x0, -0.28, -0.07), Vector3(x1, -0.2, 0.01), BLUE, true)
	return m.build()
