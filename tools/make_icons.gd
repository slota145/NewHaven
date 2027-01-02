extends SceneTree
## Pictures for the interface, taken of the game's own models: goods, buildings, roads and piers, on a clear background.
## Needs a window like tools/screenshot.gd. Usage: godot --path . -s res://tools/make_icons.gd -- <output folder>
## Then tools/cut_interface.py trims them and puts them into assets/ui/.

const SIZE := 384
## The gull of the main menu, seen from every side with its wings in every position.
const GULL_TURNS := 16
const GULL_FLAPS := 6

var _box := SubViewport.new()
var _camera := Camera3D.new()
var _model := MeshInstance3D.new()
## Where the parts after the first stand (none: at the same place).
var _offsets: Array[Vector3] = []
var _material := StandardMaterial3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	_box.size = Vector2i(SIZE, SIZE)
	_box.transparent_bg = true
	_box.own_world_3d = true
	_box.msaa_3d = Viewport.MSAA_4X
	_box.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_box)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -12, 0)
	sun.light_energy = 2.3
	sun.shadow_enabled = true
	_box.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#cfd6e6")
	world.environment.ambient_light_energy = 1.0
	_box.add_child(world)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_box.add_child(_camera)
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_model.material_override = _material
	_box.add_child(_model)
	var defs: Node = root.get_node("DefDatabase")
	for id: StringName in defs.goods:
		var good := {&"berries": &"heap_berries", &"mushrooms": &"heap_mushrooms", &"herbs": &"heap_herbs", &"nuts": &"heap_nuts", &"apples": &"heap_apples", &"hops": &"hops"}
		var parts: Array[ArrayMesh] = [CitizenMeshes.load_of(good.get(id, id))]
		if good.has(id) and id != &"hops":
			parts.append(CitizenMeshes.load_of(&"basket"))
		if id == &"grain":
			parts = [_sheaf()]
		elif id in [&"cannon", &"stone", &"flour", &"bread", &"hide", &"wood", &"fish", &"leather", &"shoes", &"coat", &"eggs", &"pancakes", &"wool", &"milk", &"cheese", &"cider", &"beer", &"honey", &"mead", &"gingerbread", &"truffles", &"amber", &"salt", &"salted_fish", &"sauerkraut", &"clay", &"pots", &"bricks", &"tar", &"coal", &"ore", &"iron", &"tools", &"fittings", &"grapes", &"wine", &"raisins", &"horse", &"olives", &"oil", &"soap", &"fresh_spices", &"sachets", &"woad", &"blue_dye", &"blue_cloth", &"blue_coat", &"powder", &"saltpetre", &"dung", &"soup"] or id in Crops.KINDS:
			parts = [_good(id)]
		await _take(parts, out.path_join("good_%s.png" % id), 32.0, 30.0)
	await _take([CitizenMeshes.load_of(&"crate_mixed")], out.path_join("good_vegetables.png"), 32.0, 30.0)
	for id: StringName in defs.buildings:
		var def: BuildingDef = defs.buildings[id]
		if def.field:
			await _take([_garden() if def.garden else _orchard() if def.orchard else _hop_garden() if def.hops else _vineyard() if def.vines else _olive_grove() if def.olive_trees else _spice_garden() if def.spice_beds else _woad_field() if def.woad_rows else _pasture(def) if def.pasture else _field()], out.path_join("build_%s.png" % id))
			continue
		var b := Building.new()
		b.id = 3
		b.def_id = id
		b.size = def.footprint
		BuildingSystem.outline(b, def, 128)
		b.done = true
		b.paved = true
		var looks: Array[ArrayMesh] = [BuildingModels.finished(def, b, true, 0.0 if def.crane else -1.0)]
		if def.sails:
			looks.append(WorkshopModels.sails())
		_offsets = [WorkshopModels.sails_place()]
		if id == SawmillModels.MILL:
			_offsets = []
			looks.append(_saw_goods(b))
		if id == FisherModels.HUT:
			_offsets = []
			looks.append(_drying_fish())
		if id == HutModels.HUT:
			_offsets = []
			looks.append(_split_wood())
		if id == BathModels.HOUSE:
			_offsets = []
			looks.append(BathModels.still_water())
		if id == TarModels.YARD:
			_offsets = []
			var turf := MeshBuilder.new()
			TarModels.turf(turf, TarModels.TURF.size())
			looks.append(turf.build())
		if id == PowderMillModels.MILL:
			_offsets = []
			for i: int in 6:
				_offsets.append(PowderWork.on_rack(i).origin + Vector3(0, -0.2, 0))
				looks.append(CitizenMeshes.load_of(&"powder_barrel"))
			_offsets.append(Vector3.ZERO)
			looks.append(CitizenMeshes.load_of(&"powder_bar"))
		if id == MineModels.MINE:
			_offsets = [Vector3(MineModels.MOUTH, BuildingModels.FLOOR_Y + 0.11, 1.4), Vector3(MineModels.MOUTH, BuildingModels.FLOOR_Y + 0.11, 1.4), MineModels.SHAFT, MineModels.HEAP + Vector3(0, BuildingModels.FLOOR_Y, 0)]
			for part: StringName in [&"mine_cart", &"mine_load", &"mine_drum", &"ore_big"]:
				looks.append(CitizenMeshes.load_of(part) if part != &"ore_big" else _good(&"ore"))
		if id == ForgeModels.FORGE:
			_offsets = [ForgeModels.BELLOWS + Vector3(0.75, 0.05, 0), Vector3.ZERO, ForgeModels.POST]
			for part: StringName in [&"iron_bellows", &"forge_embers", &"straw_hat"]:
				looks.append(CitizenMeshes.load_of(part))
		if id == IronModels.WORKS:
			_offsets = [IronModels.WHEEL, Vector3.ZERO, Vector3.ZERO, IronModels.BELLOWS + Vector3(0.75, 0.05, 0), IronModels.HEAP + Vector3(0, BuildingModels.FLOOR_Y, 0)]
			for part: StringName in [&"iron_wheel", &"iron_fire", &"iron_stream", &"iron_bellows"]:
				looks.append(CitizenMeshes.load_of(part))
			looks.append(_good(&"ore"))
		if id == BatteryModels.BATTERY:
			_offsets = []
			for i: int in Battery.GUNS:
				var p := BatteryModels.port(i)
				var turned := MeshBuilder.new()
				var one := MeshBuilder.new()
				BatteryModels.gun(one)
				turned.append(one, Transform3D(p.basis, Vector3.ZERO))
				_offsets.append(p * Vector3(0, 0, -BatteryView.AHEAD))
				looks.append(turned.build())
			_offsets.append(BatteryModels.MAST + Vector3(0, BatteryModels.MAST_TOP - 0.1, 0))
			looks.append(ShipMesh.flag())
		if id == WatchHouseModels.HOUSE:
			_offsets = [WatchHouseModels.DUMMIES[0], WatchHouseModels.DUMMIES[1], WatchHouseModels.BELL, Vector3(-4.0, WatchHouseModels.PEAK + 1.3, -2.3)]
			looks.append_array([WatchHouseModels.dummy(0), WatchHouseModels.dummy(1), WatchHouseModels.bell(), WatchHouseModels.pennant()] as Array[ArrayMesh])
		if id == Garrison.KEEP:
			_offsets = [KeepModels.FLAG + Vector3(0, 2.7, 0)]
			looks.append(ShipMesh.flag())
		if id == Garrison.CHAPEL:
			_offsets = [CastleHouseModels.BELL]
			looks.append(GarrisonView._mesh(&"chapel_bell"))
		if id == Garrison.BARRACKS:
			_offsets = []
			for i: int in 7:
				_offsets.append(Vector3(1.95 + i * 0.47, CastleHouseModels.LINE_Y - 0.01, CastleHouseModels.LINE_Z))
				looks.append(GarrisonView._mesh(&"blue_washing" if i in [0, 3, 6] else &"striped_sock"))
		if id == Garrison.ARMOURY:
			_offsets = [Vector3.ZERO]
			looks.append(_armoury_things())
		if id == Garrison.YARD:
			_offsets = [CourtyardModels.DUMMIES[0], CourtyardModels.DUMMIES[1]]
			looks.append_array([WatchHouseModels.dummy(0), WatchHouseModels.dummy(1)] as Array[ArrayMesh])
		if id == Garrison.TABLE:
			_offsets = [CourtyardModels.KETTLE]
			looks.append(GarrisonView._mesh(&"kettle"))
		if id == Garrison.FIRE:
			_offsets = [Vector3(0, 0.12, 0), Vector3(0.12, 0.1, 0.1), Vector3(-0.1, 0.1, 0.12)]
			looks.append_array([_tall(WatchHouseModels.tongue(0), 2.0), _tall(WatchHouseModels.tongue(1), 1.6), _tall(WatchHouseModels.tongue(2), 1.5)] as Array[ArrayMesh])
		if id == SaltModels.WORKS:
			_offsets = [SaltModels.MILL, SaltModels.WHEEL]
			looks.append(CitizenMeshes.load_of(&"salt_sails"))
			looks.append(CitizenMeshes.load_of(&"salt_wheel"))
		await _take(looks, out.path_join("build_%s.png" % id))
	await _take([_opaque(_symbol_tree())], out.path_join("symbol_apples.png"), 32.0, 12.0)
	await _take([_opaque(AnimalMeshes.mesh(AnimalMeshes.Model.SHEEP))], out.path_join("symbol_sheep.png"), -62.0, 12.0)
	await _take([_opaque(AnimalMeshes.mesh(AnimalMeshes.Model.PIG))], out.path_join("symbol_pig.png"), -62.0, 12.0)
	await _take([_opaque(AnimalMeshes.mesh(AnimalMeshes.Model.COW))], out.path_join("symbol_cow.png"), -62.0, 12.0)
	await _take([_opaque(AnimalMeshes.mesh(AnimalMeshes.Model.HORSE_BROWN))], out.path_join("symbol_horse.png"), -62.0, 12.0)
	await _take([_tall(PersonMeshes.governor_hat(Color("#33498a"), PersonMeshes.WHITE), 1.6)], out.path_join("symbol_hat.png"), 150.0, 12.0)
	await _take([CitizenMeshes.load_of(&"new_axe")], out.path_join("symbol_axe.png"), 70.0, 12.0)
	await _take([DriftView.wheel()], out.path_join("symbol_helm.png"), 0.0, 0.0)
	var shield := MeshBuilder.new()
	WatchHouseModels.shield(shield, Vector3.ZERO, 0.4)
	await _take([_opaque(shield.build())], out.path_join("symbol_shield.png"), 18.0, 8.0)
	var bench := MeshBuilder.new()
	HomeYard.put_bench(bench, Transform3D.IDENTITY)
	await _take([_opaque(bench.build())], out.path_join("symbol_bench.png"), 28.0, 20.0)
	await _take([_hand()], out.path_join("symbol_wave.png"), 18.0, 6.0)
	await _take([_opaque(PortMeshes.gull())], out.path_join("symbol_gull.png"), 205.0, 58.0)
	# the brig of the harbour panel
	var brig: Array[ArrayMesh] = [ShipMesh.hull(), ShipMesh.rigging()]
	_offsets = [Vector3.ZERO]
	for sail: Array in ShipMesh.sails():
		brig.append(sail[0])
		_offsets.append(sail[1])
	await _take(brig, out.path_join("build_ship.png"), 118.0, 16.0)
	# the ships of our own yards
	for id: StringName in defs.ships:
		if defs.ships[id].foreign:
			continue
		var look := ShipLook.of(id)
		var rig := look.rig()
		root.add_child(rig)
		rig.setup(ShaderMaterial.new(), 0.0)
		rig.pose(1.0, 0.15)
		var ship: Array[ArrayMesh] = [look.hull(7.0), look.rigging(1.0), _whole(rig)]
		_offsets = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		if (defs.ships[id] as ShipDef).bow_gun:
			ship.append_array([BowGun._carriage(), BowGun._iron()])
			_offsets.append_array([BowGun.AT, BowGun.AT])
		rig.queue_free()
		await _take(ship, out.path_join("build_%s.png" % id), 118.0, 16.0)
	_offsets = []
	for slot: StringName in [&"figure", &"lantern", &"pennant", &"carving"]:
		for option: StringName in ShipDress.OPTIONS[slot]:
			await _take([Finery.mesh(slot, option)], out.path_join("dress_%s.png" % option), {&"figure": 40.0, &"lantern": 32.0, &"pennant": 90.0, &"carving": 180.0}[slot], 0.0 if slot == &"pennant" else 12.0)
	for turn: int in GULL_TURNS:
		for flap: int in GULL_FLAPS:
			var body: Array[ArrayMesh] = [_gull(flap * 2.0 / (GULL_FLAPS - 1) - 1.0)]
			await _take(body, out.path_join("gull_%02d_%d.png" % [turn, flap]), turn * 360.0 / GULL_TURNS, 14.0, 1.75)
	for road: Array in [["dirt", _road(false)], ["planks", _road(true)], ["remove", _road(false)], ["pier_low", _pier(1.0, 0.16)], ["pier_high", _pier(2.2, 0.26)],
			["quay_low", _quay(0.9)], ["quay_high", _quay(2.3)]]:
		await _take([road[1]], out.path_join("road_%s.png" % road[0]))
	for wall: String in ["palisade", "low", "high", "stairs", "remove"]:
		await _take([_castle_wall(wall)], out.path_join("wall_%s.png" % wall), 30.0, 26.0)
	await _take([_tower()], out.path_join("symbol_castle.png"), 30.0, 14.0)
	await _take([_bucket_helmet()], out.path_join("symbol_keep.png"), 30.0, 14.0)
	for i: int in TowerPicker.SHAPES.size():
		await _take([_castle_tower(i)], out.path_join("tower_%s.png" % TowerPicker.SHAPES[i][0]), 30.0, 24.0)
	for one: Array in GatePicker.FORMS:
		await _take([_castle_gate(one[2])], out.path_join("gate_%s.png" % one[0]), 30.0, 24.0)
	for kind: int in 4:
		await _take([_engine(kind)], out.path_join("engine_%s.png" % ["cannon", "ballista", "mangonel", "trebuchet"][kind]), 35.0, 22.0)
	await _take([_guard_place()], out.path_join("guard_place.png"), -30.0, 22.0)
	for what: String in ["moat", "stakes"]:
		await _take([_moat(what == "stakes")], out.path_join("%s.png" % what), 30.0, 30.0)
	for wood: String in ["fell", "plant", "park"]:
		await _take([_grove(wood)], out.path_join("forest_%s.png" % wood))
	quit()


