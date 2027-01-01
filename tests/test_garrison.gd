extends "res://tests/test_base.gd"
## The people of the castle: they come by themselves when the drum is beaten, keep their homes, live among walls, kettle and
## straw dummies, wear what was really made for them, and go back to their old work whenever the player likes.

const W := WallSystem.Kind
const D := Garrison.Does


func run() -> void:
	_rules()
	_shifts()
	_call_up()
	_life()
	_gear()
	_saved()


func _flat() -> Simulation:
	var setup := GameSetup.new()
	setup.region_size = 192
	setup.free_building = true
	setup.starting_families = 9
	setup.starting_goods[&"bread"] = 4000
	setup.starting_goods[&"wood"] = 900
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.region.heights.fill(sim.region.water_level + 8)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.crags.fill(0)
	sim.region.remove_trees_in(Rect2i(0, 0, 192, 192))
	sim.paths.update_rect(Rect2i(0, 0, 192, 192))
	return sim


## A courtyard with walls on three sides near the camp, and everything in it.
func _castle(yard := true) -> Simulation:
	var sim := _flat()
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	sim.walls.build(at, at + Vector2i(44, 0), W.HIGH)
	sim.walls.build(at + Vector2i(44, 0), at + Vector2i(44, 40), W.HIGH)
	sim.walls.build(at + Vector2i(0, 40), at + Vector2i(44, 40), W.HIGH)
	sim.walls.towers.build(at + Vector2i(44, 0), CastleTower.Shape.ROUND, 1, CastleTower.Top.BATTLEMENTS)
	sim.buildings.place(&"castle_keep", at + Vector2i(22, 6), 0)
	if yard:
		for one: Array in [[&"castle_well", 8, 8], [&"long_table", 8, 14], [&"training_yard", 8, 24], [&"campfire", 24, 26]]:
			check(sim.buildings.place(one[0], at + Vector2i(one[1], one[2]), 0) > 0, "%s has its place" % one[0])
	check(_until(sim, 2000, func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done)), "the castle is built")
	return sim


func _until(sim: Simulation, most: int, done: Callable) -> bool:
	for i: int in most:
		sim.step()
		if done.call():
			return true
	return false


func _rules() -> void:
	var keep: BuildingDef = defs.buildings[&"castle_keep"]
	check(keep.privilege == WallSystem.PRIVILEGE and not keep.works(), "the donjon belongs to the castle and has no fixed staff")
	check(keep.gaps.size() > 0, "no plain rectangle")
	for id: StringName in [&"castle_well", &"long_table", &"campfire"]:
		check(defs.buildings[id].privilege == &"", "%s is for everybody" % id)
	for id: StringName in Garrison.OFFERS:
		check(defs.buildings.has(id), "%s exists" % id)
	for good: StringName in GearSystem.GOODS:
		check(defs.goods.has(good) and defs.balance.trade_values.has(good), "%s can be traded too" % good)
	check(GearSystem.made_by(defs.buildings[&"tailor"]) == GearSystem.GAMBESON and GearSystem.made_by(defs.buildings[&"forge"]) == GearSystem.ARMS, "who makes what")


func _shifts() -> void:
	for n: int in [1, 2, 3, 7]:
		for day: int in 6:
			var on := range(n).filter(func(rank: int) -> bool: return Garrison.has_night(rank, n, day))
			check(on.is_empty() if n < 3 else on.size() >= n / 3, "%d people, night %d" % [n, day])


func _call_up() -> void:
	var sim := _castle(false)
	var adults := sim.workforce.hands()
	var work: Dictionary[int, int] = {}
	for c: Citizen in sim.population.citizens.values():
		work[c.id] = c.workplace_id
	GarrisonCommand.new(5).apply(sim)
	check(_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == 5), "five come by themselves (%d)" % sim.garrison.soldiers.size())
	check(sim.workforce.hands() == adults - 5, "they are missing elsewhere")
	for id: int in sim.garrison.soldiers:
		var c: Citizen = sim.population.citizens[id]
		check(c.workplace_id == 0 and c.stage == Citizen.Stage.ADULT, "%s is a soldier now and nothing else" % c.given_name)
	_until(sim, 300, func() -> bool: return false)
	check(sim.garrison.soldiers.keys().all(func(id: int) -> bool: return sim.population.citizens[id].workplace_id == 0), "nobody puts them to other work")
	sim.garrison.soldiers.values()[4].practice = 77
	var last: int = sim.garrison.soldiers.keys()[4]
	GarrisonCommand.new(0).apply(sim)
	check(sim.garrison.soldiers.is_empty() and sim.garrison.rested.size() == 5 and sim.workforce.hands() == adults, "all back home")
	_until(sim, 1000, func() -> bool: return sim.garrison.posts.is_empty())
	check(sim.garrison.posts.is_empty(), "and down from the walls")
	GarrisonCommand.new(5).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == 5)
	check(sim.garrison.soldiers.has(last) and sim.garrison.soldiers[last].practice >= 77, "who has been here before comes first and has forgotten nothing")
	var without := _flat()
	GarrisonCommand.new(3).apply(without)
	check(without.garrison.wanted == 0, "no donjon, no drum")


