extends "res://tests/test_base.gd"
## How warships look: ports on the planks and not in the air, guns that run out and jump back, lids that open, and nothing
## too heavy. The people at the capstan stand around it.


func run() -> void:
	for kind: StringName in [&"schooner", &"brig", &"galleon", &"corvette", &"frigate", &"fluyt", &"carrack", &"liner"]:
		var look := ShipLook.of(kind)
		var def: ShipDef = load("res://data/ships/%s.tres" % kind)
		var ports := look.gun_ports()
		check(ports.size() * 2 == def.guns, "%s: a port for every gun (%d)" % [kind, ports.size() * 2])
		check(def.guns % (Gunnery.STAGES * 1) == 0 and def.arms_cost[&"cannon"] * Gunnery.STAGES == def.guns, "%s: as many guns are paid as it gets" % kind)
		var off := 0.0
		for p: Vector3 in ports + look.painted_ports():
			off = maxf(off, p.x - look.side(p.y, p.z))
		check(off < 0.35, "%s: ports lie on the hull (%.2f)" % [kind, off])
		for i: int in ports.size() - 1:
			check(ports[i + 1].y > ports[i].y + ShipGuns.SIZE * 2.0 + 0.3 or ports[i + 1].z - ports[i].z > ShipGuns.SIZE * 2.0 + 0.3, "%s: ports do not touch" % kind)
		check(kind == &"carrack" or look.war_hull().get_faces().size() == look.ready_parts()[0].get_faces().size(), "%s: only the paint is new" % kind)
		check(look.war_hull() == look.war_hull(), "and it is made once")
	for what: StringName in [&"frame", &"lid", &"barrel", &"streamer"]:
		check(ShipGuns.mesh(what).get_faces().size() / 3 < 700, "%s is light (%d)" % [what, ShipGuns.mesh(what).get_faces().size() / 3])
	var shut := ShipGuns.out_by(0.0, -99.0)
	var open := ShipGuns.out_by(1.0, -99.0)
	var out := ShipGuns.out_by(1.0, -0.1)
	check(shut < 0.0 and open > 0.2 and out > open and ShipGuns.out_by(1.0, 1.5) < open, "a gun behind its lid, at rest, run out, and back after the bang")
	check((ShipGuns.lid(0.0) * Vector3(0, -0.5, 0)).z < 0.1 and (ShipGuns.lid(1.0) * Vector3(0, -0.6, 0)).z > 0.4, "the lid opens outwards")
	for s: int in [-1, 1]:
		check((ShipGuns.place(Vector3(3, 1, 0), s) * Vector3(0, 0, 1)).x * s > 3.5, "guns look away from the ship")
	var places: Array[Vector2] = []
	for spot: int in 4:
		var j := BigYardWork.haul(spot, 0.7, true)
		check(j.does == &"capstan", "%d pushes a bar" % spot)
		places.append(j.at)
	for i: int in 4:
		check(places[i].distance_to(places[(i + 1) % 4]) > 1.0, "nobody stands in another")
	check(BigYardWork.haul(4, 0.7, true).does == &"wave", "others wave the ship in")
