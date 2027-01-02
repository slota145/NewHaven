class_name Simulation
extends RefCounted
## Root of the game state and the fixed order of systems in one tick (docs/ARCHITECTURE.md, section 3).
## Pure data and logic: no nodes, no rendering, runs headless. Driven from the game layer (or by tests)
## via step(). 1 tick = 1 game minute.
## Built from a GameSetup (decision D18: every starting value comes from there) and the definitions
## it needs, passed in (the simulation does not reach for the DefDatabase autoload).

var tick: int
var world_seed: int
var setup: GameSetup
var calendar: GameCalendar
## The ground of the region (one region = one settlement, decision D11).
var region: RegionMap
var scheduler := EventScheduler.new()
var events := SimEvents.new()
var stockpile := Stockpile.new()
var balance: BalanceConfig
var buildings: BuildingSystem
var production: ProductionSystem
var logistics: LogisticsSystem
var population: PopulationSystem
var workforce: WorkforceSystem
var paths: PathGrid
var roads: RoadSystem
## Castle walls and palisades.
var walls: WallSystem
var routine: RoutineSystem
var harbour: HarbourSystem
## Requests of the Old CoastSites.
var letters: Letters
var privileges: Privileges
## Shipyards and our own ships.
var fleet: FleetSystem
var cranes: HarbourCranes
var food: FoodSystem
var shoes: ShoeSystem
var coats: CoatSystem
## Wild animals and the hunters after them.
var wildlife: WildlifeSystem
var bear: BearVisits
var hunting: Hunting
var forage: ForageSystem
## The year on the fields and the feast after the harvest.
var farming: Farming
var feast: HarvestFeast
var gardens: HomeGardens
## Who sits in the harbour tavern.
var tavern: TavernLife
## The lamplighter, and who mends nets and sails on the quays.
var chores: HarbourChores
var tarring: HullTarring
var fitting: HullFitting
var stowing: PowderStowing
var gunnery: Gunnery
## Ships that come home with holes, and what the king would like to have done out there.
var mending: HullMending
var dressing: HullDressing
var commissions: Commissions
var horse_shoes: HorseShoes
var tool_kits: ToolKits
## Who fetches fish at the market.
var market: FishMarket
## The harbour master and the board of ships.
var office: HarbourOffice
## Who looks behind the mist of the map.
var explorers: Explorers
## Hens and their keepers.
var poultry: Poultry
var shepherding: Shepherding
var pig_keeping: PigKeeping
var truffles: Truffles
var amber: Amber
## Trees the player wants away, or planted.
var forestry: Forestry
## Moats, ponds and stakes.
var moats: MoatSystem
var engines: EngineSystem
var castle_ways: CastleWays
## Who lives in the castle, and what they wear.
var garrison: Garrison
var gear: GearSystem
var park: ParkLife
var timber: TimberReserve
var governor: GovernorDeeds
var cow_keeping: CowKeeping
var horse_keeping: HorseKeeping
## Horses that go to a new home, and carts with two of them.
var horse_teams: HorseTeams
## What families have made of goods from far away.
var comforts: HomeComforts
var weather: Weather
## The hot spring and who goes to the bathhouse there.
var spring: HotSpring
var bath: BathLife
## The guards of the watch houses.
var watch: NightWatch
var powder: BlackPowder
## Guns on the quay, and their salutes.
var battery: Battery
## What this land is known for.
var gifts: LandGifts
var chronicle: Chronicle
## Every random choice of the game comes from here (seeded from the world seed, saved with the game).
var rng := RandomNumberGenerator.new()
var building_defs: Dictionary[StringName, BuildingDef] = {}
var terrain_defs: Dictionary[StringName, TerrainDef] = {}
## Without them no letters come.
var letter_defs: Dictionary[StringName, LetterDef] = {}
## Pages of the Book of Privileges.
var privilege_defs: Dictionary[StringName, PrivilegeDef] = {}
## Ships our yards can build (without them: cutters).
var ship_defs: Dictionary[StringName, ShipDef] = {}
## Merchants from far away (without them nobody comes).
var merchant_defs: Dictionary[StringName, MerchantDef] = {}
## What the king wants on the open sea (without them: just one ship of the Raven Brotherhood).
var commission_defs: Dictionary[StringName, CommissionDef] = {}
## The common balance before the setup's speeds.
var _base_balance: BalanceConfig
var _commands: Array[SimCommand] = []
var _handlers: Dictionary[StringName, Callable] = {}


