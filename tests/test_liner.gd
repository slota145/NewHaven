extends "res://tests/test_galleon.gd"
## The ship of the line: the biggest of all, two decks of guns that fire two by two, and an admiral beside whom everybody hurries.


func run() -> void:
	_kind = &"liner"
	_tip = 18.0
	_most = 55000
	var sim := _sim()
	sim.privilege_defs = defs.privileges
	var yard := _yard(sim)
	sim.stockpile.add_all({&"gold": 200, &"wool": 200} as Dictionary[StringName, int])
	sim.submit(OrderShipCommand.new(yard.id, "Lew z Chochlą", false, _kind))
	sim.step()
	check(yard.order != null and yard.order.kind == _kind, "ordered without a privilege")
	if yard.order == null:
		return
	_shape(yard)
	_galleon_life(sim, yard)
	_two_decks()
	_admiral()
	_weight()


func _two_decks() -> void:
	var look := ShipLook.of(_kind)
	var ports := look.gun_ports()
	check(ports.size() == 16 and look.painted_ports().size() == 8, "two rows of twelve ports, eight of each with guns")
	for i: int in Gunnery.TIER:
		check(ports[i + Gunnery.TIER].y > ports[i].y + 1.0 and is_equal_approx(ports[i + Gunnery.TIER].z, ports[i].z), "gun %d has one above it" % i)
		check(Gunnery.bang(i) == Gunnery.bang(i + Gunnery.TIER), "and they fire together")
	var shot := Cannonade.aim(Vector2.ZERO, 0.0, 1, PI * 0.5, 50.0)
	var low := Cannonade.mark(shot, 0, 16, 1)
	var high := Cannonade.mark(shot, Gunnery.TIER, 16, 1)
	check(is_equal_approx(high.x - low.x, Cannonade.UPPER) and absf(high.y - low.y) < 0.01, "the upper row falls a little farther")
	check(Cannonade.mark(shot, 0, 8, 1).distance_to(low) < 0.01, "no wider than the eight guns of a frigate")


func _admiral() -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"brig", _kind, &"brig"])
	p.theirs.assign([&"brig"])
	p.ravens = BattlePlan.Ravens.TARGETS
	var b := SeaBattle.trial(7, p, p.boats(defs.ships), Vector3.ZERO)
	check(b.pace(b.ships[0]) == SeaBattle.ADMIRAL and b.pace(b.ships[2]) == SeaBattle.ADMIRAL, "the others load quicker beside it")
	check(b.pace(b.ships[1]) == 1.0 and b.pace(b.ships[3]) == 1.0, "it does not itself, nor do the ravens")
	b.ships[1].struck = true
	check(b.pace(b.ships[0]) == 1.0, "only while it fights")


## A broadside of it against one of a galleon, at the same ship.
func _weight() -> void:
	var lost: Dictionary[StringName, int] = {}
	for kind: StringName in [_kind, &"galleon", &"frigate"]:
		var p := BattlePlan.new()
		p.ours.assign([kind])
		p.theirs.assign([&"carrack"])
		p.ravens = BattlePlan.Ravens.TARGETS
		var b := SeaBattle.trial(3, p, p.boats(defs.ships), Vector3.ZERO)
		b.ships[1].at = Vector2(45, 0)
		b.ships[1].yaw = 0.0
		var before := b.ships[1].strength
		b.fire(b.flagship(), 1, b.lead(b.flagship(), 1, b.ships[1]))
		for i: int in 300:
			b.step()
		lost[kind] = before - b.ships[1].strength
	check(lost[_kind] > lost[&"frigate"] * 1.5 and lost[_kind] > lost[&"galleon"] * 1.8, "nobody hits harder: %s" % lost)
	check(lost[_kind] < WarHull.of(&"brig").strength, "but not a brig at once")
