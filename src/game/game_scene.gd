extends Node
## The game screen: runs a new or a saved simulation and shows its region in 3D with the day/night light, the seasons,
## the camera, the buildings (M3: placing, construction sites, demolishing), the time bar, the goods,
## the build bar and the debug panel (F3).

## The loading screen gets a new picture at least this often (ms).
const SLICE_MS := 40
const MENU_SCENE := "res://scenes/main_menu.tscn"

var runner: SimRunner
var region_view: RegionView
var buildings_view: BuildingsView
var citizens_view: CitizensView
var build_tool: BuildTool
var road_tool: RoadTool
var field_tool: FieldTool
var forest_tool: ForestTool
var engine_tool: EngineTool
var guard_tool: GuardTool
var roads_view: RoadsView
var ship_view: ShipView
var cargo: CargoView
var king_board: KingBoard
var commissions_panel: CommissionsPanel
var king_panel: KingPanel
var port_panel: PortPanel
var letters_panel: LettersPanel
var guest_panel: GuestPanel
var book_panel: BookPanel
var trade_panel: TradePanel
var board_panel: BoardPanel
var workshop_panel: ShipWorkshopPanel
var port_life: PortLifeView
var fleet_view: FleetView
var wakes: WakeView
var felling: FellingView
var birds: BirdsView
var wildlife: WildlifeView
var bear: BearView
var hens: HensView
var sheep: SheepView
var pigs: PigsView
var cows: CowsView
var stud: StudView
var rain: RainView
var forage: ForageView
var amber: AmberView
var forestry: ForestryView
var moats_view: MoatsView
var engines_view: EnginesView
var garrison_view: GarrisonView
var ducks: DucksView
var feast: FeastView
var fireworks: FireworkView
var tavern: TavernView
var bath: BathView
var market: MarketView
var office: OfficeView
var guards: WatchView
var gunners: BatteryView
var sounds: SoundView
var rig: CameraRig
## The map the settlement turns into from high above.
var parchment: ParchmentView
var explore_panel: ExplorePanel
var town_panel: TownPanel
var ferry_panel: FerryPanel
var saver: GameSaver
## The menu and the list of saves over it, while they are open.
var menu: GameMenu
var saves: SavesScreen
var volumes: SoundScreen
var speech: SpeechBubbles
var day_night: DayNightView
## The performance test, when this is one.
var benchmark: Benchmark
## A trial battle, when this is only that.
var trial: TrialBattle
var _ui: CanvasLayer
var _input: CameraInput
var _was_paused := false
var _leave_anyway := false
var _debug: Label
var build_bar: BuildBar
var building_panel: BuildingPanel
## The walk of the governor, and what of the interface is only for the view from above.
var stroll: StrollMode
var _overlook: Array[Control] = []
var _bar: TimeBar
var _curtain := ColorRect.new()
var _curtain_words: Label
## What was in the picture before a battle: node -> [visible, process mode].
var _stowed: Dictionary[Node, Array] = {}
var stock_panel: StockPanel
var population_panel: PopulationPanel
var _message: Label
const MESSAGE_WIDE := 660.0
var _message_left := 0.0
var _wear_shown := -1
var _wear_timer := 0.0
## The settlement is there and the game goes on.
var loaded := false
var _world := Node3D.new()
var _thread: Thread
var _opened := 0


func _init() -> void:
	_world.name = "World"
	add_child(_world)
	UiTheme.apply()


func _ready() -> void:
	_opened = Time.get_ticks_msec()
	set_process(false)
	set_process_unhandled_input(false)
	runner = SimRunner.new()
	runner.name = "SimRunner"
	runner.set_process(false)
	add_child(runner)
	get_tree().quit_on_go_back = false  # the phone's back button opens the menu
	var saved := GameLaunch.take_saved()
	var testing := GameLaunch.benchmark
	GameLaunch.benchmark = false
	if testing:
		GameLaunch.setup = Benchmark.setup()
		saved = {}
	var plan := GameLaunch.trial
	if plan:
		GameLaunch.setup = TrialBattle.setup()
		saved = {}
	var realm := GameLaunch.realm
	if realm:
		saved = GameLaunch.travel
		GameLaunch.travel = {}
	var state: Dictionary = saved.get("sim", {})
	var setup: GameSetup = null if realm else GameLaunch.take() if saved.is_empty() else GameSetup.from_dict(state.get("setup", {}))
	region_view = RegionView.new()
	if GameLaunch.at_once:
		GameLaunch.realm = null
		runner.realm = realm if realm else GameLaunch.make_all(setup, saved)
		runner.start(runner.realm.active)
		_world.add_child(region_view)
		region_view.build(runner.simulation.region, DefDatabase.terrains)
		_keep_settlement()
		region_view.show_sea(runner.simulation.walls.shore())
	else:
		SoundBook.fetch()
		var screen := LoadingScreen.new(GameLaunch.heading(saved))
		GameLaunch.realm = null
		add_child(screen)
		await _load_slowly(setup, saved, realm)
		if not is_inside_tree():
			return
		_furnish(saved, testing)
		GameLaunch.trial = null
		_start_trial(plan)
		LoadProgress.finish()
		# the first pictures are the slowest: behind the cover
		for i: int in 3:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		screen.queue_free()
		_go()
		return
	_furnish(saved, testing)
	GameLaunch.trial = null
	_start_trial(plan)
	_go()


func _go() -> void:
	loaded = true
	runner.set_process(true)
	set_process(true)
	set_process_unhandled_input(true)


## Founds or loads the settlement a piece at a time, so that the loading screen can move.
func _load_slowly(setup: GameSetup, saved: Dictionary, realm: Realm) -> void:
	var view: Dictionary = saved.get("view", {})
	await get_tree().process_frame
	LoadProgress.stage(0.0, 0.5)
	if realm == null:
		realm = await _beside(GameLaunch.make_all.bind(setup, saved))
	if realm == null:
		return
	var sim := realm.active
	runner.realm = realm
	runner.start(sim)
	var map := sim.region
	_world.add_child(region_view)
	region_view.begin(map, DefDatabase.terrains)
	_keep_settlement()
	var list := region_view.chunk_list()
	var from := Vector2(float(view.get("x", map.heart.x)), float(view.get("z", map.heart.y)))
	LoadProgress.stage(0.5, 0.85)
	var since := Time.get_ticks_msec()
	for i: int in list.size():
		region_view.first_look(list[i], from)
		if Time.get_ticks_msec() - since > SLICE_MS:
			LoadProgress.part(i / float(list.size()), (i + 8.0) / list.size())
			await get_tree().process_frame
			if not is_inside_tree():
				return
			since = Time.get_ticks_msec()
	LoadProgress.stage(0.85, 0.93)
	await _beside(func() -> void:
		region_view.work_out_sea(sim.walls.shore())
		LoadProgress.part(0.5, 1.0)
		region_view.work_out_puddles())
	if not is_inside_tree():
		return
	region_view.put_sea()
	LoadProgress.stage(0.93, 0.98)
	var far: Surroundings = await _beside(region_view.surroundings)
	if far == null:
		return
	region_view.add_surroundings(far)
	await get_tree().process_frame


