class_name AnglingView
extends Node3D
## What the governor fishes with: rod, line and float, the basket (beside them, in their arms, or put down at a store), and
## the envious gull that comes to look into it. It never steals anything, it only makes a face.

const GULL_COMES := 2.6
const PUT_DOWN := 3.0
const LANDED := 0.23

var basket_at := Transform3D.IDENTITY
## Gull: 0 away .. 1 at the basket.
var gull := 0.0
var gull_spot := Vector3.ZERO
## Where the float swims (INF: it is not in the water).
var float_at := Vector3.INF
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _fish: Array[MeshInstance3D] = []
var _bird := MultiMesh.new()
var _bird_node := MultiMeshInstance3D.new()
var _put := 0.0
var _put_fish := 0
var _boot := 0.0
var _seconds := 0.0
var _gull_yaw := 0.0
## The fish on its way into the basket.
var _flying := Transform3D.IDENTITY


func _init() -> void:
	name = "Angling"


func setup(wood: Material) -> void:
	for what: StringName in [&"pole", &"line", &"bobber", &"caught", &"basket", &"boot"]:
		_parts[what] = _piece(CitizenMeshes.load_of(what), wood)
	for i: int in Angling.BASKET * 2:
		_fish.append(_piece(CitizenMeshes.load_of(CitizensView._fish_kind(1, i >> 1)), wood))
	_bird.transform_format = MultiMesh.TRANSFORM_3D
	_bird.use_custom_data = true
	_bird.mesh = PortMeshes.gull()
	_bird.instance_count = 1
	var look := ShaderMaterial.new()
	look.shader = PortLifeView.GULL_SHADER
	_bird_node.multimesh = _bird
	_bird_node.material_override = look
	_bird_node.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	add_child(_bird_node)
	hide_all()


func _piece(mesh: Mesh, wood: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = wood
	add_child(node)
	return node


func hide_all() -> void:
	for what: StringName in _parts:
		_parts[what].hide()
	for one: MeshInstance3D in _fish:
		one.hide()
	_bird_node.hide()
	gull = 0.0
	_put = 0.0
	_boot = 0.0


## The basket stays here for a moment, and somebody takes it in.
func put_down(at: Transform3D, count: int) -> void:
	basket_at = at
	_put = PUT_DOWN
	_put_fish = count


func boot_lands() -> void:
	_boot = 6.0


## body: feet and direction of the governor. Returns true when the gull has just come down.
func show_at(a: Angling, body: Transform3D, water: float, hands_free: bool, delta: float) -> bool:
	_seconds += delta
	_put = maxf(_put - delta, 0.0)
	_boot = maxf(_boot - delta, 0.0)
	var out := a.busy()
	for what: StringName in [&"pole", &"line", &"bobber", &"caught"]:
		_parts[what].visible = out
	float_at = Vector3.INF
	if out:
		_rod(a, body, water)
	var count := a.fish
	if not out and a.fish > 0:
		basket_at = body * Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0.62) if hands_free else CitizensView.LOAD * 1.04)
	elif not out and _put > 0.0:
		count = _put_fish
	_parts[&"basket"].visible = out or count > 0
	_parts[&"basket"].transform = basket_at
	for i: int in _fish.size():
		var layer := i >> 2
		_fish[i].visible = i < count * 2
		_fish[i].transform = basket_at * Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 2.3) + (PI if i % 2 else 0.0)),
			Vector3([-0.1, 0.1, 0.0, -0.02][i % 4], 0.02 + layer * 0.055 + 0.01 * (i % 2), [-0.12, -0.05, 0.05, 0.13][i % 4]))
	var lifts := a.state == Angling.State.LIFT
	if lifts and a.boot:
		_parts[&"caught"].hide()
	elif lifts and a.part >= 0.55:
		var fly := _fish[mini(a.fish * 2, _fish.size() - 1)]
		fly.show()
		fly.transform = _flying
	_parts[&"boot"].visible = _boot > 0.0 and out or lifts and a.boot
	if not (lifts and a.boot):
		_parts[&"boot"].transform = basket_at * Transform3D(Basis(Vector3.BACK, 1.4), Vector3(0.1, -0.1, -0.5))
	return _gull(out and a.fish > 0, delta)