## A piece of wall as it stands in the game, on flat ground.
static func _castle_wall(what: String) -> ArrayMesh:
	var setup := GameSetup.new()
	setup.region_size = 64
	setup.free_building = true
	var sim := Simulation.new(null, setup)
	sim.region.heights.fill(20)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.removed_trees.clear()
	sim.region.tree_cells.clear()
	sim.region.crags.fill(0)
	var W := WallSystem.Kind
	var at := Vector2i(20, 20)
	var kind: int = {"palisade": W.PALISADE, "high": W.HIGH}.get(what, W.LOW)
	sim.walls.build(at, at + Vector2i(6, 0), kind)
	if what == "stairs":
		sim.walls.build(at + Vector2i(4, 2), at + Vector2i(0, 2), W.STAIRS)
	var m := MeshBuilder.new()
	var ground := MeshBuilder.new()
	var view := WallsView.new()
	view._sim = sim
	view.draw(m, MeshBuilder.new(), Rect2i(at - Vector2i(6, 6), Vector2i(20, 20)))
	view.free()
	m.box(Vector3(18, 4.5, 17), Vector3(28, 5.0, 25), Color("#7fae3c"))
	m.box(Vector3(18, 4.0, 17), Vector3(28, 4.5, 25), Color("#7a5534"))
	m.append(ground, Transform3D.IDENTITY)
	if what == "remove":
		m = _without_right_half(m)
	return _opaque(m.build())


## The wall half taken down: everything above the ground beyond the middle is gone, and a heap of stones lies there.
static func _without_right_half(m: MeshBuilder) -> MeshBuilder:
	var out := MeshBuilder.new()
	for i: int in range(0, m.vertices.size(), 4):
		var mid := (m.vertices[i] + m.vertices[i + 2]) * 0.5
		if mid.y > 5.05 + maxf(0.0, 24.0 - mid.x) * 1.2:
			continue
		out.quad(m.vertices[i], m.vertices[i + 1], m.vertices[i + 2], m.vertices[i + 3], m.normals[i], m.colors[i])
	for i: int in 9:
		var p := Vector3(24.0 + 0.5 * (i % 4), 5.0 + 0.4 * (i / 6), 22.2 + 0.6 * (i % 3))
		out.box(p, p + Vector3(0.55, 0.42, 0.5), WallsView.STONE[i % 5])
	return out


## A tower as it stands in the game, with two bits of wall.
static func _castle_tower(shape: int) -> ArrayMesh:
	var setup := GameSetup.new()
	setup.region_size = 64
	setup.free_building = true
	var sim := Simulation.new(null, setup)
	sim.region.heights.fill(20)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.removed_trees.clear()
	sim.region.tree_cells.clear()
	sim.region.crags.fill(0)
	var at := Vector2i(24, 24)
	sim.walls.build(at - Vector2i(6, 0), at + Vector2i(6, 0), WallSystem.Kind.LOW)
	sim.walls.towers.build(at, shape, 2 if shape == 0 else 1, CastleTower.Top.CONE if shape == 0 else CastleTower.Top.BATTLEMENTS, 2 if shape != CastleTower.Shape.HALF else 6)
	var view := WallsView.new()
	view._sim = sim
	var m := MeshBuilder.new()
	view.draw(m, MeshBuilder.new(), Rect2i(at - Vector2i(10, 10), Vector2i(21, 21)))
	for part: MeshBuilder in TowerModels.new(view, sim.region).build(sim.walls.towers.list[1], true):
		m.append(part, Transform3D.IDENTITY)
	view.free()
	return _opaque(m.build())