## Waits, frame after frame, for work done by another thread. Null when the scene was left meanwhile.
func _beside(work: Callable) -> Variant:
	_thread = Thread.new()
	_thread.start(work)
	while _thread and _thread.is_alive():
		await get_tree().process_frame
	if _thread == null or not is_inside_tree():
		return null
	var out: Variant = _thread.wait_to_finish()
	_thread = null
	return out


func _exit_tree() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if runner and runner.realm and GameLaunch.realm != runner.realm:
		runner.realm.close()


## The ground under the settlement is always drawn in full.
func _keep_settlement() -> void:
	var sim := runner.simulation
	for id: int in sim.buildings.buildings:
		region_view.keep_near_rect(sim.buildings.buildings[id].rect())
	region_view.keep_near(PackedInt32Array(sim.roads.kinds.keys()))


## Everything that lives on the region, and the interface.
func _furnish(saved: Dictionary, testing: bool) -> void:
	var sim := runner.simulation
	var map := sim.region
	var world := _world
	day_night = DayNightView.new()
	world.add_child(day_night)
	day_night.setup(sim, runner.clock, region_view)
	buildings_view = BuildingsView.new()
	buildings_view.name = "Buildings"
	world.add_child(buildings_view)
	buildings_view.lit_material = region_view.lit_material
	buildings_view.setup(sim, region_view.ground_material)
	citizens_view = CitizensView.new()
	citizens_view.name = "Citizens"
	world.add_child(citizens_view)
	citizens_view.setup(sim, runner.clock, region_view.ground_material)
	roads_view = RoadsView.new()
	roads_view.name = "Roads"
	world.add_child(roads_view)
	roads_view.setup(sim, region_view)
	citizens_view.roads = roads_view
	roads_view.walls.towers.gates.people = citizens_view
	wakes = WakeView.new()
	wakes.name = "Wakes"
	world.add_child(wakes)
	wakes.setup(runner.clock, sim.region.water_level_m() - 0.1, sim.region.size)
	citizens_view.wakes = wakes
	ship_view = ShipView.new()
	ship_view.wakes = wakes
	ship_view.name = "Ships"
	world.add_child(ship_view)
	ship_view.setup(sim, runner.clock, region_view.ground_material)
	citizens_view.ships = ship_view
	cargo = CargoView.new()
	cargo.name = "Cargo"
	world.add_child(cargo)
	cargo.setup(sim, region_view.ground_material)
	king_board = KingBoard.new()
	king_board.name = "KingBoard"
	world.add_child(king_board)
	king_board.setup(sim, region_view.ground_material)
	ship_view.waiting = cargo
	fleet_view = FleetView.new()
	fleet_view.wakes = wakes
	fleet_view.name = "Fleet"
	world.add_child(fleet_view)
	fleet_view.setup(sim, runner.clock)
	fleet_view.process_priority = -1  # the decks move before the people on them
	citizens_view.fleet = fleet_view
	fleet_view.citizens = citizens_view
	port_life = PortLifeView.new()
	port_life.name = "PortLife"
	world.add_child(port_life)
	port_life.setup(sim, region_view.ground_material)
	felling = FellingView.new()
	felling.name = "Felling"
	world.add_child(felling)
	felling.setup(sim, runner.clock, region_view.tree_material)
	felling.region_view = region_view
	citizens_view.felling = felling
	birds = BirdsView.new()
	birds.name = "Birds"
	world.add_child(birds)
	birds.setup(sim)
	birds.citizens = citizens_view
	birds.buildings = buildings_view
	wildlife = WildlifeView.new()
	wildlife.name = "Wildlife"
	world.add_child(wildlife)
	wildlife.setup(sim, runner.clock)
	wildlife.citizens = citizens_view
	wildlife.process_priority = 1  # after the people: hunters hand it the game they carry
	citizens_view.wildlife = wildlife
	bear = BearView.new()
	bear.name = "Bear"
	world.add_child(bear)
	bear.setup(sim, runner.clock)
	bear.wildlife = wildlife
	hens = HensView.new()
	hens.name = "Hens"
	world.add_child(hens)
	hens.setup(sim, runner.clock)
	hens.citizens = citizens_view
	hens.buildings = buildings_view
	hens.process_priority = 1  # after the people, whom they run away from
	sheep = SheepView.new()
	sheep.name = "Sheep"
	world.add_child(sheep)
	sheep.setup(sim, runner.clock)
	sheep.citizens = citizens_view
	sheep.buildings = buildings_view
	sheep.ships = ship_view
	sheep.process_priority = 1
	pigs = PigsView.new()
	pigs.name = "Pigs"
	world.add_child(pigs)
	pigs.setup(sim, runner.clock)
	pigs.citizens = citizens_view
	citizens_view.pigs = pigs
	pigs.buildings = buildings_view
	pigs.ships = ship_view
	pigs.process_priority = 1
	cows = CowsView.new()
	cows.name = "Cows"
	world.add_child(cows)
	cows.setup(sim, runner.clock)
	cows.citizens = citizens_view
	cows.buildings = buildings_view
	cows.ships = ship_view
	cows.process_priority = 1
	stud = StudView.new()
	stud.name = "Stud"
	world.add_child(stud)
	stud.setup(sim, runner.clock)
	stud.citizens = citizens_view
	stud.buildings = buildings_view
	stud.ships = ship_view
	stud.process_priority = 1
	rain = RainView.new()
	rain.name = "Rain"
	world.add_child(rain)
	rain.setup(sim, runner.clock, region_view.ground_material)
	rain.buildings = buildings_view
	rain.region_view = region_view
	rain.process_priority = 2  # after the camera and the children in the puddles
	citizens_view.rain = rain
	forage = ForageView.new()
	forage.name = "Forage"
	world.add_child(forage)
	forage.setup(sim, region_view.tree_material)
	amber = AmberView.new()
	amber.name = "Amber"
	world.add_child(amber)
	amber.setup(sim, runner.clock, region_view.ground_material)
	moats_view = MoatsView.new()
	moats_view.name = "Moats"
	world.add_child(moats_view)
	moats_view.setup(sim, region_view.ground_material)
	moats_view.region_view = region_view
	engines_view = EnginesView.new()
	engines_view.name = "Engines"
	world.add_child(engines_view)
	engines_view.walls = roads_view.walls
	engines_view.setup(sim, runner.clock, region_view.lit_material)
	garrison_view = GarrisonView.new()
	garrison_view.name = "Garrison"
	world.add_child(garrison_view)
	garrison_view.setup(sim, runner.clock, region_view.lit_material)
	ducks = DucksView.new()
	ducks.name = "Ducks"
	world.add_child(ducks)
	ducks.setup(sim, runner.clock)
	ducks.moats = moats_view
	forestry = ForestryView.new()
	forestry.name = "Forestry"
	world.add_child(forestry)
	forestry.setup(sim, runner.clock, region_view.ground_material, region_view.tree_material)
	feast = FeastView.new()
	feast.name = "Feast"
	world.add_child(feast)
	feast.setup(sim, runner.clock, region_view.ground_material)
	citizens_view.feast = feast
	fireworks = FireworkView.new()
	fireworks.name = "Fireworks"
	world.add_child(fireworks)
	fireworks.setup(sim, runner.clock, feast)
	tavern = TavernView.new()
	tavern.name = "Tavern"
	world.add_child(tavern)
	tavern.setup(sim, runner.clock, region_view.ground_material)
	tavern.fleet = fleet_view
	citizens_view.tavern = tavern
	bath = BathView.new()
	bath.name = "HotSpring"
	world.add_child(bath)
	bath.setup(sim, runner.clock, region_view.ground_material)
	bath.buildings = buildings_view
	citizens_view.bath = bath
	market = MarketView.new()
	market.name = "FishMarket"
	world.add_child(market)
	market.setup(sim, runner.clock, region_view.ground_material)
	citizens_view.market = market
	office = OfficeView.new()
	office.name = "HarbourOffice"
	world.add_child(office)
	office.setup(sim, runner.clock, region_view.ground_material)
	citizens_view.office = office
	guards = WatchView.new()
	guards.name = "Guards"
	world.add_child(guards)
	guards.setup(sim, runner.clock, region_view.ground_material)
	guards.citizens = citizens_view
	citizens_view.guards = guards
	gunners = BatteryView.new()
	gunners.name = "Gunners"
	world.add_child(gunners)
	gunners.setup(sim, runner.clock, region_view.ground_material)
	gunners.citizens = citizens_view
	citizens_view.gunners = gunners
	office.gunners = gunners
	sim.events.roads_changed.connect(_on_roads_changed)
	sim.events.building_placed.connect(func(id: int) -> void: region_view.keep_near_rect(sim.buildings.buildings[id].rect()))
	sim.events.terrain_changed.connect(region_view.rebuild_area)
	sim.events.ground_dug.connect(region_view.dig_area)
	sim.events.trees_removed.connect(region_view.rebuild_trees)
	sim.events.trees_grown.connect(region_view.rebuild_trees)

	rig = CameraRig.new()
	rig.bounds = Rect2(0, 0, map.size, map.size + 40)  # also a look at the open sea
	rig.ground_height = func(x: float, z: float) -> float: return map.surface_m(floori(x), floori(z))
	rig.target = Vector3(map.heart.x, 0.0, map.heart.y)
	rig.distance = 70.0
	if map.size > RegionView.STREAM_FROM:
		rig.farthest = minf(CameraRig.MAX_DISTANCE + (map.size - RegionView.STREAM_FROM) * 0.5, 420.0)
	world.add_child(rig)
	day_night.rig = rig
	region_view.rig = rig
	citizens_view.rig = rig
	port_life.rig = rig
	birds.rig = rig
	wildlife.rig = rig
	ducks.rig = rig
	engines_view.rig = rig
	engines_view.people = citizens_view
	citizens_view.engines = engines_view
	garrison_view.rig = rig
	garrison_view.people = citizens_view
	garrison_view.buildings = buildings_view
	garrison_view.engines = engines_view
	citizens_view.garrison = garrison_view
	bear.rig = rig
	hens.rig = rig
	sheep.rig = rig
	pigs.rig = rig
	cows.rig = rig
	stud.rig = rig
	rain.rig = rig
	citizens_view.buildings = buildings_view
	buildings_view.rig = rig
	sounds = SoundView.new()
	sounds.name = "Sounds"
	world.add_child(sounds)
	sounds.setup(sim, runner.clock)
	sounds.rig = rig
	sounds.birds = birds
	sounds.port_life = port_life
	citizens_view.port_life = port_life
	port_life.citizens = citizens_view
	sounds.buildings = buildings_view
	sounds.citizens = citizens_view
	sounds.ships = ship_view
	sounds.fleet = fleet_view
	sounds.feast = feast
	sounds.fireworks = fireworks
	sounds.tavern = tavern
	tavern.ears = sounds
	tavern.rig = rig
	bath.rig = rig
	bath.ears = sounds
	sounds.bath = bath
	market.ears = sounds
	market.rig = rig
	office.rig = rig
	guards.rig = rig
	gunners.rig = rig
	tavern.buildings = buildings_view
	tavern.citizens = citizens_view
	citizens_view.ears = sounds
	roads_view.walls.towers.gates.ears = sounds
	birds.ears = sounds
	hens.ears = sounds
	ducks.ears = sounds
	moats_view.ears = sounds
	engines_view.ears = sounds
	sheep.ears = sounds
	pigs.ears = sounds
	cows.ears = sounds
	stud.ears = sounds
	buildings_view.clock = runner.clock
	saver = GameSaver.new()
	saver.runner = runner
	saver.rig = rig
	add_child(saver)
	if saved.has("speed"):
		runner.clock.set_speed_index(saved["speed"])
		runner.clock.set_paused(saved["paused"])
	if not saved.is_empty():
		var id := str(saved.get("game", ""))
		if id.is_valid_hex_number():
			saver.game_id = id
		saver.restore_view(saved.get("view", {}))
	add_child(Fingers.new())
	_input = CameraInput.new()
	var input := _input
	input.rig = rig
	add_child(input)
	build_tool = BuildTool.new()
	build_tool.runner = runner
	build_tool.camera = rig.camera
	world.add_child(build_tool)
	road_tool = RoadTool.new()
	road_tool.runner = runner
	road_tool.camera = rig.camera
	world.add_child(road_tool)
	build_tool.roads = road_tool
	field_tool = FieldTool.new()
	field_tool.runner = runner
	field_tool.camera = rig.camera
	world.add_child(field_tool)
	build_tool.fields = field_tool
	forest_tool = ForestTool.new()
	forest_tool.runner = runner
	forest_tool.camera = rig.camera
	world.add_child(forest_tool)
	build_tool.woods = forest_tool
	engine_tool = EngineTool.new()
	engine_tool.runner = runner
	engine_tool.camera = rig.camera
	engine_tool.view = engines_view
	world.add_child(engine_tool)
	build_tool.engines = engine_tool
	guard_tool = GuardTool.new()
	guard_tool.runner = runner
	guard_tool.camera = rig.camera
	world.add_child(guard_tool)
	build_tool.guards = guard_tool
	input.touch_filter = func(at: Vector2) -> bool: return road_tool.claims_touch(at) or field_tool.claims_touch(at) or forest_tool.claims_touch(at) or engine_tool.claims_touch(at) or guard_tool.claims_touch(at) or build_tool.claims_touch(at)

	_ui = CanvasLayer.new()
	var ui := _ui
	add_child(ui)
	parchment = ParchmentView.new()
	parchment.name = "Parchment"
	parchment.setup(sim, runner.clock, rig)
	parchment.turned.connect(_on_map_turned)
	parchment.nobody_there.connect(func() -> void: _show_message(_mist_words(), UiTheme.INK))
	ui.add_child(parchment)
	explore_panel = ExplorePanel.new()
	explore_panel.name = "Explore"
	explore_panel.setup(sim, parchment)
	parchment.realm = runner.realm
	town_panel = TownPanel.new()
	town_panel.name = "Town"
	town_panel.setup(runner.realm, parchment)
	town_panel.travel.connect(go_to_settlement)
	speech = SpeechBubbles.new()
	speech.name = "Speech"
	speech.citizens = citizens_view
	speech.camera = rig.camera
	speech.rig = rig
	speech.setup(sim, runner.clock)
	engines_view.speak = func(id: int, words: String) -> void: speech.say(id, words)
	speech.process_priority = 2  # after the people and the camera
	ui.add_child(speech)
	build_tool.person_at = func(at: Vector2) -> int: return citizens_view.person_at(at, rig.camera)
	build_tool.person_tapped.connect(speech.poke)
	speech.purred.connect(func(at: Vector3) -> void: sounds.play(&"purr", at))
	var bar := TimeBar.new()
	_bar = bar
	ui.add_child(bar)
	bar.setup(sim, runner.clock)
	bar.rig = rig
	bar.menu_pressed.connect(open_menu)
	bar.north_pressed.connect(rig.face_north)
	bar.stroll_pressed.connect(func() -> void:
		if stroll.on:
			stroll.back()
		else:
			start_stroll())
	var goods := GoodsBar.new()
	bar.add_goods(goods)
	ui.add_child(goods.alerts)
	goods.alerts.position = Vector2(UiTheme.side_margin(get_viewport()), TimeBar.HEIGHT + 14.0)
	goods.setup(sim)
	build_bar = BuildBar.new()
	ui.add_child(build_bar)
	build_bar.setup(sim, build_tool, road_tool, field_tool, forest_tool, engine_tool, guard_tool, DefDatabase.goods)
	var panel := BuildingPanel.new()
	building_panel = panel
	ui.add_child(panel)
	panel.setup(sim, DefDatabase.goods)
	build_tool.selected.connect(panel.show_building)
	panel.shown.connect(buildings_view.open)
	var annex := AnnexPreview.new()
	world.add_child(annex)
	annex.setup(sim)
	panel.annex_wanted.connect(annex.show_for)
	population_panel = PopulationPanel.new()
	ui.add_child(population_panel)
	population_panel.setup(sim)
	stock_panel = StockPanel.new()
	ui.add_child(stock_panel)
	stock_panel.setup(sim, DefDatabase.goods)
	goods.stock_pressed.connect(stock_panel.toggle)
	goods.population_pressed.connect(population_panel.toggle)
	port_panel = PortPanel.new()
	ui.add_child(port_panel)
	port_panel.setup(sim, DefDatabase.goods)
	port_panel.ship_wanted.connect(show_ship)
	guest_panel = GuestPanel.new()
	ui.add_child(guest_panel)
	guest_panel.setup(sim, DefDatabase.goods)
	guest_panel.boat_wanted.connect(show_boat)
	goods.guest_pressed.connect(func() -> void:
		panel.show_building(0)
		guest_panel.toggle())
	guest_panel.visibility_changed.connect(func() -> void:
		if guest_panel.visible:
			port_panel.hide())
	port_panel.visibility_changed.connect(func() -> void:
		if port_panel.visible:
			guest_panel.hide())
	letters_panel = LettersPanel.new()
	ui.add_child(letters_panel)
	letters_panel.setup(sim, DefDatabase.goods)
	goods.letters_pressed.connect(func() -> void:
		panel.show_building(0)
		port_panel.hide()
		letters_panel.toggle())
	book_panel = BookPanel.new()
	ui.add_child(book_panel)
	book_panel.setup(sim, DefDatabase.goods)
	var open_book := func() -> void:
		panel.show_building(0)
		book_panel.toggle()
	goods.book_pressed.connect(open_book)
	letters_panel.book_pressed.connect(open_book)
	trade_panel = TradePanel.new()
	ui.add_child(trade_panel)
	trade_panel.setup(sim, DefDatabase.goods)
	trade_panel.boat_wanted.connect(func(id: int) -> void:
		trade_panel.hide()
		show_boat(id))
	port_panel.trade_wanted.connect(trade_panel.open)
	ferry_panel = FerryPanel.new()
	ui.add_child(ferry_panel)
	ferry_panel.setup(runner.realm, DefDatabase.goods)
	town_panel.voyages.connect(func(other: Simulation, boat_id: int, owner_: Simulation) -> void:
		town_panel.close()
		ferry_panel.open(other, boat_id, owner_))
	workshop_panel = ShipWorkshopPanel.new()
	ui.add_child(workshop_panel)
	workshop_panel.setup(sim, DefDatabase.goods)
	port_panel.workshop_wanted.connect(workshop_panel.open)
	panel.workshop_wanted.connect(workshop_panel.open)
	panel.guards_wanted.connect(func() -> void:
		panel.show_building(0)
		build_bar.close()
		guard_tool.open())
	trade_panel.workshop_wanted.connect(workshop_panel.open)
	board_panel = BoardPanel.new()
	ui.add_child(board_panel)
	board_panel.setup(sim, DefDatabase.goods)
	board_panel.boat_wanted.connect(show_boat)
	board_panel.ship_wanted.connect(show_ship)
	port_panel.board_wanted.connect(board_panel.open)
	panel.board_wanted.connect(board_panel.open)
	build_tool.boat_tapped.connect(func(id: int) -> void:
		panel.show_building(0)
		if id == sim.fleet.guests.boat_id:
			guest_panel.show()
		elif sim.fleet.ferries.has(id):
			show_voyages(id)
		elif sim.fleet.mail.carries(sim.fleet.boats[id]):
			if not letters_panel.visible:
				letters_panel.toggle()
		else:
			trade_panel.open())
	commissions_panel = CommissionsPanel.new()
	ui.add_child(commissions_panel)
	commissions_panel.setup(sim)
	port_panel.commissions_wanted.connect(commissions_panel.open)
	build_tool.king_board_tapped.connect(commissions_panel.open)
	king_panel = KingPanel.new()
	ui.add_child(king_panel)
	_overlook = [goods, goods.alerts]
	stroll = StrollMode.new()
	stroll.name = "Stroll"
	stroll.sim = sim
	stroll.goods.assign(DefDatabase.goods)
	stroll.clock = runner.clock
	stroll.rig = rig
	stroll.region = region_view
	stroll.citizens = citizens_view
	stroll.gulls = port_life
	stroll.birds = birds
	stroll.speech = speech
	add_child(stroll)
	stroll.fleet = fleet_view
	stroll.setup(world, ui)
	stroll.turned.connect(_on_stroll)
	stroll.reads = func() -> bool: return commissions_panel.visible or king_panel.visible
	stroll.board_wanted.connect(commissions_panel.open)
	commissions_panel.chosen.connect(stroll.ship.sea.set_out)
	stroll.ship.sea.told.connect(func(def: CommissionDef, won: bool) -> void:
		king_panel.show_letter(def, won, won and sim.commissions.wins[def.level - 1] == 1, stroll.ship.sea.gold))
	# the king has the word: no levers on top of what he writes
	for paper: Control in [commissions_panel, king_panel]:
		paper.visibility_changed.connect(func() -> void:
			stroll.controls.let_go()
			stroll.controls.visible = stroll.on and menu == null and not commissions_panel.visible and not king_panel.visible and not stroll.panel.visible)
	_make_open_sea(world, ui)
	# these take the middle of the screen
	var wide: Array[Control] = [letters_panel, book_panel, trade_panel, board_panel, ferry_panel, commissions_panel, workshop_panel]
	for one: Control in wide:
		one.visibility_changed.connect(func() -> void:
			goods.alerts.visible = not stroll.on and not wide.any(func(w: Control) -> bool: return w.visible)
			if one.visible:
				panel.show_building(0)
				for other: Control in [population_panel, stock_panel, port_panel, guest_panel] + wide:
					if other != one:
						other.hide())
	ui.add_child(explore_panel)
	ui.add_child(town_panel)
	ferry_panel.visibility_changed.connect(func() -> void: parchment.busy = ferry_panel.visible)
	for one: Control in [explore_panel, town_panel]:
		one.visibility_changed.connect(func() -> void:
			parchment.busy = explore_panel.visible or town_panel.visible
			if one.visible:
				(town_panel if one == explore_panel else explore_panel).close())
	goods.towns_pressed.connect(show_town)
	goods.realm = runner.realm
	runner.realm.founded.connect(_on_founded)
	for other: Simulation in runner.realm.all:
		_listen_to(other)
	goods.explorers_pressed.connect(show_explorers)
	goods.feast_pressed.connect(show_feast)
	goods.port_pressed.connect(func() -> void:
		panel.show_building(0)
		port_panel.toggle())
	panel.shown.connect(func(id: int) -> void:
		if id:
			port_panel.hide()
			guest_panel.hide())
	build_tool.engine_tapped.connect(func(id: int) -> void:
		build_bar.close()
		engine_tool.open(id))
	build_tool.spring_tapped.connect(func() -> void:
		_show_message("Gorące źródło! Aż paruje. Można tu postawić łaźnię: znajdziesz ją w skrzyni „Domy”.", UiStyle.GOLD)
		_message_left = 6.0)
	build_tool.spring_wanted.connect(func() -> void:
		var middle := sim.spring.middle()
		rig.target = Vector3(middle.x, rig.target.y, middle.y)
		rig.distance = clampf(rig.distance, 18.0, 34.0))
	build_tool.ship_tapped.connect(func() -> void:
		panel.show_building(0)
		port_panel.show())
	sim.events.chronicle_added.connect(_on_chronicle)
	build_tool.changed.connect(func() -> void:
		if build_tool.active():
			panel.show_building(0)
			port_panel.hide()
			guest_panel.hide())
	road_tool.changed.connect(func() -> void:
		if road_tool.active():
			panel.show_building(0)
			port_panel.hide()
			guest_panel.hide())
	for drawing: FieldTool in [field_tool, forest_tool, engine_tool, guard_tool] as Array[FieldTool]:
		drawing.changed.connect(func() -> void:
			if drawing.active():
				panel.show_building(0)
				port_panel.hide()
				guest_panel.hide())
	# one thing at a time: an open chest puts the panels away and a panel closes the chest
	build_bar.opened.connect(func() -> void:
		panel.show_building(0)
		for other: Control in [population_panel, stock_panel, port_panel, guest_panel] + wide:
			other.hide())
	population_panel.visibility_changed.connect(func() -> void: goods.alerts.visible = not stroll.on and not population_panel.visible)
	for other: Control in [panel, population_panel, stock_panel, port_panel, guest_panel] + wide:
		other.visibility_changed.connect(func() -> void:
			if other.visible:
				build_bar.close()
				if other not in wide:
					for one: Control in wide:
						one.hide())
	_message = UiStyle.label("", 22)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", UiStyle.BAD)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message.offset_bottom = -104
	ui.add_child(_message)
	sim.events.command_failed.connect(_show_message)
	_debug = Label.new()
	_debug.position = Vector2(12, 190)
	_debug.add_theme_font_size_override("font_size", 16)
	_debug.add_theme_color_override("font_outline_color", Color.BLACK)
	_debug.add_theme_constant_override("outline_size", 4)
	_debug.visible = false
	ui.add_child(_debug)
	if testing:
		_start_benchmark()