func _rod(a: Angling, body: Transform3D, water: float) -> void:
	var lift := 0.0
	match a.state:
		Angling.State.CAST:
			lift = 1.0 - smoothstep(0.35, 0.85, a.part)
		Angling.State.LIFT:
			lift = smoothstep(0.0, 0.3, a.part)
		Angling.State.MISS:
			lift = smoothstep(0.1, 0.5, a.part)
	var bite := 1.0 if a.state == Angling.State.BITE else 0.0
	var hands := body * Transform3D(Basis(Vector3.RIGHT, -0.75 * lift + 0.06 * bite * sin(_seconds * 24.0)), CitizensView.ROD_HANDS)
	_parts[&"pole"].transform = hands
	var tip := hands * PortMeshes.POLE_TIP
	var long := maxf(lerpf(tip.y - water, 1.1, lift), 0.1)
	_parts[&"line"].transform = Transform3D(Basis.from_scale(Vector3(1, long, 1)), tip)
	var end := tip - Vector3(0, long, 0)
	var dip := 0.02 * sin(_seconds * 3.0) - 0.07 * a.nibble - bite * (0.16 + 0.03 * sin(_seconds * 19.0))
	_parts[&"bobber"].transform = Transform3D(Basis.IDENTITY, end + Vector3(0, dip if lift < 0.5 else 0.0, 0))
	var got := a.state == Angling.State.LIFT
	_parts[&"bobber"].visible = not got
	if a.state == Angling.State.WAIT or a.state == Angling.State.BITE:
		float_at = Vector3(end.x, water, end.z)
	_parts[&"caught"].visible = got and a.part < 0.55
	_parts[&"caught"].transform = Transform3D(Basis(Vector3.UP, sin(_seconds * 9.0) * 0.6), end)
	if got and a.boot:
		var t := smoothstep(0.55, 1.0, a.part)
		var to := basket_at * Vector3(0.1, -0.1, -0.5)
		_parts[&"boot"].transform = Transform3D(Basis(Vector3.BACK, t * 1.4), end.lerp(to, t) + Vector3(0, sin(t * PI) * 0.4 - 0.25 * (1.0 - t), 0))
	elif got and a.part >= 0.55:
		var t := (a.part - 0.55) / 0.45
		_flying = Transform3D(Basis(Vector3.UP, t * 7.0) * Basis(Vector3.BACK, (1.0 - t) * 1.4), end.lerp(basket_at.origin, t) + Vector3(0, sin(t * PI) * 0.45, 0))


## Comes from the sea in a wide bow, sits down beside the basket, looks in, and leaves when it is carried away.
func _gull(wanted: bool, delta: float) -> bool:
	var before := gull
	gull = move_toward(gull, 1.0 if wanted else 0.0, delta / GULL_COMES)
	_bird_node.visible = gull > 0.0
	if gull <= 0.0:
		return false
	var sits := gull >= 1.0
	var far := 1.0 - gull
	var ease_ := far * far * (3.0 - 2.0 * far)
	var turn := ease_ * 2.6
	var at := gull_spot + Vector3(sin(turn + _gull_yaw), 0, cos(turn + _gull_yaw)) * 9.0 * ease_ + Vector3(0, LANDED + 6.5 * ease_, 0)
	var to_basket := basket_at.origin - gull_spot
	var yaw := atan2(to_basket.x, to_basket.z)
	var lean := 0.0
	if sits:
		# hops from one foot to the other and leans over the basket
		at.y += absf(sin(_seconds * 5.0)) * 0.05 * (1.0 if fmod(_seconds, 4.0) < 1.2 else 0.0)
		lean = 0.45 * smoothstep(0.2, 0.6, sin(_seconds * 0.9))
		yaw += 0.35 * sin(_seconds * 0.7)
	else:
		var way := at - _bird_node.position
		if way.length_squared() > 0.00001:
			yaw = lerp_angle(atan2(way.x, way.z), yaw, smoothstep(0.85, 1.0, gull))
	_bird_node.position = at
	_bird.set_instance_transform(0, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), Vector3.ZERO))
	_bird.set_instance_custom_data(0, Color(sin(_seconds * 13.0) * 0.7 * (0.0 if sits else 1.0), smoothstep(0.93, 1.0, gull), 0, 0))
	return sits and before < 1.0


## Where the gull will sit, and from where it comes.
func call_gull(spot: Vector3, from: float) -> void:
	gull_spot = spot
	_gull_yaw = from
