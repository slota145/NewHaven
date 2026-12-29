extends "res://tests/test_base.gd"
## The vegetable garden: the player's choice, two harvests a year, a little more from a new crop, saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_year()
	_choice()
	_view()


func _sim(families := 8, children := 0) -> Simulation:
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = children
	var balance := defs.balance.duplicate(true) as BalanceConfig
	balance.foods = [&"bread"] as Array[StringName]  # so that nobody eats what is counted here
	var sim := Simulation.new(balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"none"  # what it gives everywhere: test_land_gifts is about the rest
	sim.weather.forced = 0.0  # the days are counted here; test_rain has the rain
	sim.stockpile.add(&"bread", 5000)
	return sim


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _until(sim: Simulation, tick: int) -> void:
	while sim.tick < tick:
		sim.step()


func _copy(sim: Simulation) -> Simulation:
	var b := _sim(1)
	b.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	return b


func _same(a: Simulation, b: Simulation) -> bool:
	return JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict()))


func _vegetables(sim: Simulation) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var carried := sim.logistics.carried()
	for good: StringName in Crops.KINDS:
		out[good] = sim.stockpile.amount(good) + (carried.get(good, 0) as int)
		for b: Building in sim.buildings.buildings.values():
			out[good] += b.output.get(good, 0)
	return out


func _sum(goods: Dictionary[StringName, int]) -> int:
	var n := 0
	for good: StringName in goods:
		n += goods[good]
	return n


## From the first spring to the next one.
func _year() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"garden")
	var def: BuildingDef = sim.building_defs[&"garden"]
	sim.submit(SetCropCommand.new(b.id, &"carrots"))
	_until(sim, 600)
	check(b.crop == &"carrots" and b.planted == &"carrots" and b.workers == 2, "carrots are planted in spring (%s, %d)" % [b.planted, b.workers])
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and _sum(_vegetables(sim)) == 0, "then they grow")
	check(sim.farming.ripe_of(b, def) == DAY * 8, "until the third day of summer")
	check(sim.farming.days_to_harvest() == -1 and sim.farming.fields().is_empty(), "a garden is no field of grain")
	# the player changes it: the carrots stay until they are picked
	sim.submit(SetCropCommand.new(b.id, &"onions"))
	sim.submit(SetCropCommand.new(b.id, &"money"))
	_until(sim, DAY * 8 + 8 * 60)
	check(b.crop == &"onions" and b.planted == &"carrots" and sim.farming.busy(b, def), "carrots are pulled up in summer")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	var first := _vegetables(sim)
	check(first[&"carrots"] == 72 and _sum(first) == 72, "all the carrots came in (%s)" % first)
	_until(sim, DAY * 13)
	check(b.planted == &"onions" and Crops.fresh(b), "onions grow after them")
	_until(sim, DAY * 17)
	var second := _vegetables(sim)
	check(second[&"onions"] == 75 and second[&"carrots"] == 72, "a new crop gives a little more, the second harvest is in autumn (%s)" % second)
	_until(sim, DAY * 23)
	check(sim.farming.stage(b, def) == Farming.Stage.FALLOW and b.workers == 0 and sim.farming.days_to_planting() == 1, "the garden rests in winter")
	check(_sum(_vegetables(sim)) == 147, "and gives nothing then")
	check(sim.farming.harvest_year == -1 and sim.feast.last_year == -1, "vegetables are not the grain harvest")
	check(sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == "first_vegetables").size() == 1, "the first vegetables are in the chronicle once")
	_until(sim, DAY * 24 + 600)
	check(b.planted == &"onions" and not Crops.fresh(b), "the same again is as good as always")


