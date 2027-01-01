extends "res://tests/test_orchard.gd"
## The woad field and the dye house: in every land, picked twice a year; blue coats, blue doors and blue sails.


func run() -> void:
	_harvest()
	_house()
	_coats()
	_doors()
	_sails()
	_walks()
	_at_the_house()
	_on_the_ship()


func _harvest() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"woad_field")
	var def: BuildingDef = sim.building_defs[&"woad_field"]
	for good: StringName in LandGifts.FERTILE:
		sim.gifts.fertile = good
		check(sim.gifts.allows(def) and sim.gifts.allows(sim.building_defs[&"dye_house"]), "it grows where %s grow" % good)
	sim.gifts.fertile = &""
	_until(sim, 900)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.sown_tick > 0, "sown on the first day")
	check(sim.farming.ripe_of(b, def) == DAY * 9, "ripe in the middle of summer (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	var n: int = sim.gifts.harvest(b, def)[&"woad"]
	_until(sim, DAY * 9 + 8 * 60)
	check(sim.farming.busy(b, def) and b.workers > 0, "the leaves are picked")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	_until(sim, DAY * 14)
	check(_have(sim, &"woad") == n and n >= 40, "all came in (%d of %d)" % [_have(sim, &"woad"), n])
	check(sim.farming.ripe_of(b, def) == DAY * 15, "again in the middle of autumn (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	_until(sim, DAY * 20)
	check(b.harvests == 2 and _have(sim, &"woad") == 2 * n, "and picked again (%d)" % _have(sim, &"woad"))
	check(sim.farming.ripe_of(b, def) == DAY * 33, "then not before the next summer (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	check(_news(sim, "first_woad") == 1, "the chronicle tells of it once")


func _warm(sim: Simulation) -> void:
	for c: Citizen in sim.population.citizens.values():
		c.coat_until = sim.tick + 90 * DAY


func _house() -> void:
	for good: StringName in [&"blue_dye", &"blue_cloth"]:
		var sim := _sim(6)
		_warm(sim)
		_build(sim, &"storehouse")
		var b := _build(sim, &"dye_house")
		b.recipe = 1 if good == &"blue_dye" else 0
		sim.stockpile.add(&"woad", 60)
		sim.stockpile.add(&"wool", 100)
		sim.stockpile.add(&"wood", 60)
		var made := 0
		for i: int in DAY * 4:
			sim.step()
			made = maxi(made, sim.stockpile.amount(good) + b.output.get(good, 0))
		check(made > 0, "%s is made (%d)" % [good, made])
	var poor := _sim(6)
	_build(poor, &"storehouse")
	var there := _build(poor, &"dye_house")
	poor.stockpile.add(&"woad", 60)
	poor.stockpile.add(&"wool", 10)
	_until(poor, DAY * 3)
	check(poor.stockpile.amount(&"wool") == 10 and there.input.get(&"wool", 0) == 0, "warm coats come before blue ones")
	for good: StringName in [&"woad", &"blue_dye", &"blue_cloth", &"blue_coat"]:
		check(defs.balance.trade_values.has(good), "%s has a price" % good)


func _coats() -> void:
	var sim := _sim(4)
	_build(sim, &"storehouse")
	var b := _build(sim, &"tailor")
	sim.stockpile.add(&"blue_cloth", 6)
	_until(sim, DAY * 3)
	var blue := 0
	for c: Citizen in sim.population.citizens.values():
		blue += int(sim.coats.in_blue(c))
	check(blue == 3, "the tailor makes coats of blue cloth, people come for them (%d, %s)" % [blue, b.output])
	check(_news(sim, "first_blue_coat_f") + _news(sim, "first_blue_coat_m") == 1, "and it is told once")
	# plain coats for the others first; nobody changes a good coat before all have one
	var plain := 0
	for c: Citizen in sim.population.citizens.values():
		if not sim.coats.wears(c):
			plain += 1
	sim.stockpile.add(&"coat", plain - 1)
	_until(sim, DAY * 5)
	sim.stockpile.add(&"blue_coat", 1)
	_until(sim, DAY * 6)
	var n := sim.coats.count()
	check(n.x == n.y, "the last one gets the blue coat (%s)" % n)
	sim.stockpile.add(&"blue_coat", 1)
	var before: Dictionary[int, int] = {}
	for c: Citizen in sim.population.citizens.values():
		if not c.coat_blue:
			before[c.id] = c.coat_until
	_until(sim, DAY * 7)
	var changed := 0
	for id: int in before:
		var c: Citizen = sim.population.citizens[id]
		if c.coat_blue:
			changed += 1
			check(c.coat_until > before[id] + 60 * DAY, "the old coat is not lost")
	check(changed == 1 and sim.stockpile.amount(&"blue_coat") == 0, "then somebody changes the plain one for a blue one (%d)" % changed)
	var other := _copy(sim)
	for c: Citizen in sim.population.citizens.values():
		check((other.population.citizens[c.id] as Citizen).coat_blue == c.coat_blue, "the colour is saved")


func _doors() -> void:
	var sim := _sim(4)
	_build(sim, &"storehouse")
	for i: int in 2:
		_build(sim, &"house_small")
	_until(sim, DAY + 6 * 60)
	sim.stockpile.add(&"blue_dye", 20)
	_until(sim, DAY * 4)
	check(sim.comforts.painted.size() == 2, "families paint their doors (%d)" % sim.comforts.painted.size())
	var left := sim.stockpile.amount(&"blue_dye")
	check(left == 20 - sim.comforts._homes(sim.buildings.buildings[sim.comforts.painted.keys()[0]] as Building) * 2, "a sack for each home (%d left)" % left)
	check(_news(sim, "first_blue_doors") == 1, "it is told once")
	var cooks := 0
	for h: Household in sim.population.households.values():
		cooks += sim.comforts.kitchen(h)
	check(cooks > 0, "no flies there")
	check(_copy(sim).comforts.painted == sim.comforts.painted, "saved")
	sim.tick = DAY * 19
	for h: Household in sim.population.households.values():
		check(sim.comforts.kitchen(h) == 0, "in winter there are no flies anywhere")


func _sails() -> void:
	var sim := _sim()
	sim.ship_defs = defs.ships
	var trade := sim.fleet.trade
	for kind: StringName in [&"cutter", &"schooner", &"gunboat", &"caravel", &"cog", &"brig", &"galleon", &"corvette", &"frigate", &"yacht", &"fluyt", &"carrack", &"liner"]:
		var boat := Boat.new()
		boat.id = 5
		boat.name = "Grosik"
		boat.kind = kind
		boat.phase = Boat.Phase.MOORED
		boat.add_key(0, Vector2(10, 10), 0.0)
		sim.fleet.boats[5] = boat
		var costs := sim.fleet.def_of(kind).cloth
		sim.stockpile.add(&"blue_cloth", costs - 1)
		check(not trade.dye(5), "not enough cloth for the %s" % kind)
		sim.stockpile.add(&"blue_cloth", 1)
		var plain := trade.renown_of(boat)
		DyeSailsCommand.new(5).apply(sim)
		check(boat.blue_sails and sim.stockpile.amount(&"blue_cloth") == 0, "blue sails, paid once")
		check(trade.renown_of(boat) > plain and not trade.may_dye(boat), "known from far away")
		check(Boat.from_dict(JSON.parse_string(JSON.stringify(boat.to_dict())) as Dictionary).blue_sails, "saved")


func _walks() -> void:
	var sim := _sim(4)
	var b := _build(sim, &"woad_field")
	var shown := BuildingsView.new()
	root.add_child(shown)
	shown.setup(sim, StandardMaterial3D.new())
	shown._process(0.0)
	var node := shown.field(b.id) as WoadNode
	check(node != null and node.crop.size() >= 20, "beds of woad")
	if node == null:
		return
	b.harvested = true
	b.harvests = 1
	var plot := Rect2(b.rect()).grow(1.6)
	var seen: Dictionary[StringName, bool] = {}
	var outside := 0
	var jumps := 0
	for hands: int in [1, 2, 5]:
		node.lanes = 0
		node.share_out(hands)
		for rank: int in hands + 1:
			for part: int in 3:
				var from: float = [0.0, Farming.MOW_FROM, Farming.GATHER_FROM][part]
				var to: float = [Farming.SOWN, Farming.GATHER_FROM, 1.0][part]
				var before := Vector2.INF
				var did := &""
				for k: int in 16000:
					var j := node.job(rank, lerpf(from, to, k / 16000.0), 77)
					seen[j.does] = true
					var at := Vector2(j.at.x, j.at.z)
					outside += int(not plot.has_point(at))
					if before != Vector2.INF and at.distance_to(before) > (0.8 if rank < hands else 1.7):
						jumps += 1
						if jumps < 5:
							print("jump: ", hands, "/", rank, " part ", part, " k ", k, " ", did, " ", j.does, " ", before, at)
					before = at
					did = j.does
	for pick: int in 40:
		seen[node.job(pick % 2, 0.45, pick * 512 + pick).does] = true
	check(outside == 0 and jumps == 0, "everybody stays in the garden and nobody jumps (%d, %d)" % [outside, jumps])
	check(node._things.values().count(&"bloom") >= 5, "a corner stays in bloom")
	for does: StringName in [&"walk", &"plant", &"water", &"pick_low", &"carry"]:
		check(seen.has(does), "somebody does %s %s" % [does, seen.keys()])
	shown.free()


## The two at the house are never in each other's way, and nothing is drawn that does not exist.
func _at_the_house() -> void:
	var sim := _sim(4)
	var house := _build(sim, &"dye_house")
	house.input[&"woad"] = 8
	house.output[&"blue_dye"] = 12
	house.output[&"blue_cloth"] = 12
	var near := 0
	var empty: Dictionary[StringName, bool] = {}
	for cloth: bool in [false, true]:
		house.cycle_active = true
		house.recipe = int(cloth)
		for k: int in 200:
			var p := k / 200.0
			var one := DyeWork.place(0, p, cloth)
			var two := DyeWork.place(1, p, cloth)
			near += int(Vector2(one.x - two.x, one.y - two.y).length() < 0.8)
			for thing: Array in DyeWork.things(house, p, false, k * 0.37):
				if CitizenMeshes.load_of(thing[0]).get_surface_count() == 0:
					empty[thing[0]] = true
	for good: StringName in [&"woad", &"blue_dye", &"blue_cloth", &"blue_coat", &"blue_coat_hanging", &"blue_coat_open", &"blue_coat_lap", &"one_woad", &"dye_bowl", &"wet_cloth"]:
		if CitizenMeshes.load_of(good).get_surface_count() == 0:
			empty[good] = true
	check(near == 0 and empty.is_empty(), "room for both, things have shapes (%d, %s)" % [near, empty.keys()])


## Sails turn blue, and nothing else on the ship.
func _on_the_ship() -> void:
	for kind: StringName in [&"cutter", &"schooner", &"gunboat", &"caravel", &"cog", &"brig", &"galleon", &"corvette", &"frigate", &"yacht", &"fluyt", &"carrack", &"liner"]:
		var rig := ShipLook.of(kind).rig()
		root.add_child(rig)
		rig.setup(ShaderMaterial.new(), 0.0)
		var before: Array[Mesh] = []
		for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
			before.append((node as MeshInstance3D).mesh)
		rig.dye()
		var changed := 0
		var white := 0
		var i := 0
		for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			changed += int(mesh != before[i])
			i += 1
			if mesh == null:
				continue  # where a pennant from the ship workshop could hang
			for c: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
				white += int(c.a > 0.9 and c.s < 0.25 and c.v > 0.8)
		check(changed > 0 and changed < before.size() and white == 0, "%s: blue sails, the rest as it was (%d of %d, %d)" % [kind, changed, before.size(), white])
		rig.free()