## A gate as it stands in the game: shut, so one sees what it is.
static func _castle_gate(form: int) -> ArrayMesh:
	var setup := GameSetup.new()
	setup.region_size = 64
	setup.free_building = true
	var sim := Simulation.new(null, setup)
	var water := form == CastleTower.Form.WATER
	sim.region.heights.fill(floori(sim.region.water_level) - 8 if water else 20)
	sim.region.terrain.fill(RegionMap.WATER if water else RegionMap.MEADOW)
	sim.region.removed_trees.clear()
	sim.region.tree_cells.clear()
	sim.region.crags.fill(0)
	var at := Vector2i(30, 30)
	var long := 16 if water else 3 if form == CastleTower.Form.POSTERN else 11 if form == CastleTower.Form.TWIN else 7
	sim.walls.build(at - Vector2i(long, 0), at + Vector2i(long, 0), WallSystem.Kind.LOW)
	sim.walls.towers.build_gate(at, form, 1, CastleTower.Top.CONE if water else CastleTower.Top.BATTLEMENTS, false, 2)
	var view := WallsView.new()
	view._sim = sim
	var m := MeshBuilder.new()
	view.draw(m, MeshBuilder.new(), Rect2i(at - Vector2i(20, 20), Vector2i(41, 41)))
	for t: CastleTower in sim.walls.towers.list.values():
		if t.shape != CastleTower.Shape.CHAIN:
			for part: MeshBuilder in TowerModels.new(view, sim.region).build(t, true):
				m.append(part, Transform3D.IDENTITY)
	view.free()
	for p: CastleTowers.Postern in sim.walls.towers.posterns:
		# its face to the eye
		p.cell = p.cells[-1]
		p.out = -p.out
		p.cells.reverse()
	var gates := GatesView.new()
	gates._sim = sim
	gates.rebuild()
	for g: GatesView.Gate in gates._gates.values():
		g.open = 0.35 if g.tower else 0.5
		gates._show(g)
		_collect(g.root, g.root.transform, m)
	gates.free()
	return _opaque(m.build())


static func _engine(kind: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var add := func(what: StringName, at: Transform3D) -> void:
		var one := MeshBuilder.new()
		EngineModels.part(one, what)
		m.append(one, at)
	match kind:
		CastleEngine.Kind.CANNON:
			BatteryModels.gun(m)
		CastleEngine.Kind.BALLISTA:
			add.call(&"ballista_foot", Transform3D.IDENTITY)
			add.call(&"ballista_top", Transform3D(Basis.IDENTITY, EngineModels.TOP))
			for side: int in [-1, 1]:
				add.call(&"bow", Transform3D(Basis(Vector3.UP, 0.3 if side > 0 else PI - 0.3), EngineModels.TOP + Vector3(side, 1, 1) * EngineModels.BOW))
			add.call(&"bolt", Transform3D(Basis.IDENTITY, EngineModels.TOP + Vector3(0, 0.23, 0.05)))
		CastleEngine.Kind.MANGONEL:
			add.call(&"mangonel_frame", Transform3D.IDENTITY)
			add.call(&"spoon", Transform3D(Basis(Vector3.RIGHT, -0.9), EngineModels.SPOON))
		_:
			add.call(&"turntable", Transform3D.IDENTITY)
			add.call(&"trebuchet_frame", Transform3D.IDENTITY)
			add.call(&"beam", Transform3D(Basis(Vector3.RIGHT, -0.9), EngineModels.AXLE))
			add.call(&"weight", Transform3D(Basis.IDENTITY, EngineModels.AXLE + Basis(Vector3.RIGHT, -0.9) * Vector3(0, -EngineModels.SHORT, 0)))
	return m.build()


## A piece of a wet moat with a duck, or a row of stakes, as in the game.
## In the game each settler has their own skin and hair; here they are painted on.
static func _dressed(mesh: ArrayMesh) -> ArrayMesh:
	var all := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = all[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = all[Mesh.ARRAY_TEX_UV]
	var paint: Dictionary[int, Color] = {PersonMeshes.Tint.SKIN: Color("#f0bd93"), PersonMeshes.Tint.HAIR: Color("#7a4a26"), PersonMeshes.Tint.EYE: Color("#3a2a20"),
		PersonMeshes.Tint.EYE_WHITE: Color("#f6f1e6"), PersonMeshes.Tint.SHOE: Color("#5b3b24"), PersonMeshes.Tint.LOWER: Color("#6d5a45")}
	for i: int in colors.size():
		if paint.has(roundi(uv[i].x)):
			colors[i] = paint[roundi(uv[i].x)]
	all[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return out


## Somebody in a helmet on a piece of wall, and the peg with our colours.
## Full racks, a sword at the stone and a helmet on the anvil.
static func _armoury_things() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in ArmouryWork.things({Garrison.Does.GRIND: 1.0, Garrison.Does.DENTS: 1.0, Garrison.Does.SHAFT: 6.0} as Dictionary[int, float], 1.0, ArmouryModels.MOST):
		st.append_from(GarrisonView._mesh(one[0]), 0, one[1])
	return st.commit()


static func _guard_place() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.85, -0.5, -0.6), Vector3(0.85, 0.0, 0.6), Color("#a9aaa6"))
	for x: float in [-0.85, 0.35]:
		m.box(Vector3(x, 0.0, 0.42), Vector3(x + 0.5, 0.55, 0.62), Color("#b8b9b4"))
	var st := SurfaceTool.new()
	st.append_from(m.build(), 0, Transform3D.IDENTITY)
	st.append_from(GarrisonView._mesh(&"guard_peg"), 0, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(-0.45, 0, 0.1)))
	st.append_from(_dressed(PersonMeshes.whole(PersonMeshes.SOLDIER, false, true)), 0, Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.22, 0, 0)))
	return st.commit()


static func _moat(stakes: bool) -> ArrayMesh:
	var setup := GameSetup.new()
	setup.region_size = 64
	setup.free_building = true
	var sim := Simulation.new(null, setup)
	sim.region.heights.fill(sim.region.water_level + 4)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.tree_cells.clear()
	sim.region.crags.fill(0)
	sim.routine.campfire = sim.region.index(4, 4)
	var at := Vector2i(30, 30)
	sim.moats.order(at - Vector2i(3, 0), at + Vector2i(1, 0), WallSystem.Kind.STAKES if stakes else WallSystem.Kind.MOAT, 5, false, false)
	sim.moats.finish_all()
	var m := MeshBuilder.new()
	var water := sim.region.water_level_m() - 0.1
	if not stakes:
		for cell: int in sim.moats.dug:
			if sim.region.heights[cell] < sim.region.water_level:
				sim.region.terrain[cell] = RegionMap.WATER
	var size := sim.region.size
	for z: int in range(at.y - 3, at.y + 4):
		for x: int in range(at.x - 3, at.x + 2):
			if stakes and absi(z - at.y) > 1:
				continue
			var wet := sim.region.terrain[z * size + x] == RegionMap.WATER
			var y := water if wet else sim.region.height_m(x, z)
			var c := Color("#54b3bb") if wet else Color("#7fa83f") if not sim.moats.dug.has(z * size + x) else Color("#8a6240")
			m.box(Vector3(x, water - 0.9, z), Vector3(x + 1, y, z + 1), c * (0.96 + 0.06 * ((x + z) % 2)))
	var view := MoatsView.new()
	view._sim = sim
	view.refresh()
	for cell: int in sim.moats.dug.keys() + sim.moats.stakes.keys():
		if cell % size >= at.x - 3 and cell % size < at.x + 2:
			view._cell(m, cell, view._sock(), MoatsView.Square.new())
	view.free()
	if not stakes:
		var duck := MeshBuilder.new()
		_collect_mesh(AnimalMeshes.mesh(AnimalMeshes.Model.DRAKE), Transform3D.IDENTITY, duck)
		for i: int in duck.vertices.size():
			if absf(duck.vertices[i].x) > 0.13:
				duck.vertices[i] = Vector3.ZERO  # wings folded away
		m.append(duck, Transform3D(Basis(Vector3.UP, 0.9).scaled(Vector3.ONE * 4.2), Vector3(at.x - 0.6, water - 0.85, at.y + 0.3)))
	return _opaque(m.build())


## Adds the meshes under a node to one.
static func _collect(node: Node3D, at: Transform3D, m: MeshBuilder) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			_collect_mesh((child as MeshInstance3D).mesh, at * (child as MeshInstance3D).transform, m)
			_collect(child, at * (child as MeshInstance3D).transform, m)
		elif child is MultiMeshInstance3D:
			var mm := (child as MultiMeshInstance3D).multimesh
			for i: int in mm.visible_instance_count:
				_collect_mesh(mm.mesh, at * mm.get_instance_transform(i), m)


static func _collect_mesh(mesh: Mesh, at: Transform3D, m: MeshBuilder) -> void:
	var a := mesh.surface_get_arrays(0)
	var one := MeshBuilder.new()
	one.vertices = a[Mesh.ARRAY_VERTEX]
	one.normals = a[Mesh.ARRAY_NORMAL]
	one.colors = a[Mesh.ARRAY_COLOR]
	one.indices = a[Mesh.ARRAY_INDEX]
	m.append(one, at)


