class_name Chatter
extends RefCounted
## Finds what somebody would say now: looks at what they do and at the settlement, then takes a line that has not been
## heard for the longest time. Only reads the simulation and has its own random numbers.

## A line comes back after so many others or so many seconds, words to the player after so many bubbles.
const MEMORY := 45
const FORGET := 300.0
const FOURTH_GAP := 40
## How long (s) people still talk about news.
const NEWS_SECONDS := 45.0
const NEWS: Dictionary[String, StringName] = {"built": &"built", "born_girl": &"born", "born_boy": &"born", "couple": &"couple",
		"trade_left": &"trade_left", "trade_back": &"trade_back", "mail_back": &"mail_back", "ferry_here": &"ferry", "ferry_back": &"ferry", "movers_came": &"movers_came", "guest_moored": &"guest", "first_glass": &"new_glass"}

var random := RandomNumberGenerator.new()
## Lines said (for the gap before the next word to the player).
var said := 0
## The player walks among the people: nobody wonders about the finger from the sky. And whether it is a lady.
var among := false
var lady := false
var _sim: Simulation
var _recent: Array[String] = []
var _when: Dictionary[String, float] = {}
var _time := 0.0
var _since_fourth := 20
var _news := &""
var _news_left := 0.0


func _init(sim: Simulation) -> void:
	_sim = sim
	random.randomize()


func pass_time(seconds: float) -> void:
	_news_left = maxf(_news_left - seconds, 0.0)
	_time += seconds
	while not _recent.is_empty() and _time - _when[_recent[0]] > FORGET:
		_when.erase(_recent.pop_front())


## Something happened that people will talk about; true if so.
func hear_news(entry: Dictionary) -> bool:
	var what := String(entry.get("k", ""))
	if not NEWS.has(what):
		return false
	_news = NEWS[what]
	_news_left = NEWS_SECONDS
	return true


