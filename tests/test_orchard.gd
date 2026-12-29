extends "res://tests/test_base.gd"
## Apple trees and hops: planted once, harvested every year, the trees only from the autumn of the next year on; saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_hops()
	_apples()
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


func _build(sim: Simulation, id: StringName, turned := 0) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, turned) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, turned)]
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


func _have(sim: Simulation, good: StringName) -> int:
	var n: int = sim.stockpile.amount(good) + (sim.logistics.carried().get(good, 0) as int)
	for b: Building in sim.buildings.buildings.values():
		n += b.output.get(good, 0)
	return n


func _news(sim: Simulation, what: String) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == what).size()


## The first summer and the second one.
func _hops() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"hop_garden")
	var def: BuildingDef = sim.building_defs[&"hop_garden"]
	check(def.sown() and def.perennial(), "hops are planted and stay")
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.sown_tick > 0, "planted in spring")
	check(sim.farming.ripe_of(b, def) == DAY * 10, "ripe at the end of the first summer")
	check(sim.farming.days_to_harvest() == -1 and sim.farming.fields().is_empty(), "no field of grain")
	check(sim.farming.extra_places(b, def) == 1, "somebody ties them up")
	_until(sim, DAY * 10 + 8 * 60)
	check(sim.farming.busy(b, def) and b.workers > 0, "the hops are pulled down")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	_until(sim, DAY * 13)
	check(_have(sim, &"hops") == 120, "all hops came in (%d)" % _have(sim, &"hops"))
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.harvested, "the roots stay in the ground")
	check(sim.farming.ripe_of(b, def) == DAY * 34, "the next ones a year later (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	check(_news(sim, "first_hops") == 1, "the first hops are in the chronicle")
	_until(sim, DAY * 37)
	check(_have(sim, &"hops") == 240 and _news(sim, "first_hops") == 1, "the second harvest without planting (%d)" % _have(sim, &"hops"))
	check(&"hops" not in defs.balance.foods and sim.balance.trade_values.has(&"hops"), "sold, not eaten")
	other = _copy(sim)
	check(_same(sim, other), "saved with all that")


## Two autumns: nothing in the first one.
func _apples() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"orchard")
	var def: BuildingDef = sim.building_defs[&"orchard"]
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and sim.farming.ripe_of(b, def) == DAY * 39, "the first apples in the autumn of the next year")
	_until(sim, DAY * 20)
	var half := sim.farming.grown_up(b, def)
	check(_have(sim, &"apples") == 0 and half > 0.4 and half < 0.6, "the trees grow (%.2f)" % half)
	_until(sim, DAY * 42)
	check(_have(sim, &"apples") == 240 and sim.farming.grown_up(b, def) == 1.0, "the first apples (%d)" % _have(sim, &"apples"))
	check(sim.farming.ripe_of(b, def) == DAY * 63 and _news(sim, "first_apples") == 1, "then every autumn")
	# planted late in the year
	var late := _sim(2)
	late.tick = DAY * 14
	check(late.farming.ripe_of(Building.new(), def) == DAY * 39, "an orchard of autumn as well")
	late.tick = DAY * 19
	check(late.farming.stage(Building.new(), def) == Farming.Stage.FALLOW, "nobody plants in winter")


## Trees and vines have room, everybody works inside the fence, does everything there is to do and never jumps.
func _view() -> void:
	for what: StringName in [&"orchard", &"hop_garden"]:
		for quarter: int in 2:
			var sim := _sim(4)
			var b := _build(sim, what, quarter)
			var def: BuildingDef = sim.building_defs[what]
			var shown := BuildingsView.new()
			root.add_child(shown)
			shown.setup(sim, StandardMaterial3D.new())
			shown._process(0.0)
			var node := shown.field(b.id)
			check(node is OrchardNode if def.orchard else node is HopNode, "%s has its own look" % what)
			check(node.crop.size() >= (4 if def.orchard else 14), "%s %d: enough on %d m² (%d)" % [what, quarter, b.cells.size(), node.crop.size()])
			_work(node, b, what, sim)
			_year(node, b, def, sim)
			shown.free()