## The sign of the donjon and its people: a helmet.
static func _bucket_helmet() -> ArrayMesh:
	var m := MeshBuilder.new()
	var steel := Color("#aab4bd")
	m.box(Vector3(-1.7, 0.0, -1.7), Vector3(1.7, 0.3, 1.7), steel.darkened(0.2), true)
	m.box(Vector3(-1.45, 0.3, -1.45), Vector3(1.45, 0.5, 1.45), steel.darkened(0.08), true)
	m.box(Vector3(-1.15, 0.5, -1.15), Vector3(1.15, 1.5, 1.15), steel)
	m.box(Vector3(-0.85, 1.5, -0.85), Vector3(0.85, 1.9, 0.85), steel.lightened(0.15))
	m.box(Vector3(-1.2, 0.5, -1.2), Vector3(1.2, 0.72, 1.2), Color("#e3b23f"), true)
	m.box(Vector3(-0.12, 0.5, -1.25), Vector3(0.12, 2.05, 1.25), steel.lightened(0.3))
	for i: int in 5:
		m.box(Vector3(1.15, 1.0 + [0.0, 0.5, 0.85, 0.95, 0.8][i], 0.5 - i * 0.42), Vector3(1.45, 1.55 + [0.0, 0.5, 0.85, 0.95, 0.8][i], 0.95 - i * 0.42), Color("#2c4f96").lightened(0.1 * (i % 2)))
	return _opaque(m.build())


## The sign of the castle in the chest: a tower with a flag.
static func _tower() -> ArrayMesh:
	var m := MeshBuilder.new()
	var stone := Color("#b9b6ae")
	m.box(Vector3(-1.5, 0, -1.5), Vector3(1.5, 4.0, 1.5), stone)
	m.box(Vector3(-1.7, 0, -1.7), Vector3(1.7, 0.5, 1.7), stone.darkened(0.15))
	m.box(Vector3(-1.95, 3.7, -1.95), Vector3(1.95, 4.5, 1.95), stone.lightened(0.08), true)
	for x: int in 3:
		for z: int in 3:
			if x != 1 or z != 1:
				m.box(Vector3(-1.95 + x * 1.5, 4.5, -1.95 + z * 1.5), Vector3(-1.05 + x * 1.5, 5.3, -1.05 + z * 1.5), stone.lightened(0.08))
	for side: Vector3 in [Vector3(0, 0, 1.45), Vector3(1.45, 0, 0)]:
		m.box(side + Vector3(-0.35, 1.9, -0.35), side + Vector3(0.35, 2.9, 0.35), Color("#3f4654"))
	m.box(Vector3(-0.55, 0.0, 1.3), Vector3(0.55, 1.35, 1.6), Color("#7a4a26"))
	m.box(Vector3(-0.1, 4.5, -0.1), Vector3(0.1, 7.6, 0.1), Color("#6b492c"))
	m.box(Vector3(0.1, 6.2, -0.07), Vector3(2.1, 7.5, 0.07), Color("#2c4a86"), true)
	m.box(Vector3(0.75, 6.6, -0.1), Vector3(1.35, 7.1, 0.1), Color("#f0c040"), true)
	return _opaque(m.build())


## A few trees: with a stump and logs before them, with saplings, or with a bench and flowers.
func _grove(what: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	var ground := MeshBuilder.new()
	ground.box(Vector3(-2.6, -0.4, -2.4), Vector3(2.6, 0.0, 2.4), Color("#7fae3c"))
	ground.box(Vector3(-2.6, -0.7, -2.4), Vector3(2.6, -0.4, 2.4), Color("#7a5534"))
	st.append_from(ground.build(), 0, Transform3D.IDENTITY)
	st.append_from(TreeMeshes.conifer(), 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3(-1.4, 0, -1.3)))
	st.append_from(TreeMeshes.leafy(), 0, Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.1, 0, -1.2)))
	if what == "park":
		var park := MeshBuilder.new()
		HomeYard.put_bench(park, Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 1.9), Vector3(0.2, 0, 0.7)))
		for i: int in 11:
			var at := Vector3(-2.2 + i * 0.44, 0, 1.75 + 0.3 * (i % 2))
			park.box(at + Vector3(-0.03, 0, -0.03), at + Vector3(0.03, 0.25, 0.03), ForestryView.STALK)
			park.box(at + Vector3(-0.13, 0.25, -0.13), at + Vector3(0.13, 0.42, 0.13), ForestryView.PETALS[i % 4], true)
		st.append_from(park.build(), 0, Transform3D.IDENTITY)
	elif what == "plant":
		for at: Vector3 in [Vector3(-1.2, 0, 1.2), Vector3(0.6, 0, 1.5), Vector3(1.8, 0, 0.7)]:
			var small := TreeMeshes.leafy() if at.x > 0.0 else TreeMeshes.conifer()
			st.append_from(small, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.42), at))
	else:
		st.append_from(TreeMeshes.stump(), 0, Transform3D(Basis.from_scale(Vector3(2.2, 1.6, 2.2)), Vector3(-1.3, 0, 1.2)))
		for i: int in 3:
			st.append_from(TreeMeshes.log_piece(2.2), 0, Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3(1.0, 1.8, 1.8)), Vector3(2.1, 0.27 + (0.45 if i == 2 else 0.0), 0.9 + i * 0.55 - (0.82 if i == 2 else 0.0))))
	return st.commit()


## Everything visible under a node in one mesh.
func _whole(node: Node3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	for part: Node in node.find_children("*", "MeshInstance3D", true, false):
		var m := part as MeshInstance3D
		if m.is_visible_in_tree():
			st.append_from(m.mesh, 0, node.global_transform.affine_inverse() * m.global_transform)
	return st.commit()


## The fish on the racks.
func _drying_fish() -> ArrayMesh:
	var st := SurfaceTool.new()
	for i: int in 18:
		st.append_from(CitizenMeshes.load_of(FishWork.kind(i)), 0, FishWork.slot(i))
	return st.commit()


## The stack of the woodcutters.
func _split_wood() -> ArrayMesh:
	var st := SurfaceTool.new()
	for i: int in 17:
		st.append_from(CitizenMeshes.load_of(&"split_wood"), 0, HutWork.unit(i))
	return st.commit()


## What lies and stands at a sawmill at work.
func _saw_goods(b: Building) -> ArrayMesh:
	b.input = {&"wood": 24}
	b.output = {&"planks": 16}
	var all := SawWork.stock(b, true)
	all.append_array(SawWork.things(0.2, true, true, true, 0.0))
	var st := SurfaceTool.new()
	for thing: Array in all:
		st.append_from(CitizenMeshes.load_of(thing[0] as StringName), 0, thing[1] as Transform3D)
	return st.commit()


## Fits the model into the picture.
func _take(parts: Array[ArrayMesh], path: String, yaw := 38.0, pitch := 30.0, size := 0.0) -> void:
	for old: Node in _model.get_children():
		old.free()
	_model.mesh = parts[0]
	for i: int in range(1, parts.size()):
		var more := MeshInstance3D.new()
		more.mesh = parts[i]
		more.material_override = _material
		more.position = _offsets[i - 1] if i <= _offsets.size() else Vector3.ZERO
		_model.add_child(more)
	_camera.rotation_degrees = Vector3(-pitch, yaw, 0)
	var turn := _camera.basis.inverse()
	var low := Vector3.INF
	var high := -Vector3.INF
	for i: int in parts.size():
		for v: Vector3 in parts[i].get_faces():
			var at := turn * (v + (_offsets[i - 1] if i and i <= _offsets.size() else Vector3.ZERO))
			low = low.min(at)
			high = high.max(at)
	var middle := (low + high) * 0.5
	if size > 0.0:  # all pictures of one thing the same size
		middle = Vector3.ZERO
	_camera.size = size if size > 0.0 else maxf(high.x - low.x, high.y - low.y) * 1.06
	_camera.position = _camera.basis * Vector3(middle.x, middle.y, high.z + 5.0)
	_camera.far = high.z - low.z + 10.0
	for i: int in 2:
		await process_frame
	_box.get_texture().get_image().save_png(path)


## Stretched upwards: a button is as high as it is wide.
static func _tall(mesh: ArrayMesh, k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(mesh, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1, k, 1)), Vector3.ZERO))
	return st.commit()


## An open hand in the cuff of the governor.
static func _hand() -> ArrayMesh:
	var m := MeshBuilder.new()
	var add := func(at: Vector3, size: Vector3, c: Color) -> void: m.box(at, at + size, c, true)
	var skin := Color("#f3c39b")
	add.call(Vector3(-0.5, 0.0, -0.18), Vector3(1.0, 0.95, 0.36), skin)
	for i: int in 4:
		add.call(Vector3(-0.5 + i * 0.265, 0.95, -0.15), Vector3(0.2, [0.62, 0.8, 0.76, 0.54][i], 0.3), skin.lightened(0.08 * (i % 2)))
	add.call(Vector3(-0.82, 0.25, -0.13), Vector3(0.32, 0.28, 0.28), skin.darkened(0.06))
	add.call(Vector3(-0.92, 0.45, -0.13), Vector3(0.22, 0.42, 0.28), skin)
	add.call(Vector3(-0.62, -0.3, -0.3), Vector3(1.24, 0.32, 0.6), Color("#f4f0e6"))
	add.call(Vector3(-0.7, -0.75, -0.36), Vector3(1.4, 0.48, 0.72), Color("#2b4a88"))
	add.call(Vector3(-0.72, -0.42, -0.38), Vector3(1.44, 0.12, 0.76), Color("#e3b23f"))
	return m.build()