## The situations somebody is in, each with its weight.
func situations(c: Citizen) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	var now := _sim.tick
	var child := c.stage == Citizen.Stage.CHILD
	var minute := _sim.calendar.minute_of_day(now)
	if c.act == Citizen.Act.HOME and c.walk == null and (minute >= 21 * 60 + 30 or minute < 5 * 60):
		out[&"asleep"] = 1.0
		return out
	if child and c.age_days(now) < 1.0:
		out[&"baby"] = 1.0
		return out
	var home: Household = _sim.population.households.get(c.household_id)
	if c.errand == BlackPowder.GOOD and c.errand_n > 0 or c.basket_good == BlackPowder.GOOD and c.basket > 0:
		out[&"powder_haul"] = 12.0
		return out
	var haul: Haul = _sim.logistics.hauls.get(c.id)
	if haul and haul.loaded and haul.good == Battery.GUN:
		out[&"cannon_haul"] = 14.0
		return out
	if _sim.feast.show_since() >= 0 and _sim.feast.is_here(c):
		out[&"fireworks"] = 9.0
		return out
	if _sim.powder.is_sooty(c):
		out[&"sooty"] = 14.0
	if _sim.feast.is_here(c) or c.act == Citizen.Act.FEAST:
		out[&"feast"] = 6.0
		if c.stage != Citizen.Stage.CHILD and not _sim.feast.drinks().is_empty():
			out[&"feast_drinks"] = 4.0
		if child:
			out[&"child"] = 1.0
		return out
	if c.act == Citizen.Act.TAVERN and c.walk == null:
		var inn := _sim.tavern.is_inn(_sim.tavern.house_of(c))
		out[&"tavern_guest" if not inn else &"inn_child" if child else &"inn_guest"] = 6.0
		return out
	if c.act == Citizen.Act.BATH:
		var place: int = _sim.bath.guests[c.id][1] if _sim.bath.guests.has(c.id) else 0
		if c.walk:
			out[&"to_bath"] = 6.0
		elif child:
			out[&"bath_child"] = 6.0
		elif place == BathLife.TOE:
			out[&"bath_toe"] = 6.0
		elif place == BathLife.ASLEEP:
			out[&"bath_asleep"] = 6.0
		else:
			out[&"bath_guest"] = 6.0
		return out
	if c.act == Citizen.Act.SHOP:
		out[&"market_home" if c.errand_n else &"market_child" if child else &"market_guest"] = 6.0
		return out
	if c.act == Citizen.Act.WELCOME:
		out[&"welcome"] = 6.0
		return out
	if c.act == Citizen.Act.PATROL:
		out[&"patrol_night" if _sim.watch.is_night() else &"patrol_day"] = 8.0
		return out
	if c.act == Citizen.Act.SCOUT:
		var party := _sim.explorers.party_of(c)
		out[&"mover" if party and party.settles() else &"scout_home" if party and party.stage == Expedition.Stage.HOME else &"scout"] = 6.0
		return out
	if c.act == Citizen.Act.WORK:
		var yard: Building = _sim.buildings.buildings.get(c.building_id)
		if yard and yard.order and yard.order.refits():
			out[&"warship"] = 6.0
	if c.act == Citizen.Act.LAMPS:
		out[&"lamplighter"] = 6.0
		return out
	if c.act == Citizen.Act.MEND:
		out[&"mending"] = 6.0
		return out
	if c.act == Citizen.Act.BEACH:
		out[&"amber_home" if c.basket and c.walk else &"amber_seek"] = 14.0
		return out
	if c.act == Citizen.Act.FOREST and _sim.forestry.jobs.has(c.id):
		out[&"bring_wood" if c.wood else &"fells_for_us" if _sim.forestry.jobs[c.id].kind == Forestry.Kind.FELL else &"plants_tree"] = 12.0
		return out
	if c.act == Citizen.Act.ENGINE and _sim.engines.jobs.has(c.id):
		var e: CastleEngine = _sim.engines.list.get(_sim.engines.jobs[c.id].engine)
		var busy := e != null and e.work != null and _sim.engines.jobs[c.id].came >= 0
		out[&"engine_way" if not busy else &"engine_builds" if not e.work.drill else &"engine_dry" if e.work.dry else &"engine_drill"] = 12.0
		return out
	if c.act == Citizen.Act.DIG and _sim.moats.jobs.has(c.id):
		var kind := _sim.moats.jobs[c.id].kind
		out[&"digs" if kind == MoatSystem.Kind.DIG else &"fills_in" if kind == MoatSystem.Kind.FILL else &"stakes"] = 12.0
		return out
	if c.act == Citizen.Act.PARK and c.walk == null:
		out[&"park_child" if child else &"park_bench" if _sim.park.seat_of(c) >= 0 else &"park"] = 9.0
	if _sim.weather.stormy() and c.outside():
		out[&"storm"] = 9.0
	elif _sim.weather.raining():
		out[&"rain_child" if child else &"rain" if c.outside() else &"rain_home"] = 7.0
	elif _sim.weather.wet_at(now) > 0.4:
		out[&"after_rain"] = 1.5
	if home and home.hungry_days > 0:
		out[&"hungry"] = 5.0
	if c.act == Citizen.Act.WATCH:
		if c.building_id:
			var where: Building = _sim.buildings.buildings.get(c.building_id)
			if where and where.def_id == Garrison.KEEP:
				out[&"drill_show" if minute < 17 * 60 else &"relief_show"] = 8.0
				return out
			out[&"watch_show" if where and (_sim.building_defs[where.def_id] as BuildingDef).watch else &"launch"] = 8.0
			return out
		out[&"harbour"] = 3.0
	if _sim.harbour.moored():
		out[&"ship_here"] = 5.0 if c.act == Citizen.Act.WATCH else 0.7
	elif _sim.harbour.sight() and _sim.harbour.ship.phase == Ship.Phase.ARRIVING:
		out[&"ship_sighted"] = 8.0 if c.act == Citizen.Act.WATCH else 1.0
	if _sim.feast.soon() and minute >= 6 * 60 and minute < 20 * 60:
		out[&"feast_soon"] = 2.0
	if _news_left > 0.0:
		out[_news] = 4.0
	var season := _sim.calendar.season(now)
	out[[&"spring", &"summer", &"autumn", &"winter"][season]] = 0.8
	if minute >= 5 * 60 and minute < 8 * 60:
		out[&"morning"] = 1.0
	elif minute >= 18 * 60:
		out[&"evening"] = 1.2
	if child:
		out[&"child"] = 6.0
		return out
	if _sim.logistics.hauls.has(c.id) and _sim.logistics.hauls[c.id].loaded and not _sim.logistics.carts.has(c.id):
		out[&"carry"] = 4.0
	if c.act == Citizen.Act.SHOES:
		out[&"to_shoes" if c.walk else &"new_shoes"] = 9.0
	elif _sim.shoes.wants(c):
		out[&"no_shoes"] = 0.9
	elif c.shoes_until - now > (_sim.balance.shoe_days - 5) * GameCalendar.MINUTES_PER_DAY:
		out[&"new_shoes"] = 0.8
	if c.act == Citizen.Act.COAT:
		out[&"to_coat" if c.walk else &"new_coat"] = 9.0
	elif c.act == Citizen.Act.WARM and c.walk == null:
		out[&"at_fire"] = 9.0
	elif _sim.coats.cold(c):
		out[&"cold"] = 3.0
	elif _sim.coats.winter() and _sim.coats.wears(c):
		out[&"new_coat"] = 0.7
	if _sim.tavern.rested(c) and minute >= 5 * 60 and minute < 20 * 60:
		out[&"fresh" if _sim.comforts.fresh(c) else &"rested"] = 3.0
	if minute >= 5 * 60 and minute < 11 * 60 and _sim.watch.slept_well(c):
		out[&"slept_calm"] = 3.0
	if c.act == Citizen.Act.CATCH and c.fish:
		out[&"bring_fish"] = 6.0
	if c.wood:
		out[&"bring_wood"] = 5.0
	if c.act == Citizen.Act.STROLL:
		out[&"stroll"] = 2.5
	elif c.act == Citizen.Act.BREAK:
		out[&"break"] = 3.0
	elif c.act == Citizen.Act.REST and c.walk == null:
		out[&"bench"] = 8.0
	elif c.act == Citizen.Act.TEND and c.walk == null:
		out[&"home_garden"] = 8.0
	if c.stage == Citizen.Stage.ELDER:
		out[&"elder"] = 5.0
	if _bear_was_here():
		out[&"bear_talk"] = 0.8
	_about_work(c, out)
	if home:
		if home.dwelling_id == 0:
			out[&"no_home"] = 2.0
		elif _sim.population.home_of(c).def_id == &"town_house":
			out[&"town_house"] = 1.6
		if c.partner_id:
			out[&"partner"] = 0.8
		if not _child_of(home).is_empty() and c.id in [home.man_id, home.woman_id]:
			out[&"parent"] = 1.2
	if _sim.food.days_left() < 2.0:
		out[&"food_low"] = 1.5
	var people := _sim.population.citizens.size()
	if people < 25:
		out[&"small"] = 0.6
	elif people > 90:
		out[&"big"] = 0.8
	return out