func _init(p_balance: BalanceConfig = null, p_setup: GameSetup = null,
		p_building_defs: Dictionary[StringName, BuildingDef] = {},
		p_terrain_defs: Dictionary[StringName, TerrainDef] = {}, p_names: NameList = null,
		p_letter_defs: Dictionary[StringName, LetterDef] = {},
		p_privilege_defs: Dictionary[StringName, PrivilegeDef] = {},
		p_ship_defs: Dictionary[StringName, ShipDef] = {},
		p_merchant_defs: Dictionary[StringName, MerchantDef] = {},
		p_commission_defs: Dictionary[StringName, CommissionDef] = {}) -> void:
	_base_balance = p_balance if p_balance != null else BalanceConfig.new()
	setup = p_setup if p_setup != null else GameSetup.new()
	balance = setup.apply_to(_base_balance)
	building_defs = p_building_defs
	terrain_defs = p_terrain_defs
	letter_defs = p_letter_defs
	privilege_defs = p_privilege_defs
	ship_defs = p_ship_defs
	merchant_defs = p_merchant_defs
	commission_defs = p_commission_defs
	privileges = Privileges.new(self)  # the others ask it for their limits
	calendar = GameCalendar.new(balance.days_per_season)
	tick = maxi(balance.start_minute_of_day, setup.founded)
	world_seed = setup.world_seed
	region = RegionGenerator.generate(world_seed, setup.region_size, setup.land_version if setup.land_version else RegionShape.LATEST,
		setup.site if setup.founded else CoastSites.site_with(world_seed, setup.land))
	gifts = LandGifts.new(region, self)
	spring = HotSpring.new(self)
	bath = BathLife.new(self)
	watch = NightWatch.new(self)
	powder = BlackPowder.new(self)
	battery = Battery.new(self)
	timber = TimberReserve.new(self)
	buildings = BuildingSystem.new(self)
	moats = MoatSystem.new(self)
	castle_ways = CastleWays.new(self)
	engines = EngineSystem.new(self)
	garrison = Garrison.new(self)
	gear = GearSystem.new(self)
	roads = RoadSystem.new(self)
	walls = WallSystem.new(self)
	paths = PathGrid.new(self)
	routine = RoutineSystem.new(self)
	cranes = HarbourCranes.new(self)
	fleet = FleetSystem.new(self)
	commissions = Commissions.new(self)
	letters = Letters.new(self)
	harbour = HarbourSystem.new(self)
	production = ProductionSystem.new(self)
	forestry = Forestry.new(self)
	park = ParkLife.new(self)
	governor = GovernorDeeds.new(self)
	logistics = LogisticsSystem.new(self)
	rng.seed = hash(world_seed) if setup.founded == 0 else hash(Vector2i(world_seed, setup.site))
	chronicle = Chronicle.new(self)
	population = PopulationSystem.new(self, p_names)
	workforce = WorkforceSystem.new(self)
	food = FoodSystem.new(self)
	shoes = ShoeSystem.new(self)
	coats = CoatSystem.new(self)
	wildlife = WildlifeSystem.new(self)
	bear = BearVisits.new(self)
	hunting = Hunting.new(self)
	forage = ForageSystem.new(self)
	farming = Farming.new(self)
	feast = HarvestFeast.new(self)
	gardens = HomeGardens.new(self)
	tavern = TavernLife.new(self)
	chores = HarbourChores.new(self)
	mending = HullMending.new(self)
	tarring = HullTarring.new(self)
	fitting = HullFitting.new(self)
	dressing = HullDressing.new(self)
	stowing = PowderStowing.new(self)
	gunnery = Gunnery.new(self)
	horse_shoes = HorseShoes.new(self)
	tool_kits = ToolKits.new(self)
	market = FishMarket.new(self)
	office = HarbourOffice.new(self)
	explorers = Explorers.new(self)
	comforts = HomeComforts.new(self)
	poultry = Poultry.new(self)
	shepherding = Shepherding.new(self)
	pig_keeping = PigKeeping.new(self)
	truffles = Truffles.new(self)
	amber = Amber.new(self)
	cow_keeping = CowKeeping.new(self)
	horse_keeping = HorseKeeping.new(self)
	horse_teams = HorseTeams.new(self)
	weather = Weather.new(self)
	stockpile.add_all(setup.starting_goods)
	if setup.founded == 0:  # else they come from another settlement (Realm)
		population.add_settlers(setup.starting_families, setup.starting_children)
	spring.settle()
	wildlife.populate()