## PortMeshes.gull() without its legs and with the wings raised (up = -1..1).
static func _gull(up: float) -> ArrayMesh:
	var arrays := PortMeshes.gull().surface_get_arrays(0)
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in places.size():
		var v := places[i]
		var a := colors[i].a
		if a > 0.2 and a < 0.3:
			v = Vector3.ZERO
		elif a > 0.4:
			var out := absf(v.x) - 0.07
			var inner := minf(out, 0.31)
			v.y += inner * (0.22 + 0.62 * up) + (out - inner) * (0.1 + 0.95 * up)
		places[i] = v
	arrays[Mesh.ARRAY_VERTEX] = places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _dice(i: int) -> float:
	return float(hash(i * 7919) & 255) / 255.0


static func _road(planks: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	for x: int in 6:
		for z: int in 4:
			var side := z == 0 or z == 3
			var k := _dice(x * 4 + z)
			if side or not planks:
				var c := Color("#7fa848").lerp(Color("#6b963c"), k) if side else Color("#b8915f").lerp(Color("#a67f50"), k)
				m.box(Vector3(x, -0.4, z), Vector3(x + 1, 0.0 if not side else 0.12, z + 1), c)
				if not side and k > 0.6:
					m.box(Vector3(x + 0.3, 0.0, z + 0.4), Vector3(x + 0.55, 0.08, z + 0.6), Color("#a39c90"))
	if planks:
		for i: int in 14:
			var c := Color("#c79a62").lerp(Color("#a87a48"), _dice(i))
			m.box(Vector3(i * 6.0 / 14.0 + 0.02, -0.4, 1.0), Vector3((i + 1) * 6.0 / 14.0 - 0.02, 0.1, 3.0), c)
	return m.build()


## A tilted lump with its corners cut off (three boxes one inside the other).
static func _lump(m: MeshBuilder, at: Vector3, half: Vector3, turn: float, color: Color) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-half.x, -half.y * 0.7, -half.z * 0.75), Vector3(half.x, half.y * 0.7, half.z * 0.75), color)
	one.box(Vector3(-half.x * 0.75, -half.y, -half.z * 0.7), Vector3(half.x * 0.75, half.y, half.z * 0.7), color.lightened(0.07))
	one.box(Vector3(-half.x * 0.8, -half.y * 0.75, -half.z), Vector3(half.x * 0.8, half.y * 0.75, half.z), color)
	m.append(one, Transform3D(Basis(Vector3.UP, turn), at))