## On the map nothing is built and nobody is tapped: the tools and the chest wait below.
func _on_map_turned(on: bool) -> void:
	if on:
		build_tool.cancel()
		road_tool.cancel()
		field_tool.cancel()
		forest_tool.cancel()
		engine_tool.cancel()
		guard_tool.cancel()
		build_bar.close()
	build_bar.visible = not on and not stroll.on
	speech.visible = not on
	if menu == null:
		_let_tools(true)


## The governor comes down to where the player looks.
func start_stroll() -> void:
	if menu or benchmark or stroll.on:
		return
	if rig.on_map():
		parchment.toggle()
	_close_panels()
	if not stroll.enter(Vector2(rig.target.x, rig.target.z)):
		_show_message("Tu gubernator nie ma gdzie stanąć. Spójrz na suchy ląd.")


## Everything that belongs to the view from above goes away: its cards, tools and panels.
func _close_panels() -> void:
	for tool: Variant in [build_tool, road_tool, field_tool, forest_tool, engine_tool, guard_tool]:
		tool.cancel()
	build_bar.close()
	building_panel.show_building(0)
	town_panel.close()
	explore_panel.close()
	for one: Control in [population_panel, stock_panel, port_panel, guest_panel, letters_panel, book_panel, trade_panel, ferry_panel, board_panel]:
		one.hide()