## Another settlement of the same game, with the same rules, still without people. May run beside the main thread.
func another(p_setup: GameSetup) -> Simulation:
	return Simulation.new(_base_balance, p_setup, building_defs, terrain_defs, population.names, letter_defs, privilege_defs, ship_defs, merchant_defs, commission_defs)


## Queues a player action for the start of the next tick.
func submit(command: SimCommand) -> void:
	_commands.append(command)


## A system registers the handler of its scheduled events: handler(event: Dictionary).
func on_event(type: StringName, handler: Callable) -> void:
	_handlers[type] = handler


## Carries out the waiting commands without moving time. Also called while the game is paused, so the
## player sees at once what they ordered.
func apply_commands() -> void:
	if _commands.is_empty():
		return
	var commands := _commands
	_commands = []
	for command: SimCommand in commands:
		command.apply(self)
	workforce.update()


## One tick of the game.
func step() -> void:
	# 1. player commands
	apply_commands()
	# 2. time and planned events (construction finishing, ...)
	tick += 1
	for event: Dictionary in scheduler.pop_due(tick):
		var handler: Callable = _handlers.get(event["type"], Callable())
		if handler.is_valid():
			handler.call(event)
		else:
			push_warning("Simulation: no handler for event %s" % event["type"])
	# 3. who works where, what everyone does, production, logistics, eating, population
	workforce.update()
	weather.step()
	routine.step()
	coats.step()
	tavern.cheer()
	production.step()
	logistics.step()
	food.step()
	population.step()
	harbour.step()
	letters.step()
	fleet.step()
	wildlife.step()
	bear.step()
	hunting.step()
	feast.step()
	gardens.step()
	tavern.step()
	bath.step()
	watch.step()
	powder.step()
	battery.step()
	chores.step()
	mending.step()
	tarring.step()
	fitting.step()
	dressing.step()
	stowing.step()
	gunnery.step()
	commissions.step()
	horse_shoes.step()
	tool_kits.step()
	market.step()
	office.step()
	explorers.step()
	comforts.step()
	poultry.step()
	shepherding.step()
	pig_keeping.step()
	truffles.step()
	amber.step()
	forestry.step()
	moats.step()
	engines.step()
	garrison.step()
	gear.step()
	park.step()
	governor.step()
	cow_keeping.step()
	horse_teams.step()
	horse_keeping.step()
	# last: calendar events for the view
	if calendar.minute_of_day(tick) == 0:
		var day := calendar.day(tick)
		events.day_started.emit(day)
		if calendar.day_of_season(tick) == 0:
			events.season_changed.emit(calendar.season(tick), calendar.year(tick))
			if calendar.season(tick) == 0:
				events.year_started.emit(calendar.year(tick))