## Goods that are only plain blocks in people's arms, drawn with more care.
static func _good(id: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	match id:
		&"stone":
			_lump(m, Vector3(-0.5, 0.42, 0.2), Vector3(0.55, 0.42, 0.45), 0.3, Color("#9a958d"))
			_lump(m, Vector3(0.55, 0.36, 0.15), Vector3(0.46, 0.36, 0.42), -0.5, Color("#86827f"))
			_lump(m, Vector3(0.05, 1.05, -0.05), Vector3(0.48, 0.36, 0.42), 0.8, Color("#aaa59b"))
		&"carrots":
			for i: int in 3:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.13, -0.1, -0.13), Vector3(0.13, 0.35, 0.13), GardenModels.CARROT, true)
				one.box(Vector3(-0.09, -0.5, -0.09), Vector3(0.09, -0.1, 0.09), GardenModels.CARROT.darkened(0.06), true)
				one.box(Vector3(-0.04, -0.75, -0.04), Vector3(0.04, -0.5, 0.04), GardenModels.CARROT.darkened(0.1), true)
				for k: int in 5:
					var d := Vector2.from_angle(k * 1.26) * 0.26
					one.beam(Vector3(0, 0.33, 0), Vector3(d.x, 0.95, d.y), 0.13, [GardenModels.GREEN, GardenModels.FRESH, GardenModels.DEEP][k % 3])
				m.append(one, Transform3D(Basis(Vector3.BACK, (i - 1) * 0.42), Vector3(-(i - 1) * 0.16, 0, 0.12 * (i % 2))))
		&"onions":
			m.box(Vector3(-0.03, 0.6, -0.03), Vector3(0.03, 1.5, 0.03), GardenModels.STRAW)
			for i: int in 9:
				var a := i * 2.1
				var at := Vector3(cos(a) * 0.24, 1.25 - i * 0.17, sin(a) * 0.24)
				_lump(m, at, Vector3(0.23, 0.2, 0.23), a, GardenModels.RED_ONION if i in [3, 7] else GardenModels.ONION)
		&"beans":
			m.append(PortMeshes.basket_shape(), Transform3D(Basis.from_scale(Vector3.ONE * 2.2), Vector3.ZERO))
			for i: int in 14:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.3, 0, -0.045), Vector3(0.3, 0.08, 0.045), GardenModels.POD if i % 3 else GardenModels.FRESH, true)
				m.append(one, Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(cos(i * 2.4) * 0.22, 0.02 + i * 0.022, sin(i * 2.4) * 0.12)))
		&"pumpkins":
			for i: int in 8:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.2, 0.06, 0.28), Vector3(0.2, 0.66, 0.6), GardenModels.PUMPKIN if i % 2 else GardenModels.PUMPKIN_DARK, true)
				m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), Vector3.ZERO))
			_lump(m, Vector3(0, 0.38, 0), Vector3(0.5, 0.38, 0.5), 0.0, GardenModels.PUMPKIN)
			m.beam(Vector3(0, 0.7, 0), Vector3(0.12, 1.02, 0.03), 0.13, GardenModels.DEEP)
		&"cabbages":
			_lump(m, Vector3(0, 0.42, 0), Vector3(0.42, 0.42, 0.42), 0.3, GardenModels.CABBAGE)
			for k: int in 7:
				var d := Vector2.from_angle(k * TAU / 7.0)
				m.beam(Vector3(d.x * 0.15, 0.06, d.y * 0.15), Vector3(d.x * 0.62, 0.5, d.y * 0.62), 0.3, [GardenModels.DEEP, GardenModels.GREEN][k % 2])
		&"turnips":
			_lump(m, Vector3(0, 0.3, 0), Vector3(0.42, 0.3, 0.42), 0.2, GardenModels.TURNIP)
			_lump(m, Vector3(0, 0.55, 0), Vector3(0.4, 0.2, 0.4), 0.2, GardenModels.TURNIP_TOP)
			m.box(Vector3(-0.05, -0.25, -0.05), Vector3(0.05, 0.05, 0.05), GardenModels.TURNIP, true)
			for k: int in 5:
				var d := Vector2.from_angle(k * 1.26) * 0.42
				m.beam(Vector3(0, 0.7, 0), Vector3(d.x, 1.35, d.y), 0.2, [GardenModels.GREEN, GardenModels.DEEP][k % 2])
		&"flour":
			_lump(m, Vector3(0, 0.55, 0), Vector3(0.55, 0.55, 0.46), 0.0, Color("#e6d6b0"))
			m.box(Vector3(-0.22, 1.05, -0.2), Vector3(0.22, 1.2, 0.2), Color("#a9743f"))
			m.box(Vector3(-0.32, 1.2, -0.28), Vector3(0.32, 1.42, 0.28), Color("#f2e6c8"))
			m.box(Vector3(-0.2, 0.4, 0.46), Vector3(0.2, 0.75, 0.48), Color("#c98d45"))
		&"wool":
			# a skein and a tuft of fleece
			for i: int in 7:
				var a := i * TAU / 6.0
				var r := 0.42 if i < 6 else 0.0
				_lump(m, Vector3(cos(a) * r, 0.5 + (0.12 if i == 6 else 0.0), sin(a) * r), Vector3(0.4, 0.42, 0.4), a, [Color("#efe3c4"), Color("#dfd0a8"), Color("#f6eed8")][i % 3])
			_lump(m, Vector3(-0.1, 1.0, 0.0), Vector3(0.42, 0.28, 0.38), 0.4, Color("#f6eed8"))
			m.box(Vector3(-0.1, 0.02, 0.62), Vector3(0.08, 1.1, 0.84), Color("#a87a4c"))
		&"bread":
			_lump(m, Vector3(0, 0.3, 0), Vector3(0.95, 0.32, 0.42), 0.0, Color("#c57b35"))
			for i: int in 4:
				m.box(Vector3(-0.58 + i * 0.34, 0.6, -0.24), Vector3(-0.44 + i * 0.34, 0.65, 0.24), Color("#f3d79c"))
		&"hide":
			m.box(Vector3(-0.62, 0.0, 0.0), Vector3(0.62, 1.5, 0.1), Color("#a8693c"))
			m.box(Vector3(-0.42, 0.18, 0.1), Vector3(0.42, 1.32, 0.13), Color("#c98f5c"))
			for x: float in [-1.0, 1.0]:
				m.box(Vector3(x * 0.8 - 0.2, 1.15, 0.0), Vector3(x * 0.8 + 0.2, 1.42, 0.1), Color("#a8693c"))
				m.box(Vector3(x * 0.8 - 0.2, 0.08, 0.0), Vector3(x * 0.8 + 0.2, 0.35, 0.1), Color("#a8693c"))
			m.box(Vector3(-0.2, 1.5, 0.0), Vector3(0.2, 1.75, 0.1), Color("#8f5630"))
		&"leather":
			for i: int in 3:
				m.box(Vector3(-0.85, i * 0.2, -0.5), Vector3(0.85 - 0.08 * i, i * 0.2 + 0.17, 0.5), Color(["#9a5226", "#b5672f", "#c47a40"][i]))
			_lump(m, Vector3(-0.05, 0.85, 0.05), Vector3(0.8, 0.27, 0.3), 0.0, Color("#b5672f"))
			for x: float in [-0.4, 0.3]:
				m.box(Vector3(x, 0.55, -0.28), Vector3(x + 0.12, 1.15, 0.38), Color("#f0e6cc"))
		&"cider":
			var one := MeshBuilder.new()
			BreweryWork.thing(one, &"cask_cider")
			m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.3, 0)))
			for x: float in [-0.13, 0.13]:
				m.box(Vector3(x - 0.05, -0.02, -0.26), Vector3(x + 0.05, 0.12, 0.26), Color("#7a5232"))
		&"beer":
			# a wooden mug with a lot of foam
			for i: int in 4:
				var one := MeshBuilder.new()
				var w := 0.3 * tan(PI / 8.0) + 0.004
				one.box(Vector3(-w, 0.0, -0.3), Vector3(w, 0.62, 0.3), Color("#c08a4a") if i % 2 else Color("#a8743a"), true)
				for y: float in [0.08, 0.44]:
					one.box(Vector3(-w - 0.006, y, -0.312), Vector3(w + 0.006, y + 0.08, 0.312), Color("#8b9096"), true)
				one.box(Vector3(-w * 1.1, 0.62, -0.33), Vector3(w * 1.1, 0.74 + 0.02 * i, 0.33), Color("#fffaf0"), true)
				m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), Vector3.ZERO))
			m.box(Vector3(-0.16, 0.74, -0.16), Vector3(0.14, 0.88, 0.16), Color("#fffdf6"))
			m.box(Vector3(0.12, 0.42, 0.2), Vector3(0.26, 0.66, 0.35), Color("#fffaf0"))
			for part: Array in [[0.12, 0.2, 0.28, 0.42], [0.2, 0.44, 0.4, 0.5], [0.4, 0.5, 0.28, 0.42]]:
				m.box(Vector3(0.28, part[0], -0.05), Vector3(part[3] + 0.06, part[1], 0.05), Color("#8f5e30")) if part[0] != 0.2 else m.box(Vector3(0.46, 0.12, -0.05), Vector3(0.56, 0.5, 0.05), Color("#8f5e30"))
		&"horse":
			StudModels.thing(m, &"horse")
		&"milk":
			CowModels.thing(m, &"milk_can")
		&"cheese":
			DairyWork.thing(m, &"cheese_cut")
		&"honey":
			ApiaryWork.thing(m, &"honey_big")
		&"grapes":
			VineModels.thing(m, &"grapes_big")
		&"olives":
			OliveModels.thing(m, &"olives_big")
		&"fresh_spices", &"sachets":
			SpiceWork.thing(m, &"fresh_big" if id == &"fresh_spices" else &"sachets_big")
		&"woad", &"blue_dye", &"blue_cloth":
			DyeWork.thing(m, {&"woad": &"woad_big", &"blue_dye": &"dye_big", &"blue_cloth": &"cloth_big"}[id])
		&"blue_coat":
			return DyeWork.in_blue(_good(&"coat"))
		&"oil", &"soap":
			OilWork.thing(m, StringName(id + "_big"))
		&"soup":
			KitchenWork.thing(m, &"soup_big")
		&"wine", &"raisins":
			WineWork.thing(m, StringName(id + "_big"))
		&"cannon":
			BatteryModels.gun(m)
		&"powder", &"saltpetre", &"dung":
			PowderWork.thing(m, StringName(id + "_big"))
		&"tar":
			TarWork.thing(m, &"tar_big")
		&"coal":
			TarWork.thing(m, &"coal_big")
		&"ore":
			MineWork.thing(m, &"ore_big")
		&"iron":
			IronWork.thing(m, &"iron_big")
		&"tools":
			ForgeWork.thing(m, &"tools_big")
		&"fittings":
			ForgeWork.thing(m, &"fittings_big")
		&"clay", &"pots", &"bricks":
			PotteryWork.thing(m, StringName(id + "_big"))
		&"salt", &"salted_fish", &"sauerkraut":
			SaltWork.thing(m, StringName(id + "_big"))
		&"mead":
			var one := MeshBuilder.new()
			BreweryWork.thing(one, &"cask_mead")
			m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.3, 0)))
			for x: float in [-0.13, 0.13]:
				m.box(Vector3(x - 0.05, -0.02, -0.26), Vector3(x + 0.05, 0.12, 0.26), Color("#7a5232"))
		&"amber":
			AmberView.thing(m, &"amber_big")
		&"truffles":
			TruffleWork.thing(m, &"truffles_big")
		&"gingerbread":
			var one := MeshBuilder.new()
			ApiaryWork.heart(one, Vector3.ZERO, 1.0, false)
			m.append(one, Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO))
		&"eggs":
			# three in a nest
			for i: int in 14:
				var a := i * TAU / 14.0
				var one := MeshBuilder.new()
				one.box(Vector3(-0.3, 0.0, -0.13), Vector3(0.3, 0.34 + 0.08 * (i % 3), 0.13), CoopModels.STRAW if i % 2 else CoopModels.STRAW_DARK, true)
				m.append(one, Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + 0.2 * (i % 3 - 1)), Vector3(cos(a) * 0.72, 0, sin(a) * 0.72)))
			m.box(Vector3(-0.7, 0.0, -0.7), Vector3(0.7, 0.16, 0.7), CoopModels.STRAW_DARK)
			for at: Vector3 in [Vector3(-0.27, 0.5, 0.12), Vector3(0.27, 0.5, 0.16), Vector3(0.02, 0.56, -0.26)]:
				# round, narrower at the top
				for layer: Array in [[-0.36, -0.28, 0.15], [-0.28, -0.14, 0.23], [-0.14, 0.08, 0.27], [0.08, 0.2, 0.235], [0.2, 0.3, 0.17], [0.3, 0.36, 0.09]]:
					for i: int in 4:
						var r: float = layer[2]
						var one := MeshBuilder.new()
						one.box(Vector3(-r, layer[0], -r * 0.414), Vector3(r, layer[1], r * 0.414), Color("#f8ecd4") if at.x < 0.1 else Color("#eccf9f"), true, 0.94)
						m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), at))
		&"pancakes":
			for i: int in 8:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.95, 0.0, -0.4), Vector3(0.95, 0.1, 0.4), Color("#a9743f"), true)
				if i < 4:
					m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), Vector3.ZERO))
			for k: int in 5:
				for i: int in 4:
					var one := MeshBuilder.new()
					one.box(Vector3(-0.72, 0.0, -0.3), Vector3(0.72, 0.2, 0.3), [Color("#d9923a"), Color("#e9b25c")][k % 2], true)
					m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0 + k * 0.2), Vector3(0.05 * (k % 3 - 1), 0.1 + k * 0.21, 0.03 * (k % 2))))
			m.box(Vector3(-0.2, 1.15, -0.2), Vector3(0.2, 1.35, 0.2), Color("#fbe88e"))
		&"coat":
			var brown := Color("#9a663c")
			var fur := Color("#f0e4c8")
			m.box(Vector3(-0.5, 0.1, -0.22), Vector3(0.5, 1.6, 0.22), brown)
			m.box(Vector3(-0.58, 0.0, -0.28), Vector3(0.58, 0.24, 0.3), fur)
			m.box(Vector3(-0.09, 0.2, 0.22), Vector3(0.09, 1.4, 0.3), fur)
			m.box(Vector3(-0.52, 0.72, -0.24), Vector3(0.52, 0.86, 0.27), Color("#4a3020"))
			m.box(Vector3(-0.4, 1.4, -0.3), Vector3(0.4, 1.72, 0.36), fur)
			for x: float in [-1.0, 1.0]:
				m.box(Vector3(x * 0.68 - 0.19, 0.5, -0.19), Vector3(x * 0.68 + 0.19, 1.52, 0.19), Color("#8a5933"))
				m.box(Vector3(x * 0.68 - 0.23, 0.36, -0.23), Vector3(x * 0.68 + 0.23, 0.6, 0.23), fur)
		&"shoes":
			for k: int in 2:
				var at := Vector3(-0.1, 0, -0.5) if k == 0 else Vector3(0.0, 0, 0.32)
				m.box(at + Vector3(-0.62, 0, -0.27), at + Vector3(0.85, 0.14, 0.27), Color("#4a2c1a"))
				m.box(at + Vector3(-0.6, 0.14, -0.24), at + Vector3(0.0, 1.3, 0.24), Color("#8a4f2c"))
				m.box(at + Vector3(-0.1, 0.14, -0.24), at + Vector3(0.82, 0.52, 0.24), Color("#96582f"))
				m.box(at + Vector3(-0.66, 1.18, -0.3), at + Vector3(0.06, 1.46, 0.3), Color("#c08455"))
				for i: int in 3:
					m.box(at + Vector3(-0.02, 0.6 + i * 0.2, -0.16), at + Vector3(0.05, 0.68 + i * 0.2, 0.16), Color("#f0e6cc"))
		&"wood":
			for at: Vector3 in [Vector3(-0.36, 0.3, 0), Vector3(0.36, 0.3, 0.06), Vector3(0, 0.88, -0.04)]:
				for k: int in 2:
					var w := 0.3 if k == 0 else 0.21
					var h := 0.21 if k == 0 else 0.3
					m.box(at + Vector3(-w, -h, -0.85), at + Vector3(w, h, 0.85), Color("#8a5a34"))
					m.box(at + Vector3(-w + 0.06, -h + 0.06, 0.85), at + Vector3(w - 0.06, h - 0.06, 0.88), Color("#e8c48c"))
				m.box(at + Vector3(-0.08, -0.08, 0.88), at + Vector3(0.08, 0.08, 0.9), Color("#b98650"))
		&"fish":
			_lump(m, Vector3(0, 0.4, 0), Vector3(0.7, 0.32, 0.17), 0.0, Color("#5f9fc4"))
			m.box(Vector3(-0.5, 0.1, -0.1), Vector3(0.45, 0.24, 0.2), Color("#d9e8ea"))
			m.box(Vector3(0.68, 0.3, -0.06), Vector3(0.86, 0.5, 0.06), Color("#4a86ab"))
			m.box(Vector3(0.84, 0.1, -0.06), Vector3(1.08, 0.72, 0.06), Color("#4a86ab"))
			m.box(Vector3(-0.2, 0.7, -0.05), Vector3(0.25, 0.86, 0.05), Color("#4a86ab"))
			m.box(Vector3(-0.52, 0.42, 0.14), Vector3(-0.4, 0.54, 0.19), Color("#2a2230"))
	return m.build()