func _on_stroll(on: bool) -> void:
	build_bar.visible = not on
	for one: Control in _overlook:
		one.visible = not on
	_let_tools(menu == null and benchmark == null)


# --- the open sea ---------------------------------------------------------------------------------------------

func _make_open_sea(world: Node3D, ui: CanvasLayer) -> void:
	var view := SeaBattleView.new()
	view.name = "OpenSea"
	world.add_child(view)
	view.setup(runner.simulation, fleet_view)
	view.dress(region_view.ground_material)
	view.ears = sounds
	stroll.ship.sea.view = view
	stroll.ship.sea.went.connect(_on_open_sea)
	stroll.ship.sea.begins.connect(func(sky: SeaSky.Kind) -> void:
		day_night.sea_sky = sky
		sounds.stormy_sea = sky == SeaSky.Kind.STORM)
	view.sky = day_night
	_curtain.color = Color("#16242f")
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.hide()
	_curtain_words = UiStyle.label("", 26)
	_curtain_words.add_theme_color_override("font_color", Color("#f6e8c8"))
	_curtain_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_curtain_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_curtain.add_child(_curtain_words)
	ui.add_child(_curtain)


## The settlement stands still and is out of the picture as long as the governor is out there.
func _on_open_sea(out: bool) -> void:
	runner.set_process(not out)
	day_night.high_noon = out
	day_night.flash = 0.0
	sounds.at_sea = out
	_bar.visible = not out
	speech.visible = not out
	if out:
		rig.bounds = Rect2(-4000, -4000, 8000 + runner.simulation.region.size, 8000 + runner.simulation.region.size)
		for node: Node in _world.get_children():
			if node in [day_night, rig, sounds, wakes, fleet_view, stroll.figure, stroll.ship.sea.view] or not node is Node3D:
				continue
			_stowed[node] = [(node as Node3D).visible, node.process_mode]
			(node as Node3D).visible = false
			node.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		var size := runner.simulation.region.size
		rig.bounds = Rect2(0, 0, size, size + 40)
		for node: Node in _stowed:
			(node as Node3D).visible = _stowed[node][0]
			node.process_mode = _stowed[node][1]
		_stowed.clear()
		region_view.set_gale(RainView.gale)