## A pot of honey went missing not long ago.
func _bear_was_here() -> bool:
	return _sim.bear.last_pot >= 0 and _sim.tick - _sim.bear.last_pot < GameCalendar.MINUTES_PER_DAY


## In the castle: what they do there, and what they think of their bucket.
func _about_castle(c: Citizen, out: Dictionary[StringName, float]) -> bool:
	var p: Garrison.Post = _sim.garrison.posts.get(c.id)
	if p and p.came >= 0 and p.does != Garrison.Does.ENLIST:
		out[StringName("castle_" + String(Garrison.Does.keys()[p.does]).to_lower())] = 14.0
	if not _sim.garrison.has(c):
		return false
	out[&"castle_sergeant" if _sim.garrison.is_sergeant(c) else &"castle_soldier" if _sim.garrison.rank_of(c) == 3 else ([&"castle_archer", &"castle_gunner", &"castle_veteran"] as Array[StringName])[_sim.garrison.rank_of(c) - 5] if _sim.garrison.rank_of(c) > 4 else &"castle_recruit"] = 5.0
	return true


func _about_work(c: Citizen, out: Dictionary[StringName, float]) -> void:
	if _about_castle(c, out):
		return
	var work: Building = _sim.buildings.buildings.get(c.workplace_id) if c.workplace_id else null
	if work == null:
		if c.stage == Citizen.Stage.ADULT:
			out[&"no_trade"] = 1.5
		return
	var def: BuildingDef = _sim.building_defs[work.def_id]
	if def.sown() and not def.garden and not def.perennial() and _sim.farming.busy(work, def) and _sim.farming.stage(work, def) >= Farming.Stage.MOW:
		out[&"harvest"] = 5.0
	if work.def_id == &"apiary" and _bear_was_here():
		out[&"bear_keeper"] = 6.0
	if SpeechLines.LINES.has(work.def_id):
		out[work.def_id] = 5.0 if c.act != Citizen.Act.STROLL else 2.0
	var blast := _sim.powder.since(work)
	if blast >= 0 and c.act == Citizen.Act.WORK:
		out[&"blast" if blast < BlackPowder.BANG else &"after_blast"] = 16.0
	var salute := _sim.battery.since(work)
	if salute >= 0 and c.act == Citizen.Act.WORK:
		out[&"salute" if salute < Battery.bang(Battery.guns(work) - 1) else &"after_salute"] = 16.0
	if _sim.watch.is_sergeant(c) and c.act == Citizen.Act.WORK:
		out[&"sergeant"] = 7.0
	if c.basket_good == Truffles.LEASH and _sim.truffles.outings.has(c.id):
		out[&"truffle_eaten" if _sim.truffles.outings[c.id].last == 0 else &"truffle_walk"] = 14.0
	var visit: HorseShoes.Visit = _sim.horse_shoes.visits.get(c.id)
	if visit:
		var eaten := visit.hat and (visit.shod or visit.since >= 0 and _sim.tick - visit.since > HorseShoes.WORK * 0.6)
		out[&"hat_eaten" if eaten else &"leading_horse"] = 14.0
	if _sim.horse_teams.led.has(c.id):
		out[&"new_horse"] = 14.0
	if _sim.horse_shoes.job_of(c.id):
		out[&"shoeing"] = 14.0
	if _sim.tool_kits.sharp(work.id):
		out[&"new_tools"] = 1.5
	if work.def_id == &"net_house":
		var boat := _sim.fleet.fishing.boat_of(work.id)
		if boat and boat.name != "":
			out[&"boat_name"] = 2.5
	match work.status as ProductionSystem.Status:
		ProductionSystem.Status.WOOD_KEPT:
			out[&"wood_kept"] = 4.0
		ProductionSystem.Status.NO_INPUT:
			out[&"no_input"] = 4.0
		ProductionSystem.Status.NO_TREES:
			out[&"no_trees"] = 5.0
		ProductionSystem.Status.OUTPUT_FULL:
			out[&"output_full"] = 4.0
		ProductionSystem.Status.WINTERING:
			out[&"bees_sleep"] = 6.0
		ProductionSystem.Status.NO_GAME:
			out[&"no_game"] = 4.0
		ProductionSystem.Status.PAUSED:
			out[&"closed"] = 4.0


