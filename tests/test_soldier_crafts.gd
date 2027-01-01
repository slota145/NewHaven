extends "res://tests/test_engines.gd"
## Archers and gunners come from practice and nobody is locked out of anything; the veteran of the king comes by ship, lives
## in the keep without a family or a house, and whoever practises while they look on learns faster.

const D := Garrison.Does
const C := SoldierCrafts.Craft


func run() -> void:
	_bents()
	_guns()
	_archers()
	_veteran()
	_old_saves()


func _settled(people := 9, yard := true) -> Simulation:
	var sim := _castle()
	sim.stockpile.add(&"bread", 6000)
	check(sim.buildings.place(&"castle_keep", Vector2i(82, 66), 0) > 0, "a keep")
	if yard:
		check(sim.buildings.place(&"training_yard", Vector2i(100, 68), 0) > 0, "a yard")
	_until(sim, 2400, func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done))
	GarrisonCommand.new(people).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == people)
	check(sim.garrison.soldiers.size() == people, "they have come (%d)" % sim.garrison.soldiers.size())
	for s: Garrison.Soldier in sim.garrison.soldiers.values():
		s.gambeson = true
		s.arms = true
	return sim


func _bents() -> void:
	var all: Dictionary[int, Garrison.Soldier] = {}
	for i: int in 9:
		var s := Garrison.Soldier.new()
		s.bent = SoldierCrafts.bent_for(all)
		all[i] = s
	for craft: int in 3:
		check(all.values().filter(func(s: Garrison.Soldier) -> bool: return s.bent == craft).size() == 3, "three of each bent")
	var s := all[0]
	check(s.bent == C.ARCHER and not SoldierCrafts.learns(s, C.ARCHER, 1000), "nobody is a master without a coat and a spear")
	s.gambeson = true
	s.arms = true
	check(not SoldierCrafts.learns(s, C.GUNNER, 1000) and SoldierCrafts.learns(s, C.ARCHER, 1), "and everybody in their own craft")
	check(not SoldierCrafts.learns(s, C.ARCHER, 1000), "only once")


func _guns() -> void:
	var sim := _settled(6, false)
	var g := sim.garrison
	sim.engines.build(Vector2(85, 90.5), K.CANNON)
	var e: CastleEngine = sim.engines.list.values()[0]
	check(_until(sim, 3000, func() -> bool: return e.phase == CastleEngine.Phase.READY), "the gun is ready")
	check(_until(sim, 1440 * 3, func() -> bool: return g.tends(e.id)), "somebody comes with a rag")
	check(_until(sim, 300, func() -> bool: return e.tended >= 0) and e.tended == sim.calendar.day(sim.tick), "and it is clean")
	check(is_equal_approx(sim.engines.sureness(e), EngineSystem.skill(e) + SoldierCrafts.TENDED), "a clean gun hits more often")
	check(_until(sim, 1440 * 14, func() -> bool: return g.count_of(C.GUNNER) > 0), "drills make a gunner (%d of them)" % e.drills)
	var id: int = g.soldiers.keys().filter(func(i: int) -> bool: return g.soldiers[i].craft == C.GUNNER)[0]
	check(g.rank_of(sim.population.citizens[id]) in [4, 6], "with a title")
	check(g.with_gunner([id] as Array[int]) and not g.with_gunner([] as Array[int]), "the crew knows it")
	var crews := 0
	var with := 0
	for i: int in 6:
		if not _until(sim, 1440 * 2, func() -> bool: return e.work != null and e.work.start >= 0):
			break
		crews += 1
		with += 1 if g.with_gunner(e.work.crew) else 0
		_until(sim, 400, func() -> bool: return e.work == null)
	check(crews >= 4 and with * 2 >= crews, "the gunner is often there (%d of %d)" % [with, crews])
	_until(sim, 1440, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 9 * 60)
	if _until(sim, 1440 * 2, func() -> bool: return g.tends(e.id)) and sim.engines.call_drill(e.id):
		check(_until(sim, 400, func() -> bool: return e.work == null), "a drill does not wait for the rag")
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var other := _flat()
	other.from_dict(d)
	for i: int in 300:
		sim.step()
		other.step()
	check(other.garrison.to_dict() == g.to_dict() and other.engines.list[e.id].tended == e.tended, "saved and gone on with in the same way")