func _show_curtain() -> void:
	var sea := stroll.ship.sea
	_curtain.visible = sea.curtain > 0.0
	if _curtain.visible:
		_curtain.modulate.a = sea.curtain
		_curtain_words.text = "%s\n%s" % sea.words


## The camera and the tools listen, the tools not on the map.
func _let_tools(listen: bool) -> void:
	stroll.listen(listen)
	_input.process_mode = Node.PROCESS_MODE_INHERIT if listen and not stroll.on else Node.PROCESS_MODE_DISABLED
	for tool: Node in [build_tool, road_tool, field_tool, forest_tool, engine_tool, guard_tool]:
		tool.process_mode = Node.PROCESS_MODE_INHERIT if listen and not parchment.on and not stroll.on else Node.PROCESS_MODE_DISABLED


static func _mist_words() -> String:
	return ["Tam jeszcze nikt nie był. Na razie tylko mgła i plotki.", "Kartograf twierdzi, że tam jest „coś\". Więcej nie powie.",
		"Mgła. Mewy wiedzą, co za nią jest, ale nie mówią."].pick_random()


func _on_roads_changed(cells: PackedInt32Array) -> void:
	_wear_timer = 0.0
	region_view.keep_near(cells)
	# foam runs up to the walls of quays
	var wet := PackedInt32Array()
	for cell: int in cells:
		if runner.simulation.region.terrain[cell] == RegionMap.WATER:
			wet.append(cell)
	if not wet.is_empty():
		region_view.show_sea(runner.simulation.walls.shore(), wet)


