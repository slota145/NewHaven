extends "res://tests/test_base.gd"
## The ducks as one sees them: they come to a moat, keep to the water and swim under its bridge, ducklings behind them in a row;
## they leave when the water goes. What grows in a moat and stands beside it is drawn.

var _sim: Simulation
var _view: DucksView
var _moats: MoatsView
const MID := Vector2(40, 50)


func run() -> void:
	for model: AnimalMeshes.Model in DucksView.MODELS:
		var box := AnimalMeshes.mesh(model).get_aabb()
		check(box.size.y < (0.3 if model == AnimalMeshes.Model.DUCKLING else 0.65), "model %d is as small as a duck, %.2f m" % [model, box.size.y])
	_begin()
	_come()
	_swim()
	_fly_in()
	_go()
	_plants()
	_digging()
	_view.free()
	_moats.free()
	AnimalMeshes._kept.clear()


func _begin() -> void:
	var setup := GameSetup.new()
	setup.region_size = 96
	setup.free_building = true
	_sim = Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	_sim.region.heights.fill(_sim.region.water_level + 8)
	_sim.region.terrain.fill(RegionMap.MEADOW)
	_sim.region.crags.fill(0)
	for z: int in range(70, 96):
		for x: int in 96:
			_sim.region.heights[_sim.region.index(x, z)] = _sim.region.water_level - 12
			_sim.region.terrain[_sim.region.index(x, z)] = RegionMap.WATER
	_sim.region.remove_trees_in(Rect2i(0, 0, 96, 96))
	_sim.paths.update_rect(Rect2i(0, 0, 96, 96))
	_sim.tick = 600
	_sim.roads.build(Vector2i(40, 40), Vector2i(40, 62), RoadSystem.Kind.DIRT)
	_sim.moats.order(Vector2i(20, 50), Vector2i(62, 50), WallSystem.Kind.MOAT, 8, false, false)
	_sim.moats.order(Vector2i(20, 50), Vector2i(20, 69), WallSystem.Kind.MOAT, 8, false, false)
	_sim.moats.finish_all()
	_moats = MoatsView.new()
	_moats.setup(_sim, null)
	_moats.refresh()
	_view = DucksView.new()
	_view.setup(_sim, null)
	_view.moats = _moats


func _come() -> void:
	for i: int in 20:
		_view.keep(MID, true)
	var homes: Dictionary[int, bool] = {}
	var little := 0
	for d: DucksView.Duck in _view.ducks:
		if d.moat:
			homes[d.family] = true
		little += d.little.size()
	check(homes.size() >= 1 and homes.size() <= DucksView.IN_MOATS, "a family or two live in the moat (%d)" % homes.size())
	check(_view.ducks.size() <= 12 and little >= 4, "not a crowd, and ducklings in spring (%d, %d)" % [_view.ducks.size(), little])


func _swim() -> void:
	var dry := 0
	var apart := 0.0
	var under := false
	var did: Dictionary[int, bool] = {}
	var moved := 0.0
	for i: int in 6000:
		var before := _view.ducks[0].at
		_view.step(0.1, 1.0, MID, 30.0)
		moved += before.distance_to(_view.ducks[0].at)
		for d: DucksView.Duck in _view.ducks:
			did[d.does] = true
			under = under or _sim.roads.has(_sim.region.index(int(d.at.x), int(d.at.y)))
			for one: DucksView.Duck in [d] + d.little:
				if d.does != DucksView.Does.FLY and d.does != DucksView.Does.GO and not _view.swims(one.at):
					dry += 1
			if i > 100 and not d.little.is_empty():
				apart = maxf(apart, d.little[-1].at.distance_to(d.at))
	check(dry == 0, "none of them on land or in a bank (%d)" % dry)
	check(moved > 20.0, "they swim about (%.0f m)" % moved)
	check(apart > 0.5 and apart < 4.0, "the ducklings keep up (%.1f m)" % apart)
	check(did.has(DucksView.Does.DIP) and did.has(DucksView.Does.TIP) and did.has(DucksView.Does.FLAP), "they dip, stand on their heads and flap")
	check(under or _view.swims(Vector2(40.5, 50.0)), "the bridge is no hindrance")


func _fly_in() -> void:
	_view.ducks.clear()
	_sim.tick = 24 * 60 * 14 + 600  # autumn: no ducklings
	var flew := false
	for i: int in 600:
		_view.step(0.1, 1.0, MID, 30.0)
		for d: DucksView.Duck in _view.ducks:
			flew = flew or d.does == DucksView.Does.FLY and d.y > 3.0
	check(flew and _view.ducks.all(func(d: DucksView.Duck) -> bool: return d.y == 0.0 and d.little.is_empty()), "in autumn they come flying and land")
	check(not _view.ducks.is_empty(), "and stay")


func _go() -> void:
	var left: Array[DucksView.Duck] = _view.ducks.filter(func(d: DucksView.Duck) -> bool: return d.moat)
	_sim.moats.order(Vector2i(14, 44), Vector2i(68, 69), WallSystem.Kind.MOAT, 8, true, true)
	_sim.moats.finish_all()
	for i: int in 400:
		_view.step(0.1, 1.0, MID, 30.0)
	check(_sim.moats.dug.is_empty() and left.all(func(d: DucksView.Duck) -> bool: return not d in _view.ducks), "without water they fly away")
	_moats.refresh()
	check(_moats._squares.is_empty(), "and nothing of the moat is drawn any more")


func _plants() -> void:
	_sim.moats.order(Vector2i(24, 50), Vector2i(24, 69), WallSystem.Kind.MOAT, 8, false, false)
	_sim.moats.order(Vector2i(50, 30), Vector2i(66, 30), WallSystem.Kind.STAKES, 1, false, false)
	_sim.moats.finish_all()
	_moats.refresh()
	var triangles := 0
	for s: MoatsView.Square in _moats._squares.values():
		if s.node.mesh:
			@warning_ignore("integer_division")
			triangles += s.node.mesh.surface_get_array_index_len(0) / 3
	check(triangles > 500 and triangles < 40000, "reeds, lilies and stakes, not too many (%d triangles)" % triangles)
	check(_moats._sock() >= 0, "and somebody's sock")


func _digging() -> void:
	_sim.moats.order(Vector2i(60, 40), Vector2i(60, 69), WallSystem.Kind.MOAT, 5, false, false)
	_moats.refresh()
	var any := false
	for s: MoatsView.Square in _moats._squares.values():
		any = any or s.node.mesh != null and s.node.mesh.get_aabb().has_point(Vector3(58, _sim.region.height_m(58, 45) + 0.35, 45))
	check(any, "strings on pegs show where people will dig")
	_moats._on_filled(PackedInt32Array([_sim.region.index(24, 60)]))
	_moats._show_rising()
	check(_moats._rise.multimesh.visible_instance_count > 0, "water rises")
	check(PersonMeshes.has_hat(PersonMeshes.DIGGER) and CitizensView._tool_of(Citizen.new(), PersonMeshes.DIGGER, 0.0) == &"", "diggers have their own clothes")