static func _sheaf() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 9:
		var x := (i % 3 - 1) * 0.2
		@warning_ignore("integer_division")
		var z := (i / 3 - 1) * 0.2
		var k := _dice(i + 5)
		var foot := Vector3(x * 1.5, 0, z * 1.5)
		var tie := Vector3(x * 0.8, 0.6, z * 0.8)
		var tip := Vector3(x * 2.4, 1.25 + k * 0.15, z * 2.4)
		m.beam(foot, tie, 0.14, Color("#d79c3a"))
		m.beam(tie, tip, 0.14, Color("#e2ae4c"))
		m.beam(tip, tip + (tip - tie).normalized() * 0.42, 0.22, Color("#f0c763"))
	m.box(Vector3(-0.3, 0.5, -0.3), Vector3(0.3, 0.68, 0.3), Color("#8f5a2c"))
	return m.build()


static func _water(m: MeshBuilder, x: float, z: float) -> void:
	for i: int in int(x):
		for k: int in int(z):
			m.box(Vector3(i, -0.5, k), Vector3(i + 1, 0, k + 1), Color("#3f93a6").lerp(Color("#57aebb"), _dice(i * 9 + k)))


static func _pier(high: float, thick: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_water(m, 7, 4)
	for x: float in [0.6, 3.4, 6.2]:
		for z: float in [0.8, 3.0]:
			m.box(Vector3(x - thick, -0.4, z - thick), Vector3(x + thick, high + 0.35, z + thick), Color("#7a5232"))
	for i: int in 16:
		m.box(Vector3(i * 0.42 + 0.12, high - 0.16, 0.65), Vector3(i * 0.42 + 0.5, high, 3.2), Color("#c39a66").lerp(Color("#a67c4c"), _dice(i + 40)))
	return m.build()


static func _quay(high: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_water(m, 7, 5)
	for x: int in 6:
		for z: int in 3:
			m.box(Vector3(x + 0.51, high - 0.12, z + 0.01), Vector3(x + 1.49, high, z + 0.99), Color("#b3ada2").lerp(Color("#968f86"), _dice(x * 3 + z)))
	var rows := ceili(high / 0.45)
	var tall := (high - 0.12) / rows
	for r: int in rows:
		for i: int in 7:
			var from := maxf(0.5, 0.5 + i - 0.5 * (r % 2))
			var to := minf(6.5, 1.46 + i - 0.5 * (r % 2))
			if to > from:
				m.box(Vector3(from, r * tall, 2.6), Vector3(to, (r + 1) * tall - 0.03, 3.0), Color("#8f8a84").lerp(Color("#757078"), _dice(r * 11 + i)))
		for i: int in 3:
			m.box(Vector3(6.1, r * tall, i), Vector3(6.5, (r + 1) * tall - 0.03, i + 0.96), Color("#8f8a84").lerp(Color("#757078"), _dice(r * 5 + i + 70)))
	for x: float in [1.4, 5.4]:
		m.box(Vector3(x - 0.17, high, 2.3), Vector3(x + 0.17, high + 0.5, 2.64), Color("#4a4642"))
	return m.build()


## One small tree with large apples.
static func _symbol_tree() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.16, 0, -0.16), Vector3(0.16, 1.2, 0.16), OrchardModels.BARK)
	for lobe: Array in [[Vector3(0, 1.75, 0), Vector3(1.0, 0.72, 0.95)], [Vector3(0, 2.5, 0), Vector3(0.68, 0.3, 0.66)]]:
		var c: Vector3 = lobe[0]
		var h: Vector3 = lobe[1]
		m.box(c - h, c + h, Color("#5fa03c"))
		m.box(c - h * Vector3(1.12, 0.62, 0.8), c + h * Vector3(1.12, 0.62, 0.8), Color("#6fb246"))
		m.box(c - h * Vector3(0.8, 0.62, 1.12), c + h * Vector3(0.8, 0.62, 1.12), Color("#6fb246"))
	for p: Vector3 in [Vector3(-0.5, 1.55, 1.1), Vector3(0.45, 2.0, 1.1), Vector3(1.15, 1.5, 0.35), Vector3(1.12, 2.05, -0.4), Vector3(0.15, 1.25, 1.1)]:
		m.box(p - Vector3.ONE * 0.19, p + Vector3.ONE * 0.19, OrchardModels.RED)
	return m.build()


static func _orchard() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.3, 0), Vector3(8, 0.0, 7), Color("#7fa848"))
	for i: int in 4:
		@warning_ignore("integer_division")
		var at := Vector3(2.0 + 3.9 * (i % 2), 0, 1.8 + 3.4 * (i / 2))
		m.append(OrchardModels.tree_shape(2, OrchardModels.Look.RIPE, i % 3), Transform3D(Basis(Vector3.UP, i * 1.3), at))
	OrchardModels.crate(m, Vector3(4.0, 0, 5.9), true)
	for x: int in 8:
		GardenModels.fence(m, Vector3(x, 0, 6.95), Vector3.RIGHT, x % 2 == 0, 0.7)
	for z: int in 7:
		GardenModels.fence(m, Vector3(7.95, 0, z), Vector3.BACK, z % 2 == 0, 0.7)
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


static func _hop_garden() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.3, 0), Vector3(7, 0.0, 7), Color("#7fa848"))
	for r: int in 2:
		var z := 1.5 + r * 3.2
		for x: int in 7:
			HopModels.mound(m, Vector3(x + 0.5, 0, z), Vector3.RIGHT)
			if x % 3 == 0:
				HopModels.pole(m, Vector3(x + 0.5, 0, z))
			else:
				var one := MeshBuilder.new()
				HopModels.vine_shape(one, HopModels.Look.CONES, (x + r) % 3)
				m.append(one, Transform3D(Basis(), Vector3(x + 0.5, 0.1, z)))
		HopModels.rope(m, Vector3(0.5, HopModels.ROPE_Y, z), Vector3(6.5, HopModels.ROPE_Y, z), 0.05)
	for x: int in 7:
		HopModels.wall(m, Vector3(x, 0, 6.8), Vector3.RIGHT, x)
	for z: int in 7:
		HopModels.wall(m, Vector3(6.8, 0, z), Vector3.BACK, z + 20)
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


## Two terraces, the front one a step lower.
static func _vineyard() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.8, 0), Vector3(3.8, 0.0, 2.1), Color("#7fa848"))
	m.box(Vector3(0, -0.8, 2.1), Vector3(3.8, -0.5, 4.1), Color("#7fa848"))
	for x: int in 4:
		VineModels.terrace(m, Vector3(minf(x, 2.8), 0, 2.1), Vector3.RIGHT, Vector3.BACK, -0.5, 0.0, x)
	for r: int in 2:
		var at := Vector3(0.5, -0.5 * r, 0.9 + r * 2.2)
		for x: int in 3:
			HopModels.mound(m, at + Vector3(x, 0, 0), Vector3.RIGHT)
			VineModels.stake(m, at + Vector3(x - 0.5, 0, 0), Vector3.RIGHT, true)
			var one := MeshBuilder.new()
			VineModels.vine_shape(one, VineModels.Look.RIPE, (x + r) % 3)
			m.append(one, Transform3D(Basis(), at + Vector3(x, 0.1, 0)))
		VineModels.stake(m, at + Vector3(2.5, 0, 0), Vector3.RIGHT, false)
		VineModels.rose(m, at + Vector3(2.9, 0, 0.1), r)
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


## A piece of dry meadow with two olive trees, a low wall and lavender.
static func _olive_grove() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.5, 0), Vector3(5.2, 0.0, 4.0), Color("#a3ad55"))
	for i: int in 14:
		var at := Vector2(0.2 + 0.36 * i, 0.3 + 0.9 * ((i * 5) % 4))
		m.level(at, at + Vector2(0.5, 0.35), 0.01, OliveModels.DRY[i % 3])
	for i: int in 2:
		m.append(OliveModels.tree_shape(2 + i, OliveModels.Look.RIPE, i), Transform3D(Basis(Vector3.UP, 0.8 * i), Vector3(1.45 + 2.3 * i, 0.0, 1.45 + 0.5 * i)))
	for i: int in 9:
		m.box(Vector3(0.05 + i * 0.57, 0, 3.6), Vector3(0.6 + i * 0.57, 0.34 + 0.06 * (i % 2), 3.95), OliveModels.STONES[i % 4])
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