func _life() -> void:
	var sim := _castle()
	GarrisonCommand.new(9).apply(sim)
	check(_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == 9), "nine of them")
	for s: Garrison.Soldier in sim.garrison.soldiers.values():
		s.gambeson = true
		s.arms = true
	var seen: Dictionary[int, int] = {}
	var night: Dictionary[int, int] = {}
	var idle := 0
	var on := 0
	var slept: Dictionary[int, bool] = {}
	var acts: Dictionary[String, int] = {}
	var fair := true
	for i: int in 1440 * 3:
		sim.step()
		var minute := sim.calendar.minute_of_day(sim.tick)
		var keys: Dictionary[int, bool] = {}
		for id: int in sim.garrison.posts:
			var p := sim.garrison.posts[id]
			fair = fair and not keys.has(p.key)
			keys[p.key] = true
			if p.came == sim.tick:
				seen[p.does] = seen.get(p.does, 0) + 1
				if sim.watch.is_night():
					night[p.does] = night.get(p.does, 0) + 1
		for id: int in sim.garrison.soldiers:
			var c: Citizen = sim.population.citizens[id]
			if c.act == Citizen.Act.HOME and c.walk == null:
				slept[id] = true
			if sim.garrison.on_duty(c, minute):
				on += 1
				var key := "%s%s" % [Citizen.Act.keys()[c.act], " walking" if c.walk else ""]
				acts[key] = acts.get(key, 0) + 1
				idle += 1 if c.act == Citizen.Act.STROLL else 0
	check(fair, "never two in one place")
	print("    done: ", seen, " at night: ", night, " idle %d of %d " % [idle, on], acts)
	for does: int in [D.GUARD, D.TOP, D.PATROL, D.TERRACE, D.DUMMY, D.SOUP, D.FIRE, D.WELL]:
		check(seen.has(does), "somebody does %s" % D.keys()[does])
	check(seen.size() >= 12, "%d different things in three days" % seen.size())
	check(night.size() >= 3, "the castle is awake at night too")
	check(idle < on * 0.15, "they seldom stand about (%d of %d)" % [idle, on])
	check(slept.size() == 9, "everybody slept at home")
	check(sim.garrison.soldiers.values().any(func(s: Garrison.Soldier) -> bool: return s.practice > 60), "practice counts")
	check(sim.garrison._sergeant > 0, "and the most practised leads")


func _gear() -> void:
	var sim := _castle(false)
	var at := Vector2i(sim.region.heart)
	for one: Array in [[&"tailor", -24, 0], [&"forge", -24, 14]]:
		check(sim.buildings.place(one[0], at + Vector2i(one[1], one[2]), 0) > 0, "%s stands" % one[0])
	sim.stockpile.add(&"wool", 40)
	sim.stockpile.add(&"iron", 40)
	_until(sim, 800, func() -> bool: return false)
	check(sim.gear.makers().size() == 2 and sim.gear.makers().all(func(b: Building) -> bool: return not b.arming), "no soldiers: nobody makes arms")
	GarrisonCommand.new(2).apply(sim)
	check(_until(sim, 1440 * 8, func() -> bool: return sim.garrison.soldiers.size() == 2 and sim.garrison.armed() == 2), "both get what they need (%d of %d, %s)" % [sim.garrison.armed(), sim.garrison.soldiers.size(), sim.gear.makers().map(func(b: Building) -> String: return "%s %s %s" % [b.def_id, b.output, b.arming])])


func _saved() -> void:
	var sim := _castle()
	GarrisonCommand.new(4).apply(sim)
	_until(sim, 1440 + 700, func() -> bool: return sim.garrison.posts.size() > 1)
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var other := _flat()
	other.from_dict(d)
	check(other.garrison.wanted == 4 and other.garrison.soldiers.keys() == sim.garrison.soldiers.keys(), "the same people after loading")
	check(other.garrison.posts.keys() == sim.garrison.posts.keys() and not other.garrison.posts.is_empty(), "at the same places")
	for i: int in 400:
		sim.step()
		other.step()
	check(other.garrison.to_dict() == sim.garrison.to_dict(), "and they go on in the same way")