## What somebody says now ("" = nothing new to say). Tapped again and again they notice it.
func line(c: Citizen, pokes := 0) -> String:
	var all := situations(c)
	var awake := not all.has(&"asleep") and not all.has(&"baby")
	if awake and pokes >= 3 and pokes % 2 == 1 and not among:
		return _say(c, _fresh(&"poked", true))
	if awake and c.stage != Citizen.Stage.CHILD and pokes == 0 and not among and _since_fourth >= FOURTH_GAP and random.randf() < 0.25:
		var special := _fresh(&"fourth")
		if special != "":
			_since_fourth = 0
			return _say(c, special)
	while not all.is_empty():
		var tag := _draw(all)
		var found := _fresh(tag, pokes > 0 or not awake)
		if found != "":
			return _say(c, found)
		all.erase(tag)
	return ""


## What two people say to each other ([] = nothing new): the first line, the answer.
func talk(a: Citizen, b: Citizen) -> Array[String]:
	var tags: Dictionary[StringName, float] = {&"any": 2.0}
	if a.stage == Citizen.Stage.CHILD or b.stage == Citizen.Stage.CHILD:
		tags = {&"children": 1.0}
	elif a.act == Citizen.Act.BATH:
		tags = {&"bath": 1.0}
	else:
		if a.act == Citizen.Act.WATCH:
			tags[&"harbour"] = 3.0
		if a.stage == Citizen.Stage.ELDER and b.stage == Citizen.Stage.ELDER:
			tags[&"elder"] = 5.0
		if _sim.weather.raining():
			tags[&"rain"] = 5.0
		var season := _sim.calendar.season(_sim.tick)
		if season == 3:
			tags[&"winter"] = 1.5
		elif season == 1:
			tags[&"summer"] = 1.0
		if _sim.food.hungry_families() > 0:
			tags[&"hungry"] = 1.5
	while not tags.is_empty():
		var tag := _draw(tags)
		var free: Array[Array] = []
		for pair: Array in SpeechLines.TALKS[tag]:
			if not _recent.has(String(pair[0])):
				free.append(pair)
		if not free.is_empty():
			var pair := free[random.randi() % free.size()]
			var out: Array[String] = [_say(a, String(pair[0])), _say(b, String(pair[1]))]
			return out
		tags.erase(tag)
	return []


