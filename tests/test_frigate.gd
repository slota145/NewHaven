extends "res://tests/test_galleon.gd"
## The frigate, the corvette and the fluyt: all from the big yard and without a privilege, at home at a quay as the galleon is; the first is fast,
## the second turns quicker than anybody, the third is slow, fat and carries a lot for little money.


func run() -> void:
	for kind: StringName in [&"frigate", &"corvette", &"fluyt"] as Array[StringName]:
		_kind = kind
		_tip = 16.3 if kind == &"frigate" else 12.3 if kind == &"corvette" else 13.4
		var sim := _sim()
		sim.privilege_defs = defs.privileges
		var yard := _yard(sim)
		sim.stockpile.add_all({&"gold": 200, &"wool": 200} as Dictionary[StringName, int])
		sim.submit(OrderShipCommand.new(yard.id, "Chyża Królowa", false, kind))
		sim.step()
		check(yard.order != null and yard.order.kind == kind, "%s: ordered without a privilege" % kind)
		if yard.order == null:
			continue
		_shape(yard)
		_galleon_life(sim, yard)
	_circles()
	_differ()
	_fat_one()
	_nobody_silent()


## Seconds for half a turn under full sail: in a battle, and with the governor at the helm in the bay.
func _circles() -> void:
	var took: Dictionary[StringName, Vector2] = {}
	for kind: StringName in [&"schooner", &"brig", &"galleon", &"frigate", &"corvette", &"fluyt"]:
		var boat := Boat.new()
		boat.kind = kind
		boat.name = "Piruet"
		boat.guns = (defs.ships[kind] as ShipDef).guns
		var b := SeaBattle.meeting(4, boat, Vector3(100, 100, 0.0))
		var s := b.flagship()
		s.order = 1.0
		s.sail = 1.0
		s.speed = 5.0
		s.rudder = 1.0
		var turned := 0.0
		var last := s.yaw
		var n := 0
		while turned < PI and n < 4000:
			b._sail(s)
			turned += absf(wrapf(s.yaw - last, -PI, PI))
			last = s.yaw
			n += 1
		var def: ShipDef = defs.ships[kind]
		var h := Helm.new()
		h.water = func(_p: Vector2) -> bool: return true
		h.half_long = def.half_long
		h.half_width = def.half_width
		h.quick = def.speed
		h.nimble = def.nimble
		h.start(Vector3.ZERO)
		h.speed = 5.0
		h.sail = 1.0
		var t := 0.0
		turned = 0.0
		last = h.yaw
		while turned < PI and t < 60.0:
			h.step(1.0, 1.0, 0.05)
			turned += absf(wrapf(h.yaw - last, -PI, PI))
			last = h.yaw
			t += 0.05
		took[kind] = Vector2(n * SeaBattle.STEP_SECONDS, t)
	for kind: StringName in took:
		if kind != &"corvette":
			check(took[&"corvette"].x < took[kind].x * 0.95 and took[&"corvette"].y < took[kind].y * 0.95, "the corvette turns before the %s: %s, %s s" % [kind, took[&"corvette"], took[kind]])
	check(took[&"frigate"].x < took[&"galleon"].x, "and the frigate before the galleon (%s, %s)" % [took[&"frigate"], took[&"galleon"]])


func _differ() -> void:
	var f := WarHull.of(&"frigate")
	var c := WarHull.of(&"corvette")
	check(c.half_long < f.half_long - 2.0 and c.rail < f.rail and c.strength < f.strength and c.guns < f.guns, "the corvette is shorter, lower and lighter")
	check(f.quick >= WarHull.of(&"brig").quick and f.quick > WarHull.of(&"galleon").quick, "the frigate is a hunter")
	for kind: StringName in [&"frigate", &"corvette", &"fluyt"]:
		check(is_equal_approx(WarHull.of(kind).nimble, (defs.ships[kind] as ShipDef).nimble), "%s: the same helm in the bay and in a battle" % kind)
		var rig := ShipLook.of(kind).rig()
		root.add_child(rig)
		rig.setup(ShaderMaterial.new(), 0.0)
		for k: float in [0.0, 0.5, 1.0]:
			rig.pose(k, 0.2)
		check(rig.find_children("*", "MeshInstance3D", true, false).size() > 15, "%s: it has its sails" % kind)
		rig.queue_free()


## The fluyt: like a pear from the front, much room for little wood, and in no hurry.
func _fat_one() -> void:
	var look := ShipLook.of(&"fluyt")
	check(look.half_width(0.3, 0.0) > 3.3 and look.half_width(2.3, 0.0) < 2.5, "wide at the water, narrow on deck: %.2f, %.2f" % [look.half_width(0.3, 0.0), look.half_width(2.3, 0.0)])
	check(look.chimney != Vector3.INF and look.gun_ports().size() + look.painted_ports().size() == 6, "soup on the stove, six ports on each side")
	var f: ShipDef = defs.ships[&"fluyt"]
	for other: ShipDef in defs.ships.values():
		if other == f or other.hold == 0 or other.prize:
			continue
		var wood := func(d: ShipDef) -> float: return float(int(d.stage_cost.get(&"wood", 0)) + 2 * int(d.stage_cost.get(&"planks", 0)))
		check(other.speed > f.speed, "%s is quicker" % other.display_name)
		if other.big:
			check(f.hold / float(wood.call(f)) > other.hold / float(wood.call(other)), "more room for the same wood than %s" % other.display_name)


## A quick ship sails round a big one: its guns have to answer all the same.
func _nobody_silent() -> void:
	for kind: StringName in [&"galleon", &"frigate"]:
		var p := BattlePlan.new()
		p.ours.assign([&"schooner"])
		p.theirs.assign([kind])
		var b := SeaBattle.trial(98, p, p.boats(defs.ships), Vector3.ZERO)
		var me := b.flagship()
		me.captain = Captain.new()
		var fired := {}
		while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 120:
			b.step()
			b.events.clear()
			for ball: SeaBattle.Ball in b.balls:
				if ball.from_ship != me.id:
					fired[ball] = true
		check(fired.size() >= 16, "the raven %s answers the schooner that circles it (%d balls)" % [kind, fired.size()])