func _choice() -> void:
	var sim := _sim(2)
	var camp := sim.routine.camp()
	@warning_ignore("integer_division")
	var o := Vector2i(camp % sim.region.size, camp / sim.region.size)
	var id := 0
	for r: int in range(8, 60, 4):
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
			var cells := FieldPlan.rect_cells(Rect2i(o + d * r, Vector2i(10, 8)), sim.region.size)
			if id == 0 and sim.buildings.plan_field(&"garden", cells).cells.size() == 80:
				sim.submit(PlaceFieldCommand.new(&"garden", cells, &"pumpkins"))
				sim.step()
				id = sim.buildings.at(o + d * r)
	var b: Building = sim.buildings.buildings.get(id)
	check(b != null and b.crop == &"pumpkins", "a garden is drawn with its crop")
	if b == null:
		return
	var def: BuildingDef = sim.building_defs[&"garden"]
	check(ProductionSystem.outputs(b, def) == ({&"pumpkins": 88} as Dictionary[StringName, int]), "pumpkins by the area")
	b.crop = Crops.MIXED
	var mixed := ProductionSystem.outputs(b, def)
	check(mixed.size() == 6 and _sum(mixed) > 100 and _sum(mixed) < 130, "or a little of everything (%s)" % mixed)
	for good: StringName in Crops.KINDS:
		check(defs.goods.has(good) and good in defs.balance.foods and sim.balance.trade_values.has(good), "%s are eaten and sold" % good)


## What is drawn: everyone stays on the plot, plants come and go in their turn, a new crop changes the plants.
func _view() -> void:
	var sim := _sim(4)
	var b := _build(sim, &"garden")
	var def: BuildingDef = sim.building_defs[&"garden"]
	b.crop = Crops.MIXED
	b.planted = Crops.MIXED
	var shown := BuildingsView.new()
	root.add_child(shown)
	shown.setup(sim, StandardMaterial3D.new())
	shown._process(0.0)
	var node := shown.field(b.id) as GardenNode
	check(node != null, "a garden has its own look")
	var kinds: Dictionary[StringName, bool] = {}
	for i: int in node.crop.size():
		kinds[node.kind_at(i)] = true
	check(kinds.size() >= 5, "a mixed garden has many kinds (%d)" % kinds.size())
	check(node.crop.size() * 2 >= b.cells.size(), "and beds on most of the plot (%d of %d)" % [node.crop.size(), b.cells.size()])
	var plot := Rect2(b.rect()).grow(0.05)
	var seen: Dictionary[StringName, bool] = {}
	var inside := true
	var steady := true
	for farmers: int in [1, 2, 5]:
		node.lanes = 0
		node.growth = -1.0
		node.grow(0.0)
		node.share_out(farmers)
		for rank: int in farmers:
			var before := Vector2.ZERO
			for k: int in 4000:
				var p := k / 4000.0
				var j := node.job(rank, p, 77)
				seen[j.does] = true
				if inside and not plot.has_point(Vector2(j.at.x, j.at.z)):
					inside = false
					print("outside: ", j.does, " ", p, " ", j.at, plot)
				if j.does in [&"plant", &"pull", &"fall"]:
					steady = steady and j.step >= 0.0 and j.step <= 1.0
				before = Vector2(j.at.x, j.at.z)
			check(before != Vector2.ZERO, "gardener %d of %d has work" % [rank + 1, farmers])
	check(inside, "gardeners stay inside the fence")
	check(steady, "and do one thing after another")
	for what: StringName in [&"plant", &"water", &"pull", &"fall", &"walk", &"carry", &"bend", &"lift", &"lower"]:
		check(seen.has(what), "they %s" % what)
	for kind: StringName in Crops.KINDS:
		for m: ArrayMesh in [GardenModels.patch(kind), GardenModels.far_patch(kind)]:
			check(m.surface_get_array_index_len(0) / 3 < (340 if m == GardenModels.patch(kind) else 90), "%s: %d triangles in a cell" % [kind, m.surface_get_array_index_len(0) / 3])
	b.planted = &"pumpkins"
	Farming.put(b, def, 0.05, sim.tick)
	shown._process(0.0)
	check(node.kind == &"pumpkins" and node.kind_at(0) == &"pumpkins", "a new crop changes the plants")
	var bar := CropPicker.new(45.0)
	var got: Array[StringName] = []
	bar.picked.connect(func(c: StringName) -> void: got.append(c))
	bar._buttons[&"beans"].pressed.emit()
	check(got == ([&"beans"] as Array[StringName]) and bar.current == &"beans", "the picker tells what was chosen")
	for c: StringName in Crops.CHOICES:
		check(CropPicker.picture(c) != null and CropPicker.name_of(c) != "", "%s has a picture and a name" % c)
	bar.free()
	shown.free()
