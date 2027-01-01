class_name ShipWounds
extends RefCounted
## What a ship looks like after hits (BattleShip.holes, Boat.holes): cubes of planks are missing from its sides, its sails are ragged, and
## the top of the main mast may be gone. Where new planks were nailed on, they are lighter than the others. All of it is told to the shader (ship_wounded.gdshader), the meshes stay as they are.

const SHADER := preload("res://assets/shaders/ship_wounded.gdshader")
const CELL := 0.2
const LOW := -1.0
const HIGH := 6.6
## Sails with a hole for every ball that went through them (share of the patches of cloth).
const RAGGED := 0.055
## In the picture for the shader: new planks.
const NEW := 0.12

## The paint of the ship (ShipPaint), or nothing flies in its colours.
var paint := &""
var _look: ShipLook
var _wood: ShaderMaterial
var _canvas: Array[ShaderMaterial] = []
var _ship: FleetView.Ship3D
var _image: Image
## The same without any hole.
var _whole: Image
var _texture: ImageTexture
var _from := Vector2.ZERO
var _wide := 0
var _tall := 0


func _init(ship: FleetView.Ship3D) -> void:
	_ship = ship
	_look = ship.look
	_wood = ship.wood
	_wood.shader = SHADER
	var ends := ship.half.y + 5.0
	_from = Vector2(-ends, LOW)
	_wide = ceili(ends * 2.0 / CELL)
	_tall = ceili((HIGH - LOW) / CELL)
	_image = Image.create(_wide * 2, _tall, false, Image.FORMAT_RGB8)
	for i: int in _wide:
		for j: int in _tall:
			var at := place(i, j)
			var w := _look.side(at.y, at.x)
			if w <= 0.0:
				w = 7.9  # nothing of the planks is there
			var c := Color(0.0, w / 8.0, clampf(_deck(at.x) / 8.0, 0.0, 1.0))
			_image.set_pixel(i, j, c)
			_image.set_pixel(i + _wide, j, c)
	_whole = _image.duplicate() as Image
	_texture = ImageTexture.create_from_image(_image)
	_wood.set_shader_parameter("wounds", _texture)
	_wood.set_shader_parameter("wounds_from", _from)
	_wood.set_shader_parameter("wounds_size", Vector2(_wide, _tall) * CELL)
	for node: Node in ship.rig.find_children("*", "MeshInstance3D", true, false):
		var m := (node as MeshInstance3D).material_override as ShaderMaterial
		if m and m != _wood and m not in _canvas:
			m.shader = SHADER
			if float(m.get_shader_parameter("swell") if m.get_shader_parameter("swell") != null else 0.0) > 0.0:
				_canvas.append(m)


func _deck(z: float) -> float:
	return (_look as HullLook).deck(z) if _look is HullLook else 2.0


func _top(z: float) -> float:
	return (_look as HullLook).top(z) if _look is HullLook else 3.0


## The middle of a cell: along the ship, height.
func place(i: int, j: int) -> Vector2:
	return _from + (Vector2(i, j) + Vector2(0.5, 0.5)) * CELL


## Exactly these holes, and light planks where there were others: [of the -x side, of the +x side].
func dress(holes: Array, patches: Array) -> void:
	_image.copy_from(_whole)
	for k: int in 2:
		for hole: Vector3 in patches[k]:
			open(1 if k else -1, hole, true)
		for hole: Vector3 in holes[k]:
			open(1 if k else -1, hole)
	_texture.update(_image)


## Takes the cubes of a hole out of a side (closed: it has got new planks already); gives their places in the ship's space and their colours: [Vector3, Color].
func open(side: int, hole: Vector3, closed := false) -> Array[Array]:
	var out: Array[Array] = []
	var most := hole.z * 1.35
	for i: int in range(maxi(floori((hole.x - most - _from.x) / CELL), 0), mini(ceili((hole.x + most - _from.x) / CELL), _wide)):
		for j: int in range(maxi(floori((hole.y - most - _from.y) / CELL), 0), mini(ceili((hole.y + most - _from.y) / CELL), _tall)):
			var at := place(i, j)
			var ragged := RegionGenerator.hash01(611, i + side * 500, j)
			# along the planks a hole is longer than high
			if Vector2((at.x - hole.x) * 0.8, at.y - hole.y).length() > hole.z * lerpf(0.72, 1.2, ragged) or at.y < 0.25 or at.y > _top(at.x) - 0.1:
				continue
			var w := _look.side(at.y, at.x)
			var pixel := i + (_wide if side > 0 else 0)
			var c := _image.get_pixel(pixel, j)
			if w <= 0.0 or c.r > 0.2:
				continue
			c.r = NEW if closed else 1.0 if at.y > _deck(at.x) + 0.02 else 0.5
			_image.set_pixel(pixel, j, c)
			var color := (_look as HullLook).paint(at.y, at.x, j) if _look is HullLook else ShipMesh.HULL[j % 3]
			if ShipRig._near(color, BrigLook.GREEN):
				color = Color("#4b3121")
			out.append([Vector3(side * w, at.y, at.x), ShipPaint.chip(color, paint)])
	if not out.is_empty():
		_texture.update(_image)
	return out


func ragged(balls: int) -> void:
	for m: ShaderMaterial in _canvas:
		m.set_shader_parameter("torn", minf(balls * RAGGED, 0.5))


## The top of the main mast is gone from the ship.
func break_mast() -> void:
	_wood.set_shader_parameter("broken", Vector4(_look.mast_ropes.x, _look.mast_ropes.y, _look.mast_breaks.x, 1.0))
	_wood.set_shader_parameter("loose", _look.loose_ropes)


## What was above the break becomes a thing of its own that hangs on the hull, with its sail, its yard and its flag.
func take_top() -> Node3D:
	var cut := _look.mast_breaks
	var top := Node3D.new()
	var middle := (cut.y + cut.z) * 0.5
	top.position = Vector3(0, cut.x, middle)
	_ship.hull.add_child(top)
	var wood := splinter_wood()
	var parts: Array[Node] = [_ship.hull.get_child(1)]
	parts.append_array(_ship.rig.get_children())
	for one: Node in parts:
		var part := one as MeshInstance3D
		if part == null:
			continue
		if part.material_override == _ship.wood and part.position.length() < 0.01:
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.material_override = wood
			copy.position = -top.position
			top.add_child(copy)
		elif part.position.y > cut.x and absf(part.position.z - middle) < 2.2:
			part.reparent(top)
	break_mast()
	return top


## The same wood, but only what has broken off.
func splinter_wood() -> ShaderMaterial:
	var m := _wood.duplicate() as ShaderMaterial
	m.set_shader_parameter("broken", Vector4(_look.mast_breaks.y, _look.mast_breaks.z, _look.mast_breaks.x, -1.0))
	return m
