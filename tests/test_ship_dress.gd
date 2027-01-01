extends "res://tests/test_sea_trade.gd"
## The ship workshop: what a dress costs, sailors who paint their ship at the pier, thinking better of it, what is saved; and
## that every hull, sail and figurehead of the workshop fits every kind of ship.


func run() -> void:
	_all_prices()
	_looks()
	var sim := _sim()
	var yard := _yard(sim)
	_pier(sim, yard)
	yard.order = null
	sim.submit(OrderShipCommand.new(yard.id, "Grosik", false, &"cog"))
	sim.step()
	var boat := _launch(sim, yard)
	_order_dress(sim, boat)
	_paint(sim, boat)
	_sails_away(sim, boat)
	_copies(sim, boat)


func _dress(of: Dictionary) -> Dictionary[StringName, StringName]:
	return ShipDress.clean(of)


func _all_prices() -> void:
	for slot: StringName in ShipDress.SLOTS:
		for option: StringName in ShipDress.OPTIONS[slot]:
			var cost := ShipDress.price(slot, option, false)
			check(cost.size() == 2 and cost[&"gold"] > 0, "%s costs gold and goods: %s" % [option, cost])
			check(ShipWorkshopPanel.NAMES.has(option), "%s has a name" % option)
			check(slot in [&"paint", &"sails"] or UiTheme.icon("dress_%s" % option) != null, "%s has a picture" % option)
			for good: StringName in cost:
				check(defs.goods.has(good), "%s is a good" % good)
	check(ShipDress.price(&"paint", &"", true).is_empty(), "back to the yard's colours for nothing")
	check(ShipDress.price(&"paint", &"navy", true)[&"wool"] == 2 * ShipDress.price(&"paint", &"navy", false)[&"wool"], "a big ship needs more")
	check(ShipDress.price(&"lantern", &"palace", false)[&"gold"] > ShipDress.price(&"lantern", &"iron", false)[&"gold"], "a palace lantern costs more")
	check(ShipDress.clean({"paint": "pink", "wings": "gull", "figure": "gull"}) == _dress({"figure": "gull"}), "nothing unknown is worn")


func _looks() -> void:
	var made: Array[ArrayMesh] = []
	for slot: StringName in [&"figure", &"lantern", &"pennant", &"carving"]:
		for option: StringName in ShipDress.OPTIONS[slot]:
			var m := Finery.mesh(slot, option)
			check(m.get_surface_count() == 1 and m.get_faces().size() / 3 < 1400, "%s is there and light (%d)" % [option, m.get_faces().size() / 3])
			made.append(m)
	for kind: StringName in [&"cutter", &"schooner", &"gunboat", &"caravel", &"cog", &"brig", &"galleon", &"corvette", &"frigate", &"yacht", &"fluyt", &"carrack", &"liner"]:
		var look := ShipLook.of(kind)
		for war: bool in ([false, true] if kind in [&"schooner", &"brig", &"galleon", &"corvette", &"frigate", &"fluyt", &"carrack", &"liner"] else [false]) as Array[bool]:
			var plain := look.war_hull() if war else look.ready_parts()[0]
			check(ShipPaint.hull(look, kind, war, _dress({})) == plain, "%s: undressed it is as ever" % kind)
			var before: PackedColorArray = plain.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			for paint: StringName in ShipDress.OPTIONS[&"paint"]:
				var hull := ShipPaint.hull(look, kind, war, _dress({"paint": paint, "figure": "gull", "lantern": "iron"}))
				var after: PackedColorArray = hull.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				var new := 0
				for i: int in range(0, before.size(), 4):
					new += int(before[i] != after[i])
				check(before.size() == after.size() and new > before.size() / 4 * 0.12, "%s %s: %d of %d faces are painted" % [kind, paint, new, before.size() / 4])
			var half := ShipPaint.hull(look, kind, war, _dress({"paint": "navy"}), &"", 0.5)
			check(half != ShipPaint.hull(look, kind, war, _dress({"paint": "navy"})), "%s: half painted looks otherwise" % kind)
		# the figurehead is before the stem and not inside the ship, above the water and under nothing
		check(look.side(look.figure.y + 0.4 * look.figure_size, look.figure.z + 0.25 * look.figure_size) <= 0.0 and look.figure.y > 0.5, "%s: a place for a figurehead" % kind)
		var rig := look.rig()
		root.add_child(rig)
		rig.setup(ShaderMaterial.new(), 0.0)
		check(rig.pennant != null, "%s: a place for a pennant" % kind)
		var old: Array[Mesh] = _meshes_of(rig)
		for blue: bool in [false, true]:
			for sails: StringName in ShipDress.OPTIONS[&"sails"]:
				ShipPaint.sails(rig, sails, blue)
				var drawn := rig.find_children("*", "MeshInstance3D", true, false).filter(func(n: MeshInstance3D) -> bool:
					var m := n.material_override as ShaderMaterial
					return m != null and m.get_shader_parameter("dressed") != null and float(m.get_shader_parameter("dressed")) > 0.0)
				check(drawn.is_empty() == (sails == &"cream"), "%s: %s are drawn" % [kind, sails])
		ShipPaint.pennant(rig, &"wedge")
		check(rig.pennant.mesh == Finery.mesh(&"pennant", &"wedge"), "%s: a pennant" % kind)
		ShipPaint.pennant(rig, &"")
		ShipPaint.sails(rig, &"", false)
		check(_meshes_of(rig) == old, "%s: the old sails and pennant can come back" % kind)
		rig.free()