func _draw(weights: Dictionary[StringName, float]) -> StringName:
	var sum := 0.0
	for tag: StringName in weights:
		sum += weights[tag]
	var at := random.randf() * sum
	for tag: StringName in weights:
		at -= weights[tag]
		if at <= 0.0:
			return tag
	return weights.keys()[-1]


## A line of this situation nobody has said lately; "" when there is none (or the oldest one, when they must answer).
func _fresh(tag: StringName, must := false) -> String:
	var free: Array[String] = []
	var oldest := ""
	var age := 1 << 30
	for one: String in SpeechLines.LINES[tag]:
		var at := _recent.find(one)
		if at < 0:
			free.append(one)
		elif at < age:
			age = at
			oldest = one
	if not free.is_empty():
		return free[random.randi() % free.size()]
	return oldest if must else ""


func _say(c: Citizen, text: String) -> String:
	_recent.erase(text)
	_recent.append(text)
	_when[text] = _time
	if _recent.size() > MEMORY:
		_when.erase(_recent.pop_front())
	said += 1
	_since_fourth += 1
	return SpeechLines.spoken(text, c.female, _names(c))


## What somebody says to the governor who comes along (or waves): "" = nothing new.
func hail(c: Citizen, waved := false, about := &"") -> String:
	if not c.outside() or situations(c).has(&"asleep") or situations(c).has(&"baby"):
		return ""
	var tags: Dictionary[StringName, float] = {&"hail": 3.0}
	if about != &"":
		tags = {about: 1.0}
	elif c.stage == Citizen.Stage.CHILD:
		tags = {&"hail_child": 1.0}
	elif waved:
		tags = {&"hail_wave": 1.0}
	else:
		if c.act == Citizen.Act.WATCH or c.act == Citizen.Act.UNLOAD or c.act == Citizen.Act.LOAD:
			tags[&"hail_harbour"] = 3.0
		if _sim.weather.raining():
			tags[&"hail_rain"] = 3.0
		if _sim.calendar.season(_sim.tick) == 3:
			tags[&"hail_winter"] = 1.5
	while not tags.is_empty():
		var tag := _draw(tags)
		var found := _fresh(tag)
		if found != "":
			return _say(c, found)
		tags.erase(tag)
	return ""


func _names(c: Citizen) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {"osada": _sim.setup.settlement_name, "rodzina": c.family_name}
	out["gub"] = "pani gubernator" if lady else "gubernatorze"
	out["Gub"] = "Pani gubernator" if lady else "Gubernatorze"
	# not called by the title, but spoken of
	out["kto"] = "pani gubernator" if lady else "gubernator"
	out["Kto"] = "Pani gubernator" if lady else "Gubernator"
	out["pan"] = "pani" if lady else "pan"
	out["pana"] = "panią" if lady else "pana"
	out["panu"] = "pani" if lady else "panu"
	if _sim.harbour.ship:
		out["statek"] = _sim.harbour.ship.name
	var boat := _sim.fleet.fishing.boat_of(c.workplace_id) if c.workplace_id else null
	if boat:
		out["kuter"] = boat.name
	var other: Citizen = _sim.population.citizens.get(c.partner_id)
	if other:
		out["maz_zona"] = other.given_name
	var home: Household = _sim.population.households.get(c.household_id)
	if home:
		out["dziecko"] = _child_of(home)
	return out


## A small child of the family.
func _child_of(home: Household) -> String:
	for id: int in home.children:
		var child: Citizen = _sim.population.citizens.get(id)
		if child and child.stage == Citizen.Stage.CHILD:
			return child.given_name
	return ""


## "Zuzanna Kos, piekarka": shown when somebody is tapped.
func title(c: Citizen) -> String:
	var what := ""
	var work: Building = _sim.buildings.buildings.get(c.workplace_id) if c.workplace_id else null
	if c.stage == Citizen.Stage.CHILD:
		what = "maluch" if c.age_days(_sim.tick) < 1.0 else ("dziewczynka" if c.female else "chłopiec")
	elif work:
		what = SpeechLines.trade_of(work.def_id, c.female)
	elif _sim.garrison.has(c):
		what = Garrison.title(_sim.garrison.rank_of(c), c.female)
	elif c.stage == Citizen.Stage.ELDER:
		what = "seniorka" if c.female else "senior"
	else:
		what = "wolne ręce"
	return "%s, %s" % [c.full_name(), what] if what != "" else c.full_name()