## The camera goes to the ship.
func show_ship() -> void:
	var ship := runner.simulation.harbour.ship
	if ship == null:
		return
	var at := ship.pose(runner.simulation.tick)
	rig.target = Vector3(at.x, 0.0, at.y)
	rig.distance = clampf(rig.distance, 35.0, 60.0)
	rig.move(0.0, 0.0)


## The camera goes to one of our own ships.
func show_boat(id: int) -> void:
	var boat: Boat = runner.simulation.fleet.boats.get(id)
	if boat == null or boat.phase == Boat.Phase.AWAY:
		return
	var at := boat.pose(runner.simulation.tick)
	rig.target = Vector3(at.x, 0.0, at.y)
	rig.distance = clampf(rig.distance, 25.0, 45.0)
	rig.move(0.0, 0.0)


## The map: with the place that has no name yet, or those on their way.
func show_explorers() -> void:
	if not rig.on_map():
		parchment.toggle()
	var ex := runner.simulation.explorers
	var place := ex.nameless()
	if place:
		parchment.go_to(place.at)
		explore_panel.show_place(place.id)
	elif not ex.parties.is_empty():
		var e := ex.parties[0]
		if e.far():
			parchment.go_to(e.place()[0])
		explore_panel.show_party(e.id)


## The next of our other settlements on the map.
func show_town() -> void:
	var all := runner.realm.all
	if all.size() < 2:
		return
	if not rig.on_map():
		parchment.toggle()
	var from := all.find(runner.realm.at(town_panel.site)) if town_panel.visible else all.find(runner.simulation)
	var next := all[(from + 1) % all.size()]
	if next == runner.simulation:
		next = all[(from + 2) % all.size()]
	parchment.go_to(runner.simulation.explorers.land().site_at(next.region.site))
	town_panel.show_town(next.region.site)