## The pond with two beds behind it, crocuses and poppies in front.
static func _spice_garden() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.4, 0), Vector3(5, 0.0, 4.4), Color("#c2a36a"))
	var beds: Array[Array] = [[Rect2(0.1, 0.1, 2, 1), SpiceModels.PEPPER], [Rect2(2.9, 0.1, 2, 1), SpiceModels.FENNEL], [Rect2(0.1, 3.3, 2, 1), SpiceModels.SAFFRON], [Rect2(2.9, 3.3, 2, 1), SpiceModels.POPPIES],
		[Rect2(0.1, 1.1, 1, 1), SpiceModels.GINGER], [Rect2(3.9, 1.1, 1, 1), SpiceModels.GINGER]]
	for bed: Array in beds:
		var r: Rect2 = bed[0]
		m.box(Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0.06, r.end.y), GardenModels.BED)
		for i: int in roundi(r.size.x):
			var p := GardenModels.Plants.new()
			SpiceModels._patch(p, bed[1])
			m.append(p.m, Transform3D(Basis.IDENTITY, Vector3(r.position.x + 0.5 + i, 0.06, r.position.y + 0.5)))
			SpiceModels.edging(m, Vector3(r.position.x + i, 0, r.end.y), Vector3.RIGHT, i % 2 == 0)
	var pond := MeshBuilder.new()
	SpiceModels.pond(pond, Vector3.ZERO, 1.15)
	m.append(pond, Transform3D(Basis.IDENTITY, Vector3(2.5, 0, 2.2)))
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


## Rosettes in rows, a yellow corner behind, a basket in front.
static func _woad_field() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.4, 0), Vector3(5, 0.0, 4), Color("#8a6a44"))
	for z: int in 4:
		m.box(Vector3(0.1, 0, z + 0.12), Vector3(4.9, 0.08, z + 0.88), GardenModels.BED)
		for x: int in 5:
			var at := Vector3(x + 0.5, 0.08, z + 0.5)
			if x + (3 - z) < 0 or z < 2 and x > 2 + z:
				WoadModels.bloom(m, at, x + z * 2)
				continue
			if x == 1 and z == 3:
				WoadModels.basket(m, at, 2.0)
				continue
			var p := GardenModels.Plants.new()
			WoadModels.rosettes(p)
			m.append(p.m, Transform3D(Basis(Vector3.UP, x * 1.57), at))
	for i: int in 5:
		GardenModels.fence(m, Vector3(i, 0, 0), Vector3.RIGHT, i % 2 == 0, 0.6)
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


static func _garden() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.2, 0), Vector3(5, 0.0, 4), Color("#7fa848"))
	var kinds: Array[StringName] = [&"beans", &"carrots", &"cabbages", &"pumpkins"]
	for i: int in 4:
		m.box(Vector3(0.35, 0, 0.3 + i * 0.88), Vector3(4.65, 0.09, 1.06 + i * 0.88), GardenModels.BED)
		for x: int in 4:
			var p := GardenModels.Plants.new()
			GardenModels._patch(p, kinds[i])
			var one := MeshBuilder.new()
			for f: int in range(0, p.m.vertices.size(), 4):
				if roundi(p.parts[f].y) in [GardenModels.Part.LEAF, GardenModels.Part.FRUIT, GardenModels.Part.POLE]:
					one.quad(p.m.vertices[f], p.m.vertices[f + 1], p.m.vertices[f + 2], p.m.vertices[f + 3], p.m.normals[f], Color(p.m.colors[f], 1.0))
			m.append(one, Transform3D(Basis(), Vector3(0.95 + x * 1.03, 0.09, 0.68 + i * 0.88)))
	for x: int in 5:
		GardenModels.fence(m, Vector3(x, 0, 3.95), Vector3.RIGHT, x % 2 == 0, 0.6)
	for z: int in 4:
		GardenModels.fence(m, Vector3(4.95, 0, z), Vector3.BACK, z % 2 == 0, 0.6)
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


## A corner of a pasture with its shed and three sheep, or of a pen with its sty, mud and pigs.
static func _pasture(def: BuildingDef) -> ArrayMesh:
	var pigs := PigKeeping.pigs(def)
	var cows := CowKeeping.cows(def)
	var stud := HorseKeeping.horses(def)
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.3, 0), Vector3(9, 0.0, 8), Color("#7fa848"))
	var one := MeshBuilder.new()
	if pigs:
		StyModels.sty(one, 0.0, 1.0)
		for x: int in 20:
			for z: int in 16:
				var p := Vector2(x, z) * 0.25 + Vector2(3.7, 3.9)
				var far := p.distance_to(Vector2(6.0, 5.8)) + 0.12 * sin(x * 2.1 + z)
				if far < 1.95:
					m.box(Vector3(p.x, 0, p.y), Vector3(p.x + 0.25, 0.02, p.y + 0.25), PigPenNode.MUD[1 if far > 1.6 else 2 if far > 0.9 else 3])
	elif stud:
		StudModels.stable(one, 0.0, 1.0)
	elif cows:
		CowModels.barn(one, 0.0, 1.0)
	else:
		PastureModels.shed(one, 0.0, 1.0)
	m.append(one, Transform3D(Basis().scaled(Vector3.ONE * (0.72 if stud else 1.0)), Vector3(3.0, 0, 3.0) if stud else Vector3(2.9, 0, 2.9)))
	for x: int in 9:
		PastureModels.fence(m, Vector3(x, 0, 7.9), Vector3.RIGHT, x)
	for z: int in 8:
		PastureModels.fence(m, Vector3(8.9, 0, z), Vector3.BACK, z + 1)
	var herd: Array[Array] = [[AnimalMeshes.Model.PIG, Vector3(7.0, 0, 6.2), 1.0], [AnimalMeshes.Model.PINK_PIGLET, Vector3(5.2, 0, 7.0), 0.4], [AnimalMeshes.Model.PIG_MUDDY, Vector3(5.1, 0, 5.2), -1.9]]
	if cows:
		herd = [[AnimalMeshes.Model.COW, Vector3(6.4, 0, 6.2), 0.9], [AnimalMeshes.Model.CALF, Vector3(4.4, 0, 6.9), 0.4]]
	elif stud:
		herd = [[AnimalMeshes.Model.HORSE_BROWN, Vector3(6.7, 0, 6.0), 0.9], [AnimalMeshes.Model.FOAL_GREY, Vector3(4.0, 0, 6.8), 0.4]]
	elif not pigs:
		herd = [[AnimalMeshes.Model.SHEEP, Vector3(6.6, 0, 6.3), 1.0], [AnimalMeshes.Model.LAMB, Vector3(5.1, 0, 7.0), 0.4], [AnimalMeshes.Model.SHEEP, Vector3(4.6, 0, 5.4), -1.9]]
	for s: Array in herd:
		var a := AnimalMeshes.mesh(s[0]).surface_get_arrays(0)
		var part := MeshBuilder.new()
		part.vertices = a[Mesh.ARRAY_VERTEX]
		part.normals = a[Mesh.ARRAY_NORMAL]
		part.colors = a[Mesh.ARRAY_COLOR]
		part.indices = a[Mesh.ARRAY_INDEX]
		m.append(part, Transform3D(Basis(Vector3.UP, s[2]).scaled(Vector3.ONE * (1.55 if stud else 1.1 if cows else 1.35)), s[1]))
	for i: int in m.colors.size():
		m.colors[i].a = 1.0
	return m.build()


static func _opaque(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i: int in colors.size():
		colors[i].a = 1.0
	a[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


static func _field() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(0, -0.3, 0), Vector3(8, 0.0, 6), Color("#7fa848"))
	m.box(Vector3(0.5, 0, 0.5), Vector3(7.5, 0.08, 5.5), Color("#6e4a2c"))
	for x: int in 12:
		for z: int in 8:
			var k := _dice(x * 8 + z)
			var at := Vector3(0.75 + x * 0.55, 0.08, 0.7 + z * 0.58)
			m.box(at, at + Vector3(0.32, 1.0 + k * 0.35, 0.34), Color("#cf8f2c").lerp(Color("#e3ac45"), k))
			m.box(at + Vector3(0.04, 1.0 + k * 0.35, 0.05), at + Vector3(0.28, 1.35 + k * 0.35, 0.29), Color("#efc566"))
	for x: int in 5:
		m.box(Vector3(x * 1.94, 0, 5.8), Vector3(x * 1.94 + 0.2, 0.95, 6.0), Color("#7a5232"))
	for x: int in 4:
		m.box(Vector3(7.8, 0, x * 1.93), Vector3(8.0, 0.95, x * 1.93 + 0.2), Color("#7a5232"))
	for y: float in [0.35, 0.7]:
		m.box(Vector3(0, y, 5.86), Vector3(8, y + 0.13, 5.95), Color("#9c6e45"))
		m.box(Vector3(7.86, y, 0), Vector3(7.95, y + 0.13, 6), Color("#9c6e45"))
	return m.build()