func _work(node: FieldNode, b: Building, what: StringName, sim: Simulation) -> void:
	var plot := Rect2(b.rect()).grow(0.05)
	var seen: Dictionary[StringName, bool] = {}
	var inside := true
	var jumps := 0
	b.harvested = true
	for hands: int in [1, 2, 5]:
		node.lanes = 0
		node.share_out(hands)
		for rank: int in hands:
			for part: int in 3:
				var from: float = [0.0, Farming.MOW_FROM, Farming.GATHER_FROM][part]
				var to: float = [Farming.SOWN, Farming.GATHER_FROM, 1.0][part]
				var before := Vector2.INF
				for k: int in 6000:
					var j := node.job(rank, lerpf(from, to, k / 6000.0), 77)
					seen[j.does] = true
					var at := Vector2(j.at.x, j.at.z)
					if inside and not plot.has_point(at):
						inside = false
						print("outside: ", what, " ", j.does, " ", at, plot)
					if before != Vector2.INF and at.distance_to(before) > 0.6:
						jumps += 1
						if jumps == 1:
							print("jump: ", what, " ", hands, "/", rank, " part ", part, " k ", k, " ", j.does, " ", before, at)
					before = at
	for turn: int in 40:
		node.set(&"now", turn * 33.0)
		seen[node.job(turn % 2, 0.4, 1).does] = true
	check(inside, "%s: everybody stays inside the fence" % what)
	check(jumps == 0, "%s: and nobody jumps (%d)" % [what, jumps])
	var all: Array[StringName] = [&"plant", &"reach", &"empty", &"climb", &"ladder_walk", &"prune", &"carry"]
	if what == &"hop_garden":
		all = [&"plant", &"tie", &"stilts", &"hook", &"hook_walk", &"to_stool", &"pluck", &"carry"]
	for does: StringName in all:
		check(seen.has(does), "%s: somebody does %s" % [what, does])
	b.harvested = false
	node.set(&"now", 40.0)
	if what == &"orchard":
		b.sown_tick = sim.tick
		check(node.job(0, 0.4, 1).does in [&"water", &"walk"], "young trees get water")


## What one sees through the year.
func _year(node: FieldNode, b: Building, def: BuildingDef, sim: Simulation) -> void:
	b.harvested = true
	b.sown_tick = DAY * 24
	var looks: Array[int] = []
	for day: int in [25, 28, 33, 39]:
		sim.tick = DAY * day + 600
		node.growth = 0.4
		var many: Dictionary[int, int] = {}
		for i: int in node.crop.size():
			var look: int = (node as OrchardNode).look_of(i).y if def.orchard else (node as HopNode).look_of(i).x
			many[look] = many.get(look, 0) + 1
		var most: int = many.keys().reduce(func(a: int, c: int) -> int: return a if many[a] >= many[c] else c)
		looks.append(most)
	if def.orchard:
		check(looks[1] == OrchardModels.Look.BLOOM and looks[2] == OrchardModels.Look.SMALL and looks[3] == OrchardModels.Look.RIPE, "blossom, small apples, ripe ones %s" % [looks])
	else:
		check(looks[0] <= HopModels.Look.SHOOTS and looks[1] == HopModels.Look.HALF and looks[2] >= HopModels.Look.FULL, "shoots, vines, cones %s" % [looks])
	b.sown_tick = DAY * 39
	sim.tick = DAY * 44
	var bare := true
	for i: int in node.crop.size():
		bare = bare and ((node as OrchardNode).look_of(i).y == OrchardModels.Look.BARE if def.orchard else (node as HopNode).look_of(i).x == HopModels.Look.CUT)
	check(bare, "bare in winter")