## The orders of a ship that goes to and fro between settlements, ours or theirs.
func show_voyages(id: int) -> void:
	var sim := runner.simulation
	var line := sim.fleet.ferries.line_of(id)
	var other := runner.realm.at(line.site)
	if other == null:
		return
	if not line.guest:
		ferry_panel.open(other, id, sim)
		return
	for theirs: FerryLine in other.fleet.ferries.lines.values():
		if theirs.there == id and theirs.site == sim.region.site:
			ferry_panel.open(other, theirs.boat_id, other)


## The view moves to another settlement; time goes on in all of them.
func go_to_settlement(site: int) -> void:
	var sim := runner.realm.at(site)
	if sim == null or sim == runner.simulation or benchmark:
		return
	saver.autosave()
	loaded = false
	runner.set_process(false)
	GameLaunch.go_to(get_tree(), runner.realm, sim, saver.view(), {"game": saver.game_id, "speed": runner.clock.speed_index, "paused": runner.clock.paused})


func _on_founded(sim: Simulation) -> void:
	_listen_to(sim)
	_show_message("Nasi dopłynęli! Na nowym brzegu stoją już namioty: %s." % sim.setup.settlement_name, UiStyle.GOLD)
	_message_left = 9.0


## News from the settlements that are not shown: only what matters.
func _listen_to(sim: Simulation) -> void:
	if sim == runner.simulation:
		return
	sim.events.chronicle_added.connect(func(entry: Dictionary) -> void:
		if String(entry["k"]) in ["hunger", "fed", "settlers_landed", "ship_ready", "scouts_back", "survey_back", "letter_done", "movers_came"]:
			_show_message("%s: %s" % [sim.setup.settlement_name, ChronicleText.line(entry)], UiStyle.BAD if entry["k"] == "hunger" else UiStyle.GOLD)
			_message_left = 5.0)


## The camera goes to the harvest festival.
func show_feast() -> void:
	var place := runner.simulation.feast.place
	if place < 0:
		return
	var at := Walk.centre(place, runner.simulation.region.size)
	rig.target = Vector3(at.x, 0.0, at.y)
	rig.distance = clampf(rig.distance, 14.0, 24.0)
	rig.move(0.0, 0.0)


## The performance test runs the game by itself; the player can only stop it.
func _start_benchmark() -> void:
	saver.enabled = false
	speech.silent = true
	_let_tools(false)
	benchmark = Benchmark.new()
	benchmark.runner = runner
	benchmark.rig = rig
	if Benchmark.battle:
		benchmark.trial = TrialBattle.new()
		benchmark.trial.game = self
		benchmark.trial.led = true
		_ui.add_child(benchmark.trial)
	benchmark.loaded_in = (Time.get_ticks_msec() - _opened) / 1000.0
	benchmark.finished.connect(func(report: String) -> void:
		GameLaunch.benchmark_report = report
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE))
	add_child(benchmark)


## Only the open sea of this world is ever seen.
func _start_trial(plan: BattlePlan) -> void:
	if plan == null:
		return
	saver.enabled = false
	trial = TrialBattle.new()
	trial.game = self
	_ui.add_child(trial)
	trial.left.connect(func() -> void: get_tree().change_scene_to_file.call_deferred(MENU_SCENE))
	trial.begin(plan)


## Good news from the chronicle shows up briefly (births, couples, growing up, moving in).
func _on_chronicle(entry: Dictionary) -> void:
	if String(entry.get("k", "")) in ["born_girl", "born_boy", "couple", "grew_up_f", "grew_up_m", "moved_in", "to_camp", "built", "extended", "hunger", "fed",
			"port_ready", "ship_dressed", "ship_sighted", "ship_moored", "settlers_landed", "ship_left", "letter_came", "letters_came", "ship_ready", "ship_launched", "trade_left", "trade_back", "guest_sighted", "guest_moored", "guest_left", "first_glass", "first_watch", "first_night_watch", "first_bath", "first_tree", "first_planted", "first_park", "first_deed", "first_deed_wood", "first_deed_forge", "masterpiece", "first_deed_crate", "first_catch", "first_spices", "blue_sails", "first_woad", "first_blue_doors", "first_blue_coat_f", "first_blue_coat_m", "mail_left", "mail_back", "scouts_left", "scouts_back", "survey_left", "survey_back", "discovery", "colony_left", "colony", "ferry_here", "ferry_turned", "movers_came", "first_harvest", "first_vegetables", "first_apples", "first_hops", "first_grapes", "first_olives", "first_fresh_spices", "first_oil", "first_soap", "first_sachets", "first_mulled", "tavern_gold", "first_market", "guest_expected", "first_welcome", "grain_reserve", "first_rain", "first_bear", "bear", "first_truffles", "truffle_eaten", "storm", "amber_shore", "first_amber", "ship_sun", "feast_today", "feast", "feast_barrel", "fireworks", "first_beds", "first_powder", "first_puff", "first_blast", "first_cannon", "first_recruit_f", "first_recruit_m", "first_soldier_f", "first_soldier_m", "first_sergeant_f", "first_sergeant_m", "garrison_grown", "first_soup", "first_bell", "first_torch", "first_relief", "first_drill_f", "first_drill_m", "first_laundry", "laundry_rain", "first_battery_gun", "battery_full", "first_salute", "ship_arms", "ship_disarms", "ship_armed", "first_broadside", "first_bang", "first_target", "target_row", "first_raven", "raven_beaten", "prize_won", "prize_comes", "prize_home", "king_thanks", "ship_mended"]:
		_show_message(ChronicleText.line(entry), UiStyle.BAD if entry["k"] == "hunger" else UiStyle.GOLD)
	elif entry.get("k", "") == &"letter_done":
		_show_message(LettersPanel.thanks(runner.simulation), UiStyle.GOLD)
		_message_left = 9.0  # there is more to read
	elif entry.get("k", "") == &"privilege":
		UiSound.play(&"seal")
		_show_message(ChronicleText.line(entry), UiStyle.GOLD)
		_message_left = 9.0


## On a walk and at the helm there are big round buttons on both sides.
func _message_low() -> float:
	return -230.0 if stroll.on else -build_bar.height() - 12.0


func _show_message(text: String, color: Color = UiStyle.BAD) -> void:
	_message.add_theme_color_override("font_color", color)
	_message.text = text
	# long ones in two lines, or they would lie on the buttons
	var font := _message.get_theme_font("font")
	var wide := font.get_string_size(_message.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _message.get_theme_font_size("font_size")).x
	var most := MESSAGE_WIDE - 100.0 if stroll.on else MESSAGE_WIDE
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	_message.custom_minimum_size.x = most if wide > most else 0.0
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.reset_size()
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message.offset_bottom = _message_low()
	_message.offset_top = _message.offset_bottom
	_message.visible = true
	_message_left = 3.0