func _archers() -> void:
	var sim := _settled(6)
	var g := sim.garrison
	check(_until(sim, 1440 * 14, func() -> bool: return g.count_of(C.ARCHER) > 0), "the targets make an archer")
	print("first archer on day ", sim.calendar.day(sim.tick))
	check(_until(sim, 1440 * 6, func() -> bool: return g.posts.values().any(func(p: Garrison.Post) -> bool: return p.does == D.FLETCH and p.came >= 0)), "who makes arrows")
	check(g.posts.values().filter(func(p: Garrison.Post) -> bool: return p.does == D.FLETCH).size() <= 1, "one at a time")
	_until(sim, 1440 * 10, func() -> bool: return g.count_of(C.ARCHER) > 1)
	check(g.soldiers.values().all(func(s: Garrison.Soldier) -> bool: return s.craft != C.ARCHER or s.bent == C.ARCHER), "only those who lean to it")
	check(Garrison.title(5, true) == "łuczniczka" and Garrison.title(6, false).contains("kanonier"), "titles")


func _veteran() -> void:
	var sim := _settled(4)
	var g := sim.garrison
	var v := g.veteran
	check(v.why_not().contains("pomost"), "no veteran without a place for a ship: %s" % v.why_not())
	sim.roads.build(Vector2i(88, 108), Vector2i(104, 126), RoadSystem.Kind.QUAY_HIGH)
	check(sim.harbour.berth() != null, "a quay")
	sim.setup.free_building = false
	sim.stockpile.amounts[&"gold"] = 5
	check(v.why_not().contains("złota"), "it costs something")
	sim.stockpile.add(&"gold", 30)
	sim.stockpile.add(GearSystem.GAMBESON, 1)
	var gold := sim.stockpile.amount(&"gold")
	var homeless := sim.population.homeless().size()
	var people := sim.population.citizens.size()
	VeteranCommand.new().apply(sim)
	check(v.coming and sim.stockpile.amount(&"gold") == gold - KingsVeteran.COSTS[&"gold"] and v.here() == null, "paid, but nobody here yet")
	check(not v.invite() and sim.stockpile.amount(&"gold") == gold - KingsVeteran.COSTS[&"gold"], "only once")
	var half: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var other := _flat()
	other.from_dict(half)
	check(other.garrison.veteran.coming, "saved on the way")
	sim.harbour.welcome = false
	check(_until(sim, 1440 * 4, func() -> bool: return v.here() != null), "comes with a ship")
	var c := v.here()
	check(sim.harbour.ship != null and c.stage == Citizen.Stage.ELDER and c.household_id == 0, "an old one without a family")
	check(sim.population.citizens.size() == people + 1 and homeless == sim.population.homeless().size(), "who needs no house")
	check(g.has(c) and g.rank_of(c) == 7 and not g.soldiers.has(c.id), "of the castle, but no soldier")
	check(sim.workforce.unemployed() >= 0 and not sim.explorers._idle(c), "no free hand")
	var taught := 0
	var in_bed := 0
	var ate := 0
	var doubled := false
	for i: int in 1440 * 3:
		sim.step()
		var p: Garrison.Post = g.posts.get(c.id)
		if p and p.came >= 0:
			taught += 1 if p.does == D.TEACH else 0
			in_bed += 1 if p.does == D.ROYAL else 0
			ate += 1 if p.does == D.DINNER else 0
			for b: Building in sim.buildings.buildings.values():
				doubled = doubled or v.teaches(b.id)
	check(taught > 200 and doubled, "teaches by day (%d)" % taught)
	check(in_bed > 900, "and sleeps in the bed of the king (%d)" % in_bed)
	check(c.partner_id == 0 and c.household_id == 0 and c.workplace_id == 0, "stays who they are")
	check(v.settled, "knows the way")
	print("taught ", taught, " bed ", in_bed, " ate ", ate)
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	other = _flat()
	other.from_dict(d)
	for i: int in 200:
		sim.step()
		other.step()
	check(other.garrison.to_dict() == g.to_dict() and other.population.citizens[c.id].cell == c.cell, "saved with them")
	GarrisonCommand.new(0).apply(sim)
	_until(sim, 1440, func() -> bool: return g.soldiers.is_empty())
	_until(sim, 1440, func() -> bool: return false)
	check(v.here() != null and g.soldiers.is_empty(), "stays when the soldiers go home")
	for id: int in sim.buildings.buildings.keys():
		sim.buildings.demolish(id)
	_until(sim, 1440, func() -> bool: return false)
	check(v.here() != null, "and even without a castle")


func _old_saves() -> void:
	var sim := _settled(4, false)
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var g: Dictionary = d["garrison"]
	g.erase("veteran")
	g["soldiers"] = (g["soldiers"] as Array).map(func(a: Array) -> Array: return a.slice(0, 8))
	var other := _flat()
	other.from_dict(d)
	check(other.garrison.soldiers.size() == 4 and other.garrison.soldiers.values().all(func(s: Garrison.Soldier) -> bool: return s.bent >= 0 and s.craft == 0), "soldiers of before have a bent now")
	check(not other.garrison.veteran.coming and other.garrison.veteran.here() == null, "and may ask for a veteran")
	_until(other, 600, func() -> bool: return false)