func _meshes_of(rig: ShipRig) -> Array[Mesh]:
	var out: Array[Mesh] = []
	for n: Node in rig.find_children("*", "MeshInstance3D", true, false):
		out.append((n as MeshInstance3D).mesh)
	return out


func _order_dress(sim: Simulation, boat: Boat) -> void:
	var job := sim.dressing
	for good: StringName in [&"gold", &"wool", &"wood", &"planks"]:
		sim.stockpile.add(good, -sim.stockpile.amount(good))
	sim.submit(DressShipCommand.new(boat.id, _dress({"paint": "navy"})))
	sim.step()
	check(boat.wish.is_empty(), "nothing without gold")
	for good: StringName in [&"gold", &"wool", &"wood", &"planks"]:
		sim.stockpile.add(good, 50)
	sim.submit(DressShipCommand.new(boat.id, _dress({"figure": "spoon"})))
	sim.step()
	check(boat.wish.is_empty() and not job.unlocked(&"spoon"), "the spoon has to be won first")
	sim.commissions.wins[0] = 1
	check(job.unlocked(&"spoon"), "and then it can be had")
	sim.commissions.wins[0] = 0
	var first := _dress({"paint": "navy", "figure": "lion"})
	sim.submit(DressShipCommand.new(boat.id, first))
	sim.step()
	check(boat.wish == first and sim.stockpile.amount(&"gold") == 40 and sim.stockpile.amount(&"wood") == 47, "paid at once (%d gold)" % sim.stockpile.amount(&"gold"))
	check(boat.dress.is_empty(), "but nobody has painted yet")
	# thinking better of it before it is done
	sim.submit(DressShipCommand.new(boat.id, _dress({"paint": "navy"})))
	sim.step()
	check(sim.stockpile.amount(&"gold") == 46 and sim.stockpile.amount(&"wood") == 50, "a lion that nobody has carved is paid back")
	sim.submit(DressShipCommand.new(boat.id, _dress({})))
	sim.step()
	check(sim.stockpile.amount(&"gold") == 50 and sim.stockpile.amount(&"wool") == 50, "and the paint too")
	check(not job.may(null) and not job.order(999, first), "no ship, no paint")


func _paint(sim: Simulation, boat: Boat) -> void:
	var job := sim.dressing
	var speed := sim.tarring.speed_of(boat)
	var wish := _dress({"paint": "teal", "sails": "sun", "figure": "gull", "lantern": "palace", "pennant": "tails", "carving": "scrolls"})
	sim.submit(DressShipCommand.new(boat.id, wish))
	check(_until(sim, func() -> bool: return job.ship == boat.id, 4), "two sailors go for the paint")
	check(_until(sim, func() -> bool: return job.since > 0, 1), "and begin")
	check(job.plan == ShipDress.SLOTS and job.at_work(boat.id, sim.tick)[0] == &"paint", "first the hull: %s" % [job.plan])
	check(_until(sim, func() -> bool: return boat.dress.has(&"paint"), 1), "the hull is painted")
	check(boat.dress.size() == 1 and job.at_work(boat.id, sim.tick + 1)[0] == &"sails", "then the sails")
	var again := _again(sim)
	check(_until(sim, func() -> bool: return boat.dress == wish, 1), "everything is on")
	sim.step()
	check(job.ship == 0 and boat.gear == 0, "and the sailors are on board again")
	check(_until(again, func() -> bool: return again.fleet.boats[boat.id].dress == wish, 1), "a save in the middle goes on")
	check(_again(sim).fleet.boats[boat.id].dress == wish, "the dress is saved")
	check(is_equal_approx(sim.tarring.speed_of(boat), speed), "it sails as before")
	for i: int in 600:
		sim.step()
	check(job.ship == 0, "once is enough")


func _sails_away(sim: Simulation, boat: Boat) -> void:
	var job := sim.dressing
	var wish := boat.dress.duplicate()
	wish[&"paint"] = &"plum"
	wish[&"sails"] = &"chess"
	sim.submit(DressShipCommand.new(boat.id, wish))
	check(_until(sim, func() -> bool: return boat.dress.get(&"paint", &"") == &"plum", 4), "painted again")
	check(not job.recall(boat.id) and job.ship == 0, "nobody waits for the sails")
	check(boat.dress[&"sails"] == &"sun" and boat.gear == HullDressing.LOADS, "the new cloth waits on board")
	check(_until(sim, func() -> bool: return boat.dress == wish, 4), "and is put up later")
	# the wish changes under their brushes
	var back := wish.duplicate()
	back[&"paint"] = &"honey"
	sim.submit(DressShipCommand.new(boat.id, back))
	check(_until(sim, func() -> bool: return job.since > 0, 4), "once more")
	sim.submit(DressShipCommand.new(boat.id, wish))
	sim.step()
	check(_until(sim, func() -> bool: return job.ship == 0, 1) and boat.dress == wish, "they stop when it is not wanted any more")


func _copies(sim: Simulation, boat: Boat) -> void:
	check(Boat.from_dict(boat.to_dict()).dress == boat.dress, "a ship in a battle wears it too")
	var plain := boat.to_dict()
	plain.erase("dress")
	check(Boat.from_dict(plain).dress.is_empty(), "old saves have plain ships")