## The game state as plain data. The region is not saved: it is generated again from the seed,
## then its changes (removed trees) are applied.
func to_dict() -> Dictionary:
	return {
		"tick": tick,
		"setup": setup.to_dict(),
		"seed": world_seed,
		"region_size": region.size,
		"region_version": region.version,
		"region_site": region.site,
		"scheduler": scheduler.to_dict(),
		"stockpile": stockpile.to_dict(),
		"buildings": buildings.to_dict(),
		"removed_trees": region.removed_trees.keys(),
		"height_edits": _edits_to_list(),
		"population": population.to_dict(),
		"logistics": logistics.to_dict(),
		"leftover": food.leftover,
		"spiced": [food.seasoned, food.told_spices],
		"shoes": shoes.to_dict(),
		"coats": coats.to_dict(),
		"routine": routine.to_dict(),
		"roads": roads.to_dict(),
		"walls": walls.to_dict(),
		"towers": walls.towers.to_array(),
		"posterns": walls.towers.posterns_to_array(),
		"harbour": harbour.to_dict(),
		"letters": letters.to_dict(),
		"privileges": privileges.to_dict(),
		"fleet": fleet.to_dict(),
		"wildlife": wildlife.to_dict(),
		"bear": bear.to_dict(),
		"hunting": hunting.to_dict(),
		"forage": forage.to_dict(),
		"farming": farming.to_dict(),
		"feast": feast.to_dict(),
		"tavern": tavern.to_dict(),
		"spring": spring.to_dict(),
		"bath": bath.to_dict(),
		"watch": watch.to_dict(),
		"powder": powder.to_dict(),
		"battery": battery.to_dict(),
		"timber": timber.to_dict(),
		"chores": chores.to_dict(),
		"tarring": tarring.to_dict(),
		"fitting": fitting.to_dict(),
		"dressing": dressing.to_dict(),
		"stowing": stowing.to_dict(),
		"gunnery": gunnery.to_dict(),
		"mending": mending.to_dict(),
		"commissions": commissions.to_dict(),
		"horse_shoes": horse_shoes.to_dict(),
		"tool_kits": tool_kits.to_dict(),
		"market": market.to_dict(),
		"office": office.to_dict(),
		"explorers": explorers.to_dict(),
		"gardens": gardens.to_dict(),
		"comforts": comforts.to_dict(),
		"poultry": poultry.to_dict(),
		"shepherding": shepherding.to_dict(),
		"pig_keeping": pig_keeping.to_dict(),
		"truffles": truffles.to_dict(),
		"amber": amber.to_dict(),
		"forestry": forestry.to_dict(), "moats": moats.to_dict(), "engines": engines.to_dict(), "garrison": garrison.to_dict(), "park": park.to_dict(), "governor": governor.to_dict(),
		"added_trees": Forestry._pairs(region.added_trees),
		"cow_keeping": cow_keeping.to_dict(),
		"horse_keeping": horse_keeping.to_dict(),
		"horse_teams": horse_teams.to_dict(),
		"weather": weather.to_dict(),
		"wear": paths.to_dict(),
		"walked": paths.walked.keys(),
		"new_trees": paths.new_trees.keys(),
		"chronicle": chronicle.to_dict(),
		"rng": str(rng.state),
	}


## Height edits as a flat list [cell, height, cell, height, ...] (short in JSON).
func _edits_to_list() -> Array:
	var out: Array = []
	for cell: int in region.height_edits:
		out.append(cell)
		out.append(region.height_edits[cell])
	return out


