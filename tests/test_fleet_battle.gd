extends "res://tests/test_base.gd"
## All warships at once: who may come along, how many ravens come to look at them, and captains who do as they are told: in a
## line, at the enemy, or out of reach. Nobody shoots through a friend, and the governor changes ships rather than to give up.


func run() -> void:
	_who_comes()
	_line()
	_back()
	_attack()
	_friends()
	_changes_ships()
	_home()


func _boat(kind := &"brig", id := 1) -> Boat:
	var b := Boat.new()
	b.id = id
	b.kind = kind
	b.name = "Okręt %d" % id
	b.guns = WarHull.of(kind).guns * 2
	return b


func _fleet(n: int, commission := &"gingerbread", p_seed := 7) -> SeaBattle:
	var mates: Array[Boat] = []
	for i: int in n:
		mates.append(_boat(&"galleon" if i == 1 else &"brig", 11 + i))
	return SeaBattle.meeting(p_seed, _boat(), Vector3(100, 100, 0.4), defs.commissions[commission], mates)


func _who_comes() -> void:
	for id: StringName in defs.commissions:
		var c: CommissionDef = defs.commissions[id]
		check(Commissions.ships_of(c, 0) == c.ships and Commissions.gold_of(c, 0) == c.gold, "%s: alone as it is written" % id)
		var last := 0
		for n: int in 5:
			var ships := Commissions.ships_of(c, n)
			var once: Dictionary[String, bool] = {}
			for name: String in ships:
				once[name] = true
			check(once.size() == ships.size() and ships.size() >= last and ships.size() <= n + c.ships.size() + (1 if c.level == 3 else 0), "%s: %d with %d mates" % [id, ships.size(), n])
			last = ships.size()
		check(Commissions.gold_of(c, 4) > c.gold and last > c.ships.size(), "more of them, more gold")


static func _gap(a: BattleShip, b: BattleShip) -> float:
	return SeaBattle.between(a.at, a.yaw, a.hull.half_long, b.at, b.yaw, b.hull.half_long).length() - a.hull.half_width - b.hull.half_width


## The governor sails a big bend, everybody comes along behind.
func _line() -> void:
	var b := _fleet(4)
	check(b.orders == SeaBattle.Orders.FOLLOW and b.line().size() == 5 and b.ravens() == 4, "five of us, %d of them" % b.ravens())
	for s: BattleShip in b.ships:
		if s.team == BattleShip.Team.RAVENS:
			s.at += Vector2(6000, 0)  # nobody disturbs
	var at := b.flagship().at
	var yaw := 0.4
	var speed := 3.0
	var near := INF
	var worst := 0.0
	for i: int in 20 * 150:
		speed = move_toward(speed, 5.4, 0.05)
		var turning := 0.09 if i > 20 * 50 and i < 20 * 80 else 0.0
		yaw += turning * 0.05
		at += Vector2(sin(yaw), cos(yaw)) * speed * 0.05
		b.steer(at, yaw, speed, turning, 0.9)
		b.step()
		var line := b.line()
		for k: int in range(1, line.size()):
			near = minf(near, _gap(line[k], line[k - 1]))
			if i > 20 * 120:
				worst = maxf(worst, line[k].at.distance_to(line[k - 1].at))
	check(near > 3.0, "nobody touches the one before (%.1f m)" % near)
	check(worst < 70.0, "nobody is left behind (%.1f m)" % worst)


func _back() -> void:
	var b := _fleet(3)
	b.orders = SeaBattle.Orders.BACK
	var near := INF
	for i: int in 20 * 100:
		b.steer(b.flagship().at, 0.4, 0.0, 0.0, 0.0)
		b.step()
		b.events.clear()
		b.flagship().strength = 200
		if i > 20 * 45:
			for s: BattleShip in b.line().slice(1):
				near = minf(near, s.at.distance_to(b.nearest_enemy(s).at))
	check(near > Cannonade.FAR * 0.75, "out of reach (%.0f m)" % near)
	# (there are rocks to go round on this trip, so a ball or two reaches them)
	check(b.line().slice(1).all(func(s: BattleShip) -> bool: return s.health() > 0.75), "and nearly whole")