func _process(delta: float) -> void:
	_show_curtain()
	_wear_timer -= delta
	if _wear_timer <= 0.0 and runner.simulation.paths.wear_version != _wear_shown:
		# (the whole map of paths is sent to the graphics card)
		_wear_timer = 1.0 if runner.simulation.region.size <= 512 else 3.0
		_wear_shown = runner.simulation.paths.wear_version
		region_view.show_wear(runner.simulation.paths.wear, runner.simulation.roads.kinds)
	if _message_left > 0.0:
		_message_left -= delta
		_message.visible = _message_left > 0.0 and not stroll.at_war() and not stroll.smith.on() and not letters_panel.visible and not book_panel.visible and not trade_panel.visible and not ferry_panel.visible and not board_panel.visible and not commissions_panel.visible and not king_panel.visible and not explore_panel.visible and not town_panel.visible  # they have buttons there
		_message.offset_bottom = _message_low()
	if _debug.visible:
		var sim := runner.simulation
		_debug.text = ("tick %d\nprędkość %s\nticków/s %.1f (cel %.1f)\nzaplanowane zdarzenia %d\n"
			+ "region %d × %d m, ziarno %d\nkawałki %d, trójkąty %d, drzewa %d, budynki %d\nna zewnątrz %d, ścieżki %d m²\nFPS %d") % [
			sim.tick, "pauza" if runner.clock.paused else "%d×" % runner.clock.speed(),
			runner.measured_rate, 0.0 if runner.clock.paused else runner.clock.base_rate * runner.clock.speed(),
			sim.scheduler.size(), sim.region.size, sim.region.size, sim.world_seed,
			region_view.chunks, region_view.triangles,
			sim.region.tree_cells.size() - sim.region.removed_trees.size(), sim.buildings.buildings.size(),
			citizens_view.shown, sim.paths.levels.size(),
			Engine.get_frames_per_second()]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if (menu or benchmark) and key.physical_keycode != KEY_ESCAPE:
		return
	if stroll.on and key.physical_keycode in [KEY_M, KEY_P] or stroll.at_war() and key.physical_keycode != KEY_ESCAPE:
		return
	match key.physical_keycode:
		KEY_G:
			if stroll.on:
				stroll.back()
			else:
				start_stroll()
		KEY_SPACE:
			runner.clock.toggle_pause()
		KEY_1, KEY_2, KEY_3, KEY_4:
			runner.clock.set_speed_index(key.physical_keycode - KEY_1)
		KEY_M:
			parchment.toggle()
		KEY_P:
			population_panel.toggle()
		KEY_F3:
			_debug.visible = not _debug.visible
		KEY_ESCAPE:
			_back()
		_:
			return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if saver == null or not loaded:
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			saver.autosave()


## Esc or the phone's back button: one step back.
func _back() -> void:
	if benchmark:
		benchmark.stop_test("przerwany")
	elif saves:
		_close_saves()
	elif volumes:
		_close_volumes()
	elif menu:
		close_menu()
	elif king_panel.visible:
		king_panel.hide()
	elif commissions_panel.visible:
		commissions_panel.hide()
	elif stroll.at_war():
		open_menu()
	elif trial:
		trial.left.emit()
	elif stroll.on:
		stroll.back()
	elif road_tool.active():
		road_tool.cancel()
	elif field_tool.active():
		field_tool.cancel()
	elif forest_tool.active():
		forest_tool.cancel()
	elif engine_tool.active():
		engine_tool.cancel()
	elif guard_tool.active():
		guard_tool.cancel()
	elif build_tool.active():
		build_tool.cancel()
	elif stock_panel.visible:
		stock_panel.hide()
	elif ferry_panel.visible:
		ferry_panel.hide()
	elif trade_panel.visible:
		trade_panel.hide()
	elif workshop_panel.visible:
		workshop_panel.hide()
	elif board_panel.visible:
		board_panel.hide()
	elif build_bar.is_open():
		build_bar.close()
	elif town_panel.visible:
		town_panel.close()
	elif explore_panel.visible:
		explore_panel.close()
	elif rig.on_map():
		parchment.toggle()
	else:
		open_menu()


func open_menu() -> void:
	if menu:
		return
	saver.take_picture()  # before the menu covers the settlement
	build_tool.cancel()
	road_tool.cancel()
	field_tool.cancel()
	forest_tool.cancel()
	_was_paused = runner.clock.paused
	runner.clock.set_paused(true)
	_let_tools(false)
	_leave_anyway = false
	speech.silent = true
	menu = GameMenu.new()
	menu.trial = trial != null
	_ui.add_child(menu)
	menu.resume_pressed.connect(close_menu)
	menu.save_pressed.connect(open_saves.bind(true))
	menu.load_pressed.connect(open_saves.bind(false))
	menu.sound_pressed.connect(open_volumes)
	menu.leave_pressed.connect(_leave)


func close_menu() -> void:
	menu.queue_free()
	menu = null
	speech.silent = false
	_let_tools(true)
	runner.clock.set_paused(_was_paused)


func open_volumes() -> void:
	menu.hide()
	volumes = SoundScreen.new()
	_ui.add_child(volumes)
	volumes.back_pressed.connect(_close_volumes)


func _close_volumes() -> void:
	volumes.queue_free()
	volumes = null
	menu.show()


func open_saves(saving: bool) -> void:
	saves = SavesScreen.new()
	saves.saving = saving
	saves.suggested_name = runner.simulation.setup.settlement_name
	_ui.add_child(saves)
	saves.back_pressed.connect(_close_saves)
	saves.save_pressed.connect(_save)
	saves.load_pressed.connect(_load)


func _close_saves() -> void:
	saves.queue_free()
	saves = null


func _save(title: String, over: String) -> void:
	var error := saver.save(title, over)
	if error == OK:
		saves.show_note("Zapisano: %s" % title)
	else:
		saves.show_note("Nie udało się zapisać gry (%s)." % error_string(error), true)
	saves.refresh()


func _load(path: String) -> void:
	# read first: the autosave of this game may take the place of the chosen one
	if not GameLaunch.open_save(path):
		saves.show_note("Tego zapisu nie da się wczytać.", true)
		return
	saver.autosave()
	GameLaunch.enter(get_tree())


func _leave() -> void:
	if saver.autosave() != OK and not _leave_anyway:
		_leave_anyway = true
		menu.show_problem("Nie udało się zapisać gry! Naciśnij jeszcze raz, by wyjść bez zapisu.")
		return
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
