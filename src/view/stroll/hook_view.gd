class_name HookView
extends Node3D
## The boat hook of the governor's yacht: it catches a crate that drifts by, pulls it to the ship and the crate lands on deck,
## where it stays until the crew puts it ashore.

const REACHES := 0.45
const PULLS := 1.3
const LIFTS := 2.0
const BACK := 2.4

## The crate it has now, in the world (INF = none): people look there.
var at := Vector3.INF
## What lies on deck.
var goods: Array[StringName] = []
var _nodes: Array[MeshInstance3D] = []
var _shaft := MeshInstance3D.new()
var _iron := MeshInstance3D.new()
var _from := Vector3.ZERO
var _t := 99.0
var _wood: Material


func _init() -> void:
	name = "Hook"


func setup(wood: Material) -> void:
	_wood = wood
	var m := MeshBuilder.new()
	m.box(Vector3(-0.03, -0.03, 0), Vector3(0.03, 0.03, 1), Color("#a98250", 0.0), true)
	_shaft.mesh = m.build()
	m = MeshBuilder.new()
	YachtLook.hook(m, Vector3(0, 0, -0.1), Vector3.ZERO)
	_iron.mesh = m.build()
	for part: MeshInstance3D in [_shaft, _iron]:
		part.material_override = wood
		part.hide()
		add_child(part)


func clear() -> void:
	goods.clear()
	_t = 99.0
	at = Vector3.INF
	hide()


func catch(good: StringName, there: Vector3) -> void:
	goods.append(good)
	_from = there
	_t = 0.0


## Puts everything where it is now; true when a crate has just come down on deck.
func show_at(hull: Transform3D, look: ShipLook, delta: float) -> bool:
	var before := _t
	_t += delta
	visible = not goods.is_empty()
	if not visible:
		return false
	var n := look.crates.size()
	while _nodes.size() < n:
		var node := MeshInstance3D.new()
		node.material_override = _wood
		add_child(node)
		_nodes.append(node)
	for i: int in _nodes.size():
		_nodes[i].visible = i < mini(goods.size(), n)
		if _nodes[i].visible:
			_nodes[i].mesh = CitizenMeshes.load_of(StringName("crated_" + String(goods[i])))
			_nodes[i].transform = _on_deck(hull, look.crates[i], i)
	at = Vector3.INF
	var busy := _t < BACK
	_shaft.visible = busy
	_iron.visible = busy
	if not busy:
		return false
	var hands := hull * (look.hooker + Vector3(0, 1.0, 0))
	var place := hull.affine_inverse() * _from
	# along the side of the ship, where it has to come up
	var side := hull * Vector3((1.95 if place.x > 0.0 else -1.95), 0.0, clampf(place.z, 0.5, 2.4))
	side.y = _from.y
	var last := mini(goods.size(), n) - 1
	var crate := _nodes[last]
	var deck := crate.transform
	var where := _from.lerp(side, smoothstep(REACHES, PULLS, _t))
	if _t > PULLS:
		var k := smoothstep(PULLS, LIFTS, _t)
		where = side.lerp(deck.origin, k) + Vector3(0, 1.5 * sin(k * PI), 0)
	crate.transform = Transform3D(deck.basis, where)
	at = where
	var tip := hands.lerp(where, smoothstep(0.0, REACHES, _t)) if _t < LIFTS else hands.lerp(where, 1.0 - smoothstep(LIFTS, BACK, _t) * 0.8)
	tip.y += 0.25
	var long := maxf(hands.distance_to(tip), 0.3)
	var way := Basis.looking_at(hands - tip, Vector3.UP if absf((hands - tip).normalized().y) < 0.95 else Vector3.RIGHT)
	_shaft.transform = Transform3D(way.scaled_local(Vector3(1, 1, long)), hands)
	_iron.transform = Transform3D(way, tip)
	return before < LIFTS and _t >= LIFTS


static func _on_deck(hull: Transform3D, place: Vector3, i: int) -> Transform3D:
	return hull * Transform3D(Basis(Vector3.UP, 0.3 - 0.5 * i), place + Vector3(0, 0.24, 0))