func _attack() -> void:
	var won := 0
	var near := INF
	for n: int in 3:
		var b := _fleet(3, &"two_ravens", n * 17 + 3)
		b.orders = SeaBattle.Orders.ATTACK
		var apart := 0
		while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 600:
			b.steer(b.flagship().at, 0.4, 0.0, 0.0, 0.0)  # the governor only watches
			b.step()
			b.events.clear()
			if b.steps % 20 == 0:
				var goals: Dictionary[int, bool] = {}
				for s: BattleShip in b.line().slice(1):
					goals[s.captain.target] = true
				apart = maxi(apart, goals.size())
				for x: BattleShip in b.ships:
					for y: BattleShip in b.ships:
						if x.id < y.id:
							near = minf(near, _gap(x, y))
		won += 1 if b.state == SeaBattle.State.WON else 0
		check(b.state != SeaBattle.State.FIGHT and apart >= 2, "it ends (%d s), not all at the same one (%d)" % [roundi(b.steps * SeaBattle.STEP_SECONDS), apart])
	check(near > 0.0, "no hull in another one (%.1f m)" % near)
	print("attack with a governor who only watches: %d of 3 won" % won)
	var ends: Array[int] = []
	for i: int in 2:
		var b := _fleet(2)
		b.orders = SeaBattle.Orders.ATTACK
		for k: int in 20 * 40:
			b.step()
		ends.append(hash(b.ships.map(func(s: BattleShip) -> Array: return [s.at, s.strength])))
	check(ends[0] == ends[1], "always the same way")


func _friends() -> void:
	var b := _fleet(1)
	var me := b.flagship()
	var mate := b.ships[1]
	me.yaw = 0.0
	mate.yaw = 0.0
	mate.speed = 0.0
	mate.at = me.at + Vector2(30, 0)
	var shot := Cannonade.aim(me.at, 0.0, 1, PI * 0.5, 60.0)
	check(b.friend_in_way(me, 1, shot), "not through a friend")
	check(not b.friend_in_way(me, -1, Cannonade.aim(me.at, 0.0, -1, -PI * 0.5, 60.0)), "the other side may")
	mate.at = me.at + Vector2(75, 0)
	check(not b.friend_in_way(me, 1, Cannonade.aim(me.at, 0.0, 1, PI * 0.5, 40.0)), "nor is one beyond the balls")


func _changes_ships() -> void:
	var b := _fleet(2)
	check(not b.take_over(), "not as long as it fights")
	b._weaken(b.flagship(), 9999)
	check(b.state == SeaBattle.State.FIGHT, "the others go on")
	b.ships[1].strength -= 30
	check(b.take_over() and b.flag == 3 and b.flagship().captain == null and b.line().size() == 2 and b.line()[0].id == 3, "on board of the best one")
	for i: int in 200:
		b.step()
	b._weaken(b.ships[1], 9999)
	check(b.state == SeaBattle.State.FIGHT, "still one")
	b._weaken(b.flagship(), 9999)
	check(b.state == SeaBattle.State.LOST and not b.take_over(), "now it is over")


## Who may come, and what they bring home.
func _home() -> void:
	var sim := Simulation.new(defs.balance, GameSetup.new(), defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships, {}, defs.commissions)
	for i: int in 5:
		var boat := _boat(&"brig", i + 1)
		boat.powder = 2
		boat.phase = Boat.Phase.MOORED
		boat.add_key(0, Vector2(20.0 + i * 12, 20.0), 0.0)
		sim.fleet.boats[boat.id] = boat
	sim.fleet.boats[1].phase = Boat.Phase.HELM
	sim.governor.helm.aboard = 1
	sim.fleet.boats[2].holes[0] = [Vector3(0, 1.5, 0.6)] as Array[Vector3]
	sim.fleet.boats[4].powder = 0
	sim.fleet.boats[5].phase = Boat.Phase.AWAY
	check(sim.gunnery.mates().map(func(b: Boat) -> int: return b.id) == [3, 2], "at a pier and with powder, the whole one first")
	var easy := sim.commissions.list[2]
	var hurt: Dictionary[int, Array] = {3: [[Vector3(1, 1.5, 0.6)] as Array[Vector3], [] as Array[Vector3], 2, true]}
	sim.submit(GovernorBattlesCommand.new(SeaBattle.State.WON, easy, [[] as Array[Vector3], [] as Array[Vector3], 0, false], hurt))
	sim.apply_commands()
	var other: Boat = sim.fleet.boats[3]
	check(other.holes[0].size() == 1 and other.torn == 2 and other.mast_down and other.powder == 1 and other.phase == Boat.Phase.MOORED, "the other one is home with its holes")
	check(sim.fleet.boats[2].powder == 2, "who stayed at home has all its powder")
	check(sim.governor.helm.hold.get(&"gold", 0) == Commissions.gold_of(defs.commissions[easy], 1), "gold for a bigger battle")