@warning_ignore("integer_division")
func from_dict(d: Dictionary) -> void:
	tick = int(d.get("tick", tick))
	if d.has("setup"):
		setup = GameSetup.from_dict(d["setup"])
		balance = setup.apply_to(_base_balance)
	var saved_seed := int(d.get("seed", world_seed))
	var saved_size := int(d.get("region_size", region.size))
	var saved_version := int(d.get("region_version", 1))  # saved before the harbours: version 1
	var saved_site := int(d.get("region_site", -1))
	if saved_version != region.version or saved_site != region.site or saved_seed != world_seed or saved_size != region.size or not region.height_edits.is_empty():
		world_seed = saved_seed
		region = RegionGenerator.generate(world_seed, saved_size, saved_version, saved_site)
		gifts = LandGifts.new(region, self)
		fleet.forget_charts()
		buildings = BuildingSystem.new(self)
		roads = RoadSystem.new(self)
		walls = WallSystem.new(self)
		paths = PathGrid.new(self)
		routine = RoutineSystem.new(self)
		production = ProductionSystem.new(self)
		var instant := logistics.instant
		logistics = LogisticsSystem.new(self)
		logistics.instant = instant
		population = PopulationSystem.new(self, population.names)
	region.forget_planted()
	var planted: Array = d.get("added_trees", [])
	for i: int in range(0, planted.size() - 1, 2):
		region.set_tree(int(planted[i]), int(planted[i + 1]))
	# a park keeps every tree it was made for
	var park_trees: Dictionary = d.get("park", {})
	for cell: Variant in park_trees.get("cells", []):
		region.keep_old_tree(int(cell))
	var seats: Array = park_trees.get("benches", [])
	for i: int in range(1, seats.size(), 2):
		region.keep_old_tree(int(seats[i]))
	region.removed_trees.clear()
	for cell: Variant in d.get("removed_trees", []):
		region.removed_trees[int(cell)] = true
	var edits: Array = d.get("height_edits", [])
	for i: int in range(0, edits.size() - 1, 2):
		var cell := int(edits[i])
		region.set_height(cell % region.size, cell / region.size, int(edits[i + 1]))
	scheduler.from_dict(d.get("scheduler", {}))
	stockpile.from_dict(d.get("stockpile", {}))
	buildings.from_dict(d.get("buildings", {}))
	roads.from_dict(d.get("roads", []))
	walls.from_dict(d.get("walls", []))
	moats.from_dict(d.get("moats", {}))
	engines.from_dict(d.get("engines", {}))
	garrison.from_dict(d.get("garrison", {}))
	walls.towers.from_array(d.get("towers", []), d.get("posterns", []))
	production.after_load()
	population.from_dict(d.get("population", {}))
	logistics.from_dict(d.get("logistics", {}))
	if not d.has("logistics"):  # saved before M10: storehouses had no porters yet
		for b: Building in logistics.stores():
			b.wanted_workers = (building_defs[b.def_id] as BuildingDef).workers
	food.leftover = int(d.get("leftover", 0))
	food.seasoned = bool(d.get("spiced", [false, false])[0])
	food.told_spices = bool(d.get("spiced", [false, false])[1])
	shoes.from_dict(d.get("shoes", {}))
	coats.from_dict(d.get("coats", {}))
	routine.from_dict(d.get("routine", {}))
	fleet.from_dict(d.get("fleet", {}))
	privileges.from_dict(d.get("privileges", {}))
	letters.from_dict(d.get("letters", {}))
	commissions.from_dict(d.get("commissions", {}))
	harbour.from_dict(d.get("harbour", {}))
	gardens.from_dict(d.get("gardens", []))
	comforts.from_dict(d.get("comforts", {}))
	paths.from_dict(d.get("wear", []), d.get("new_trees", []))
	for cell: Variant in d.get("walked", []):
		paths.walked[int(cell)] = true
	wildlife.from_dict(d.get("wildlife", {}))
	bear.from_dict(d.get("bear", {}))
	hunting.from_dict(d.get("hunting", {}))
	forage.from_dict(d.get("forage", {}))
	farming.from_dict(d.get("farming", {}))
	feast.from_dict(d.get("feast", {}))
	tavern.from_dict(d.get("tavern", {}))
	bath.from_dict(d.get("bath", {}))
	watch.from_dict(d.get("watch", {}))
	powder.from_dict(d.get("powder", {}))
	battery.from_dict(d.get("battery", {}))
	timber.from_dict(d.get("timber", {}))
	chores.from_dict(d.get("chores", {}))
	mending.from_dict(d.get("mending", {}))
	tarring.from_dict(d.get("tarring", {}))
	fitting.from_dict(d.get("fitting", {}))
	dressing.from_dict(d.get("dressing", {}))
	stowing.from_dict(d.get("stowing", {}))
	gunnery.from_dict(d.get("gunnery", {}))
	horse_shoes.from_dict(d.get("horse_shoes", {}))
	tool_kits.from_dict(d.get("tool_kits", {}))
	market.from_dict(d.get("market", {}))
	office.from_dict(d.get("office", {}))
	explorers.from_dict(d.get("explorers", {}))
	poultry.from_dict(d.get("poultry", {}))
	shepherding.from_dict(d.get("shepherding", {}))
	pig_keeping.from_dict(d.get("pig_keeping", {}))
	truffles.from_dict(d.get("truffles", {}))
	amber.from_dict(d.get("amber", {}))
	forestry.from_dict(d.get("forestry", {}))
	park.from_dict(d.get("park", {}))
	governor.from_dict(d.get("governor", {}))
	cow_keeping.from_dict(d.get("cow_keeping", {}))
	horse_keeping.from_dict(d.get("horse_keeping", {}))
	horse_teams.from_dict(d.get("horse_teams", {}))
	weather.from_dict(d.get("weather", {}))
	spring.from_dict(d.get("spring", {}))
	workforce.mark_changed()
	chronicle.from_dict(d.get("chronicle", []))
	if not d.has("farming"):
		farming.from_daily_harvests()
	if d.has("rng"):
		rng.state = String(d["rng"]).to_int()


## Whoever looks after the herd of such a building (null = there is none).
func herder(def: BuildingDef) -> Shepherding:
	return pig_keeping if PigKeeping.pigs(def) else cow_keeping if CowKeeping.cows(def) else horse_keeping if HorseKeeping.horses(def) else shepherding if Shepherding.keeps(def) else null
