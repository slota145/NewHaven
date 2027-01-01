class_name TowersView
extends Node3D
## Draws the towers of the castle (CastleTowers): each in three parts (TowerModels), so the governor can be seen in the room
## and on top. Our flag flies over the blue roofs.

class Stand:
	var key := 0
	## [below, storeys, roof], near ones and far ones.
	var near: Array[MeshInstance3D] = []
	var far: Array[MeshInstance3D] = []
	var flag: MeshInstance3D

	func all() -> Array[MeshInstance3D]:
		var out: Array[MeshInstance3D] = near + far
		if flag:
			out.append(flag)
		return out


const FAR := 110.0

var _sim: Simulation
var _region: RegionView
var _models: TowerModels
var _stands: Dictionary[int, Stand] = {}
var gates := GatesView.new()


func setup(sim: Simulation, region: RegionView, walls: WallsView) -> void:
	_sim = sim
	_region = region
	_models = TowerModels.new(walls, sim.region)
	add_child(gates)
	gates.setup(sim, region)
	rebuild()


func rebuild() -> void:
	var towers := _sim.walls.towers.list
	for id: int in _stands.keys():
		if not towers.has(id):
			_clear(id)
	for id: int in towers:
		var t := towers[id]
		if t.shape == CastleTower.Shape.CHAIN:
			continue
		var key := hash([t.sill, t.bridge, t.form, t.at, t.shape, t.storeys, t.top, t.turn, t.floor_cm, t.doors, t.gate, _sim.engines.mark_near(t.middle())])
		if _stands.has(id) and _stands[id].key == key:
			continue
		_clear(id)
		_stands[id] = _make(t, key)
	gates.rebuild()


func _clear(id: int) -> void:
	if _stands.has(id):
		for node: MeshInstance3D in _stands[id].all():
			node.free()
		_stands.erase(id)


func _make(t: CastleTower, key: int) -> Stand:
	var s := Stand.new()
	s.key = key
	for fine: bool in [true, false]:
		for m: MeshBuilder in _models.build(t, fine):
			var node := MeshInstance3D.new()
			if not m.is_empty():
				node.mesh = m.build()
			node.material_override = _region.lit_material
			if fine:
				node.visibility_range_end = FAR
				s.near.append(node)
			else:
				node.visibility_range_begin = FAR
				s.far.append(node)
			add_child(node)
	# over blue roofs, and over one tower of a gate without them
	var bare := t.form in [CastleTower.Form.TWIN, CastleTower.Form.WATER] and not t.is_gate() and t.top == CastleTower.Top.BATTLEMENTS and t.id % 2 == 0
	if bare:
		var pole := MeshBuilder.new()
		var foot := TowerModels.tip(t) - Vector3(0, TowerModels.CONE, 0)
		pole.box(foot - Vector3(0.07, 0, 0.07), foot + Vector3(0.07, 5.6, 0.07), TowerModels.TIMBER)
		pole.box(foot + Vector3(-0.12, 5.6, -0.12), foot + Vector3(0.12, 5.84, 0.12), TowerModels.GOLD)
		for i: int in pole.colors.size():
			pole.colors[i].a = 0.0
		for m: Array in [s.near, s.far]:
			var node := MeshInstance3D.new()
			node.mesh = pole.build()
			node.material_override = _region.lit_material
			(m[2] as MeshInstance3D).add_child(node)
	if bare or t.top == CastleTower.Top.CONE and not t.solid() and t.shape != CastleTower.Shape.MID:
		s.flag = MeshInstance3D.new()
		s.flag.mesh = ShipMesh.flag()
		s.flag.material_override = ShipRig.cloth(-100.0, &"wave", 0.11)
		s.flag.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)).scaled(Vector3.ONE * 0.75), TowerModels.tip(t) + Vector3(0, 0.1 if bare else 2.25, 0))
		s.flag.visibility_range_end = 220.0
		add_child(s.flag)
	return s


## What stands between the eye and the governor is left out: the storeys around the room they are in, the roof over them.
## who = INF: everything is there again.
func look_in(eye: Vector3, who: Vector3) -> void:
	for id: int in _stands:
		var t: CastleTower = _sim.walls.towers.list.get(id)
		if t == null or t.solid():
			continue
		var storeys := true
		var roof := true
		if who != Vector3.INF and t.middle().distance_squared_to(Vector2(who.x, who.z)) < 400.0:
			var low := t.floor_cm / 100.0
			var top := t.top_cm() / 100.0
			if t.depth(Vector2(who.x, who.z)) > -1.3:
				storeys = not (absf(who.y - low) < 1.2)
				roof = storeys and who.y < top - 1.0
			if eye.y > low - 0.3 and t.depth(Vector2(eye.x, eye.z)) > -1.6:
				storeys = storeys and (eye.y > top + 0.3 or who.y > top - 1.0)
				roof = roof and eye.y < top - 0.5 and storeys
		var s := _stands[id]
		for list: Array[MeshInstance3D] in [s.near, s.far]:
			list[1].visible = storeys
			list[2].visible = roof
		if s.flag:
			s.flag.visible = roof
