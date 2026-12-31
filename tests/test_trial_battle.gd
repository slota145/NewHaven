extends "res://tests/test_base.gd"
## The trial battle: two fleets of any kinds, or only ours, and nothing that stays afterwards.


func run() -> void:
	var defs: Dictionary[StringName, ShipDef] = {}
	for file: String in DirAccess.get_files_at("res://data/ships"):
		var def := load("res://data/ships/" + file.trim_suffix(".remap")) as ShipDef
		defs[def.id] = def
	var kinds := BattlePlan.kinds(defs)
	check(kinds.size() >= 4 and &"brig" in kinds and &"cog" not in kinds and &"cutter" not in kinds, "everything with guns (%s)" % str(kinds))
	_plans(defs, kinds)
	_alone(defs, kinds)
	for kind: StringName in kinds:
		_against(defs, kind)


func _plans(defs: Dictionary[StringName, ShipDef], kinds: Array[StringName]) -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"brig", &"brig", &"galleon"])
	p.theirs.clear()
	p.ravens = BattlePlan.Ravens.HARD
	var q := BattlePlan.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())), defs)
	check(q.ours == p.ours and q.theirs.is_empty() and q.ravens == p.ravens, "the same plan next time")
	var strange := BattlePlan.from_dict({"ours": ["balloon", 7], "theirs": ["brig", "submarine"], "ravens": 99}, defs)
	check(strange.ours.size() == 1 and strange.ours[0] in kinds and str(strange.theirs) == str([&"brig"]) and strange.ravens == BattlePlan.Ravens.HARD, "nonsense is left out")
	var boats := p.boats(defs)
	check(boats[0].name != boats[1].name and boats[2].guns == defs[&"galleon"].guns, "names of their own and all guns")


## Nobody else: it never ends, and the others keep the governor company.
func _alone(defs: Dictionary[StringName, ShipDef], kinds: Array[StringName]) -> void:
	var p := BattlePlan.new()
	p.ours.assign(kinds)
	p.theirs.clear()
	var b := SeaBattle.trial(3, p, p.boats(defs), Vector3(100, 200, 0.4))
	check(b.ravens() == 0 and b.nearest_enemy(b.flagship()) == null, "an empty sea")
	var at := b.flagship().at
	var near := INF
	for i: int in 20 * 120:
		at += Vector2(sin(0.4), cos(0.4)) * 3.0 * SeaBattle.STEP_SECONDS
		b.steer(at, 0.4, 3.0, 0.0, 0.6)
		b.step()
		b.events.clear()
		for s: BattleShip in b.line().slice(1):
			near = minf(near, s.at.distance_to(at))
	var far := 0.0
	for s: BattleShip in b.line():
		far = maxf(far, s.at.distance_to(at))
	check(b.state == SeaBattle.State.FIGHT and far < 45.0 * b.line().size() and near > 5.0, "together (%.0f m at most)" % far)


## A raven of every kind: targets do nothing at all, the others fight and can be beaten.
func _against(defs: Dictionary[StringName, ShipDef], kind: StringName) -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"brig", &"brig"])
	p.theirs.assign([kind])
	p.ravens = BattlePlan.Ravens.TARGETS
	var b := SeaBattle.trial(5, p, p.boats(defs), Vector3.ZERO)
	var them: BattleShip = b.ships.back()
	check(them.boat.corsair and them.boat.kind == kind and them.captain == null and them.strength == them.hull.strength, "a %s of the ravens" % kind)
	p.ravens = BattlePlan.Ravens.HARD
	var ended := 0
	var fired := false
	for number: int in 3:
		b = SeaBattle.trial(number * 77 + 5, p, p.boats(defs), Vector3.ZERO)
		b.orders = SeaBattle.Orders.ATTACK
		while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 600:
			b.steer(b.flagship().at, 0.0, 0.0, 0.0, 0.0)
			b.step()
			b.events.clear()
			fired = fired or b.balls.any(func(ball: SeaBattle.Ball) -> bool: return b.ship(ball.from_ship).team == BattleShip.Team.RAVENS)
		ended += 0 if b.state == SeaBattle.State.FIGHT else 1
	check(fired and ended == 3, "it fires, and it ends (%s)" % kind)
