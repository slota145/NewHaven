class_name CitizensView
extends Node3D
## Draws everyone who is outside. A figure is put together from a body in the clothes of a trade, hair, a beard and
## a tool (PersonMeshes); every kind of piece is one MultiMesh, and far from the camera the whole figure is one simple piece.
## Positions are worked out from the planned walks every frame; people indoors are not drawn at all, and
## nobody is when the camera is far away.
## Indoors means: in a closed building nobody looks into. In yards, sheds and opened buildings people are seen
## at their work stations, at the table or in bed (decision D22). Children grow with age. Also the camp: tents and the campfire.

const SHADER := preload("res://assets/shaders/citizen.gdshader")
const CART_SHADER := preload("res://assets/shaders/cart.gdshader")
## Above this camera distance people are too small to see.
const MAX_DISTANCE := 150.0
const STEP_LENGTH := 1.5
const CHOP_SECONDS := 1.4
const SAW_SECONDS := 1.1
## Metres per tick people walk inside buildings.
const INDOOR_SPEED := 0.7
## Ticks a farmer works in one place of the field.
const FIELD_TURN := 45
## Seconds between two strokes of the oars.
const STROKE_SECONDS := 1.9
const BABY_SIZE := 0.42
const GROWN_CHILD_SIZE := 0.85

## Farther from the camera than this people are drawn in their simple form.
const DETAIL_DISTANCE := 42.0
## Where the hands of somebody with a rod are, and the middle of a load in the arms, from the feet.
const ROD_HANDS := Vector3(0.0, 0.84, 0.38)
## With a brush at the flank of a horse.
const BRUSHING := 256.0
## Poses of citizen.gdshader for the keeper of cows.
const MILKING := 158.0
const TUGGING := 160.0
## At an anvil with a hammer and tongs.
## With apples and hops.
const TYING := 170.0
const ON_STILTS := 172.0
const PRUNING := 174.0
const ON_LADDER := 176.0
const PULLING := 148.0
## An ear at something (the kiln of the pottery, an old olive tree).
const LISTENING := 240.0
const ANVIL := 162.0
const PUSHING := 164.0
const SLEDGE := 50.0
## Where the load lies on a barrow.
const ON_BARROW := Vector3(0, 0.86, 1.2)
const LOAD := Vector3(0.0, 1.08, 0.42)
## Height of the underside of somebody sitting (without the clothes) over the place of the feet, and of the hips.
const SITTING := 0.545
## People out of the picture are not worked out at all. Room around its edges (m): for the shadows of those who walk, and for
## those at work, who can be heard and move things in their workshops.
const EDGE_WALK := 7.0
const EDGE_WORK := 18.0
## From this far away the walkers, and from FAR_STILL everybody outside, are worked out in every third frame only and
## moved on in between.
const FAR_WALK := 55.0
const FAR_STILL := 80.0
const FAR_EVERY := 3
const LEVELS_FRAMES := 120
## Those doing something else (on board, hunting, at the feast) are always worked out: they are not where their cell is.
const AT_THEIR_CELL: Array[Citizen.Act] = [Citizen.Act.HOME, Citizen.Act.WORK, Citizen.Act.BREAK, Citizen.Act.CHOP, Citizen.Act.STROLL,
	Citizen.Act.HAUL, Citizen.Act.WATCH, Citizen.Act.FISH, Citizen.Act.CATCH, Citizen.Act.BRING, Citizen.Act.PICK, Citizen.Act.GATHER,
	Citizen.Act.SHOES, Citizen.Act.COAT, Citizen.Act.WARM, Citizen.Act.REST, Citizen.Act.TEND, Citizen.Act.ERRAND, Citizen.Act.LAMPS, Citizen.Act.BEACH, Citizen.Act.FOREST, Citizen.Act.PARK, Citizen.Act.PATROL, Citizen.Act.DIG, Citizen.Act.ENGINE]


## What was drawn of somebody far away, to be drawn again a little further on.
class Drawn:
	var walk: Walk
	var act: Citizen.Act
	var time := 0.0
	var frame := 0
	var at := Vector3.ZERO
	var head := Vector3.ZERO
	## Metres in a tick; known from the second time on.
	var speed := Vector3.ZERO
	var steady := false
	var pieces: Array[int] = []
	var places: Array[Transform3D] = []
	var looks: Array[Color] = []
	var goods: Array[StringName] = []
	var arms: Array[Transform3D] = []


## The first key of every kind of piece in _pieces.
## Room for each kind of piece; two numbers for every entry of PersonMeshes.OUTFITS.
const KIND := 200
enum Piece { BODY = 0, FAR = KIND, HAIR = KIND * 2, BEARD = KIND * 3, TOOL = KIND * 4, WINTER = KIND * 5, WINTER_FAR = KIND * 6 }

## Numbers in PersonMeshes.WINTER, and the part of putting a coat on after which it is on.
const OLD_CLOAK := 4
const HATS := 5
const SHAWL := 8
const RAIN_CAPE := 9
const RAIN_HOOD := 10
const HOODED: Array[int] = [RAIN_CAPE, RAIN_HOOD]
const CAPE_ONLY: Array[int] = [RAIN_CAPE]
const COAT_ON := 0.26
const NOTHING: Array[int] = []
const ONLY_CLOAK: Array[int] = [OLD_CLOAK]

## BENCH: before the house; YARD: with the washing.
enum Indoors { NO, UNSEEN, WORK, TABLE, BED, BENCH, YARD }

var rig: CameraRig
## To know which buildings are opened (optional).
var buildings: BuildingsView
## For the height of ramps on roads (optional).
var roads: RoadsView
## Where people still on board of a ship are (optional).
var ships: ShipView
## The cutters, for those on board (may be missing in tests).
var fleet: FleetView
var wakes: WakeView
## Draws the game hunters carry (optional).
var feast: FeastView
var tavern: TavernView
var bath: BathView
var market: MarketView
var office: OfficeView
## The guards, who choose what they do by themselves.
var guards: WatchView
## The gunners on the quay.
var gunners: BatteryView
## At the engines of the castle.
var engines: EnginesView
## And in the castle: where they are and what they do there.
var garrison: GarrisonView
var wildlife: WildlifeView
var pigs: PigsView
## Where strokes of the saw and of the axe stand still while the game is paused.
var frozen := Vector2(0.2, 0.3)
## Trees being cut: where the woodcutters stand (optional).
var felling: FellingView
## How many figures were drawn in the last frame.
var shown := 0
var _sim: Simulation
var _clock: SimClock
## Hears the work of everybody who is drawn (optional).
var ears: SoundView
## Carts on their way now, by driver.
var rolling: Dictionary[int, Vector3] = {}
var _people_material := ShaderMaterial.new()
## Piece + number of the piece → who has it now.
var _pieces: Dictionary[int, MultiMesh] = {}
var _piece_nodes: Dictionary[int, MultiMeshInstance3D] = {}
var _piece_counts: Dictionary[int, int] = {}
var _looks: Dictionary[int, Look] = {}
var _eye := Vector3.ZERO
var _near_all := true
## The four sides of the picture; empty = everything is seen.
var _sides: Array[Plane] = []
var _drawn: Dictionary[int, Drawn] = {}
## Writes down what is drawn of the person now, when they are far away.
var _tape: Drawn
var _frame := 0
## Height of the ground people walk on in each cell (NAN = not needed yet); only used while a frame is drawn.
var _levels := PackedFloat32Array()
var _levels_of := Vector2i.ZERO
var _levels_hold := false
var _winter := false
## It rains: hoods up.
var _rainy := false
var rain: RainView
## Children in the puddles: how far their jump was in the last frame.
var _hops: Dictionary[int, float] = {}
var _boats: MultiMesh
## Loads in people's arms, one MultiMesh per kind of goods.
var _loads: Dictionary[StringName, MultiMesh] = {}
var _crated: Dictionary[StringName, StringName] = {}
var _load_counts: Dictionary[StringName, int] = {}
## Horses with carts: on the road and waiting in the sheds. Metres each driver has gone, for legs and wheels.
var _carts: MultiMesh
var _horses: HorsesView
var _driven: Dictionary[int, float] = {}
var _right: Dictionary[int, float] = {}
var carts_shown := 0
## Rowing boats that are out: [hut, number of the boat]; and the direction each fisher's boat points in.
var _out: Dictionary[Vector2i, bool] = {}
var _bow: Dictionary[int, float] = {}
## The boat drawn last.
var _hull := Transform3D.IDENTITY
## Direction each person looks in (turning smoothly).
var _yaw: Dictionary[int, float] = {}
## Each worker's number in the team (which station they take).
var _station: Dictionary[int, int] = {}
var _net_houses: Array[int] = []
var _lodges: Array[int] = []
var _gatherers: Array[int] = []
## Where the first hunter of a hunt was drawn in this frame, for the pole between the two.
var _leaders: Dictionary[int, Transform3D] = {}
var _stations_old := true
## The people of each bakery, in the order of their numbers.
var _bakers: Dictionary[int, Array] = {}
## The same for tanneries and shoemakers' workshops (LeatherWork).
var _crafts: Dictionary[int, Array] = {}
var _stores: Array[int] = []
var _dock_stores: Array[int] = []
var _sawmills: Array[int] = []
var _coop_ids: Array[int] = []
var _pasture_ids: Array[int] = []
## The woodcutters of each hut, in the order of their numbers.
var _huts: Dictionary[int, Array] = {}
var _fisheries: Array[int] = []
## Every hut of fishers with boats.
var _moorings: Array[int] = []
## Where the one at each frame saw stands in this frame.
var _cranking: Dictionary[int, Transform3D] = {}
## And where the one at the grindstone sits: [place, pose].
var _sharpening: Dictionary[int, Array] = {}
## What porters move in the sheds in this frame: building -> [[StoreWork.Job, where the porter stands], …].
var _handling: Dictionary[int, Array] = {}
var _shared: Dictionary[StringName, int] = {}
var _shared_at := -1
## What the keepers of each granary do in this frame (GranaryWork.Job).
var _keeping: Dictionary[int, Array] = {}
## Where each person belongs now (without smoothing) and how far behind the figure still is: entering a
## building and changing places is walked, not jumped.
var _places: Dictionary[int, Vector3] = {}
var _behind: Dictionary[int, Vector3] = {}
## Quarries; how far their blasts were in the last frame; the puffs of the powder mills already seen.
var _pit_ids: Array[int] = []
var _blast_seen: Dictionary[int, float] = {}
var _puffed: Dictionary[int, int] = {}
## Where something has just gone off, for whoever listens (SoundView takes them away).
var bangs: Array[Vector3] = []
## The same from the big gun of a gunboat.
var big_bangs: Array[Vector3] = []
var puffs: Array[Vector3] = []
var _last_time := 0.0
## Where the heads of the people drawn in this frame are (for the speech bubbles and for taps).
var heads: Dictionary[int, Vector3] = {}
## The same for the cats, whose numbers are below 0.
var cats: Dictionary[int, Vector3] = {}
var _port_cats: PortCats
## Where the gulls are that the cats look at (null = none).
var port_life: PortLifeView
## Who chats with whom, and how long (s) each has been standing still.
var chats: Dictionary[int, int] = {}
var _still: Dictionary[int, float] = {}
var _standing: Dictionary[int, Vector3] = {}
var _standing_before: Dictionary[int, Vector3] = {}
## Seconds of the gestures (they wait while the game is paused), and until when somebody talks or greets the player.
## Where bees are in orchards, looked up now and then.
var _bees_at: Dictionary[int, Array] = {}
var _next_bees := 0.0
var _seconds := 0.0
var _talks: Dictionary[int, float] = {}
var _greets: Dictionary[int, float] = {}
## Where the player walks about (INF = looks from above): people wave to the figure, not to the sky.
var walker := Vector3.INF
## Children who march behind the figure.
var tail: ChildTail
var _pair_timer := 0.0
var _hour := 0
var _camp := Node3D.new()
var _camp_state := 0
var _wood: Material
var _flame: MeshInstance3D
var _fire_light: OmniLight3D


func setup(sim: Simulation, clock: SimClock, wood_material: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood_material
	_port_cats = PortCats.new(sim)
	_people_material.shader = SHADER
	_boats = _multimesh(CitizenMeshes.boat(), wood_material, false)
	var cart_material := ShaderMaterial.new()
	cart_material.shader = CART_SHADER
	_carts = _multimesh(CartMesh.build(), cart_material, true)
	_horses = HorsesView.new(sim, self, _multimesh(CartMesh.build(true, false), cart_material, true), _multimesh(CartMesh.build(false, true), cart_material, true))
	add_child(_camp)
	sim.events.workforce_changed.connect(func() -> void: _stations_old = true)


## Whether the fire of the camp burns, and where.
func has_campfire() -> bool:
	return _flame != null


func campfire_at() -> Vector3:
	return _flame.position


func _process(delta: float) -> void:
	if _sim == null:
		return
	_update_camp()
	rolling.clear()
	var visible_now := rig == null or rig.distance < MAX_DISTANCE
	shown = 0
	_piece_counts.clear()
	var boats := 0
	_load_counts.clear()
	_out.clear()
	_leaders.clear()
	carts_shown = 0
	_horses.begin()
	heads.clear()
	cats.clear()
	var step := delta if _clock == null or not _clock.paused else 0.0
	_seconds += step
	_pair_timer -= delta
	if _pair_timer <= 0.0:
		_pair_timer = 0.5
		_pair_up()
	_standing.clear()
	if _stations_old:
		_number_workers()
	if visible_now:
		var camera := get_viewport().get_camera_3d() if rig else null
		_near_all = camera == null
		_eye = camera.global_position if camera else Vector3.ZERO
		_sides = camera.get_frustum().slice(2, 6) if camera else ([] as Array[Plane])
		_frame += 1
		_hold_levels()
		_winter = _sim.calendar.season(_sim.tick) == 3
		_rainy = _sim.weather.raining()
		_hour = _sim.calendar.hour(_sim.tick)
		var time := _sim.tick + _clock.alpha() if _clock else float(_sim.tick)
		var turn := 1.0 - exp(-delta * 10.0)
		var chop := fmod(Time.get_ticks_msec() / 1000.0 / CHOP_SECONDS, 1.0) if _clock and not _clock.paused else frozen.y
		var beat := fmod(Time.get_ticks_msec() / 1000.0 / SAW_SECONDS, 1.0) if _clock and not _clock.paused else frozen.x
		var passed := clampf(time - _last_time, 0.0, 30.0)
		_last_time = time
		var citizens := _sim.population.citizens
		for id: int in citizens:
			var c: Citizen = citizens[id]
			_tape = null
			if not _near_all and c.act in AT_THEIR_CELL and not _sim.logistics.carts.has(id):
				var there := _roughly(c, time)
				if _out_of_picture(there, EDGE_WALK if c.walk else EDGE_WORK):
					_forget(id)
					continue
				if c.outside() and not (tail and tail.has(id)):
					var far := there.distance_squared_to(_eye)
					if far > FAR_STILL * FAR_STILL or c.walk and far > FAR_WALK * FAR_WALK:
						if _again(c, time):
							continue
						_tape = Drawn.new()
			var follows := tail != null and tail.has(id)
			var inside := Indoors.NO
			if not c.outside() and not follows:
				inside = _indoors(c)
				if inside == Indoors.UNSEEN:
					_forget(id)
					continue
			elif c.act == Citizen.Act.REST and c.walk == null and _benches(c):
				inside = Indoors.BENCH
			if _sim.logistics.carts.has(id):
				_drive(c, time, passed, turn)
				continue
			_driven.erase(id)
			_right.erase(id)
			var place := position_of(c, time) if inside == Indoors.NO else _place_inside(c, inside)
			if c.act == Citizen.Act.ABOARD:
				place = ships.passenger(c, time) if ships else place
				_places.erase(id)
				_behind.erase(id)
			var afloat := c.act == Citizen.Act.BOAT and _sails(c)
			var rows := false
			if afloat:
				place = _boat(c, time, turn)
				rows = c.walk != null
			else:
				_bow.erase(id)
			var unload_pose := -1.0
			var lies := Basis.IDENTITY
			var boat := _sim.fleet.fishing.ship_of(c) if fleet else null
			if boat:
				# on board of a cutter
				var how := fleet.crew_place(boat, c, time)
				var spot: Vector3 = how[0]
				place = Vector4(spot.x, spot.y, spot.z, how[1])
				unload_pose = SeaWork.pose(how[2], Time.get_ticks_msec() / 1000.0, id)
			elif fleet and c.act == Citizen.Act.LOAD and c.walk == null:
				var how := _fill_basket(c, time)
				place = how[0]
				unload_pose = how[1]
			var parties := feast != null and _sim.feast.is_here(c) and _sim.feast.guests.has(id)
			if parties:
				var how := feast.look(c, time)
				place = how[0]
				unload_pose = how[1]
			var drinks := tavern != null and _sim.tavern.is_here(c)
			if drinks:
				if not tavern.shows(c):
					_forget(id)
					continue
				var how := tavern.look(c)
				place = how[0]
				unload_pose = how[1]
			var bathes := bath != null and _sim.bath.is_here(c)
			if bathes:
				if not bath.shows(c):
					_forget(id)
					continue
				var how := bath.look(c)
				place = how[0]
				unload_pose = how[1]
			var buys := _sim.market.place_of(c) if market else -1
			if buys >= 0:
				var how := market.look(c, buys, time)
				place = how[0]
				unload_pose = how[1]
				_places.erase(id)
				_behind.erase(id)
			if c.act == Citizen.Act.LEAD and _sim.horse_shoes.visits.has(id):
				var how := _horses.driver(c, time, passed, place)
				place = how[0]
				unload_pose = how[1]
			if _sim.horse_teams.led.has(id):
				_horses.lead(id, place, passed)
			if c.act == Citizen.Act.WELCOME and c.walk == null:
				var gangway := _ship_at(_sim.office.welcomes(c), time)
				if gangway != Vector2.INF:
					place.w = atan2(gangway.x - place.x, gangway.y - place.z)
				unload_pose = OfficeView.welcome(1.0 - (c.until_tick - time) / HarbourOffice.WELCOME)
			var sews := _sim.chores.seat_of(c) if c.act == Citizen.Act.MEND else []
			if not sews.is_empty():
				var stool := HarbourWork.seat(_sim, sews[0], sews[1])
				place = Vector4(stool.origin.x, stool.origin.y, stool.origin.z, stool.basis.get_euler().y)
				unload_pose = HarbourWork.mending(_seconds, sews[1])
			elif c.act == Citizen.Act.LAMPS and c.walk == null and _sim.chores.lit < _sim.chores.tour.size():
				var lamp := _sim.chores.tour[_sim.chores.lit]
				place.w = atan2(lamp.x + 0.5 - place.x, lamp.y + 0.5 - place.z)
				unload_pose = HarbourWork.lighting(1.0 - (c.until_tick - time) / HarbourChores.LIGHTING)
			var hunt := _sim.hunting.hunt_of(c)
			if hunt and not (c.walk and _on_water(Vector3(place.x, 0, place.z))):
				var how := HunterWork.look(self, _sim, c, hunt, time)
				place = how[0]
				unload_pose = how[1]
			if engines and engines.works(c):
				var how := engines.look(c, time)
				place = how[0]
				unload_pose = how[1]
				_places.erase(id)
				_behind.erase(id)
			if garrison and garrison.works(c):
				if garrison.hides(c):
					_forget(id)
					continue
				var how := garrison.look(c, time, size_of(c, time))
				place = how[0]
				unload_pose = how[1]
				lies = how[2]
				_places.erase(id)
				_behind.erase(id)
			if c.act == Citizen.Act.UNLOAD and c.walk == null:
				var how := _unload(c, time)
				place = how[0]
				unload_pose = how[1]
				_places.erase(id)
				_behind.erase(id)
			if follows:
				var f: ChildTail.Follower = tail.followers[id]
				place = Vector4(f.at.x, _smooth_ground(f.at), f.at.y, f.yaw)
				unload_pose = tail.pose(id)
				_places.erase(id)
				_behind.erase(id)
			# the harbour master, who walks by the seconds of the view
			var watches := office != null and (inside == Indoors.WORK or c.act == Citizen.Act.WELCOME) and _sim.office.is_master(c)
			if watches and c.walk == null:
				_places.erase(id)
				_behind.erase(id)
			var target := Vector3(place.x, place.y, place.z)
			# somebody far away was worked out some frames ago
			var before: Drawn = _drawn.get(id)
			var frames := _frame - before.frame if before else 1
			var turning := turn if frames == 1 else 1.0 - pow(1.0 - turn, frames)
			var behind := _follow(id, target, passed if frames == 1 else clampf(time - before.time, 0.0, 30.0))
			var yaw := place.w if behind.length_squared() < 0.01 else atan2(-behind.x, -behind.z)
			if _yaw.has(id):
				yaw = lerp_angle(_yaw[id], yaw, turning)
			_yaw[id] = yaw
			var pos := target + behind
			var tall := size_of(c, time)
			var basis := (Basis(Vector3.UP, yaw) * lies).scaled_local(Vector3.ONE * tall)
			var pose := 0.0
			if behind.length_squared() >= 0.01:
				pose = 1.0 + fmod(behind.length() / STEP_LENGTH, 1.0)
			elif inside == Indoors.BED:
				# on the back, head to the wall
				basis = Basis(Vector3.UP, place.w) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * tall)
				pose = 23.0
				pos.y += 0.34  # under the blanket
				# small ones lie higher up, so that the head is on the pillow too
				pos += basis.y.normalized() * 1.2 * (1.0 - tall)
			elif inside == Indoors.TABLE:
				pose = 11.0
				pos.y += 0.43 - SITTING * tall
			elif inside == Indoors.BENCH:
				pose = 11.0
				pos.y += HomeYard.SEAT - SITTING * tall
			elif inside == Indoors.YARD:
				pose = _washing_pose(c, time, Transform3D(basis, pos))
			elif inside == Indoors.WORK and _sharpens(c, _sim.buildings.buildings[c.building_id]):
				pose = SawWork.sharpening_pose(_seconds)
				pos.y += SawWork.STUMP - SITTING * tall
				_sharpening[c.building_id] = [Transform3D(basis, pos), pose]
			elif inside == Indoors.WORK:
				pose = _work_pose(c, beat, chop, Transform3D(basis, pos), yaw)
				if pose >= MILKING and pose < MILKING + 2.0:
					pos.y += LeatherModels.STOOL - SITTING * tall
				elif LeatherWork.sits(pose):
					pos.y += LeatherWork.seat(pose) - SITTING * tall
					_show_craft(c, pose, Transform3D(basis, pos))
				elif guards and WatchView.sits(pose) and (_sim.building_defs[_sim.buildings.buildings[c.building_id].def_id] as BuildingDef).watch:
					pos.y -= SITTING * tall
				elif gunners and BatteryView.sits(pose) and _battery(c.building_id):
					pos.y += BatteryModels.SEAT - SITTING * tall
				if pose >= 3.0 and pose < 4.0:
					_split(c, pose - 3.0, pos, yaw)
				if _splits(c, FisherModels.HUT) and FishWork.carries(_left(c)):
					_show_catch(c, Transform3D(basis, pos + basis * LOAD))
				if _splits(c) and HutWork.held(_left(c)):
					var hands := LOAD if pose < HutWork.BENDS else _hands(pose - HutWork.BENDS)
					_show_load(&"split_wood", Transform3D(basis * Basis(Vector3.UP, 0.0 if HutWork.part(_left(c)) == HutWork.Part.PUT else PI * 0.5), pos + basis * (hands + Vector3(0, -0.15, 0.12))))
			elif afloat:
				pose = 19.0 + fmod(Time.get_ticks_msec() / 1000.0 / STROKE_SECONDS, 1.0) if rows else 11.0
				pos.y -= (SITTING - 0.04) * tall
				if not rows:
					_show_rod(c, time, Transform3D(basis, pos), _water_y(), _hull * PortMeshes.BOAT_FISH)
			elif unload_pose >= 0.0:
				pose = unload_pose
				if parties and pose >= 76.0 and pose < 78.0 or drinks and InnWork.sits(pose) or not sews.is_empty():
					pos.y -= SITTING * tall
				elif bathes:
					if BathWork.sits(pose):
						pos.y -= SITTING * tall
					bath.towel(c, Transform3D(basis, pos + basis * Vector3(0, 1.8, -0.1)))
			elif c.walk:
				if _on_water(pos):
					_grow(_boats, boats + 1)
					_boats.set_instance_transform(boats, Transform3D(Basis(Vector3.UP, yaw), pos))
					_tape = null
					boats += 1
				else:
					pose = 1.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
					if c.act == Citizen.Act.SOLDIER and _sim.garrison.has(c):
						pose = GarrisonView.goes(_sim.garrison, c, pose - 1.0)
					if c.act == Citizen.Act.PATROL:
						pose = WatchView.patrol(_sim.watch.is_night(), pose - 1.0, 0.0)
			elif c.act == Citizen.Act.PATROL:
				pose = WatchView.patrol(_sim.watch.is_night(), -1.0, 1.0 - (c.until_tick - time) / NightWatch.STAY)
			elif c.act == Citizen.Act.WATCH:
				if c.building_id and _sim.buildings.buildings.has(c.building_id) and _sim.buildings.buildings[c.building_id].def_id == Garrison.KEEP:
					# the changing of the guard: children salute as well as they can, and in the end everybody waves
					var gone := _sim.garrison.relief.clock(time) * ReliefShow.SECOND
					var drilled := _sim.garrison.drill.clock(time) * DrillShow.SECOND
					if drilled < DrillShow.LONG + 3.0:
						# children turn and march with them, a little later
						var copied := DrillShow.copy(drilled, id)
						pose = copied[1]
						basis = basis * Basis(Vector3.UP, -float(copied[0]) * TAU)
					elif gone > ReliefShow.DONE:
						pose = 17.0 + fmod(_seconds * 1.4 + id * 0.37, 1.0)
					elif c.stage == Citizen.Stage.CHILD and (id + floori(_seconds / 6.0)) % 3:
						pose = OfficeView.SALUTE + fposmod(_seconds / 4.0 + id * 0.31, 1.0) * 0.998
				elif c.building_id and not _sim.watch.houses().is_empty() and _guard_house(c.building_id):
					# children before the guard: some salute, one waves
					pose = OfficeView.SALUTE + fposmod(_seconds / 4.0 + id * 0.31, 1.0) * 0.998 if (id + floori(_seconds / 6.0)) % 3 else 17.0 + fmod(_seconds * 1.4 + id * 0.37, 1.0)
				elif c.building_id:
					# at a launch: they wave when the ship goes, and now and then before
					var slides := _sim.fleet.boats.values().any(func(boat: Boat) -> bool: return boat.yard == c.building_id and boat.phase <= Boat.Phase.REST)
					if (id + floori(time / 9.0)) % (3 if slides else 9) != (0 if not slides else 1):
						pose = 17.0 + fmod(Time.get_ticks_msec() / 700.0 + id * 0.37, 1.0) if slides else 0.0
				elif _prize_near(c):
					# who would have thought of that: a raven, and ours
					if (id + floori(time / 11.0)) % 4:
						pose = 17.0 + fmod(_seconds * 1.4 + id * 0.37, 1.0)
				elif _at_low_edge(c):
					# sits with the legs over the water; some fish
					pose = 11.0
					var out := _sim.harbour.layout.views[c.cell]
					pos.x += out.x * 0.3 - (pos.x - floorf(pos.x) - 0.5) * absi(out.x)
					pos.z += out.y * 0.3 - (pos.z - floorf(pos.z) - 0.5) * absi(out.y)
					pos.y += 0.06 - SITTING * tall
					if id % 2 == 0:
						_show_load(&"rod", Transform3D(basis, pos + basis * ROD_HANDS))
				elif _sim.harbour.sight() == 2 and (id + floori(time / 9.0)) % 3 == 0:
					pose = 17.0 + fmod(Time.get_ticks_msec() / 700.0 + id * 0.37, 1.0)  # waves to the ship
			elif _sim.park.seat_of(c) >= 0:
				pose = 11.0
				pos.y += HomeYard.SEAT - SITTING * tall
			elif c.act == Citizen.Act.FISH:
				var spot := _shore_place(c)
				if spot != Vector4i.ZERO:
					# at the very edge: some sit with the legs over the water, others stand
					pos.x += spot.z * 0.3 - (pos.x - floorf(pos.x) - 0.5) * absi(spot.z)
					pos.z += spot.w * 0.3 - (pos.z - floorf(pos.z) - 0.5) * absi(spot.w)
				pose = 15.0
				if id % 3 != 0:
					pose = 11.0
					pos.y += 0.06 - SITTING * tall
				# the catch in a basket beside them
				var beside := Vector3(pos.x, 0, pos.z) + Vector3(spot.w, 0, -spot.z) * 0.62 - Vector3(spot.z, 0, spot.w) * 0.2
				beside.y = _ground(Vector2(beside.x, beside.z)) + 0.16
				_show_load(&"basket", Transform3D(Basis(Vector3.UP, yaw), beside))
				_show_fish(id, _caught(c, time), Transform3D(Basis(Vector3.UP, yaw), beside + Vector3(0, 0.02, 0)))
				_show_rod(c, time, Transform3D(basis, pos), _water_y(), beside + Vector3(0, 0.08, 0))
			elif c.act == Citizen.Act.PICK and c.plant >= 0:
				var how := _pick_pose(c, time, pos)
				pose = how[0]
				basis = Basis(Vector3.UP, how[1]).scaled(Vector3.ONE * tall)
				pos = how[2]
				_yaw[id] = how[1]
			elif c.act == Citizen.Act.BEACH and c.walk == null:
				var u := _sim.amber.part(c, time)
				if u >= 0.0:
					# kneels at the lump, then holds it up against the light
					var away := basis * Vector3(0, 0, 0.55)
					pos -= Vector3(away.x, 0, away.z)
					pos.y = _ground(Vector2(pos.x, pos.z))
					pose = 60.0 + fposmod(_seconds * 0.7 + id * 0.37, 1.0) * 0.99
					if u > AmberView.HELD:
						pose = 15.0
						_show_load(&"pebble" if Amber.worth(c.cell) == 0 else &"amber_lump", Transform3D(basis, pos + basis * (LOAD + Vector3(0, -0.06, -0.06))))
			elif c.act == Citizen.Act.SHOES:
				pose = LeatherWork.TRY_ON + clampf(1.0 - (c.until_tick - time) / ShoeSystem.TRY_ON, 0.0, 0.998)
			elif c.act == Citizen.Act.COAT:
				pose = TailorWork.PUT_ON + clampf(1.0 - (c.until_tick - time) / CoatSystem.TRY_ON, 0.0, 0.998)
				if pose - TailorWork.PUT_ON < COAT_ON:
					_show_load(&"blue_coat_open" if c.coat_blue else &"coat_open", Transform3D(basis, pos) * TailorWork.held(PersonPose.shake(0.9)))
			elif c.act == Citizen.Act.WARM:
				pose = Idling.AT_FIRE
			elif c.act == Citizen.Act.ERRAND and c.walk == null:
				# plants the tree on their knees, or fits the panes
				pose = (138.0 if _sim.gardens.cells.has(c.cell) else 9.0) + fposmod(_seconds * 0.45, 0.999)
			elif c.act == Citizen.Act.TEND and _sim.gardens.cells.has(c.cell):
				# weeds, and gives water
				@warning_ignore("integer_division")
				if (_sim.tick / 8 + id) % 2:
					pose = 138.0 + fposmod(_seconds * 0.45, 0.999)
				else:
					_sprinkle(id, Transform3D(basis, pos), sin(beat * 0.5 * TAU))
					pose = 140.0 + fposmod(beat * 0.5, 1.0)
			elif c.act == Citizen.Act.DIG and c.walk == null and _sim.moats.jobs.has(id):
				pose = _digs(c, time, Transform3D(basis, pos))
			elif c.act == Citizen.Act.FOREST and _sim.forestry.jobs.has(id) and _sim.forestry.jobs[id].kind == Forestry.Kind.PLANT:
				var u := Forestry.part(_sim.forestry.jobs[id], time)
				if u >= 0.0:
					pose = _plants_tree(c, u, beat, Transform3D(basis, pos))
			elif c.act == Citizen.Act.CHOP or c.act == Citizen.Act.FOREST:
				pose = _chop(c, time, fmod(chop + (id % 7) / 7.0, 1.0), pos, yaw)
			if c.basket_good == Truffles.LEASH and c.act == Citizen.Act.GATHER and _sim.truffles.outings.has(id):
				var at := _on_leash(c, time, Transform3D(basis, pos))
				pose = at.w
				if c.walk == null:
					pos = Vector3(at.x, _ground(Vector2(at.x, at.y)), at.y)
					yaw = lerp_angle(yaw, at.z, turning)
					_yaw[id] = yaw
					basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * tall)
			if c.act == Citizen.Act.SCOUT and not c.bundle and _sim.explorers.packed(c):
				_show_load(&"backpack", Transform3D(basis, pos))
			var haul: Haul = _sim.logistics.hauls.get(id)
			if c.bundle:
				var steps := 0.0
				if c.walk:
					steps = c.walk.progress(time)
				elif c.act == Citizen.Act.ABOARD and ShipView.walking(c, time):
					steps = c.until_tick - time
				pose = 15.0 + fmod(steps / STEP_LENGTH, 1.0)
				_show_load(&"bundle", Transform3D(basis, pos + basis * LOAD))
			elif haul and haul.loaded and haul.good == HorseKeeping.HORSE:
				pose = TruffleWork.LEASH + (fposmod(c.walk.progress(time) / STEP_LENGTH, 1.0) * 0.998 if c.walk else 0.0)
				_horses.rope(c, Transform3D(basis, pos), pose)
			elif haul and haul.loaded and haul.good == Battery.GUN and not (c.walk and _on_water(pos)):
				# on its own wheels, with a lot of puffing
				var gone := c.walk.progress(time) if c.walk else 0.0
				pose = PUSHING + fposmod(gone / STEP_LENGTH, 1.0) * 0.999 if c.walk else PUSHING
				_show_load(&"cannon_gun", Transform3D(basis, pos) * BatteryView.before(gone))
			elif haul and _barrows(c, haul):
				pose = PUSHING if c.walk == null or _on_water(pos) else PUSHING + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0) * 0.999
				var barrow := Transform3D(basis, pos)
				_show_load(&"barrow", barrow)
				if haul.loaded:
					_show_load(_packed(haul), barrow * Transform3D(Basis.IDENTITY, ON_BARROW))
					if haul.count > _sim.balance.carry_capacity:
						_show_load(_packed(haul), barrow * Transform3D(Basis(Vector3.UP, 0.12), ON_BARROW + Vector3(0, 0.34, 0.02)))
			elif haul and haul.loaded:
				if c.walk == null:
					pose = 15.0
				elif not _on_water(pos):
					pose = 15.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
				var keeper: Building = _sim.buildings.buildings.get(c.workplace_id)
				if haul.good == BlackPowder.GOOD and not (c.walk and _on_water(pos)):
					# nobody wants to be the one who stumbles with this
					pose = PowderWork.TIPTOE + (fmod(c.walk.progress(time) / PowderWork.STEP, 1.0) * 0.998 if c.walk else 0.0)
					_show_load(BlackPowder.GOOD, Transform3D(basis, pos + basis * LOAD))
				elif keeper and keeper.def_id == GranaryModels.GRANARY and haul.good in LogisticsSystem.RAW_FOOD and not (c.walk and _on_water(pos)):
					# keepers take a sack on the shoulder
					pose += GranaryWork.SHOULDER - 15.0
					_show_load(&"grain_sack" if haul.good == &"grain" else &"flour_sack", Transform3D(basis, pos)
						* Transform3D(Basis(Vector3.BACK, 1.45), GranaryWork.ON_SHOULDER + (Vector3.ZERO if haul.good == &"grain" else Vector3(0.28, -0.03, 0))))
				else:
					_show_load(_packed(haul), Transform3D(basis, pos + basis * LOAD))
			elif c.errand == BlackPowder.GOOD and c.walk and not _on_water(pos):
				# for the fireworks of the feast
				pose = PowderWork.TIPTOE + fmod(c.walk.progress(time) / PowderWork.STEP, 1.0) * 0.998
				_show_load(BlackPowder.GOOD, Transform3D(basis, pos + basis * LOAD))
			elif c.errand in HarvestFeast.DRINKS and c.walk and not _on_water(pos):
				# a whole barrel for the feast
				var gone := c.walk.progress(time)
				pose = BreweryWork.ROLL + fmod(gone / BreweryWork.STEP, 1.0) * 0.998
				_show_load(StringName("cask_" + c.errand), Transform3D(Basis(Vector3.UP, yaw), pos) * BreweryWork.before(Vector3.ZERO, gone, 1.35))
			elif c.act == Citizen.Act.FOREST and c.walk and _sim.forestry.jobs.has(id) and _sim.forestry.jobs[id].kind == Forestry.Kind.PLANT and not _on_water(pos):
				pose = 15.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
				_show_load(_sapling(c), Transform3D(basis, pos + basis * (LOAD + Vector3(0, -0.12, 0))))
			elif c.errand_n > 0 and c.walk:
				# something for the own house, or apples from its tree
				pose = 15.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
				_show_load(c.errand, Transform3D(basis, pos + basis * LOAD))
			elif c.wood and not (c.walk and _on_water(pos)):
				pose = 15.0 + (fmod(c.walk.progress(time) / STEP_LENGTH, 1.0) if c.walk else 0.0)
				_show_load(&"wood", Transform3D(basis, pos + basis * LOAD))
			elif c.act == Citizen.Act.CATCH and c.fish and not (c.walk and _on_water(pos)):
				pose = 15.0 + (fmod(c.walk.progress(time) / STEP_LENGTH, 1.0) if c.walk else 0.0)
				var arms := Transform3D(basis, pos + basis * LOAD)
				_show_load(&"basket", arms)
				_show_fish(id, c.fish, arms * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
			elif inside == Indoors.WORK and behind.length_squared() >= 0.01 and _splits(c, FisherModels.HUT) and _left(c) > FishWork.GO:
				# from the door to the table, still with the basket
				pose = 15.0 + fmod(behind.length() / STEP_LENGTH, 1.0)
				_show_catch(c, Transform3D(basis, pos + basis * LOAD))
			elif c.basket and c.walk and c.basket_good not in [Shepherding.LEADS, PigKeeping.SCRAPS, Truffles.LEASH] and not _on_water(pos):
				pose = 15.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
				var arms := Transform3D(basis, pos + basis * LOAD)
				if c.basket_good == Poultry.CRATE:
					_show_load(Poultry.CRATE, arms)
				elif c.basket_good == Amber.GOOD:
					_show_load(&"heap_amber" if c.basket > 1 else &"amber_lump", arms)
				else:
					_show_load(&"basket", arms)
					_show_load(StringName("heap_" + c.basket_good), arms)
			elif c.basket and c.walk and c.basket_good == Poultry.CRATE:
				_show_load(Poultry.CRATE, Transform3D(basis, pos + basis * Vector3(0, 0.3, 0.72)))  # in the boat
			elif c.basket_good == Shepherding.DUNG and c.basket == Shepherding.SPREADS and behind.length_squared() < 0.01:
				# out of the basket on the arm, over the field
				var throw := fposmod(_seconds * 0.55, 1.0)
				pose = 32.0 + throw * 0.999
				_scatter(id, throw, pos, yaw, &"dung")
			elif inside == Indoors.WORK and _pit_ids.has(c.building_id):
				var b: Building = _sim.buildings.buildings[c.building_id]
				if behind.length_squared() >= 0.01 and _sim.powder.since(b) >= 0 and BlastWork.carries(_blast_turn(c, b, _sim.building_defs[b.def_id]), _sim.powder.since(b)) != &"":
					pose = PowderWork.TIPTOE + fmod(behind.length() / PowderWork.STEP, 1.0) * 0.998
					_show_load(BlackPowder.GOOD, Transform3D(basis, pos + basis * LOAD))
			elif inside == Indoors.WORK and pose >= PowderWork.TIPTOE and pose < PowderWork.TIPTOE + 2.0:
				_show_load(BlackPowder.GOOD, Transform3D(basis, pos + basis * LOAD))
			elif inside == Indoors.WORK and behind.length_squared() >= 0.01 and _crafts.has(c.building_id):
				var what := _craft_load(c)
				if what != &"":
					pose = (SaltWork.YOKE if what == &"salt_yoke" else 15) + fmod(behind.length() / STEP_LENGTH, 1.0) * 0.998
					_show_load(what, Transform3D(basis, pos + basis * LOAD))
			elif inside == Indoors.WORK and behind.length_squared() >= 0.01 and _splits(c) and _left(c) > HutWork.GATHER:
				# from the door to the block, still with the logs
				pose = 15.0 + fmod(behind.length() / STEP_LENGTH, 1.0)
				_show_load(&"wood", Transform3D(basis, pos + basis * LOAD))
			if c.act == Citizen.Act.LEAD:
				if behind.length_squared() >= 0.01:
					pose = TruffleWork.LEASH + fposmod(-behind.length() / STEP_LENGTH, 1.0) * 0.998
				_horses.rope(c, Transform3D(basis, pos), pose)
			if hunt:
				_show_hunt(c, hunt, Transform3D(basis.orthonormalized(), pos), time)
			if pose == 0.0 and not afloat and (inside == Indoors.NO or inside == Indoors.WORK) and _shows_gestures(id, pos):
				var how := _idle(c, pos, yaw, inside, step)
				pose = how.x
				if pose >= Idling.BLOW and pose < Idling.SHIVER and fmod(pose * 3.0, 1.0) > 0.35:
					var far := fmod(pose * 3.0, 1.0)
					_show_load(&"puff", Transform3D(basis.scaled_local(Vector3.ONE * (0.6 + far)), pos + basis * Vector3(0, 1.33 + far * 0.1, 0.2 + far * 0.3)))
				if how.y != yaw:
					yaw = lerp_angle(yaw, how.y, turn)
					_yaw[id] = yaw
					basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * tall)
			else:
				_still.erase(id)
			if gunners and inside == Indoors.WORK and pose >= OfficeView.SPYGLASS and pose < OfficeView.SPYGLASS + 1.5 and _battery(c.building_id):
				gunners.hold(_sim.buildings.buildings[c.building_id], Transform3D(basis, pos), pose)
			if watches:
				office.hold(_sim.buildings.buildings[c.workplace_id], Transform3D(basis, pos), pose)
			_show_person(c, Transform3D(basis, pos), pose, inside)
			if _tape:
				_keep_drawn(c, time, pos, before)
			elif before:
				_drawn.erase(id)
		_tape = null
		_park(passed)
		_moor()
		_bakeries(time)
		_leather()
		_blasts()
		if gunners:
			for b: Building in _sim.battery.batteries():
				for thing: Array in gunners.things(b):
					_show_load(thing[0], thing[1])
		if fleet:
			for thing: Array in fleet.smoke():
				_show_load(thing[0], thing[1])
		_blossom_bees()
		_granaries(time)
		_storehouses(time)
		_platforms()
		_coops(time)
		_pastures(time)
		_saws()
		_stacks()
		_racks()
		var gulls: Array[Vector3] = []
		if port_life:
			gulls = port_life.gull_places()
		for cat: Array in _port_cats.now(time, _seconds, gulls):
			_show_cat(cat[0], cat[1], cat[2])
		_show_lodges()
		_show_trays()
		if felling and felling.governors:
			_governor_fells()
	_levels_hold = false
	_carts.visible_instance_count = carts_shown
	_horses.finish()
	for key: int in _pieces:
		_pieces[key].visible_instance_count = _piece_counts.get(key, 0)
		_piece_nodes[key].visible = _piece_counts.has(key)
	_boats.visible_instance_count = boats
	for good: StringName in _loads:
		_loads[good].visible_instance_count = _load_counts.get(good, 0)


# --- who has to be worked out ---------------------------------------------------------------------------------

## Where somebody is, to about a metre.
func _roughly(c: Citizen, time: float) -> Vector3:
	if tail and tail.has(c.id):
		var at := tail.followers[c.id].at
		return Vector3(at.x, walker.y + 0.9, at.y)
	var size := _sim.region.size
	if c.act <= Citizen.Act.WORK and c.walk == null:
		var b: Building = _sim.buildings.buildings.get(c.building_id)
		if b:
			var middle := b.middle()
			return Vector3(middle.x, b.base_height * RegionMap.HEIGHT_STEP, middle.y)
	var cell := c.walk.cells[floori(c.walk.progress(time))] if c.walk else c.cell
	if cell < 0:
		return _eye
	@warning_ignore("integer_division")
	return Vector3(cell % size + 0.5, _sim.region.heights[cell] * RegionMap.HEIGHT_STEP + 0.9, cell / size + 0.5)


func _out_of_picture(at: Vector3, edge: float) -> bool:
	return _sides.size() == 4 and (_sides[0].distance_to(at) > edge or _sides[1].distance_to(at) > edge
		or _sides[2].distance_to(at) > edge or _sides[3].distance_to(at) > edge)


## Nothing of the building's work can be seen from here.
func _unseen(b: Building, reach: float) -> bool:
	if _near_all:
		return false
	var middle := b.middle()
	return Vector2(_eye.x, _eye.z).distance_to(middle) > reach \
		or _out_of_picture(Vector3(middle.x, b.base_height * RegionMap.HEIGHT_STEP, middle.y), EDGE_WORK)


func _forget(id: int) -> void:
	_yaw.erase(id)
	_places.erase(id)
	_behind.erase(id)
	_bow.erase(id)
	_drawn.erase(id)


## Draws somebody far away once more, a little further on. False when it is time to look again.
func _again(c: Citizen, time: float) -> bool:
	var d: Drawn = _drawn.get(c.id)
	if d == null or not d.steady or d.walk != c.walk or d.act != c.act or (_frame + c.id) % FAR_EVERY == 0 \
			or _frame - d.frame >= FAR_EVERY or c.walk and time >= c.walk.arrive_tick:
		return false
	var on := d.speed * (time - d.time)
	for i: int in d.pieces.size():
		var at := d.places[i]
		at.origin += on
		_put(d.pieces[i], at, d.looks[i])
	for i: int in d.goods.size():
		var at := d.arms[i]
		at.origin += on
		_show_load(d.goods[i], at)
	heads[c.id] = d.head + on
	shown += 1
	return true


func _keep_drawn(c: Citizen, time: float, at: Vector3, before: Drawn) -> void:
	var d := _tape
	d.walk = c.walk
	d.act = c.act
	d.time = time
	d.frame = _frame
	d.at = at
	d.head = heads[c.id]
	if before and before.walk == c.walk and before.act == c.act:
		d.steady = true
		var passed := time - before.time
		if c.walk and passed > 0.0:
			d.speed = (at - before.at) / passed
	_drawn[c.id] = d


# --- standing about -----------------------------------------------------------------------------------------

## Far away nobody would see the gestures.
func _shows_gestures(id: int, at: Vector3) -> bool:
	return _near_all or _greets.has(id) or at.distance_squared_to(_eye) < 80.0 * 80.0


## [pose, direction] of somebody who only stands there.
func _idle(c: Citizen, at: Vector3, yaw: float, inside: Indoors, step: float) -> Vector2:
	var still: float = _still.get(c.id, 0.0) + step
	_still[c.id] = still
	if _greets.has(c.id):
		if _greets[c.id] > _seconds:
			return Vector2(17.0 + fmod(_seconds * 1.6, 1.0), atan2(walker.x - at.x, walker.z - at.z) if walker != Vector3.INF else atan2(_eye.x - at.x, _eye.z - at.z))
		_greets.erase(c.id)
	if _rainy and inside == Indoors.NO and c.act == Citizen.Act.STROLL and _sim.routine.splashes(c):
		return Vector2(_puddle_jump(c.id, at, still), yaw)
	var other: int = chats.get(c.id, 0)
	if inside == Indoors.NO and c.walk == null and (c.act == Citizen.Act.STROLL or c.act == Citizen.Act.BREAK or c.act == Citizen.Act.PARK
			or c.act == Citizen.Act.WATCH and c.building_id == 0 and _sim.harbour.sight() == 0):
		_standing[c.id] = at
	if other and _standing_before.has(other):
		var there := _standing_before[other]
		var towards := atan2(there.x - at.x, there.z - at.z)
		if _talks.get(c.id, 0.0) > _seconds:
			return Vector2(Idling.TALK + 0.17 + fmod(_seconds * 0.27, 0.66), towards)
		if _talks.get(other, 0.0) > _seconds:
			return Vector2(Idling.LISTEN + 0.17 + fmod(_seconds * 0.27, 0.66), towards)
		return Vector2(Idling.chat_pose(c.id, other, _seconds), towards)
	if _talks.get(c.id, 0.0) > _seconds:
		return Vector2(Idling.TALK + 0.17 + fmod(_seconds * 0.27, 0.66), yaw)
	return Vector2(Idling.pose(c, still, 3 if _winter else _sim.calendar.season(_sim.tick), _hour, _winter and inside == Indoors.NO and _sim.coats.cold(c)), yaw)


## Hop, hop, hop, and a moment to look at how far it went.
func _puddle_jump(id: int, at: Vector3, still: float) -> float:
	var t := fposmod(still + id * 0.7, 3.1) / 2.2
	var before: float = _hops.get(id, 0.0)
	_hops[id] = t
	if t >= 1.0:
		return 0.0
	for landing: float in [0.27, 0.52, 0.77]:
		if before < landing and t >= landing and t - before < 0.2:
			if rain:
				rain.splash(at)
			if ears:
				ears.play(&"splash", at)
	return Idling.HOP + t * 0.998


## Two people who stand next to each other begin to chat.
func _pair_up() -> void:
	_standing_before = _standing.duplicate()
	for id: int in chats.keys():
		if not _standing.has(id) or not _standing.has(chats[id]):
			chats.erase(id)
	var ids := _standing.keys()
	for i: int in ids.size():
		var id: int = ids[i]
		if chats.has(id):
			continue
		var best := 0
		var near := 2.1 * 2.1
		for k: int in range(i + 1, ids.size()):
			var other: int = ids[k]
			var d := _standing[id].distance_squared_to(_standing[other])
			if d < near and not chats.has(other):
				near = d
				best = other
		if best:
			chats[id] = best
			chats[best] = id


## Somebody says something for so long: the hands help, when they are free.
func talk(id: int, seconds: float) -> void:
	_talks[id] = _seconds + seconds
	for old: int in _talks.keys():
		if _talks[old] < _seconds:
			_talks.erase(old)


## Turns to the player and waves, when they only stand there.
func greet(id: int) -> void:
	_greets[id] = _seconds + 1.7


## Who is at this place on the screen (0 = nobody): the finger may miss a little, but only from near by.
func person_at(screen_pos: Vector2, camera: Camera3D) -> int:
	var best := 0
	var best_distance := 1.0
	for id: int in heads:
		var head := heads[id]
		if camera.is_position_behind(head):
			continue
		var top := camera.unproject_position(head)
		var c := _sim.population.citizens[id] as Citizen
		var tall := size_of(c, _sim.tick) * 1.75
		var foot := camera.unproject_position(head - Vector3(0, tall, 0))
		var high := top.distance_to(foot)
		if high < 16.0:
			continue  # too far away to be meant
		var near := Geometry2D.get_closest_point_to_segment(screen_pos, top, foot)
		var d := near.distance_to(screen_pos) / clampf(high * 0.3, 12.0, 34.0)
		if d < best_distance:
			best_distance = d
			best = id
	for id: int in cats:
		# they are small, so a finger need not be exact
		var top := cats[id]
		if camera.is_position_behind(top):
			continue
		var high := camera.unproject_position(top).distance_to(camera.unproject_position(top - Vector3(0, 0.45, 0)))
		if high < 5.0:
			continue
		var d := camera.unproject_position(top - Vector3(0, 0.25, 0)).distance_to(screen_pos) / clampf(high * 0.9, 16.0, 40.0)
		if d < best_distance:
			best_distance = d
			best = id
	return best


## A driver on the cart with what it carries.
func _drive(c: Citizen, time: float, passed: float, turn: float) -> void:
	var size := _sim.region.size
	var at := position_of(c, time)
	var aside := _aside(c)
	var here := Vector2(at.x - aside.x, at.z - aside.y)
	var yaw := at.w
	var ahead := here
	if c.walk:
		var p := c.walk.progress(time)
		var last := c.walk.cells.size() - 1.0
		# the axle follows the way, the horse is a little further on it
		ahead = c.walk.point(minf(p + 1.8, last), size)
		var tail := c.walk.point(maxf(p - 1.0, 0.0), size)
		if ahead.distance_squared_to(tail) > 0.5:
			yaw = atan2(ahead.x - tail.x, ahead.y - tail.y)
	yaw = lerp_angle(_yaw[c.id], yaw, minf(turn * 0.7, 1.0)) if _yaw.has(c.id) else yaw
	_yaw[c.id] = yaw
	_places.erase(c.id)
	_behind.erase(c.id)
	var dir := Vector2(sin(yaw), cos(yaw))
	# keeps to the right, so carts can pass each other (less on a bridge with its rails)
	var bridge := _sim.region.in_bounds(floori(here.x), floori(here.y)) \
		and _sim.roads.is_bridge(_sim.region.index(floori(here.x), floori(here.y)))
	var right := move_toward(_right.get(c.id, 0.0), 0.2 if bridge else 0.6, passed * 0.3)
	_right[c.id] = right
	var way := here
	here += Vector2(-dir.y, dir.x) * right
	var y0 := _smooth_ground(way - dir * 0.9)
	var y1 := _smooth_ground(way + dir * 2.3)
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(y1 - y0, 3.2))
	var pos := Vector3(here.x, lerpf(y0, y1, 0.28), here.y)
	var gone: float = _driven.get(c.id, 0.0) + (passed * 0.9 if c.walk else 0.0)
	_driven[c.id] = fmod(gone, 1000.0)
	_show_cart(Transform3D(basis, pos), _driven[c.id], _horses.coat_of(c))
	var pair: Vector2i = _sim.horse_shoes.riders.get(c.id, Vector2i(0, -1))
	if pair.y >= 0 and _sim.horse_teams.has(pair.x, pair.y):
		var on := Vector2(pos.x, pos.z)
		if c.walk:
			on = c.walk.point(minf(c.walk.progress(time) + 5.4, c.walk.cells.size() - 1.0), size) + Vector2(-dir.y, dir.x) * right
		_horses.tandem(c.id, pair, Transform3D(basis, pos), on, _driven[c.id], passed)
	if c.walk:
		rolling[c.id] = pos
	_show_person(c, Transform3D(basis, pos + basis * CartMesh.SEAT), 11.0, Indoors.NO)
	var haul: Haul = _sim.logistics.hauls.get(c.id)
	if haul and haul.loaded and haul.good == Battery.GUN:
		_show_load(&"cannon_gun", Transform3D(basis * Basis.from_scale(Vector3(0.9, 0.9, 0.86)), pos + basis * (CartMesh.BED + Vector3(0, -0.12, -0.1))))
	elif haul and haul.loaded:
		for i: int in clampi(ceili(haul.count / 8.0), 1, 6):
			var spot := CartMesh.BED + Vector3(0.0, 0.3 * [0, 0, 0, 1, 1, 2][i], [-0.55, 0.0, 0.32, -0.3, 0.12, -0.1][i])
			_show_load(haul.good, Transform3D(basis * Basis.from_scale(Vector3(0.75, 0.9, 1.0)), pos + basis * spot))


func _show_cart(at: Transform3D, driven: float, look: int) -> void:
	_grow(_carts, carts_shown + 1)
	_carts.set_instance_transform(carts_shown, at)
	_carts.set_instance_custom_data(carts_shown, Color(driven, look % 4, 0, 0))
	carts_shown += 1


## Carts that are not out stand in front of their shed.
func _park(passed: float) -> void:
	for shed: Building in _sim.logistics.sheds():
		var def: BuildingDef = _sim.building_defs[shed.def_id]
		var out: Array[int] = []
		for id: int in _sim.logistics.carts:
			var h: Vector2i = _sim.horse_shoes.riders.get(id, Vector2i(0, -1))
			if h.x == shed.id:
				out.append(h.y)
		for i: int in def.workers:
			if i in out:
				_horses.forget(shed.id, i)
				_horses.forget(shed.id, i + HorseTeams.SECOND)
				continue
			if _sim.horse_teams.has(shed.id, i):
				_horses.second(shed, i + HorseTeams.SECOND, passed)
			var at := HorsesView.stall(shed, i)
			if _horses.away(shed, i, HorsesView.stand(shed, i), passed):
				_horses.show_cart(at)
			else:
				_show_cart(at, 0.0, HorseShoes.coat(shed.id, i))


# --- fishers ------------------------------------------------------------------------------------------------

func _water_y() -> float:
	return _sim.region.water_level_m() - 0.1


## In the boat, not only on the way to it.
func _sails(c: Citizen) -> bool:
	if c.walk:
		return _sim.paths.is_water(c.walk.cells[0]) or (c.walk.cells.size() > 1 and _sim.paths.is_water(c.walk.cells[1]) \
			and c.cell == c.walk.cells[0] and _is_landing(c))
	return _sim.paths.is_water(c.cell)


func _is_landing(c: Citizen) -> bool:
	var g := _grounds(c)
	return g != null and g.boats > 0 and _sim.region.index(g.landing.x, g.landing.y) == c.walk.cells[0]


func _grounds(c: Citizen) -> FishingGrounds:
	var work: Building = _sim.buildings.buildings.get(c.building_id)
	return _sim.routine.grounds(work) if work and (_sim.building_defs[work.def_id] as BuildingDef).harvest == &"fish" else null


## Draws the boat of a fisher who is out; returns where they sit and look (as position_of).
func _boat(c: Citizen, time: float, turn: float) -> Vector4:
	var g := _grounds(c)
	var number := RoutineSystem.boat_of(_station.get(c.id, 1), g) if g else -1
	var size := _sim.region.size
	var at := Vector2.ZERO
	var bow: float = _bow.get(c.id, 0.0)
	if c.walk:
		var p := c.walk.progress(time)
		var last := c.walk.cells.size() - 1.0
		var back := c.walk.point(maxf(p - 0.8, 0.0), size)
		var front := c.walk.point(minf(p + 0.8, last), size)
		at = (back + front) * 0.5
		if front.distance_squared_to(back) > 0.01:
			bow = atan2(front.x - back.x, front.y - back.y)
		if number >= 0:
			# away from its place at the landing, and into it again
			var home := g.berth(number)
			var leaving := not _sim.paths.is_water(c.walk.cells[0])
			var gone := p if leaving else last - p
			# straight back from the bank beside the way, and onto it once past the other boat
			var out := Vector2(g.landing.z, g.landing.w)
			var aside := Vector2(home.x, home.y) - Vector2(g.landing.x + 0.5, g.landing.y + 0.5)
			aside -= out * aside.dot(out)
			at += aside * (1.0 - smoothstep(FishingGrounds.STRAIGHT - 1.0, FishingGrounds.STRAIGHT + 3.0, gone))
			at += out * (maxf(gone, lerpf(2.6, 3.5, smoothstep(0.0, 3.5, gone))) - gone) * (1.0 - smoothstep(3.0, 4.0, gone))
			if gone < FishingGrounds.STRAIGHT - 0.5:
				bow = home.z
	else:
		at = Walk.centre(c.cell, size)
		# drifts a little
		bow = (c.cell % 63) / 10.0 + 0.25 * sin(Time.get_ticks_msec() / 5200.0 + c.id)
	if _bow.has(c.id):
		bow = lerp_angle(_bow[c.id], bow, turn * 0.16)
	_bow[c.id] = bow
	if number >= 0:
		_out[Vector2i(c.building_id, number)] = true
	var hull := Transform3D(Basis(Vector3.UP, bow), Vector3(at.x, _water_y() + PortLifeView.BOAT_ABOVE, at.y))
	hull = hull * PortLifeView.boat_on_waves(hull, Time.get_ticks_msec() / 1000.0, c.id * 1.7)
	_hull = hull
	if wakes and c.walk:
		wakes.sail(-1 - c.id, Vector3(at.x, at.y, bow), Vector2(0.55, 1.7), 3.5)
	_show_load(&"rowboat_out" if c.walk else &"rowboat", hull)
	_show_fish(c.id + 1, _caught(c, time), hull * Transform3D(Basis.IDENTITY, PortMeshes.BOAT_FISH))
	if c.walk:
		var stroke := Time.get_ticks_msec() / 1000.0 / STROKE_SECONDS * TAU
		for side: int in [-1, 1]:
			# in the water while the arms pull, over it on the way back
			var sweep := 0.42 * sin(stroke) * side
			var dip := -0.3 - 0.13 * cos(stroke)
			var oar := Basis(Vector3.UP, (PI if side < 0 else 0.0) - sweep) * Basis(Vector3.BACK, dip)
			_show_load(&"oar", hull * Transform3D(oar, Vector3(PortMeshes.OAR_AT.x * side, PortMeshes.OAR_AT.y, PortMeshes.OAR_AT.z)))
	var seat := hull * PortMeshes.BOAT_SEAT
	# rowers sit with their back to the bow; with the rod they look over the side
	return Vector4(seat.x, seat.y, seat.z, wrapf(bow + (PI if c.walk else PI * 0.5), -PI, PI))


## Rowing boats that are not out lie at the landing of their hut.
func _moor() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for id: int in _moorings:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or _unseen(b, 200.0):
			continue
		var g := _sim.routine.grounds(b)
		for i: int in g.boats:
			if not _out.has(Vector2i(id, i)):
				var at := g.berth(i)
				var hull := Transform3D(Basis(Vector3.UP, at.z), Vector3(at.x, _water_y() + PortLifeView.BOAT_ABOVE, at.y))
				hull = hull * PortLifeView.boat_on_waves(hull, now, id + i * 2.3)
				_show_load(&"rowboat", hull)
				_show_mooring(g, i, hull)


## The rope of a boat at the landing stage, to the post between both boats.
func _show_mooring(g: FishingGrounds, number: int, hull: Transform3D) -> void:
	if g.stage:
		var other := g.berth(1 - number)
		var to := Vector3(other.x, hull.origin.y, other.y) - hull.origin
		_show_load(&"mooring_right" if to.dot(hull.basis.x) > 0.0 else &"mooring_left", hull)


## The place at the water where a fisher stands (zero: it is gone).
func _shore_place(c: Citizen) -> Vector4i:
	var g := _grounds(c)
	if g:
		for p: Vector4i in g.places:
			if _sim.region.index(p.x, p.y) == c.cell:
				return p
	return Vector4i.ZERO


## The rod of somebody at `at` (their feet), its line down to the water. A fish on it is pulled out and flies to
## `into`, where it lies when it counts as caught.
func _show_rod(c: Citizen, time: float, at: Transform3D, water: float, into: Vector3) -> void:
	var work: Building = _sim.buildings.buildings.get(c.building_id)
	var def: BuildingDef = _sim.building_defs[work.def_id] if work else null
	var part := fmod(_sim.routine.fished(c, def, time), 1.0) if def else 0.5
	var each := _sim.routine.fish_ticks(c, def) if def else 1
	# ticks until the fish is in, and since the last one
	var fishes := def != null and c.fish_since >= 0  # not when the hut has just been taken down
	var rest := (1.0 - part) * each if fishes else 99.0
	var since := part * each if fishes else 99.0
	var bite := smoothstep(26.0, 14.0, rest) * smoothstep(9.0, 11.0, rest)
	var lift := smoothstep(11.0, 8.0, rest)
	if ears:
		ears.fish(c.id, rest, at.origin)
	if _sim.routine.fished(c, def, time) >= 1.0 if def else false:
		lift = maxf(lift, 1.0 - smoothstep(0.0, 4.0, since))
	var seconds := Time.get_ticks_msec() / 1000.0
	var hands := at * Transform3D(Basis(Vector3.RIGHT, -0.75 * lift + 0.05 * bite * sin(seconds * 15.0)), ROD_HANDS)
	hands.basis = hands.basis.orthonormalized()
	_show_load(&"pole", hands)
	var tip := hands * PortMeshes.POLE_TIP
	var long := maxf(lerpf(tip.y - water, 1.1, lift), 0.1)
	_show_load(&"line", Transform3D(Basis.from_scale(Vector3(1, long, 1)), tip))
	var end := tip - Vector3(0, long, 0)
	if rest < 3.0:
		var t := 1.0 - rest / 3.0
		var fly := end.lerp(into, t) + Vector3(0, sin(t * PI) * 0.35, 0)
		_show_load(_fish_kind(c.id, c.fish + floori(_sim.routine.fished(c, def, time))), Transform3D(Basis(Vector3.UP, t * 7.0) * Basis(Vector3.BACK, (1.0 - t) * 1.4), fly))
	elif rest < 10.0:
		_show_load(&"caught", Transform3D(Basis(Vector3.UP, sin(seconds * 9.0) * 0.6), end))
	else:
		# bobs, and is pulled under when a fish bites
		_show_load(&"bobber", Transform3D(Basis.IDENTITY, end + Vector3(0, 0.02 * sin(seconds * 3.0) - 0.09 * bite * maxf(sin(seconds * 11.0), 0.0), 0)))


static func _fish_kind(who: int, i: int) -> StringName:
	return &"fish_red" if (who + i * 3) % 4 == 0 else &"fish_grey"


## A basket in the arms with the fish somebody has brought to the hut.
func _show_catch(c: Citizen, arms: Transform3D) -> void:
	_show_load(&"basket", arms)
	_show_fish(c.id, c.splits, arms * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))


## What lies in a boat or a basket: two for each fish of the stock, in layers.
func _show_fish(who: int, count: int, at: Transform3D) -> void:
	for i: int in mini(count * 2, 16):
		@warning_ignore("integer_division")
		var layer := i / 4
		var spot := Vector3([-0.1, 0.1, 0.0, -0.02][i % 4], layer * 0.055 + 0.01 * (i % 2), [-0.12, -0.05, 0.05, 0.13][i % 4])
		@warning_ignore("integer_division")
		_show_load(_fish_kind(who, i / 2), at * Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 2.3) + (PI if i % 2 else 0.0)), spot))


## Takes fish out of the hold of a cutter into a basket. Returns [place and direction, pose].
func _fill_basket(c: Citizen, time: float) -> Array:
	var boat := _sim.fleet.fishing.boat_of(c.building_id)
	if boat == null:
		return [position_of(c, time), 0.0]
	var how := fleet.hold_place(boat, _station.get(c.id, 0))
	var spot: Vector3 = how[0]
	var yaw: float = how[1]
	var basket: Vector3 = how[3]
	var gone := (time - (c.until_tick - SeaFishing.FILL_TICKS * c.fish)) / SeaFishing.FILL_TICKS
	var done := clampi(floori(gone), 0, c.fish)
	var part := clampf(gone - done, 0.0, 1.0) if gone > 0.0 and done < c.fish else 0.0
	_show_load(&"basket", Transform3D(Basis(Vector3.UP, yaw), basket))
	_show_fish(c.id, done, Transform3D(Basis(Vector3.UP, yaw), basket + Vector3(0, 0.02, 0)))
	if part > 0.1:
		var fly := (how[2] as Vector3).lerp(basket + Vector3(0, 0.1, 0), part) + Vector3(0, sin(part * PI) * 0.5, 0)
		_show_load(_fish_kind(c.id, done), Transform3D(Basis(Vector3.UP, yaw + part * 3.0), fly))
	return [Vector4(spot.x, spot.y, spot.z, yaw), 21.0 + fmod(maxf(gone, 0.0) * 0.5, 1.0)]


## What somebody has caught by now, at this place too.
func _caught(c: Citizen, time: float) -> int:
	var work: Building = _sim.buildings.buildings.get(c.building_id)
	return c.fish + (floori(_sim.routine.fished(c, _sim.building_defs[work.def_id], time)) if work else 0)


## Takes the catch out of the boat at the landing, one fish after another, into a basket on the ground.
## Returns [place and direction, pose].
func _unload(c: Citizen, time: float) -> Array:
	var g := _grounds(c)
	var number := RoutineSystem.boat_of(_station.get(c.id, 1), g) if g else -1
	if number < 0:
		return [position_of(c, time), 0.0]
	_out[Vector2i(c.building_id, number)] = true
	var home := g.berth(number)
	var hull := Transform3D(Basis(Vector3.UP, home.z), Vector3(home.x, _water_y() + PortLifeView.BOAT_ABOVE, home.y))
	hull = hull * PortLifeView.boat_on_waves(hull, Time.get_ticks_msec() / 1000.0, c.building_id + number * 2.3)
	_show_load(&"rowboat", hull)
	_show_mooring(g, number, hull)
	var out := Vector2(g.landing.z, g.landing.w)
	var along := Vector2(absf(out.y), absf(out.x))
	var inner := Vector2(g.landing.x + 0.5, g.landing.y + 0.5)
	var at := inner + along * (Vector2(home.x, home.y) - inner).dot(along) + out * 0.25
	var ground := _ground(at - out * 0.3)
	# the basket stands beside, away from the other boat
	var side := along * (-0.8 if number == 0 and g.boats == 2 else 0.8)
	if g.stage:
		side *= -0.72  # between them: at the ends are the steps
	var basket := Vector3(at.x + side.x - out.x * 0.15, _ground(at + side - out * 0.3) + 0.16, at.y + side.y - out.y * 0.15)
	var gone := (time - (c.until_tick - RoutineSystem.UNLOAD_TICKS * c.fish)) / RoutineSystem.UNLOAD_TICKS
	var done := clampi(floori(gone), 0, c.fish)
	var part := clampf(gone - done, 0.0, 1.0) if gone > 0.0 else 0.0
	_show_load(&"basket", Transform3D(Basis(Vector3.UP, home.z), basket))
	_show_fish(c.id, done, Transform3D(Basis(Vector3.UP, home.z), basket + Vector3(0, 0.02, 0)))
	# from boat to basket in the first two thirds, back for the next in the last
	var carried := part > 0.08 and part < 0.6
	_show_fish(c.id + 1, c.fish - done - (1 if carried or part >= 0.6 else 0), hull * Transform3D(Basis.IDENTITY, PortMeshes.BOAT_FISH))
	var over := smoothstep(0.1, 0.55, part) * (1.0 - smoothstep(0.65, 0.98, part))
	if part >= 0.6:
		_show_load(_fish_kind(c.id, done), Transform3D(Basis(Vector3.UP, home.z), basket + Vector3(0, 0.05 + done * 0.05, 0)))
	var to_boat := atan2(out.x, out.y)
	var look := lerp_angle(to_boat, atan2(side.x, side.y), over)
	# down to the boat, up, down to the basket, up
	var phase := clampf(part / 0.6, 0.0, 0.999) if part < 0.6 else minf((part - 0.6) / 0.4, 0.999)
	if gone <= 0.0:
		phase = clampf(1.0 + gone * RoutineSystem.UNLOAD_TICKS / RoutineSystem.UNLOAD_START, 0.0, 1.0) * 0.499 + 0.5
	if carried:
		# out of the boat into the hands, with them, and into the basket
		var hands := Vector3(at.x, ground, at.y) + Basis(Vector3.UP, look) * _hands(phase) * size_of(c, time)
		var spot := (hull * PortMeshes.BOAT_FISH).lerp(hands, smoothstep(0.08, 0.2, part)).lerp(basket, smoothstep(0.5, 0.6, part))
		for i: int in 2:
			_show_load(_fish_kind(c.id, done), Transform3D(Basis(Vector3.UP, look + i * 0.4), spot + Vector3(0, i * 0.06, 0)))
	return [Vector4(at.x, ground, at.y, look), 21.0 + phase]


## Somebody at a tree: strokes with the axe, with chips flying at every hit. Returns the pose.
func _chop(c: Citizen, time: float, phase: float, at: Vector3, yaw: float) -> float:
	var cut := _cut_of(c, time)
	if cut == null:
		return 0.0
	var rank: int = _station.get(c.id, 0) if c.act == Citizen.Act.CHOP else 0
	var kind: float = felling.work_place(cut, rank, time)[1]
	if cut.felled >= 0 and rank == 0:
		_leaves(cut, time)
		if ears:
			ears.tree(cut.target, time - cut.felled, at)
	if kind == 0.0:
		return 0.0
	var high := 0.5 if kind > 20.0 else 0.35
	_chips(c.id, phase, at + Vector3(sin(yaw) * 0.95, high, cos(yaw) * 0.95), yaw)
	return kind + phase


## Seconds since the governor's axe hit, and where the chips fly from.
var governor_hit := 9.0
var governor_chips := Vector4.ZERO


func _governor_fells() -> void:
	var cut := felling.governors
	if cut.felled >= 0:
		_leaves(cut, cut.clock)
		if ears:
			ears.tree(cut.target, cut.clock, FellingView.tree_at(_sim.region, cut.target).origin)
	if governor_hit < 0.7:
		_chips(0, 0.79 + governor_hit / CHOP_SECONDS, Vector3(governor_chips.x, governor_chips.y, governor_chips.z), governor_chips.w)


## The tree somebody works on (null = none).
func _cut_of(c: Citizen, time: float) -> FellingView.Cut:
	if felling == null:
		return null
	if c.act == Citizen.Act.FOREST:
		return felling.cut_by(c.id, time)
	var work: Building = _sim.buildings.buildings.get(c.building_id)
	return felling.cut_of(work) if work and work.target >= 0 else null


func _sapling(c: Citizen) -> StringName:
	var cell := _sim.forestry.jobs[c.id].cell
	return &"sapling_fir" if _sim.forestry.plant.get(cell, 0) == RegionMap.TREE_CONIFER else &"sapling"


## Plants a tree: the sod is lifted with a trowel, the sapling goes in, then it gets water. Returns the pose.
## Strokes of the spade already heard, by person.
var _stroke: Dictionary[int, int] = {}


## At a moat: with the spade, earth flying over the shoulder, and now and then a rest; or with the mallet at a stake.
func _digs(c: Citizen, time: float, at: Transform3D) -> float:
	var j := _sim.moats.jobs[c.id]
	if j.since < 0 or j.cells.is_empty():
		return 0.0
	if j.kind in [MoatSystem.Kind.DRIVE, MoatSystem.Kind.PULL]:
		var cell := j.cells[0]
		var spot := Walk.centre(cell, _sim.region.size)
		var q := MoatSystem.part(j, time)
		var high := lerpf(1.7, 1.15, q) if j.kind == MoatSystem.Kind.DRIVE else lerpf(1.15, 1.9, q)
		_show_load(&"post_stake", Transform3D(Basis(Vector3.UP, c.id), Vector3(spot.x, _ground(spot) + high - 1.7, spot.y)))
		return SLEDGE + fposmod(_seconds / 1.5 + c.id * 0.31, 1.0) * 0.998
	# everybody in their own time
	var t := _seconds / PotteryWork.DIG_SECONDS + c.id * 0.37
	if floori(t) % 9 == 8:
		return Idling.BROW + fposmod(t, 1.0) * 0.998  # wipes the forehead
	var u := (fposmod(t, 1.0) - 0.5) / 0.32
	if ears and fposmod(t, 1.0) > 0.18 and _stroke.get(c.id, -1) != floori(t):
		_stroke[c.id] = floori(t)
		ears.play(&"dig", at.origin, ears.work_volume())
	if u > 0.0 and u < 1.0:
		_show_load(&"clay_lump", Transform3D(at.basis * Basis(Vector3.UP, u * 3.0), at * (Vector3(0.15, 0.55, 0.75).lerp(Vector3(-0.9, 0.5, -0.6), u) + Vector3(0, 2.0 * u * (1.0 - u), 0))))
	return PotteryWork.DIG + fposmod(t, 1.0) * 0.998


func _plants_tree(c: Citizen, u: float, beat: float, at: Transform3D) -> float:
	var side := Vector3(-0.55, 0.0, 0.25)
	if u < 0.66:
		# the pose in which gardeners plant, once and slowly
		var step := u / 0.66
		if step < 0.56:
			_show_load(_sapling(c), Transform3D(at.basis, at * (side if step < 0.4 else (side + Vector3(0.05, 0.2, 0.0)).lerp(Vector3(0, 0.02, 0.7), smoothstep(0.4, 0.52, step)))))
		else:
			_show_load(_sapling(c), Transform3D(at.basis, at * Vector3(0, 0.0, 0.7)))
		return 138.0 + minf(step, 0.999)
	_show_load(_sapling(c), Transform3D(at.basis, at * Vector3(0, 0.0, 0.7)))
	_sprinkle(c.id, at, sin(beat * 0.5 * TAU))
	return 140.0 + fposmod(beat * 0.5, 1.0)


## Chips jump out where the axe hits (at 0.8 of a stroke) and fall down until the next one is half way.
func _chips(who: int, phase: float, at: Vector3, yaw: float, what := &"chip") -> void:
	var t := fposmod(phase - 0.79, 1.0) * CHOP_SECONDS
	if t > 0.75:
		return
	for i: int in 6:
		var h := hash(Vector2i(who, i))
		var way := yaw + PI + ((h & 63) / 63.0 - 0.5) * 2.6
		var speed := 0.7 + ((h >> 6) & 31) / 31.0 * 1.1
		var fly := Vector3(sin(way) * speed * t, (1.5 + ((h >> 11) & 31) / 25.0) * t - 4.9 * t * t, cos(way) * speed * t)
		var p := at + fly
		p.y = maxf(p.y, at.y - 0.45)
		_show_load(what, Transform3D(Basis(Vector3.UP, h % 7 + t * 9.0) * Basis(Vector3.RIGHT, t * 14.0 + i), p))


## Leaves whirl up when the crown hits the ground.
func _leaves(b: FellingView.Cut, time: float) -> void:
	var t := (time - b.felled - FellingView.FALL_TICKS + 0.7) / 3.4
	if t < 0.0 or t > 2.6:
		return
	var tree := FellingView.tree_at(_sim.region, b.target)
	var angle := felling.way(b.target)
	var long := felling.length(b.target)
	var leaf := &"leaf" if felling.kind(b.target) == RegionMap.TREE_LEAFY else &"needle"
	for i: int in 26:
		var h := hash(Vector2i(b.target, i))
		var along := long * (0.45 + 0.65 * (h & 63) / 63.0)
		var side := ((h >> 6) & 63) / 31.5 - 1.0
		var from := tree.origin + Vector3(sin(angle), 0, cos(angle)) * along
		var out := Vector3(cos(angle), 0, -sin(angle)) * side * (0.7 + 1.3 * (1.0 - exp(-t * 2.0)))
		var up := (1.0 + ((h >> 12) & 31) / 25.0) * (1.0 - exp(-t * 3.5)) - 0.55 * t
		var p := from + out + Vector3(sin(t * 3.0 + i) * 0.12, 0, cos(t * 2.6 + i) * 0.12)
		p.y = maxf(_ground(Vector2(p.x, p.z)) + 0.02, from.y + 0.3 + up)
		var small := 1.0 - smoothstep(2.0, 2.6, t)
		_show_load(leaf, Transform3D((Basis(Vector3.UP, i + t * 2.0) * Basis(Vector3.RIGHT, sin(t * 5.0 + i))).scaled(Vector3.ONE * maxf(small, 0.01)), p))


## Splitting a log on the block in front of the hut: whole until the axe comes down, then the halves fall aside.
func _split(c: Citizen, phase: float, at: Vector3, yaw: float) -> void:
	var b: Building = _sim.buildings.buildings.get(c.building_id)
	if b == null or b.def_id != &"woodcutter":
		return
	var turn := Basis(Vector3.UP, yaw + PI * 0.5)
	var block := at + Vector3(sin(yaw) * 1.05, 0.36, cos(yaw) * 1.05)
	var t := maxf(phase - 0.79, 0.0) / 0.21
	var fall := t * t
	for side: int in [-1, 1]:
		var half := turn * Basis(Vector3.UP, PI if side > 0 else 0.0)
		# grows on the block at the start of the next stroke: somebody has put it there
		var size := smoothstep(0.02, 0.14, phase)
		var tilt := Basis(Vector3.BACK, 1.5 * minf(t * 1.4, 1.0))
		var gone := half * Vector3(-0.42 * t, -0.33 * fall, 0)
		_show_load(&"half_log", Transform3D((half * tilt).scaled(Vector3.ONE * maxf(size, 0.01)), block + gone))
	_chips(c.id, phase, block + Vector3(0, 0.25, 0), yaw)


func _part_of_tick() -> float:
	return _clock.alpha() if _clock else 0.0


## Who bakes: the first of those at work there; the others serve at the stall. 0 = this one, -1 = not this one.
func _bakes(c: Citizen, b: Building) -> int:
	for id: int in _bakers.get(b.id, []):
		var other: Citizen = _sim.population.citizens.get(id)
		if other and other.act == Citizen.Act.WORK and other.walk == null and other.building_id == b.id:
			return 0 if other == c else -1
	return -1


## Dough, loaves, the shovel and the glow of the oven in bakeries one can look into; the catch before net houses.
func _bakeries(time: float) -> void:
	for id: int in _net_houses:
		var b: Building = _sim.buildings.buildings.get(id)
		if b and b.done and b.output.get(&"fish", 0) > 0 and not _unseen(b, 200.0):
			var middle := ProductionSystem.centre(b)
			var i := 0
			for at: Transform3D in WorkshopModels.fish_in_crates(b.output[&"fish"]):
				_show_load(_fish_kind(id, i), BuildingModels.within(b, at))
				i += 1
	for id: int in _bakers:
		if buildings == null or not buildings.is_open(id):
			continue
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null:
			continue
		var def: BuildingDef = _sim.building_defs[b.def_id]
		var centre := ProductionSystem.centre(b)
		var there := false
		for who: int in _bakers[id]:
			var c: Citizen = _sim.population.citizens.get(who)
			there = there or (c != null and c.act == Citizen.Act.WORK and c.walk == null and c.building_id == id and not _behind.has(who))
		for thing: Array in Bakery.things(b, def, _part_of_tick(), there, time):
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))


## Which of those at work in a tannery or at a shoemaker's somebody is: 0 = the first (-1 = not at work).
func _turn_of(c: Citizen, building_id: int) -> int:
	var n := 0
	for id: int in _crafts.get(building_id, []):
		var other: Citizen = _sim.population.citizens.get(id)
		if other and other.act == Citizen.Act.WORK and other.walk == null and other.building_id == building_id:
			if other == c:
				return n
			n += 1
	return -1


func _progress(b: Building) -> float:
	return ProductionSystem.smooth_progress(b, _sim.building_defs[b.def_id], _part_of_tick())


## What a tanner brings from one place to the next.
func _craft_load(c: Citizen) -> StringName:
	var b: Building = _sim.buildings.buildings[c.building_id]
	if b.def_id == TavernModels.TAVERN or b.def_id == InnModels.INN:
		return TavernWork.carries(_sim, b, _turn_of(c, b.id), _seconds)
	if b.def_id == BathModels.HOUSE:
		return BathWork.carries(maxi(_turn_of(c, b.id), 0), _seconds, _dangles()) if b.status == ProductionSystem.Status.WORKING else &""
	if b.def_id in [HarbourOfficeModels.OFFICE, WatchHouseModels.HOUSE, BatteryModels.BATTERY]:
		return &""
	if b.def_id == FishMarketModels.MARKET:
		return MarketWork.carries(_sim, b, maxi(_turn_of(c, b.id), 0), _seconds)
	if b.status != ProductionSystem.Status.WORKING or not b.cycle_active:
		return &""
	return LeatherWork.carries(b.def_id, _turn_of(c, b.id), _progress(b), b.recipe)


## Whether somebody sits on the edge of the deck at the bathhouse, and could do with a towel.
func _dangles() -> bool:
	return _sim.bath.at_place(BathLife.EDGE) != null or _sim.bath.at_place(BathLife.EDGE + 1) != null


## The middle of a ship at a pier (INF = it is not there).
func _ship_at(id: int, time: float) -> Vector2:
	var boat: Boat = _sim.fleet.boats.get(id)
	if id < 0 or id > 0 and boat == null or id == 0 and _sim.harbour.ship == null:
		return Vector2.INF
	var pose := boat.pose(time) if boat else _sim.harbour.ship.pose(time)
	return Vector2(pose.x, pose.y)


## The boot and the thread in the shoemaker's hands.
func _show_craft(c: Citizen, pose: float, at: Transform3D) -> void:
	var b: Building = _sim.buildings.buildings[c.building_id]
	if b.def_id == ForgeModels.FORGE or b.def_id == SpiceHouseModels.HOUSE or b.def_id == DyeHouseModels.HOUSE:
		return
	for thing: Array in LeatherWork.in_hands(_progress(b), pose, b.def_id == TailorModels.TAILOR and b.recipe == 2):
		_show_load(thing[0], at * (thing[1] as Transform3D))


## Hides, leather and shoes at the tanneries and shoemakers', as many as there really are.
func _leather() -> void:
	for id: int in _crafts:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or not LeatherWork.does(b.def_id):
			continue
		var middle := ProductionSystem.centre(b)
		if _unseen(b, 110.0):
			continue
		var walking := false
		for who: int in _crafts[id]:
			var c: Citizen = _sim.population.citizens.get(who)
			if c and _turn_of(c, id) == 0:
				walking = _behind.has(who) and _behind[who].length_squared() >= 0.01 and _craft_load(c) != &""
		var at_horse := false
		if b.def_id == ForgeModels.FORGE:
			var visit := _sim.horse_shoes.at_forge(id)
			at_horse = visit != null and visit.since >= 0 and not visit.shod and _sim.population.citizens.has(visit.smith) and _turn_of(_sim.population.citizens[visit.smith], id) == 0
			_horses.post(b, visit, _sim.tick + _part_of_tick(), _seconds)
			for thing: Array in ForgeWork.wall(_sim.governor.smith.best):
				_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
		for thing: Array in LeatherWork.things(b, _progress(b), walking, _seconds):
			if at_horse and ForgeWork.is_of_the_first(thing[0]):
				continue
			if thing[0] == &"bees" and _sim.weather.raining():
				continue  # no bee likes to get wet
			if b.flip and thing[0] in CitizenMeshes.SIDED:
				thing[0] = StringName("flipped_" + String(thing[0]))
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))


## Where bees are around the crown of a tree: slowly from flower to flower.
func _around_crown(i: int) -> Vector3:
	var a := i * 2.4 + _seconds * 0.12 * (1.0 if i % 2 else -1.0)
	return Vector3(cos(a) * 2.35, 0.1 + 0.4 * sin(_seconds * 0.9 + i), sin(a) * 2.35)


## Bees of an apiary near by in the blossom of orchards.
func _blossom_bees() -> void:
	if buildings == null or not _sim.setup or _sim.weather.raining():
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < 7 * 60 or minute > 19 * 60 or not _sim.calendar.season(_sim.tick) in [0, 1]:
		return
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done or b.def_id != &"orchard" or _unseen(b, 90.0):
			continue
		var field := buildings.field(id) as OrchardNode
		if field == null:
			continue
		if _next_bees <= 0.0 or not _bees_at.has(id):
			_bees_at[id] = field.blossom() if Pollination.percent(_sim, _sim.building_defs[b.def_id], b.cells) else [] as Array[Vector3]
		var i := 0
		for at: Vector3 in _bees_at[id] + _bees_at[id]:  # two swarms to a tree
			i += 1
			var a := _seconds * (0.8 + 0.13 * (i % 4)) * (1.0 if i % 2 else -1.0) + i * 1.7
			_show_load(&"bees", Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.4 if i % 2 else -1.4, 1.4, 1.4)), at + _around_crown(i)))
	_next_bees = 1.5 if _next_bees <= 0.0 else _next_bees - get_process_delta_time()


func _show_cat(id: int, what: StringName, at: Transform3D) -> void:
	if not _near_all and at.origin.distance_squared_to(_eye) > DETAIL_DISTANCE * DETAIL_DISTANCE:
		return
	_show_load(what, at)
	cats[id] = at.origin + Vector3(0, 0.45, 0)


## What a keeper of a granary does now.
func _keeps(c: Citizen, b: Building) -> GranaryWork.Job:
	return GranaryWork.job(b, maxi(_turn_of(c, b.id), 0), _sim.tick, _sim.stockpile.amount(&"grain"))


## The stock, the cats and the mouse of the granaries. Several granaries share what there is.
func _granaries(time: float) -> void:
	var all: Array[Building] = []
	for id: int in _crafts:
		var b: Building = _sim.buildings.buildings.get(id)
		if b and b.done and b.def_id == GranaryModels.GRANARY:
			all.append(b)
	for b: Building in all:
		var middle := ProductionSystem.centre(b)
		if _unseen(b, 110.0):
			continue
		var stock: Dictionary[StringName, int] = {}
		for good: StringName in _sim.stockpile.amounts:
			stock[good] = ceili(float(_sim.stockpile.amounts[good]) / all.size())
		var grain: int = stock.get(&"grain", 0)
		var open := buildings != null and buildings.is_open(b.id)
		var things := GranaryWork.in_yard(grain)
		if open:
			things.append_array(GranaryWork.inside(stock))
		var jobs: Array = _keeping.get(b.id, [])
		for what: GranaryWork.Job in jobs:
			things.append_array(GranaryWork.with_keeper(what, _seconds, grain))
		if GranaryWork.Job.HOIST not in jobs:
			things.append_array(GranaryWork.resting_rope())
		var two := GranaryWork.cats(b, time, _seconds, GranaryWork.Job.PET in jobs, open, _sim.coats.winter())
		for i: int in two.size():
			_show_cat(PortCats.number(b.id, i), two[i][0], BuildingModels.within(b, two[i][1] as Transform3D))
		things.append_array(GranaryWork.mouse(b, time))
		for thing: Array in things:
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
	_keeping.clear()


## Eggs in the nests, the small door, grain on the ground, and the crate with the first hens where it waits.
func _coops(time: float) -> void:
	for id: int in _coop_ids:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or b.flock == null:
			continue
		var f := b.flock
		if f.crate == Flock.Crate.WAITING and f.crate_cell >= 0:
			var at := Walk.centre(f.crate_cell, _sim.region.size)
			_show_load(Poultry.CRATE, Transform3D(Basis(Vector3.UP, 0.4), Vector3(at.x, _ground(at) + 0.21 + 0.012 * maxf(sin(_seconds * 7.0) * sin(_seconds * 1.3), 0.0), at.y)))
		if _unseen(b, 90.0):
			continue
		var here := false
		for who: int in _crafts.get(id, []):
			var c: Citizen = _sim.population.citizens.get(who)
			here = here or (c != null and c.act == Citizen.Act.WORK and c.walk == null and not _behind.has(who))
		for thing: Array in CoopWork.things(f, _sim.calendar, time, here):
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))


## The wool of the sheep that is being shorn, and the bales that wait in the shed.
func _pastures(time: float) -> void:
	for id: int in _pasture_ids:
		var b: Building = _sim.buildings.buildings.get(id)
		var node := buildings.field(id) as PastureNode if b and buildings else null
		if node == null or not b.done or b.herd == null or _unseen(b, 90.0):
			continue
		if b.herd.chore == FarmHerd.Chore.SHEAR:
			var u := (time - b.herd.chore_from) / maxf(b.herd.chore_until - b.herd.chore_from, 1.0)
			if u > 0.16:
				var at := node.shearing + Vector2(-0.95, -0.35)
				_show_load(&"wool_heap", Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.35, 1.0, smoothstep(0.16, 0.85, u))), Vector3(at.x, _ground(at) + 0.01, at.y)))
		if node is CowPastureNode:
			for i: int in mini(ceili(b.output.get(CowKeeping.MILK, 0) / 8.0), CowModels.CANS):
				_show_load(&"milk_can", node.bale(i))
			continue
		for i: int in mini(ceili(b.output.get(Shepherding.WOOL, 0) / 4.0), 6):
			_show_load(&"wool", node.bale(i))


## The third sawyer, while there is work.
func _cranks(c: Citizen, b: Building) -> bool:
	return b.def_id == SawmillModels.MILL and _station.get(c.id, 0) == SawWork.STATION and b.status == ProductionSystem.Status.WORKING


## The same one, when there is no wood and the lean-to has its grindstone.
func _sharpens(c: Citizen, b: Building) -> bool:
	return b.def_id == SawmillModels.MILL and _station.get(c.id, 0) == SawWork.STATION and b.status in [ProductionSystem.Status.NO_INPUT, ProductionSystem.Status.WOOD_KEPT] \
		and AnnexModels.has(_sim.building_defs[b.def_id], b)


## Logs, boards and the frame saws of the sawmills.
func _saws() -> void:
	for id: int in _sawmills:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done:
			continue
		if _unseen(b, 110.0):
			continue
		var annex := AnnexModels.has(_sim.building_defs[b.def_id], b)
		var p := _progress(b)
		var there := _cranking.has(id)
		var all := SawWork.stock(b, annex)
		all.append_array(SawWork.things(p, b.cycle_active, b.status == ProductionSystem.Status.WORKING, there, _seconds))
		if annex:
			all.append_array(SawWork.stone(_sharpening.has(id), _seconds))
			if _sharpening.has(id) and not SawWork.sharpens(_seconds):
				_show_load(&"mill_blade", (_sharpening[id][0] as Transform3D) * SawWork.looked_at(_sharpening[id][1] as float))
		for thing: Array in all:
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
		if there and p >= SawWork.STEPPED:
			var boards := SawWork.carried(b, p, annex)
			for i: int in boards.size():
				var at := BuildingModels.within(b, boards[i])
				at.origin = at.origin.lerp(_cranking[id] * (LOAD + Vector3(0, 0.02 + 0.06 * i, 0)), SawWork.held(p).x)
				_show_load(&"mill_board", at)
	_cranking.clear()
	_sharpening.clear()


## Whether a woodcutter is busy with the logs just brought, at a hut with a lean-to (or a fisher with fish, at a hut with a deck).
func _splits(c: Citizen, hut := HutModels.HUT) -> bool:
	if c.splits == 0 or c.act != Citizen.Act.WORK or c.walk:
		return false
	var b: Building = _sim.buildings.buildings.get(c.building_id)
	return b != null and b.def_id == hut and AnnexModels.has(_sim.building_defs[b.def_id], b)


## Ticks until somebody does something else.
func _left(c: Citizen) -> float:
	return maxf(c.until_tick - _sim.tick - _part_of_tick(), 0.0)


## Those of a hut who have not finished with their logs or fish.
func _splitting(id: int, hut := HutModels.HUT) -> Array[Citizen]:
	var out: Array[Citizen] = []
	for who: int in _huts.get(id, []):
		var c: Citizen = _sim.population.citizens.get(who)
		if c and c.building_id == id and _splits(c, hut):
			out.append(c)
	return out


## The place in the stack for what somebody splits.
func _slot(c: Citizen, b: Building) -> int:
	var busy := _splitting(b.id)
	return HutWork.stack(b.output.get(&"wood", 0) as int, busy.size()) + maxi(busy.find(c), 0)


## The first place on the racks for the fish of somebody at the fishers' hut.
func _hook(c: Citizen, b: Building) -> int:
	var busy := _splitting(b.id, FisherModels.HUT)
	var n := 0
	var before := 0
	for other: Citizen in busy:
		n += other.splits
		if busy.find(other) < busy.find(c):
			before += other.splits
	return FishWork.hanging(b.output.get(&"fish", 0) as int, n) + before


## The fish on the racks of the fishers' huts, and what lies on their tables.
func _racks() -> void:
	for id: int in _fisheries:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or not AnnexModels.has(_sim.building_defs[b.def_id], b):
			continue
		if _unseen(b, 110.0):
			continue
		var busy := _splitting(id, FisherModels.HUT)
		var hangs: int = busy.reduce(func(n: int, c: Citizen) -> int: return n + c.splits, 0)
		hangs = FishWork.hanging(b.output.get(&"fish", 0) as int, hangs)
		for i: int in hangs:
			_show_load(FishWork.kind(i), BuildingModels.within(b, FishWork.slot(i)))
		for c: Citizen in busy:
			if _behind.has(c.id):
				continue  # still coming with it
			var first := _hook(c, b)
			var station: int = _station.get(c.id, 0)
			for thing: Array in FishWork.fish(station, _left(c), first, c.splits):
				_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
			var basket := FishWork.basket(station, _left(c), first, c.splits)
			if not basket.is_empty():
				var at := BuildingModels.within(b, basket[0] as Transform3D)
				_show_load(&"basket", at)
				_show_fish(c.id, basket[1] as int, at * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))


## The wood under the lean-tos of the woodcutters, and what lies in front of their huts.
func _stacks() -> void:
	for id: int in _huts:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or not AnnexModels.has(_sim.building_defs[b.def_id], b):
			continue
		if _unseen(b, 110.0):
			continue
		var busy := _splitting(id)
		var high := HutWork.stack(b.output.get(&"wood", 0) as int, busy.size())
		for i: int in high:
			_show_load(&"split_wood", BuildingModels.within(b, HutWork.unit(i)))
		for i: int in busy.size():
			var c := busy[i]
			if HutWork.laid(_left(c)):
				_show_load(&"split_wood", BuildingModels.within(b, HutWork.unit(high + i)))
			for thing: Array in HutWork.things(_station.get(c.id, 0) % 2, _left(c), _behind.has(c.id)):
				_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))


## Dockers have a barrow with them wherever they take goods to a ship or from it.
func _barrows(c: Citizen, h: Haul) -> bool:
	var work: Building = _sim.buildings.buildings.get(c.workplace_id)
	return work != null and work.def_id == DockModels.STORE and h.good != HorseKeeping.HORSE and (h.building_id < 0 or h.loaded and h.count > _sim.balance.carry_capacity)


## What the settlement has to sell waits on the platforms of the harbour warehouses.
func _platforms() -> void:
	for id: int in _dock_stores:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or _unseen(b, 140.0):
			continue
		var i := 0
		for good: StringName in _sim.fleet.trade.sale:
			# horses wait on the pasture
			var n := mini(ceili(_sim.fleet.trade.surplus(good) / float(_sim.balance.carry_capacity)), 4)
			if n <= 0 or good == HorseKeeping.HORSE or i >= DockModels.PILES.size():
				continue
			var box := CitizenMeshes.load_of(good).get_aabb()
			var fit := minf(1.0, 1.05 / maxf(box.size.x, box.size.z))
			var y := DockModels.FLOOR + DockModels.PLATFORM_Y
			for k: int in n:
				_show_load(good, BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.1 * (k % 2)).scaled(Vector3.ONE * fit), Vector3(DockModels.PILES[i].x, y - box.position.y * fit, DockModels.PILES[i].y))))
				y += box.size.y * fit
			i += 1


## What a porter without a load does now (INSIDE: also at old storehouses, which have no sheds).
func _tidies(c: Citizen, b: Building) -> StoreWork.Job:
	if b.def_id != StoreWings.STORE or not AnnexModels.has(_sim.building_defs[b.def_id], b):
		return StoreWork.Job.INSIDE
	return StoreWork.job(b, _station.get(c.id, 0), _sim.tick, _store_stock())


## What of each good belongs to one storehouse. They share what there is; food only where no granary has it.
func _store_stock() -> Dictionary[StringName, int]:
	if _shared_at == Engine.get_process_frames():
		return _shared
	_shared_at = Engine.get_process_frames()
	_shared = {}
	var granary := false
	for id: int in _crafts:
		var b: Building = _sim.buildings.buildings.get(id)
		granary = granary or (b != null and b.done and b.def_id == GranaryModels.GRANARY)
	var n := 0
	for id: int in _stores:
		var b: Building = _sim.buildings.buildings.get(id)
		n += 1 if b and b.done else 0
	for good: StringName in _sim.stockpile.amounts:
		if good == HorseKeeping.HORSE and _sim.horse_keeping.gate_near(_sim.routine.camp()) >= 0:
			continue  # they graze at the stud
		if not (granary and _sim.logistics.is_food(good)):
			_shared[good] = ceili(float(_sim.stockpile.amounts[good]) / maxi(n, 1))
	return _shared


## The goods in the open sheds of the storehouses, what the porters move there, and the cat.
func _storehouses(time: float) -> void:
	for id: int in _stores:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or not AnnexModels.has(_sim.building_defs[b.def_id], b):
			continue
		if _unseen(b, 110.0):
			continue
		var stock := _store_stock()
		var things := StoreWings.goods(stock)
		var petted := false
		for porter: Array in _handling.get(id, []):
			var what: StoreWork.Job = porter[0]
			petted = petted or what == StoreWork.Job.PET
			var m := StoreWork.move(what, stock) if what == StoreWork.Job.PLANKS or what == StoreWork.Job.CRATE else null
			var r := StoreWork.round_at(StoreWork.part(time))
			if m == null or r.x + r.y <= 0.0:
				continue
			for i: int in things.size():
				if things[i][0] == m.good and (things[i][1] as Transform3D).origin.is_equal_approx(m.from.origin):
					things.remove_at(i)
					break
			var lies := BuildingModels.within(b, m.to if r.x > 0.5 else m.from)
			lies.origin = lies.origin.lerp((porter[1] as Transform3D) * LOAD, r.y)
			_show_load(m.good, lies)
		for thing: Array in things:
			var lies := BuildingModels.within(b, thing[1] as Transform3D)
			if thing[0] == HorseKeeping.HORSE or thing[0] == &"cannon_gun":
				lies.origin.y = _ground(Vector2(lies.origin.x, lies.origin.z))  # the yard is a piece of meadow
			_show_load(thing[0], lies)
		var cat := StoreWork.cat(b, time, _seconds, petted, stock)
		_show_cat(PortCats.number(id, 0), cat[0], BuildingModels.within(b, cat[1] as Transform3D))
	_handling.clear()


## The arrow in the air, the game and the pole it hangs on.
func _show_hunt(c: Citizen, h: Hunt, at: Transform3D, time: float) -> void:
	var first := h.party[0] == c.id
	if first:
		for a: Transform3D in HunterWork.arrow(self, _sim, h, time):
			_show_load(&"arrow", a)
	if h.stage != Hunt.Stage.CARRY or wildlife == null:
		return
	if first:
		_leaders[h.lodge] = at
	if Hunt.big(h.kind) and h.party.size() > 1:
		if first or not _leaders.has(h.lodge):
			return  # drawn with the second one
	elif not first:
		return
	var alone := Transform3D(at.basis, at * Vector3(0, 0, -HunterWork.POLE))  # the other one has left: the end drags behind
	var things := HunterWork.carried(h, _leaders[h.lodge], at if not first else alone)
	wildlife.carry(things[0], things[1], things[2])
	if things[3] != null:
		_show_load(&"game_pole", things[3])


## Somebody at a plant, turned to it, the basket beside them. Returns [pose, direction, place].
func _pick_pose(c: Citizen, time: float, pos: Vector3) -> Array:
	var p: ForagePlant = _sim.forage.plants.get(c.plant)
	if p == null:
		return [0.0, 0.0, pos]
	var to := Walk.centre(c.plant, _sim.region.size)
	var way := to - Vector2(pos.x, pos.z)
	var yaw := atan2(way.x, way.y)
	var from := (to - way.normalized() * (1.15 if p.kind >= ForagePlant.Kind.HAZEL else 0.95 if p.kind == ForagePlant.Kind.RASPBERRY else 0.8))
	var side := Vector2(way.y, -way.x).normalized() * 0.62
	var beat := fmod(Time.get_ticks_msec() / 1500.0 + c.id * 0.37, 1.0) if _clock == null or not _clock.paused else 0.2
	var stand := Vector3(from.x, _ground(from), from.y)
	var beside := Vector3(from.x + side.x, _ground(from + side) + 0.16, from.y + side.y)
	var basket := Transform3D(Basis(Vector3.UP, yaw), beside)
	_show_load(&"basket", basket)
	var part := (time - c.plant_since) / ForageSystem.PICK_TICKS[p.kind] if c.plant_since >= 0 else 0.0
	if c.basket or part > 0.4:
		_show_load(StringName("heap_" + ForageSystem.GOODS[p.kind]), basket.translated_local(Vector3(0, 0.0 if c.basket else -0.05, 0)))
	var pose := 60.0
	match p.kind:
		ForagePlant.Kind.RASPBERRY, ForagePlant.Kind.HAZEL:
			pose = 64.0
		ForagePlant.Kind.APPLE:
			pose = 66.0
	return [pose + beat * 0.99, yaw, stand]


## With a sow on the leash, looking for truffles: place (x, z), direction and pose. The leash goes from hand to collar.
func _on_leash(c: Citizen, time: float, at: Transform3D) -> Vector4:
	var o := _sim.truffles.outings[c.id]
	var size := _sim.region.size
	var out := Vector4(at.origin.x, at.origin.z, at.basis.get_euler().y, TruffleWork.LEASH)
	if c.walk:
		out.w += fmod(c.walk.progress(time) / STEP_LENGTH, 1.0) * 0.998
	elif o.tree >= 0:
		var u := TruffleWork.part(o, time)
		var place := TruffleWork.keeper_place(o, size, u)
		var gives := _sim.truffles.gives(o.tree)
		out = Vector4(place.x, place.y, place.z, TruffleWork.pose(u, gives == 0, _seconds))
		at = Transform3D(Basis(Vector3.UP, place.z).scaled(at.basis.get_scale()), Vector3(place.x, _ground(Vector2(place.x, place.y)), place.y))
		var hole := TruffleWork.hole(o, size)
		var ground := Transform3D(at.basis, Vector3(hole.x, _ground(hole), hole.y))
		if u > TruffleWork.DIGS + 0.06:
			_show_load(&"truffle_hole", ground)
		if gives and u > 0.5 and u < TruffleWork.FREE + 0.16:
			for i: int in gives:
				_show_load(&"truffle", ground.translated_local(Vector3(0.1 * (i - (gives - 1) * 0.5), 0.02, 0.05 * (i % 2))))
		if out.w < TruffleWork.THINK:  # on both knees, the basket beside them
			var beside := place + Vector3(cos(place.z), -sin(place.z), 0) * 0.6
			var basket := Transform3D(at.basis, Vector3(beside.x, _ground(Vector2(beside.x, beside.y)) + 0.16, beside.y))
			_show_load(&"basket", basket)
			if c.basket > 1 or u > TruffleWork.FREE + 0.16:
				_show_load(&"heap_truffles", basket)
	if pigs and pigs.collars.has(c.id):
		_show_load(&"rope", GranaryWork.between(at * TruffleWork.hand(out.w), pigs.collars[c.id]))
	return out


## Trays on the tables of gatherers' huts, only with what is really there.
func _show_trays() -> void:
	for id: int in _gatherers:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or _unseen(b, 200.0):
			continue
		var middle := ProductionSystem.centre(b)
		var n := 0
		for good: StringName in b.output:
			if b.output[good] > 0 and n < WorkshopModels.TRAYS.size():
				_show_load(StringName("heap_" + good), BuildingModels.within(b, Transform3D(Basis.IDENTITY, WorkshopModels.TRAYS[n])))
				n += 1


## Hides on the frame and meat in the smokehouse of hunters' lodges, as much as there really is.
func _show_lodges() -> void:
	for id: int in _lodges:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done or _unseen(b, 200.0):
			continue
		var middle := ProductionSystem.centre(b)
		if b.output.get(Hunting.HIDE, 0) > 0:
			_show_load(&"stretched_hide", BuildingModels.within(b, Transform3D(Basis.IDENTITY, WorkshopModels.HIDE_FRAME)))
		for i: int in mini(ceili(b.output.get(Hunting.MEAT, 0) / 5.0), 6):
			@warning_ignore("integer_division")
			_show_load(&"ham", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, i * 0.7), WorkshopModels.SMOKEHOUSE + Vector3(-0.24 + (i % 3) * 0.24, 1.32, 0.12 - (i / 3) * 0.3))))


## A hunter at the lodge: scrapes a hide or makes arrows; the other one shoots at the target.
func _lodge_pose(b: Building, spot: int, beat: float, at: Transform3D) -> float:
	if spot == 0:
		return 9.0 + beat if b.output.get(Hunting.HIDE, 0) > 0 else 60.0 + beat * 0.99
	var t := fmod(Time.get_ticks_msec() / 1000.0, 5.0) if _clock and not _clock.paused else 2.5
	var target := at * Vector3(0, 1.12, HunterWork.POLE + 0.7)
	if t < 3.0:
		return 62.0 + HunterWork.draw(t / 3.0)
	if t < 3.16:
		_show_load(&"arrow", HunterWork.fly(at * Vector3(0, 1.15, 0.8), target, (t - 3.0) / 0.16))
	else:
		_show_load(&"arrow", Transform3D(at.basis.orthonormalized(), target))
	return 63.0


## Height of the ground, on roads their surface.
func ground_at(at: Vector2) -> float:
	return _smooth_ground(at)


## The same in steps, cell by cell: how high somebody has to climb.
func level_at(at: Vector2) -> float:
	return _find_ground(at)


## Between the hands of somebody bending down (pose 21..22 of citizen.gdshader), from their feet.
static func _hands(phase: float) -> Vector3:
	const HIP := 0.65
	var bend := 0.5 + 0.5 * cos(phase * TAU)
	var low := 0.75 + 0.55 - 0.35 * bend
	var y := 1.1 - 0.26 * cos(0.75) - 0.25 * cos(low) - HIP
	var z := (0.26 * sin(0.75) + 0.25 * sin(low)) * cos(0.4) + 0.05
	# the knees bend too
	var down := HIP - 0.3 * cos(0.55 * bend) - 0.35 * cos(0.45 * bend)
	return Vector3(0, HIP - down + y * cos(bend) - z * sin(bend), y * sin(bend) + z * cos(bend))


## Somebody one can see, or the governor, is so near.
func someone_near(at: Vector2, far: float) -> bool:
	if walker != Vector3.INF and Vector2(walker.x, walker.z).distance_to(at) < far:
		return true
	for d: Drawn in _drawn.values():
		if Vector2(d.at.x, d.at.z).distance_squared_to(at) < far * far:
			return true
	return false


## What is higher beside one is a wall (m).
const WALL_STEP := 1.3


## Height of the ground between the middles of cells, without steps.
func _smooth_ground(at: Vector2) -> float:
	var road := roads.surface(at) if roads else -INF
	if road > -INF:
		return road
	var p := at - Vector2(0.5, 0.5)
	var a := p.floor() + Vector2(0.5, 0.5)
	var t := p - p.floor()
	if not _sim.walls.cells.is_empty():
		# at the foot of a wall one stands on the ground, not on the way up
		var own := _ground(at)
		var h := Vector4(_ground(a), _ground(a + Vector2(1, 0)), _ground(a + Vector2(0, 1)), _ground(a + Vector2(1, 1)))
		for i: int in 4:
			if absf(h[i] - own) > WALL_STEP:
				h[i] = own
		return lerpf(lerpf(h.x, h.y, t.x), lerpf(h.z, h.w, t.x), t.y)
	return lerpf(lerpf(_ground(a), _ground(a + Vector2(1, 0)), t.x), lerpf(_ground(a + Vector2(0, 1)), _ground(a + Vector2(1, 1)), t.x), t.y)


## What comes from a ship is in crates.
func _packed(h: Haul) -> StringName:
	if h.deliver or h.building_id != 0 or h.good in [HorseKeeping.HORSE, Battery.GUN]:
		return h.good
	if not _crated.has(h.good):
		_crated[h.good] = StringName("crated_" + h.good)
	return _crated[h.good]


func _show_load(good: StringName, at: Transform3D) -> void:
	if not _loads.has(good):
		_loads[good] = _multimesh(CitizenMeshes.load_of(good), _wood, false)
	var n: int = _load_counts.get(good, 0)
	_grow(_loads[good], n + 1)
	_loads[good].set_instance_transform(n, at)
	_load_counts[good] = n + 1
	if _tape:
		_tape.goods.append(good)
		_tape.arms.append(at)


## How someone who is indoors is shown.
func _indoors(c: Citizen) -> Indoors:
	var b: Building = _sim.buildings.buildings.get(c.building_id)
	if b == null:
		return Indoors.UNSEEN
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	var open := buildings != null and buildings.is_open(b.id)
	if c.act == Citizen.Act.WORK:
		if b.def_id == GranaryModels.GRANARY:
			return Indoors.WORK if open or GranaryWork.in_open(_keeps(c, b)) else Indoors.UNSEEN
		if _tidies(c, b) != StoreWork.Job.INSIDE:
			return Indoors.WORK
		if def.tavern:
			return Indoors.WORK if open or TavernWork.in_open(_sim) else Indoors.UNSEEN
		if def.market or def.office or def.bath or def.watch or def.battery:
			return Indoors.WORK
		if def.work_spots.is_empty() or not (open or def.id == DairyModels.DAIRY or def.id == ApiaryModels.APIARY or def.id == SaltModels.WORKS or def.id == PotteryModels.WORKS or def.id == TarModels.YARD or def.id == PowderMillModels.MILL or def.id == WineryModels.WINERY or def.id == OilMillModels.MILL_HOUSE or def.id == SpiceHouseModels.HOUSE or def.id == DyeHouseModels.HOUSE or def.id == MineModels.MINE or def.id == IronModels.WORKS or def.id == ForgeModels.FORGE or def.id == BreweryModels.BREWERY or def.spot_in_open(_spot_of(c, def))):
			return Indoors.UNSEEN
		return Indoors.WORK
	if def.dwellings.is_empty():
		return Indoors.UNSEEN
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var before := _before_house(c, b, def, minute)
	if before != Indoors.UNSEEN:
		return before
	if not open:
		return Indoors.UNSEEN
	var baby := c.stage == Citizen.Stage.CHILD and c.age_days(_sim.tick) < 1.0
	return Indoors.BED if baby or minute >= 21 * 60 + 30 or minute < 5 * 60 else Indoors.TABLE


## Whether somebody who is at home sits on the bench or sees to the washing.
func _before_house(c: Citizen, b: Building, def: BuildingDef, minute: int) -> Indoors:
	var morning := minute >= HomeYard.HANG_FROM and minute < 6 * 60 + 30
	var evening := minute >= HomeYard.SIT_FROM and minute < 21 * 60 + 40
	var rains := _sim.weather.starts_today()
	if rains >= 0 and minute >= rains and minute < rains + 45:
		morning = true  # quick, the washing!
	if buildings == null or c.stage == Citizen.Stage.CHILD or c.walk or not (morning or evening):
		return Indoors.UNSEEN
	var h: Household = _sim.population.households.get(c.household_id)
	if h == null or b != _sim.population.home_of(c):
		return Indoors.UNSEEN
	if HomeLife.family(_sim, b) != h:
		return Indoors.UNSEEN
	var how := Indoors.UNSEEN
	var washes := _washer(b, h)
	if c.id == washes and _washing(b, h, _sim.tick + _part_of_tick()).on_way >= 0.0:
		how = Indoors.YARD
	elif evening and not _rainy and minute < HomeYard.SIT_TO and HomeLife.has_bench(_sim, h) and c.id in HomeYard.sitters(_sim, h, washes):
		how = Indoors.BENCH
	if how != Indoors.UNSEEN and not _places.has(c.id):
		# comes out of the door
		var at := BuildingModels.place(b) * BuildingModels.at(b, HomeYard.door(def))
		_places[c.id] = at + Vector3(0, HouseModels.SLAB, 0)
	return how


## Whose turn it is with the washing today (0 = nobody's).
func _washer(b: Building, h: Household) -> int:
	var day := _sim.calendar.day(_sim.tick)
	if not buildings or not buildings.homes.lines.has(b.id) or not HomeYard.wash_day(b.id, day, _winter):
		return 0
	return HomeYard.washes(_sim, h, day)


func _benches(c: Citizen) -> bool:
	return HomeLife.has_bench(_sim, _sim.population.households.get(c.household_id)) and _sim.population.home_of(c) != null


func _washing(b: Building, h: Household, time: float) -> HomeYard.Washing:
	var minute := _sim.calendar.minute_of_day(floori(time)) + fposmod(time, 1.0)
	return HomeYard.washing(b.id, minute, HomeYard.clothes(_sim, h).size(), buildings.homes.lines[b.id].length, _sim.weather.starts_today())


## Where somebody of the family is before the house.
func _place_before(c: Citizen, how: Indoors) -> Vector4:
	var b := _sim.population.home_of(c)
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var h: Household = _sim.population.households[c.household_id]
	if how == Indoors.BENCH:
		var there := HomeLife.resting(_sim, h) if c.act == Citizen.Act.REST else HomeYard.sitters(_sim, h, _washer(b, h))
		var minute := _sim.calendar.minute_of_day(_sim.tick)
		if c.act == Citizen.Act.HOME and minute >= HomeYard.SIT_TO - 4:
			# time to go in
			var out := BuildingModels.place(b) * BuildingModels.at(b, HomeYard.door(def))
			return Vector4(out.x, out.y + HouseModels.SLAB, out.z, b.rotation * PI * 0.5 + PI)
		var seat := BuildingModels.within(b, HomeYard.seat(def, b, maxi(there.find(c.id), 0) % HomeLife.SEATS))
		return Vector4(seat.origin.x, seat.origin.y, seat.origin.z, atan2(seat.basis.z.x, seat.basis.z.z))
	var l := buildings.homes.lines[b.id]
	var w := _washing(b, h, _sim.tick + _part_of_tick())
	var at := l.along(w.on_way)
	var ahead := l.along(w.on_way + (-0.2 if w.back else 0.2)) - at
	if w.busy:
		var middle := Vector2(l.from.x + l.to.x, l.from.z + l.to.z) * 0.5
		ahead = middle - at
		at += Vector2(l.to.x - l.from.x, l.to.z - l.from.z) * (w.at - 0.5) * 0.8
	return Vector4(at.x, _ground(at), at.y, atan2(ahead.x, ahead.y))


## With the basket to the line, up and down there, and back.
func _washing_pose(c: Citizen, time: float, at: Transform3D) -> float:
	var b := _sim.population.home_of(c)
	var w := _washing(b, _sim.population.households[c.household_id], time)
	if w.busy:
		_show_load(&"basket", at * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.16, 0.1)))
		return 66.0 + fmod(_seconds / 1.3, 1.0) * 0.998
	_show_load(&"basket", Transform3D(at.basis, at * LOAD))
	return 15.0 + fmod(w.on_way / STEP_LENGTH, 1.0) * 0.998


func _spot_of(c: Citizen, def: BuildingDef) -> int:
	return _station.get(c.id, 0) % def.work_spots.size()


## Like position_of, for people seen inside or at a work station.
func _place_inside(c: Citizen, how: Indoors) -> Vector4:
	if how == Indoors.BENCH or how == Indoors.YARD:
		return _place_before(c, how)
	var b: Building = _sim.buildings.buildings[c.building_id]
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var local := Vector3.ZERO
	var up := HouseModels.bed_level(def) if how == Indoors.BED else 0.0
	if def.slip:
		var job := _ship_job(c, b, def)
		var high := ShipyardModels.high_of(b)
		local = Vector3(job.at.x, job.at.y, deg_to_rad(job.look))
		if ShoreFace.yard(b).big:
			up = lerpf(BigYardModels.floor_y(high, job.at.x, job.at.y), BigYardModels.board_y(high, job.at.y, job.level), job.boards) + job.up - BuildingModels.FLOOR_Y
		else:
			up = lerpf(ShipyardModels.floor_y(high, b.paved, job.at.x, job.at.y), ShipyardModels.board_y(high, job.at.y), job.boards) - BuildingModels.FLOOR_Y
	elif def.crane:
		var spot := _spot_of(c, def)
		var lift := buildings.lift(b.id) if buildings else null
		if lift and lift.busy():
			local = Vector3(DockModels.WHEEL.x * (1 if spot else -1), DockModels.WHEEL.z, 0.0)
			up = DockModels.WHEEL.y - DockModels.WHEEL_RADIUS + 0.08
		else:
			local = Vector3(def.work_spots[spot].x, def.work_spots[spot].y, deg_to_rad(def.work_spots[spot].z))
			up = DockModels.FOOT
	elif how == Indoors.WORK and def.docks:
		var spot := _spot_of(c, def)
		local = Vector3(def.work_spots[spot].x, def.work_spots[spot].y, deg_to_rad(def.work_spots[spot].z))
		up = DockModels.PLATFORM_Y if DockModels.PLATFORM.has_point(Vector2(local.x, local.y)) else -DockModels.FLOOR
	elif def.pasture and buildings and buildings.field(b.id):
		return (buildings.field(b.id) as PastureNode).shepherd(b.herd, _sim.tick + _part_of_tick()).at
	elif def.sown() and buildings and buildings.field(b.id):
		return _farms(c, b, def).at
	elif def.pit and how == Indoors.WORK and _hides(c, b, def):
		local = BlastWork.place(_blast_turn(c, b, def), _sim.powder.since(b) + _part_of_tick())
		local.z = deg_to_rad(local.z)
	elif def.pit and how == Indoors.WORK and b.status == ProductionSystem.Status.WORKING:
		local = StoneWork.job(_spot_of(c, def), ProductionSystem.smooth_progress(b, def, _part_of_tick()))[0]
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.def_id == &"bakery":
		var job := _bakes(c, b)
		local = Bakery.place(b, def, job) if job >= 0 else def.work_spots[0]
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and def.tavern:
		local = TavernWork.place(_sim, b, maxi(_turn_of(c, b.id), 0), _seconds)
		local.z = deg_to_rad(local.z)
		up = InnWork.floor_at(local) if def.inn else TavernModels.FLOOR - BuildingModels.FLOOR_Y
	elif how == Indoors.WORK and def.bath:
		local = BathWork.place(maxi(_turn_of(c, b.id), 0), _seconds, _dangles())
		local.z = deg_to_rad(local.z)
		up = BathModels.floor_at(Vector2(local.x, local.y)) - BuildingModels.FLOOR_Y
	elif how == Indoors.WORK and def.office:
		var stands: Vector4 = office.look(b)[0] if office else Vector4(def.work_spots[0].x, BuildingModels.FLOOR_Y, def.work_spots[0].y, 0.0)
		local = Vector3(stands.x, stands.z, stands.w)
		up = stands.y - BuildingModels.FLOOR_Y
	elif how == Indoors.WORK and def.watch:
		var stands: Vector4 = guards.look(b, c)[0] if guards else Vector4(def.work_spots[0].x, WatchHouseModels.SAND_Y, def.work_spots[0].y, 0.0)
		local = Vector3(stands.x, stands.z, stands.w)
		up = stands.y - BuildingModels.FLOOR_Y
	elif how == Indoors.WORK and def.battery:
		var stands: Vector4 = gunners.look(b, c)[0] if gunners else Vector4(def.work_spots[0].x, BatteryModels.DECK, def.work_spots[0].y, 0.0)
		local = Vector3(stands.x, stands.z, stands.w)
		up = stands.y - BuildingModels.FLOOR_Y
	elif how == Indoors.WORK and def.market:
		local = MarketWork.place(_sim, b, maxi(_turn_of(c, b.id), 0), _seconds)
		up = MarketWork.floor_at(Vector2(local.x, local.y)) - BuildingModels.FLOOR_Y
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.def_id == ForgeModels.FORGE and _sim.horse_shoes.job_of(c.id):
		local = ForgeWork.AT_HOOF
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.id == ForgeWork.lent:
		local = ForgeWork.MOVED if _turn_of(c, b.id) == 1 else ForgeWork.WATCHES
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.id == PotteryWork.lent:
		local = PotteryWork.AT_RACK if _turn_of(c, b.id) == 1 else PotteryWork.WATCHES
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and LeatherWork.does(b.def_id) and b.status == ProductionSystem.Status.WORKING:
		local = LeatherWork.place(b.def_id, maxi(_turn_of(c, b.id), 0), _progress(b), b.second, b.recipe)
		if b.def_id == PotteryModels.WORKS:
			up = PotteryModels.floor_at(Vector2(local.x, local.y)) - BuildingModels.FLOOR_Y
		elif b.def_id == WineryModels.WINERY:
			up = WineryModels.floor_at(Vector2(local.x, local.y)) - BuildingModels.FLOOR_Y
		elif b.def_id == IronModels.WORKS:
			up = IronModels.floor_at(Vector2(local.x, local.y)) - BuildingModels.FLOOR_Y
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.def_id == GranaryModels.GRANARY:
		local = GranaryWork.place(_keeps(c, b), maxi(_turn_of(c, b.id), 0))
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.def_id == CoopModels.COOP and b.flock:
		local = CoopWork.place(b.flock, _sim.tick + _part_of_tick())
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and _sharpens(c, b):
		local = Vector3(SawWork.AT_STONE.x, SawWork.AT_STONE.y, 0.0)
	elif how == Indoors.WORK and _cranks(c, b):
		local = SawWork.place(_progress(b), AnnexModels.has(def, b))
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and _splits(c):
		local = HutWork.place(_station.get(c.id, 0) % 2, _left(c), _slot(c, b))
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and b.def_id == FisherModels.HUT and AnnexModels.has(def, b):
		local = FishWork.NET[_station.get(c.id, 0) % FishWork.NET.size()]
		if _splits(c, FisherModels.HUT):
			local = FishWork.place(_station.get(c.id, 0), _left(c), _hook(c, b), c.splits)
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK and _tidies(c, b) != StoreWork.Job.INSIDE:
		local = StoreWork.place(_tidies(c, b), _sim.tick + _part_of_tick(), _store_stock())
		local.z = deg_to_rad(local.z)
	elif how == Indoors.WORK:
		local = def.work_spots[_spot_of(c, def)]
		local.z = deg_to_rad(local.z)
	else:
		var h: Household = _sim.population.households[c.household_id]
		var index := maxi(h.members().find(c.id), 0)
		if TownModels.has(def):
			# the second family of the house lives upstairs
			index = index % TownModels.EACH + (0 if HomeLife.family(_sim, b) == h else TownModels.EACH)
			up = TownModels.floor_of(index)
		local = BuildingModels.bed(def, index) if how == Indoors.BED else BuildingModels.seat(def, index)
	var turn := b.rotation * PI * 0.5
	if b.flip:
		local = Vector3(-local.x, local.y, -local.z)
	var p := Vector3(local.x, 0.0, local.y).rotated(Vector3.UP, turn)
	var centre := ProductionSystem.centre(b)
	return Vector4(centre.x + p.x, b.base_height * RegionMap.HEIGHT_STEP + BuildingModels.FLOOR_Y + 0.02 + up, centre.y + p.z,
		wrapf(local.z + turn, -PI, PI))


## What a shipwright does and where. Without anything to do they stand by the shed.
func _ship_job(c: Citizen, b: Building, def: BuildingDef) -> ShipWork.Job:
	var spot := _spot_of(c, def)
	var big := ShoreFace.yard(b).big
	if b.status == ProductionSystem.Status.WORKING:
		return BigYardWork.job(spot, BigYardWork.like(b.order, ShipOrder.built(b, def, _part_of_tick())) if b.order else 0.0, ShipLook.of(b.order.kind).boards_at.x + 0.65 if b.order else 4.0, BigYardModels.dry_to(ShipyardModels.high_of(b))) if big else ShipWork.job(spot, BigYardWork.like(b.order, ShipOrder.built(b, def, _part_of_tick())) if b.order else 0.0)
	var hauled: Boat = _sim.fleet.boats.get(b.order.ship) if b.order and b.order.waits else null
	if hauled and hauled.phase == Boat.Phase.HAUL:
		var time := _sim.tick + _part_of_tick()
		if not big:
			return ShipWork.haul(spot, time > hauled.start_tick() + Gunnery.TIE)
		return BigYardWork.haul(spot, BigYardWork.turned(b, hauled, time), time > hauled.start_tick() + Gunnery.TIE)
	if b.order and b.order.launch_tick >= 0:
		var left := b.order.launch_tick - _sim.tick - _part_of_tick()
		return BigYardWork.launch(spot, left) if big else ShipWork.launch(spot, left)
	for boat: Boat in _sim.fleet.boats.values():
		if boat.yard == b.id and boat.phase <= Boat.Phase.REST:
			return BigYardWork.launch(spot, -1.0) if big else ShipWork.launch(spot, -1.0)
	var job := ShipWork.Job.new()
	job.at = Vector2(def.work_spots[spot].x, def.work_spots[spot].y)
	job.look = def.work_spots[spot].z
	return job


## Pose of a shipwright, with the planks they carry and what flies about.
func _ship_pose(c: Citizen, b: Building, def: BuildingDef, chop: float, at: Transform3D, yaw: float) -> float:
	var job := _ship_job(c, b, def)
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var phase := fmod(chop + (c.id % 7) / 7.0, 1.0)
	var walked := fposmod(job.step / STEP_LENGTH, 1.0)
	match job.does:
		&"hammer":
			return 40.0 + phase
		&"caulk":
			return 42.0 + fmod(phase * 2.0, 1.0)
		&"tar":
			return 44.0 + phase
		&"adze":
			_chips(c.id, phase, at.origin + ahead * 0.72 + Vector3(0, 0.45, 0), yaw)
			return 46.0 + phase
		&"winch":
			return 48.0 + phase
		&"sledge":
			return 50.0 + phase
		&"stir":
			return 52.0 + phase * 0.99
		&"anvil":
			return ANVIL + phase
		&"saw", &"saw_end":
			# both hold the same saw, so both pull in time
			return (5.0 if job.does == &"saw" else 7.0) + fmod(_seconds / 1.5, 1.0)
		&"plank":
			# one plank for both, along the slipway, on their right shoulders
			var turn := Basis(Vector3.UP, b.rotation * PI * 0.5)
			if _spot_of(c, def) == 0:
				var shared := b.workers > 1
				var middle := at.origin + turn * Vector3(0, 0, -0.95 if shared else 0.0) + at.basis * Vector3(-0.2, 1.47, 0)
				_show_load(&"long_plank", Transform3D(turn, middle))
			return 54.0 + walked * 0.99
		&"capstan":
			return PUSHING + walked * 0.99
		&"haul_rope":
			return 160.0 + fmod(_seconds / 1.9, 1.0) * 0.998
		&"walk":
			return 1.0 + walked
		&"wave":
			return 17.0 + fmod(Time.get_ticks_msec() / 700.0 + c.id * 0.3, 1.0)
	return 0.0


## What the farmer does and where; hoeing, in another place every now and then.
func _farms(c: Citizen, b: Building, def: BuildingDef) -> FieldNode.Job:
	@warning_ignore("integer_division")
	var turn_no := (_sim.tick + c.id * 13) / FIELD_TURN
	var field := buildings.field(b.id)
	if def.orchard or def.olive_trees:
		(field as OrchardNode).now = _sim.tick + _part_of_tick() + b.id * 17
	elif def.hops or def.vines:
		(field as HopNode).now = _sim.tick + _part_of_tick() + b.id * 17
	return field.job(_station.get(c.id, 0), ProductionSystem.smooth_progress(b, def, _part_of_tick()), hash(Vector2i(c.id, turn_no)) & 0xffffff)


## Pose of a farmer, with the seed, straw or sheaf that goes with it.
func _farm_pose(c: Citizen, b: Building, def: BuildingDef, beat: float, chop: float, at: Transform3D, yaw: float) -> float:
	var job := _farms(c, b, def)
	var walked := fposmod(job.step / STEP_LENGTH, 1.0)
	var load_name := &"sheaf"
	if def.garden:
		load_name = StringName("crate_" + (buildings.field(b.id) as GardenNode).kind)
	elif def.spice_beds:
		load_name = &"fresh_spices"
	elif def.woad_rows:
		load_name = &"woad"
	elif def.perennial():
		load_name = &"crate_apples" if def.orchard else &"olives" if def.olive_trees else &"grapes" if def.vines else &"hops"
		var special := _orchard_pose(c, job, beat, at)
		if special > 0.0:
			return special
	match job.does:
		&"plant":
			var side := Vector3(-0.55, 0.0, 0.25)
			_show_load(&"seedlings", Transform3D(at.basis, at * side))
			if job.step > 0.36 and job.step < 0.56:
				# from the box into the hole
				var u := smoothstep(0.4, 0.52, job.step)
				_show_load(&"seedling", Transform3D(at.basis, at * (side + Vector3(0.05, 0.2, 0.0)).lerp(Vector3(-0.05, 0.1, 0.66), u)))
			return 138.0 + minf(job.step, 0.999)
		&"water":
			_sprinkle(c.id, at, sin(beat * 0.5 * TAU))
			return 140.0 + fposmod(beat * 0.5, 1.0)
		&"pull", &"fall":
			var fell := job.does == &"fall"
			if job.step > (0.66 if fell else 0.62):
				var what := (&"tiny_ginger" if job.crop == SpiceModels.GINGER else &"tiny_carrot") if fell else StringName("one_" + job.crop)
				_show_load(what, Transform3D(at.basis, at * (PersonPose.pulled(job.step, fell) + (Vector3(0, 0.15, 0.03) if fell else Vector3.ZERO))))
			return (144.0 if fell else 142.0) + minf(job.step, 0.999)
		&"pick_low":
			# on the knees beside a basket: one flower after the other
			var side := Vector3(-0.55, 0.0, 0.25)
			_show_load(&"woad_basket" if def.woad_rows else &"spice_basket", Transform3D(at.basis, at * side))
			var turn := fposmod(job.step * 2.0, 1.0)
			if turn > 0.3 and turn < 0.85:
				var u := smoothstep(0.35, 0.8, turn)
				_show_load(StringName("one_" + job.crop), Transform3D(at.basis, at * Vector3(-0.05, 0.34 + 0.25 * sin(u * PI), 0.62).lerp(side + Vector3(0, 0.3 + 0.25 * sin(u * PI), 0), u)))
			return 138.0 + clampf(0.36 + 0.5 * absf(turn - 0.5), 0.36, 0.62)
		&"pick_high":
			_show_load(&"spice_basket", Transform3D(at.basis, at * Vector3(-0.5, 0.0, 0.2)))
			var u := fposmod(job.step * 3.0, 1.0)
			_show_load(&"one_pepper", at * Transform3D(Basis.IDENTITY, Vector3(0.1, 1.15 - 0.2 * u, 0.5 - 0.1 * u)))
			return 64.0 + fposmod(job.step * 3.0, 1.0) * 0.998
		&"sneeze":
			# smells at it, and smells at it again
			var t := fposmod(_seconds / 6.0 + c.id * 0.37, 1.0)
			return 0.0 if t < 0.4 else SpiceWork.SNEEZE + (t - 0.4) / 0.6 * 0.998
		&"sow":
			_scatter(c.id, walked, at.origin, yaw)
			return 32.0 + walked
		&"mow":
			var phase := fmod(chop + (c.id % 7) / 7.0, 1.0)
			var out := phase - 0.45
			_chips(c.id, phase, at.origin + Vector3(sin(yaw) * 1.1 - cos(yaw) * out, 0.55, cos(yaw) * 1.1 + sin(yaw) * out), yaw + PI * 0.5, &"straw")
			return 30.0 + phase
		&"walk":
			return 1.0 + walked
		&"carry":
			_show_load(load_name, Transform3D(at.basis, at * LOAD))
			return 15.002 + walked * 0.99
		&"bend", &"lift", &"lower":
			var phase := fposmod(0.5 + job.step, 1.0)
			if job.does != &"bend":
				_show_load(load_name, Transform3D(at.basis, at * _hands(phase)))
			return 21.0 + phase
		&"stand":
			return 0.0
	return 13.0 + beat


## What only those with trees and hops do (0 = as on any field), with ladders, stilts, hooks and what falls down.
func _orchard_pose(c: Citizen, job: FieldNode.Job, beat: float, at: Transform3D) -> float:
	var walked := fposmod(job.step / STEP_LENGTH, 1.0)
	var phase := fposmod(beat * 0.5 + (c.id % 7) / 7.0, 0.999)
	if job.own != Vector4.ZERO:
		var place := Transform3D(Basis(Vector3.UP, job.own.w), Vector3(job.own.x, job.own.y, job.own.z))
		if job.does == &"stool":
			_show_load(&"stool", place)
		elif job.does in [&"spread", &"comb"]:
			_show_load(&"olive_sheet" if job.step < 0.25 else &"olive_sheet_half" if job.step < 0.65 else &"olive_sheet_full", place)
		else:
			_show_load(&"stool" if job.does == &"pluck" else &"ladder", place)
	if job.crop == VineNode.HOD:
		_show_load(&"grape_hod" if job.does != &"tip" else &"grape_hod_empty", at)
	match job.does:
		&"gather":
			# a bunch comes off, and over the shoulder it goes
			var u := fposmod(phase * 2.0, 1.0)
			_show_load(&"grape_bunch", at * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.95 + 0.1 * u, 0.5 - 0.1 * u)))
			return 64.0 + phase
		&"hod_walk":
			return 1.0 + walked
		&"tip":
			for i: int in 4:
				var u := fposmod(job.step * 6.0 + i / 4.0, 1.0)
				_show_load(&"grape_bunch", at * Transform3D(Basis.IDENTITY, Vector3(-0.12 + 0.08 * i, 0.8 - 0.6 * u * u, 0.36 + 0.16 * u)))
			return 21.0 + fposmod(0.5 + 0.5 * sin(job.step * PI), 1.0) * 0.99
		&"nibble":
			return WineWork.NIBBLE + minf(job.step, 0.999) * 0.998
		&"snip":
			_fall_leaves(c.id, at * Vector3(0.05, 1.1, 0.5), &"vine_leaf")
			return TailorWork.CUT + phase
		&"reach":
			return 66.0 + phase
		&"stool":
			_fall_leaves(c.id, at * Vector3(0.0, 1.7, 0.5), &"olive_leaf")
			return 66.0 + phase
		&"sheet_walk":
			_show_load(&"olive_roll", at * Transform3D(Basis.IDENTITY, Vector3(-0.34, 1.32, 0.0)))
			_show_load(&"olive_rake", at * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.42, 0.72, 0.05)))
			return 54.0 + walked * 0.99
		&"spread":
			return 21.0 + phase
		&"comb":
			# down through the leaves, and up again
			var stroke := fposmod(_seconds / 1.6 + c.id * 0.31, 1.0)
			var pull := 0.24 + 0.6 * (smoothstep(0.0, 0.6, stroke) - smoothstep(0.65, 1.0, stroke))
			var hands := (PersonPose.hand(0, PersonPose.pull(pull)) + PersonPose.hand(1, PersonPose.pull(pull))) * 0.5
			_show_load(&"olive_rake", at * Transform3D(Basis(Vector3.RIGHT, 0.3), hands))
			_fall_leaves(c.id, at * Vector3(0.05, 1.8, 0.7), &"olive_leaf")
			for i: int in 7:
				var u := fposmod(_seconds * 1.3 + i / 7.0, 1.0)
				var h := hash(Vector2i(i, c.id + floori(_seconds * 1.3 + i / 7.0)))
				_show_load(&"olive" if i % 3 else &"olive_green", Transform3D(Basis.IDENTITY, at * Vector3(((h & 15) / 15.0 - 0.5) * 0.9, 1.85 - 1.8 * u * u, 0.5 + (h >> 4 & 15) / 25.0)))
			return PULLING + pull
		&"haul":
			var t := fposmod(_seconds / 1.7, 1.0)
			var hands := (PersonPose.hand(0, PersonPose.tug(t)) + PersonPose.hand(1, PersonPose.tug(t))) * 0.5
			_show_load(&"olive_haul", at * Transform3D(Basis.from_scale(Vector3(1.0, hands.y / 0.72, 1.0)), hands))
			return 160.0 + t * 0.998
		&"bundle_walk":
			_show_load(&"olive_bundle", Transform3D(at.basis, at * LOAD))
			return 15.002 + walked * 0.99
		&"listen":
			return LISTENING + phase
		&"climb":
			return ON_LADDER + phase
		&"prune":
			_fall_leaves(c.id, at * Vector3(0.1, 1.75, 0.75), &"leaf")
			return PRUNING + phase
		&"empty":
			# from the bag into the crate
			for i: int in 3:
				var u := fposmod(job.step * 5.0 + i / 3.0, 1.0)
				_show_load(&"apple" if job.crop != &"olives" else &"olive", Transform3D(at.basis, at * Vector3(-0.08 + 0.08 * i, 0.72 - 0.45 * u * u, 0.4 + 0.18 * u)))
			return 21.0 + fposmod(0.5 + 0.5 * sin(job.step * PI), 1.0) * 0.99
		&"ladder_walk":
			# on the right shoulder, the legs folded
			_show_load(&"ladder_flat", at * Transform3D(Basis.IDENTITY, Vector3(-0.34, 1.32, 0.0)))
			return 54.0 + walked * 0.99
		&"tie", &"stilts":
			var going := job.does == &"stilts"
			for side: int in 2:
				_show_load(&"stilt_right" if side else &"stilt_left", at * PersonPose.stilt(side, walked if going else 0.0))
			if not going:
				_fall_leaves(c.id, at * Vector3(0.0, 1.95, 0.5), &"hop_leaf")
			return (ON_STILTS + walked * 0.99) if going else TYING + phase
		&"hook", &"hook_walk":
			if job.does == &"hook_walk":
				_show_load(&"hop_hook", at * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.42, 1.2, 0.1)))
				return 54.0 + walked * 0.99
			var pull := clampf(0.2 + job.step * 0.7, 0.0, 0.89)
			var hands := (PersonPose.hand(0, PersonPose.pull(pull)) + PersonPose.hand(1, PersonPose.pull(pull))) * 0.5
			_show_load(&"hop_hook", at * Transform3D(Basis(Vector3.RIGHT, 0.24), hands))
			return PULLING + pull
		&"to_stool":
			_show_load(&"basket", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.92, 0.42)))
			return 15.002 + walked * 0.99
		&"pluck":
			_show_load(&"hop_lap", at * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0.32)))
			_show_load(&"basket" if job.step < 0.3 else &"hops_half" if job.step < 0.75 else &"hops", at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.55, 0.17, 0.35)))
			return 112.0 + phase
	return 0.0


## A few leaves on their way to the ground.
func _fall_leaves(who: int, from: Vector3, what: StringName) -> void:
	for i: int in 4:
		var t := fposmod(_seconds * 0.45 + i / 4.0 + who * 0.13, 1.0)
		var h := hash(Vector2i(who, i))
		var p := from + Vector3(((h & 15) / 15.0 - 0.5) * 0.7 + 0.12 * sin(t * 9.0 + i), -t * (from.y - _ground(Vector2(from.x, from.z))), ((h >> 4 & 15) / 15.0 - 0.5) * 0.7)
		_show_load(what, Transform3D(Basis(Vector3(1, 0.3, 0).normalized(), t * 8.0 + i), p))


## Pose of a shepherd, with the hay on the fork.
func _shepherd_pose(c: Citizen, b: Building, beat: float, chop: float, at: Transform3D, yaw: float) -> float:
	var node := buildings.field(b.id) as PastureNode
	if node == null or b.herd == null:
		return 0.0
	var job := node.shepherd(b.herd, _sim.tick + _part_of_tick())
	match job.does:
		&"water":
			_sprinkle(c.id, at, 0.0)
			return 140.25
		&"fork":
			var t := fposmod(_seconds / 2.2, 1.0)
			if b.herd.chore == FarmHerd.Chore.HAY and t > 0.2 and t < 0.75:
				_show_load(&"hay_load", Transform3D(at.basis, at * PersonPose.forked(t)))
			return GranaryWork.SHOVEL + t * 0.998
		&"mow":
			var phase := fmod(chop + (c.id % 7) / 7.0, 1.0)
			var out := phase - 0.45
			_chips(c.id, phase, at.origin + Vector3(sin(yaw) * 1.1 - cos(yaw) * out, 0.2, cos(yaw) * 1.1 + sin(yaw) * out), yaw + PI * 0.5, &"straw")
			return 30.0 + phase
		&"shear":
			# two snips of the kneeling pose, over and over
			return 138.0 + fposmod(_seconds * 0.7, 1.0) * PI * 4.0 / 60.0
		&"count":
			return 17.0 + beat * 0.999
		&"wet":
			_sprinkle(c.id, at, 0.0)
			return 140.25
		&"feed":
			_pour(c.id, at)
			return 140.25
		&"pail":
			return 140.25 if job.step >= 0.85 else 0.0
		&"scratch":
			return 138.5 + 0.12 * sin(_seconds * 9.0)
		&"milk":
			_milks(at)
			return MILKING + fposmod(_seconds * 1.3, 1.0) * 0.998
		&"tug":
			var t := fposmod(_seconds / 1.9, 1.0)
			_show_rope(node, at, t)
			return TUGGING + t * 0.998
		&"think":
			return 84.0 + clampf((job.step - CowPastureNode.GIVES_UP) / (CowPastureNode.LURES - CowPastureNode.GIVES_UP), 0.0, 0.998)
		&"brush":
			return BRUSHING + fposmod(_seconds / 5.4, 1.0) * 0.998
		&"hoof":
			return ForgeWork.SHOE + fposmod(_seconds / 3.4, 1.0) * 0.998
		&"lunge":
			var on := node as StudNode
			var middle := Vector2(on.cow.x, on.cow.y)
			var out := (on.round_at - middle).normalized()
			var halter := on.round_at + Vector2(-out.y, out.x) * 1.0
			_show_load(&"rope", GranaryWork.between(at * TruffleWork.hand(TruffleWork.LEASH), Vector3(halter.x, _ground(on.round_at) + 1.42, halter.y)))
			return TruffleWork.LEASH
		&"carrot":
			_show_load(&"carrot", Transform3D(at.basis * Basis(Vector3.UP, PI), at * (LOAD + Vector3(0, 0.0, 0.1))))
			return 15.0 + fposmod(job.step / STEP_LENGTH, 1.0) * 0.998
		&"lure":
			_show_load(&"hay_wisp", Transform3D(at.basis * Basis(Vector3.UP, PI), at * (LOAD + Vector3(0, -0.12, -0.02))))
			return 15.0 + fposmod(job.step / STEP_LENGTH, 1.0) * 0.998
	return 0.0


## The stool below, the pail before it, and by turns two streams of milk.
func _milks(at: Transform3D) -> void:
	_show_load(&"milk_stool", Transform3D(at.basis, at * Vector3(0, 0.0, -0.06)))
	var pail := Vector3(0, 0.0, 0.62)
	_show_load(&"milk_pail", Transform3D(at.basis, at * pail))
	var left := fposmod(_seconds * 1.3, 1.0) < 0.5
	var from := at * Vector3(-0.07 if left else 0.07, 0.42, 0.68)
	if fposmod(_seconds * 2.6, 1.0) < 0.7:
		_show_load(&"milk_stream", GranaryWork.between(from, at * (pail + Vector3(0.0, 0.2, 0.0))))


## From the hands of somebody who pulls to the head of her who does not want to.
func _show_rope(node: PastureNode, at: Transform3D, t: float) -> void:
	var on := node as CowPastureNode
	if on == null or on.cow.x == INF:
		return
	var a := PersonPose.tug(t)
	var hands := at * ((PersonPose.hand(0, a) + PersonPose.hand(1, a)) * 0.5)
	var tall := on is StudNode
	var ahead := Vector2(sin(on.cow.z), cos(on.cow.z)) * (1.2 if tall else 1.15)
	_show_load(&"rope", GranaryWork.between(hands, Vector3(on.cow.x + ahead.x, at.origin.y + (1.6 if tall else 1.03), on.cow.y + ahead.y)))


## Scraps tumble out of the pail.
func _pour(who: int, at: Transform3D) -> void:
	for i: int in 11:
		var h := hash(Vector2i(who, i))
		var t := fposmod(_seconds * 1.7 + i / 11.0, 1.0)
		var p := Vector3(-0.3 + ((h & 31) / 31.0 - 0.5) * 0.3, 0.68 + 0.14 * t - 0.62 * t * t, 0.62 + 0.42 * t)
		_show_load(StringName("scrap_%d" % (i % 3)), Transform3D(Basis(Vector3(0.6, 0.8, 0), t * 6.0 + i), at * p))


## Water from the can, over the plants ahead.
func _sprinkle(who: int, at: Transform3D, side: float) -> void:
	for i: int in 14:
		var h := hash(Vector2i(who, i))
		var t := fposmod(_seconds * 2.1 + i / 14.0, 1.0)
		var turn := Basis(Vector3.UP, 0.32 * side - 0.1)
		var p := Vector3(-0.3 + ((h & 31) / 31.0 - 0.5) * (0.06 + 0.24 * t), 0.82 + 0.1 * t - 0.85 * t * t, 0.72 + 0.42 * t + ((h >> 5 & 31) / 31.0 - 0.5) * 0.16 * t)
		_show_load(&"drop", Transform3D(Basis.IDENTITY, at * (turn * p)))


## Seed flies from the hand in a wide bow and falls on the soil.
func _scatter(who: int, phase: float, at: Vector3, yaw: float, what := &"seed") -> void:
	var t := fposmod(phase - 0.56, 1.0) * 1.1
	if t > 0.62:
		return
	for i: int in 12:
		var h := hash(Vector2i(who, i))
		# the first grains leave ahead of the left foot, the last ones to the right
		var late := i * 0.016
		if t < late:
			continue
		var s := t - late
		var way := yaw + 0.5 - i * 0.13
		var speed := 1.6 + (h & 63) / 63.0 * 1.5
		var p := at + Vector3(sin(way) * (0.45 + speed * s), 1.0 + 0.7 * s - 4.9 * s * s, cos(way) * (0.45 + speed * s))
		p.y = maxf(p.y, at.y + 0.02)
		_show_load(what, Transform3D(Basis.IDENTITY, p))


## Whether a stonecutter has something to do with a blast just now, and not with the stones.
func _hides(c: Citizen, b: Building, def: BuildingDef) -> bool:
	var t := _sim.powder.since(b)
	return t >= 0 and (t >= 4 or _blast_turn(c, b, def) == 0)


## 0 = who lights the fuse, then the others.
func _blast_turn(c: Citizen, b: Building, def: BuildingDef) -> int:
	var who: int = _sim.powder.lighters.get(b.id, 0)
	if c.id == who:
		return 0
	var own := _spot_of(c, def)
	if not _sim.population.citizens.has(who):
		return own + 1
	return own + (1 if own < _spot_of(_sim.population.citizens[who], def) else 0)


## Shields, kegs, fuses, clouds and flying stones at the quarries, and what goes "puff" at the powder mill.
func _blasts() -> void:
	var part := _part_of_tick()
	for id: int in _pit_ids:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done:
			continue
		var kegs: int = b.input.get(BlackPowder.GOOD, 0)
		var since := _sim.powder.since(b)
		var t := since + part if since >= 0 else -1.0
		var before: float = _blast_seen.get(id, t)
		_blast_seen[id] = t
		if before < BlackPowder.BANG and before >= 0.0 and t >= BlackPowder.BANG and t < BlackPowder.BANG + 4:
			bangs.append(BuildingModels.within(b, Transform3D(Basis.IDENTITY, BlastWork.KEG)).origin)
		if kegs == 0 and t < 0.0 or _unseen(b, 170.0):
			continue
		var walking := false
		var who: int = _sim.powder.lighters.get(id, 0)
		if t >= 0.0 and t < BlackPowder.LAID:
			walking = _behind.has(who) and _behind[who].length_squared() >= 0.01
		for thing: Array in BlastWork.things(kegs, t, walking, id + _sim.powder.count):
			_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
	for id: int in _sim.powder.puffs:
		var b: Building = _sim.buildings.buildings.get(id)
		var t := _sim.tick - _sim.powder.puffs[id] + part
		if b == null or t > PowderWork.PUFF:
			continue
		if not _puffed.has(id) or _puffed[id] != _sim.powder.puffs[id]:
			_puffed[id] = _sim.powder.puffs[id]
			puffs.append(BuildingModels.within(b, Transform3D(Basis.IDENTITY, PowderMillModels.ROUND)).origin)
		if not _unseen(b, 170.0):
			for thing: Array in PowderWork.puff(t):
				_show_load(thing[0], BuildingModels.within(b, thing[1] as Transform3D))


## Somebody black with soot still smokes a little.
func _smoulders(c: Citizen, at: Transform3D) -> void:
	var left: int = _sim.powder.sooty[c.id] - _sim.tick
	if left < BlackPowder.SOOTY - 120:
		return
	for i: int in 3:
		var t := fposmod(_seconds * 0.45 + i / 3.0, 1.0)
		_show_load(&"smoke_dark", Transform3D(at.basis.scaled_local(Vector3.ONE * (0.6 + t) * (1.0 - t * t)), at * Vector3(0.12 * sin(i * 2.6 + t * 2.0), 1.68 + 0.55 * t, 0.1 * cos(i * 2.0 + t))))


## Pose of a stonecutter, with what is in the hands and the chips.
func _quarry_pose(c: Citizen, b: Building, def: BuildingDef, chop: float, at: Transform3D, yaw: float) -> float:
	var job := StoneWork.job(_spot_of(c, def), ProductionSystem.smooth_progress(b, def, _part_of_tick()))
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var phase := fmod(chop + (c.id % 7) / 7.0, 1.0)
	match job[1]:
		&"pick":
			_chips(c.id, phase, at.origin + ahead * 0.98 + Vector3(0, 0.85, 0), yaw, &"stone_chip")
			return 34.0 + phase
		&"pry":
			return 36.0 + float(job[2])
		&"wave":
			return 17.0 + fmod(Time.get_ticks_msec() / 700.0, 1.0)
		&"dress":
			_chips(c.id, phase, at.origin + ahead * 0.62 + Vector3(0, 0.98, 0), yaw, &"stone_chip")
			return 38.0 + phase
		&"take", &"put":
			if job[1] == &"take" or job[2] > 0.0:
				return 15.0
			_show_load(&"cut_stone", Transform3D(at.basis, at * LOAD))
			return 15.0
		&"carry":
			_show_load(&"cut_stone", Transform3D(at.basis, at * LOAD))
			return 15.002 + fposmod(float(job[2]) / STEP_LENGTH, 1.0) * 0.99
		&"walk":
			return 1.0 + fposmod(float(job[2]) / STEP_LENGTH, 1.0)
	return 0.0


func _work_pose(c: Citizen, beat: float, chop: float, at := Transform3D.IDENTITY, yaw := 0.0) -> float:
	var b: Building = _sim.buildings.buildings[c.building_id]
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var spot := _spot_of(c, def)
	if b.def_id == GranaryModels.GRANARY:
		var what := _keeps(c, b)
		if not _keeping.has(b.id):
			_keeping[b.id] = []
		_keeping[b.id].append(what)
		return GranaryWork.pose(what, _seconds)
	if b.def_id == CoopModels.COOP:
		if b.flock == null:
			return 0.0
		if b.flock.chore == Flock.Chore.FEED:
			_scatter(c.id, minf(beat, 0.999), at.origin, yaw)
		return CoopWork.pose(b.flock, _sim.tick + _part_of_tick(), beat)
	if def.crane:
		var lift := buildings.lift(b.id) if buildings else null
		return 1.0 + fmod(lift.steps() / STEP_LENGTH, 1.0) * 0.999 if lift and lift.turning() else 0.0
	if def.office:
		return office.look(b)[1] if office else 0.0
	if def.watch:
		return guards.look(b, c)[1] if guards else 0.0
	if def.battery:
		return gunners.look(b, c)[1] if gunners else 0.0
	if def.docks:
		return 21.0 + fposmod(_seconds * 0.3 + c.id * 0.37, 1.0) * 0.999 if spot < 2 else 0.0
	var tidies := _tidies(c, b)
	if tidies != StoreWork.Job.INSIDE:
		if not _handling.has(b.id):
			_handling[b.id] = []
		_handling[b.id].append([tidies, at])
		return StoreWork.pose(tidies, _sim.tick + _part_of_tick(), _seconds, _store_stock())
	if b.def_id == HutModels.HUT and AnnexModels.has(def, b):
		return HutWork.pose(_station.get(c.id, 0) % 2, _left(c), _slot(c, b), chop, beat) if _splits(c) else 0.0
	if b.def_id == FisherModels.HUT and AnnexModels.has(def, b):
		if _splits(c, FisherModels.HUT):
			return FishWork.pose(_station.get(c.id, 0), _left(c), _hook(c, b), c.splits, beat)
		return FishWork.MENDS + beat if b.status != ProductionSystem.Status.OFF_HOURS else 0.0
	if def.slip:
		return _ship_pose(c, b, def, chop, at, yaw)
	if b.def_id == ForgeModels.FORGE and _sim.horse_shoes.job_of(c.id):
		return ForgeWork.SHOE + fposmod(_seconds / 3.4, 1.0) * 0.998
	if b.id == ForgeWork.lent:
		return ForgeWork.FILE + fposmod(_seconds * 0.8, 1.0) * 0.998 if _turn_of(c, b.id) == 1 else 0.0
	if b.id == PotteryWork.lent:
		return PotteryWork.REACH + fposmod(_seconds / 1.8, 1.0) * 0.998 if _turn_of(c, b.id) == 1 else 0.0
	if b.def_id == &"hunter_lodge" and b.status in [ProductionSystem.Status.WORKING, ProductionSystem.Status.NO_GAME]:
		return _lodge_pose(b, spot, beat, at)
	if def.pasture:
		return _shepherd_pose(c, b, beat, chop, at, yaw)
	if def.pit and _hides(c, b, def):
		return BlastWork.pose(_blast_turn(c, b, def), _sim.powder.since(b) + _part_of_tick(), _seconds)
	var tends := def.sown() and b.status == ProductionSystem.Status.GROWING
	if not tends and b.status != ProductionSystem.Status.WORKING or spot >= def.work_poses.size():
		return 0.0
	if def.sown() and buildings and buildings.field(b.id):
		return _farm_pose(c, b, def, beat, chop, at, yaw)
	if def.pit:
		return _quarry_pose(c, b, def, chop, at, yaw)
	if b.def_id == &"bakery":
		var job := _bakes(c, b)
		return Bakery.pose(b, def, _part_of_tick(), beat) if job >= 0 else 9.0 + beat * 0.5
	if def.market:
		var turn := maxi(_turn_of(c, b.id), 0)
		return MarketWork.pose(_sim, b, turn, _seconds, market != null and market.thief(b, turn))
	if def.bath:
		return BathWork.pose(maxi(_turn_of(c, b.id), 0), _seconds, _dangles())
	if def.tavern:
		return TavernWork.pose(_sim, b, maxi(_turn_of(c, b.id), 0), _seconds)
	if LeatherWork.does(b.def_id):
		# at the brewery two push the same bar
		return LeatherWork.pose(b.def_id, maxi(_turn_of(c, b.id), 0), _progress(b), _seconds + (0.0 if b.def_id in [BreweryModels.BREWERY, SaltModels.WORKS, PotteryModels.WORKS, WineryModels.WINERY, OilMillModels.MILL_HOUSE, SpiceHouseModels.HOUSE, DyeHouseModels.HOUSE, MineModels.MINE, IronModels.WORKS, ForgeModels.FORGE, PowderMillModels.MILL, KitchenWork.KITCHEN] else c.id * 1.7), b.second, b.recipe)
	if _cranks(c, b):
		_cranking[b.id] = at
		return SawWork.pose(_progress(b), AnnexModels.has(def, b), _seconds)
	match def.work_poses[spot]:
		"split":
			return 3.0 + chop
		"saw":
			return 5.0 + beat
		"saw_other":
			return 7.0 + beat
		"hoe", "mine":
			return 13.0 + beat
		"bench":
			return 9.0 + beat
	return 0.0


func _number_workers() -> void:
	_stations_old = false
	_station.clear()
	_bakers.clear()
	_crafts.clear()
	_stores.clear()
	_dock_stores.clear()
	_sawmills.clear()
	_coop_ids.clear()
	_pasture_ids.clear()
	_pit_ids.clear()
	_huts.clear()
	_fisheries.clear()
	_moorings.clear()
	_net_houses.clear()
	_lodges.clear()
	_gatherers.clear()
	for house: Building in _sim.buildings.buildings.values():
		if (_sim.building_defs[house.def_id] as BuildingDef).harvest == &"fish":
			_moorings.append(house.id)
		if (_sim.building_defs[house.def_id] as BuildingDef).pit:
			_pit_ids.append(house.id)
		if house.def_id == &"net_house":
			_net_houses.append(house.id)
		elif house.def_id == &"hunter_lodge":
			_lodges.append(house.id)
		elif house.def_id == &"gatherer_hut":
			_gatherers.append(house.id)
		elif house.def_id == CoopModels.COOP:
			_coop_ids.append(house.id)
			_crafts[house.id] = []
		elif house.def_id in [PastureModels.PASTURE, StyModels.PEN, CowModels.PASTURE, StudModels.STUD]:
			_pasture_ids.append(house.id)
		elif house.def_id == SawmillModels.MILL:
			_sawmills.append(house.id)
		elif house.def_id == HutModels.HUT:
			_huts[house.id] = []
		elif house.def_id == FisherModels.HUT:
			_huts[house.id] = []
			_fisheries.append(house.id)
		elif house.def_id == DockModels.STORE:
			_dock_stores.append(house.id)
		elif house.def_id == StoreWings.STORE:
			_stores.append(house.id)
			_crafts[house.id] = []
		elif LeatherWork.does(house.def_id) or house.def_id == GranaryModels.GRANARY:
			_crafts[house.id] = []
	var count: Dictionary[int, int] = {}
	# in the order of RoutineSystem.rank_of
	var ids := _sim.population.citizens.keys()
	ids.sort()
	for id: int in ids:
		var place := _sim.population.citizens[id].workplace_id
		if place:
			_station[id] = count.get(place, 0)
			var b: Building = _sim.buildings.buildings.get(place)
			if b and b.def_id == &"bakery":
				if not _bakers.has(place):
					_bakers[place] = []
				_bakers[place].append(id)
			if _huts.has(place):
				_huts[place].append(id)
			if _crafts.has(place):
				_crafts[place].append(id)
			count[place] = _station[id] + 1


## How far the figure is behind its place. A jump of the place (into a building, to another station) is
## walked at a steady pace; a very long one (nobody looked for a while) is not.
func _follow(id: int, place: Vector3, ticks: float) -> Vector3:
	var behind: Vector3 = _behind.get(id, Vector3.ZERO)
	if _places.has(id):
		var jump := _places[id] - place
		if jump.length() > ticks * 2.0 + 0.3:
			behind += jump
	_places[id] = place
	if behind.length() > 14.0:
		behind = Vector3.ZERO
	behind = behind.move_toward(Vector3.ZERO, ticks * INDOOR_SPEED)
	if behind == Vector3.ZERO:
		_behind.erase(id)
	else:
		_behind[id] = behind
	return behind


## Where everybody stands who is seen at work.
func places() -> Array[Vector3]:
	return _places.values()


static func _aside(c: Citizen) -> Vector2:
	return Vector2((c.appearance_seed & 15) / 15.0 - 0.5, ((c.appearance_seed >> 4) & 15) / 15.0 - 0.5) * 0.5


## Where the person is (x, y, z in metres) and looks to (w, radians).
func position_of(c: Citizen, time: float) -> Vector4:
	var size := _sim.region.size
	# each keeps a little to their own side, so people do not walk inside each other
	var aside := _aside(c)
	if c.walk == null:
		var at := Walk.centre(c.cell, size)
		var look := (c.appearance_seed % 628) / 100.0
		var work: Building = _sim.buildings.buildings.get(c.building_id)
		if c.act == Citizen.Act.CHOP or c.act == Citizen.Act.FOREST:
			var cut := _cut_of(c, time)
			if cut:
				return felling.work_place(cut, _station.get(c.id, 0) if c.act == Citizen.Act.CHOP else 0, time)[0]
		if c.act == Citizen.Act.DIG and _sim.moats.jobs.has(c.id) and not _sim.moats.jobs[c.id].cells.is_empty():
			var j := _sim.moats.jobs[c.id]
			if j.kind == MoatSystem.Kind.DIG:
				at += aside
				return Vector4(at.x, _ground(at), at.y, c.id * 1.7 + j.layer * 1.3)
			var to := Walk.centre(j.cells[0], size) - at
			if j.kind != MoatSystem.Kind.FILL and to.length() > 0.5:
				at = at + to - to.normalized() * 0.95  # as far as the hammer reaches
			return Vector4(at.x, _ground(at), at.y, atan2(to.x, to.y))
		if c.act == Citizen.Act.FOREST and _sim.forestry.jobs.has(c.id):
			# before the hole, with the water still to come
			var root := FellingView.tree_at(_sim.region, _sim.forestry.jobs[c.id].cell).origin
			var from := (at - Vector2(root.x, root.z)).normalized() * 0.7
			at = Vector2(root.x, root.z) + from
			return Vector4(at.x, _ground(at), at.y, atan2(-from.x, -from.y))
		if c.act == Citizen.Act.CHOP and work and work.target >= 0:
			var to_tree := Walk.centre(work.target, size) - at
			return Vector4(at.x, _ground(at), at.y, atan2(to_tree.x, to_tree.y))
		if _sim.park.seat_of(c) >= 0:
			var seat := ForestryView.bench_at(_sim.region, c.cell, _sim.park.benches[c.cell]) * Transform3D(Basis.IDENTITY, Vector3(-0.29 + 0.58 * _sim.park.seat_of(c), 0, 0.16))
			return Vector4(seat.origin.x, seat.origin.y, seat.origin.z, atan2(seat.basis.z.x, seat.basis.z.z))
		if c.act == Citizen.Act.WARM:
			# close to the fire, looking into it
			var fire := Walk.centre(_sim.routine.campfire, size)
			var away := (at - fire).normalized() * 1.12
			return Vector4(fire.x + away.x, _ground(at), fire.y + away.y, atan2(-away.x, -away.y))
		if c.act == Citizen.Act.TEND and _sim.gardens.cells.has(c.cell):
			# on the path, towards one bed or the other
			var garden := GardenPlot.place(_sim.gardens, _sim.gardens.plots[_sim.gardens.cells[c.cell]])
			var spot := garden * GardenPlot.STAND
			@warning_ignore("integer_division")
			var bed := garden.basis.x * (1.0 if (_sim.tick / 16 + c.id) % 2 else -1.0)
			return Vector4(spot.x, spot.y + 0.03, spot.z, atan2(bed.x, bed.z))
		if c.act == Citizen.Act.GATHER and c.basket_good == Shepherding.DUNG and c.basket == Shepherding.SPREADS:
			# a few steps into the field
			var field := _sim.shepherding.field_at(c.cell)
			if field:
				var into := field.middle() - at
				at += into.normalized() * minf(2.4, into.length())
				return Vector4(at.x, _ground(at), at.y, atan2(into.x, into.y))
		if c.act == Citizen.Act.WATCH:
			look = _look_from(c, at)
		elif c.act == Citizen.Act.FISH:
			var spot := _shore_place(c)
			if spot != Vector4i.ZERO:
				look = atan2(spot.z, spot.w)
		return Vector4(at.x + aside.x, _ground(at), at.y + aside.y, look)
	var p := c.walk.progress(time)
	# two points a step apart: rounds the corners and gives the direction
	var cells := c.walk.cells
	var last := cells.size() - 1
	var back := c.walk.point(maxf(p - 0.45, 0.0), size)
	var front := c.walk.point(minf(p + 0.45, last), size)
	var pos := (back + front) * 0.5
	var dir := front - back
	var road := roads.surface(pos + aside) if roads else -INF
	var y := road
	if road == -INF:
		var i := clampi(floori(p), 0, last)
		var next := cells[mini(i + 1, last)]
		var y0 := _ground(Walk.centre(cells[i], size))
		var y1 := _ground(Walk.centre(next, size))
		y = lerpf(y0, y1, smoothstep(0.3, 0.7, p - i))
		if absf(y1 - y0) > 0.1 and _sim.buildings.decks.has(next) and _sim.buildings.decks.has(cells[i]):
			# on the steps between a deck and its landing stage, not through them
			y = lerpf(y0, y1, clampf((p - i - (0.42 if y1 < y0 else 0.0)) / 0.58, 0.0, 1.0))
	return Vector4(pos.x + aside.x, y, pos.y + aside.y, atan2(dir.x, dir.y))


## At the harbour people look at the ship, or out to the sea.
func _look_from(c: Citizen, at: Vector2) -> float:
	var yard: Building = _sim.buildings.buildings.get(c.building_id)
	if yard and yard.def_id == Garrison.KEEP:
		var parade := _sim.garrison.relief.middle()
		return atan2(parade.x - at.x, parade.y - at.y)
	if yard and _guard_house(yard.id):
		var box := BuildingModels.within(yard, Transform3D(Basis.IDENTITY, WatchHouseModels.BOX)).origin
		return atan2(box.x - at.x, box.z - at.y)
	if yard and (_sim.building_defs[yard.def_id] as BuildingDef).slip:
		var there := ShoreFace.at(yard, 0.0, ShoreFace.stocks(yard, _sim.fleet.def_of(yard.order.kind)) if yard.order else ShoreFace.yard(yard).stocks)
		for boat: Boat in _sim.fleet.boats.values():
			if boat.yard == yard.id and boat.phase <= Boat.Phase.REST:
				var pose := boat.pose(_sim.tick)
				there = Vector2(pose.x, pose.y)
		return atan2(there.x - at.x, there.y - at.y) + (c.id % 7 - 3) * 0.06
	var h := _sim.harbour
	if _prize_near(c):
		var prize := _sim.gunnery.prize.arriving().pose(_sim.tick)
		return atan2(prize.x - at.x, prize.y - at.y) + (c.id % 7 - 3) * 0.05
	if h.sight() and not _at_low_edge(c):
		var ship := h.ship.pose(_sim.tick)
		return atan2(ship.x - at.x, ship.y - at.y) + (c.id % 7 - 3) * 0.08
	var out: Vector2i = h.layout.views.get(c.cell, Vector2i.DOWN)
	return atan2(out.x, out.y)


## The captured raven comes in, or has just come.
func _prize_near(c: Citizen) -> bool:
	var boat := _sim.gunnery.prize.arriving()
	return boat != null and c.building_id == 0 and c.cell in _sim.gunnery.prize.stands() and boat.pose(_sim.tick).y < _sim.region.size + 60


func _at_low_edge(c: Citizen) -> bool:
	return _sim.harbour.layout.views.has(c.cell) and RoadSystem.is_low(_sim.roads.kinds[c.cell])


func _battery(id: int) -> bool:
	var b: Building = _sim.buildings.buildings.get(id)
	return b != null and (_sim.building_defs[b.def_id] as BuildingDef).battery


func _guard_house(id: int) -> bool:
	var b: Building = _sim.buildings.buildings.get(id)
	return b != null and (_sim.building_defs[b.def_id] as BuildingDef).watch


## Children grow a little every day; grown-ups differ slightly in height.
func size_of(c: Citizen, time: float) -> float:
	if c.stage == Citizen.Stage.CHILD:
		var age := (time - c.birth_tick) / GameCalendar.MINUTES_PER_DAY / _sim.balance.childhood_days
		return lerpf(BABY_SIZE, GROWN_CHILD_SIZE, clampf(age, 0.0, 1.0))
	return 0.95 + ((c.appearance_seed >> 8) & 15) / 150.0


## What somebody wears: the clothes of their trade, but not at home.
func outfit_of(c: Citizen, inside: Indoors) -> StringName:
	if c.stage == Citizen.Stage.CHILD:
		return PersonMeshes.CHILD
	var work: Building = _sim.buildings.buildings.get(c.workplace_id) if c.workplace_id else null
	if work and inside != Indoors.BED and inside != Indoors.TABLE and work.def_id in PersonMeshes.TRADES:
		return PersonMeshes.SERGEANT if work.def_id == WatchHouseModels.HOUSE and _sim.watch.is_sergeant(c) else work.def_id
	if c.stage == Citizen.Stage.ELDER:
		return PersonMeshes.ELDER
	return PersonMeshes.PLAIN if hash(c.appearance_seed) % 5 < 3 else PersonMeshes.PLAIN_LIGHT


## What stays the same about somebody's looks until they change clothes or grow up.
class Look:
	extends RefCounted
	var stage := -1
	var workplace := -1
	var at_home := false
	var lamps := false
	var leads := false
	var robe := false
	## 1 = fells a tree for the player, 2 = plants one, 3 = digs a moat.
	var woods := 0
	var outfit := &""
	var number := 0
	var hair := 0
	var beard := 0
	var width := Vector3.ONE
	var colours := Color()


func _look(c: Citizen, inside: Indoors) -> Look:
	# the feast is no place for working clothes
	var at_home := inside == Indoors.BED or inside == Indoors.TABLE or inside >= Indoors.BENCH or c.act == Citizen.Act.FEAST or c.act == Citizen.Act.TAVERN or c.act == Citizen.Act.BATH or garrison != null and garrison.undressed(c)
	if at_home and inside == Indoors.NO:
		inside = Indoors.TABLE
	var lamps := c.act == Citizen.Act.LAMPS
	var woods := 0
	if c.act == Citizen.Act.FOREST and _sim.forestry.jobs.has(c.id):
		woods = 1 if _sim.forestry.jobs[c.id].kind == Forestry.Kind.FELL else 2
	elif c.act == Citizen.Act.DIG:
		woods = 3
	elif c.act == Citizen.Act.ENGINE and _sim.garrison.rank_of(c) != 6:
		woods = 4
	elif _sim.garrison.has(c):
		woods = 5 + _sim.garrison.rank_of(c)
	var leads := not _sim.watch.houses().is_empty() and _sim.watch.is_sergeant(c)
	var l: Look = _looks.get(c.id)
	if l and l.stage == c.stage and l.workplace == c.workplace_id and l.at_home == at_home and l.lamps == lamps and l.leads == leads and l.robe == (c.act == Citizen.Act.BATH) and l.woods == woods:
		return l
	l = Look.new()
	l.stage = c.stage
	l.workplace = c.workplace_id
	l.at_home = at_home
	l.lamps = lamps
	l.leads = leads
	l.robe = c.act == Citizen.Act.BATH
	l.woods = woods
	l.outfit = &"woodcutter" if woods == 1 else &"garden" if woods == 2 else PersonMeshes.DIGGER if woods == 3 else PersonMeshes.ENGINEER if woods == 4 else GarrisonView.OUTFITS[woods - 5] if woods >= 5 and not at_home and (c.stage == Citizen.Stage.ADULT or woods == 12) else PersonMeshes.LAMPLIGHTER if lamps else PersonMeshes.ROBE if l.robe else outfit_of(c, inside)
	l.number = PersonMeshes.OUTFITS.find(l.outfit) * 2 + (1 if c.female else 0)
	l.hair = hair_of(c, l.outfit)
	l.colours = look_of(c, 0.0)
	if c.stage != Citizen.Stage.CHILD:
		var h := hash(c.appearance_seed) >> 4
		# slim, broad or with a belly
		l.width = Vector3(0.94 + (h & 7) * 0.022, 1.0, 0.94 + ((h >> 3) & 7) * 0.025)
		if not c.female:
			l.beard = PersonMeshes.BEARDS.find(&"big_moustache") if l.outfit == PersonMeshes.SERGEANT else PersonMeshes.BEARDS.find(&"beard") if l.outfit in [PersonMeshes.CASTLE_SERGEANT, PersonMeshes.VETERAN] else (h >> 6) % 3 if c.stage != Citizen.Stage.ELDER else mini((h >> 6) % 3, 1)
	_looks[c.id] = l
	return l


func _show_person(c: Citizen, at: Transform3D, pose: float, inside: Indoors) -> void:
	if Bakery.lent and not _near_all and absf(_eye.y - at.origin.y - 1.0) < 1.2 and Vector2(_eye.x - at.origin.x, _eye.z - at.origin.z).length() < 0.75:
		return  # whoever comes in walks through the picture
	shown += 1
	heads[c.id] = at.origin + at.basis.y * (1.75 if pose != 23.0 else 1.5)
	if ears:
		ears.hear(c.id, pose, at.origin)
	var l := _look(c, inside)
	var data := l.colours
	data.a = pose
	if l.stage != Citizen.Stage.CHILD and not _sim.shoes.wears(c):
		data.g += 64.0
	if _sim.powder.is_sooty(c):
		data.g += 128.0
		if inside != Indoors.BED:
			_smoulders(c, at)
	if l.stage == Citizen.Stage.CHILD:
		# the smaller, the bigger the head
		data.b += 8 * roundi(remap(at.basis.y.length(), BABY_SIZE, GROWN_CHILD_SIZE, 13.0, 3.0))
	else:
		at.basis = at.basis.scaled_local(l.width)
	var wear := _winter_wear(c, l, inside, pose) if _winter else _rain_wear(c, l, inside) if _rainy else NOTHING
	if not _near_all and at.origin.distance_squared_to(_eye) > DETAIL_DISTANCE * DETAIL_DISTANCE:
		_put(Piece.FAR + l.number, at, data)
		if not wear.is_empty():
			_put(Piece.WINTER_FAR + wear[0], at, Color(8.0 if _sim.coats.in_blue(c) else data.r, data.g, data.b, data.a))
		return
	_put(Piece.BODY + l.number, at, data)
	var under := false
	var blue := data
	blue.r = 8.0 if _sim.coats.in_blue(c) else data.r
	for piece: int in wear:
		_put(Piece.WINTER + piece, at, blue if piece < 4 else data)
		under = under or (piece >= HATS and piece < HATS + 3)
	# a bun would stick out of the hood
	_put(Piece.HAIR + (PersonMeshes.HAIR_M.size() - 1 if RAIN_HOOD in wear else hair_under(c) if under else l.hair), at, data)
	if l.beard:
		_put(Piece.BEARD + l.beard, at, data)
	var tool := _tool_of(c, l.outfit, pose)
	if c.act == Citizen.Act.SOLDIER and pose >= 1.0 and pose < 3.0 and c.walk == null and _sim.garrison.posts.has(c.id) and _sim.garrison.posts[c.id].does == Garrison.Does.TORCH:
		tool = &"lamp_pole"
	if tool == &"mug" and c.act == Citizen.Act.TAVERN and _sim.tavern.treated.get(c.id, &"") == TavernLife.MULLED:
		tool = &"mug_red"
	if tool != &"":
		_put(Piece.TOOL + PersonMeshes.TOOLS.find(tool), at, data)
	if _winter and inside == Indoors.NO and c.act != Citizen.Act.BATH and (wear.is_empty() or wear[0] == OLD_CLOAK):
		_put(Piece.TOOL + PersonMeshes.TOOLS.find(&"scarf" if c.id % 2 else &"scarf_green"), at, data)


## Outside, or at work in a yard or a shed.
func _in_open(c: Citizen, inside: Indoors) -> bool:
	if inside == Indoors.NO:
		# whoever goes to the hot spring in a robe has made up their mind
		return c.act != Citizen.Act.BATH and not (_sim.tavern.indoors() and _sim.tavern.is_here(c))
	if inside != Indoors.WORK:
		return false
	var b: Building = _sim.buildings.buildings.get(c.building_id)
	var def: BuildingDef = _sim.building_defs.get(b.def_id) if b else null
	return def != null and not def.work_spots.is_empty() and (_crafts.has(b.id) or def.spot_in_open(mini(_station.get(c.id, 0), def.work_spots.size() - 1)))


## In the rain: a cape of waxed cloth, with the hood up unless the trade has a hat.
func _rain_wear(c: Citizen, l: Look, inside: Indoors) -> Array[int]:
	if inside != Indoors.YARD and not _in_open(c, inside) or _crafts.has(c.building_id) and inside == Indoors.WORK:
		return NOTHING
	if l.outfit in [WatchHouseModels.HOUSE, PersonMeshes.SERGEANT, PersonMeshes.SOLDIER, PersonMeshes.CASTLE_SERGEANT, PersonMeshes.ARCHER, PersonMeshes.GUNNER, PersonMeshes.VETERAN]:
		return [PersonMeshes.OVER + PersonMeshes.OUTFITS.find(l.outfit)]
	return CAPE_ONLY if PersonMeshes.has_hat(l.outfit) else HOODED


## What somebody has on over the clothes in winter, as numbers of PersonMeshes.winter_piece: first the coat.
func _winter_wear(c: Citizen, l: Look, inside: Indoors, pose: float) -> Array[int]:
	if not _in_open(c, inside):
		return NOTHING
	var kid := c.stage == Citizen.Stage.CHILD
	if not kid and not _sim.coats.wears(c):
		return ONLY_CLOAK if _sim.coats.old_cloaks() else NOTHING
	if pose >= TailorWork.PUT_ON and pose < TailorWork.PUT_ON + COAT_ON:
		return NOTHING
	var out: Array[int] = [(2 if kid else 0) + (1 if c.female and l.outfit != &"hunter_lodge" else 0)]
	if kid:
		out.append(HATS + (1 if c.female else 0))
		return out
	if c.stage == Citizen.Stage.ELDER:
		out.append(SHAWL)
	elif PersonMeshes.goes_over(l.outfit):
		out.append(PersonMeshes.OVER + PersonMeshes.OUTFITS.find(l.outfit))
	if not PersonMeshes.has_hat(l.outfit):
		out.append(HATS + absi(hash(c.appearance_seed) >> 9) % 3)
	return out


## The hair of somebody with a hat on.
static func hair_under(c: Citizen) -> int:
	var men := PersonMeshes.HAIR_M.size()
	return men + PersonMeshes.HAIR_F.size() - 1 if c.female else men - 1


func _put(key: int, at: Transform3D, look: Color) -> void:
	if not _pieces.has(key):
		_pieces[key] = _multimesh(_piece(key), _people_material, true)
		_piece_nodes[key] = get_child(get_child_count() - 1)
	var mm := _pieces[key]
	var n: int = _piece_counts.get(key, 0)
	_grow(mm, n + 1)
	mm.set_instance_transform(n, at)
	mm.set_instance_custom_data(n, look)
	_piece_counts[key] = n + 1
	if _tape:
		_tape.pieces.append(key)
		_tape.places.append(at)
		_tape.looks.append(look)


static func _piece(key: int) -> ArrayMesh:
	@warning_ignore("integer_division")
	var kind := key / KIND * KIND
	var i := key % KIND
	match kind:
		Piece.HAIR:
			return PersonMeshes.hair(hair_styles()[i])
		Piece.BEARD:
			return PersonMeshes.beard(PersonMeshes.BEARDS[i])
		Piece.TOOL:
			return PersonMeshes.tool(PersonMeshes.TOOLS[i])
		Piece.WINTER, Piece.WINTER_FAR:
			return PersonMeshes.winter_piece(i, false, kind == Piece.WINTER)
	@warning_ignore("integer_division")
	var outfit := PersonMeshes.OUTFITS[i / 2]
	return PersonMeshes.body(outfit, i % 2 == 1) if kind == Piece.BODY else PersonMeshes.whole(outfit, i % 2 == 1)


## Every hairstyle: of men, of women, of girls.
static func hair_styles() -> Array[StringName]:
	return PersonMeshes.HAIR_M + PersonMeshes.HAIR_F + ([PersonMeshes.HAIR_GIRL] as Array[StringName])


## Number of somebody's hairstyle in hair_styles().
static func hair_of(c: Citizen, outfit: StringName) -> int:
	var men := PersonMeshes.HAIR_M.size()
	var h := hash(c.appearance_seed) >> 14
	if PersonMeshes.has_hat(outfit):
		return men + PersonMeshes.HAIR_F.size() - 1 if c.female and not PersonMeshes.hooded(outfit) else men - 1
	if c.stage == Citizen.Stage.CHILD:
		return men + PersonMeshes.HAIR_F.size() if c.female else h % 3
	if c.female:
		return men + (h % 4 if c.stage != Citizen.Stage.ELDER else 0)
	# some are bald, of the old ones half
	return 3 if h % (2 if c.stage == Citizen.Stage.ELDER else 9) == 1 else (h >> 4) % 3


static func _tool_of(c: Citizen, outfit: StringName, pose: float) -> StringName:
	if c.act == Citizen.Act.SOLDIER:
		return GarrisonView.tool_of(outfit, pose)
	if outfit == KitchenWork.KITCHEN and c.act == Citizen.Act.WORK:
		return KitchenWork.tool_of(pose)
	if pose >= BatteryView.HAT:
		return BatteryView.tool_of(pose)
	if pose >= PowderWork.TIPTOE:
		return &""
	if pose >= WatchView.ATTENTION:
		return WatchView.tool_of(pose)
	if pose >= OilWork.POUR:
		return &""
	if pose >= BRUSHING:
		return &"horse_brush"
	if outfit == BathModels.HOUSE:
		return &"pail_pour" if pose >= BathWork.POUR and pose < BathWork.POUR + 2.0 else &"mop" if pose >= HarbourWork.MOP else &""
	if outfit == StudModels.STUD and floori(pose) == ForgeWork.SHOE:
		return &"cobbler_hammer"
	if pose >= PotteryWork.TREAD:
		return &""
	if c.act == Citizen.Act.LEAD:
		return &""  # the rope is in the hand
	if outfit == ForgeModels.FORGE and c.act == Citizen.Act.WORK:
		return ForgeWork.tool_of(pose)
	if outfit == IronModels.WORKS and c.act == Citizen.Act.WORK:
		if pose >= IronWork.LADLE and pose < IronWork.LADLE + 2.0:
			return &"iron_ladle"
		if pose >= IronWork.DIG and pose < IronWork.DIG + 2.0:
			return &"spade"
	if outfit == PowderMillModels.MILL and c.act == Citizen.Act.WORK:
		if pose >= PowderWork.RAKE and pose < PowderWork.RAKE + 2.0:
			return &"salt_rake"
		if pose >= PowderWork.DIG and pose < PowderWork.DIG + 2.0:
			return &"spade"
	if outfit == TarModels.YARD and c.act == Citizen.Act.WORK:
		if pose >= TarWork.RAKE:
			return &"salt_rake"
		if pose >= TarWork.DIG and pose < TarWork.DIG + 2.0:
			return &"spade"
		if pose >= TarWork.LADLE and pose < TarWork.LADLE + 2.0:
			return &"ladle"
	if (outfit == PotteryModels.WORKS or c.act == Citizen.Act.DIG) and pose >= PotteryWork.DIG and pose < PotteryWork.DIG + 2.0:
		return &"spade"
	if outfit == SaltModels.WORKS and c.act == Citizen.Act.WORK:
		if pose >= SaltWork.CRANK:
			return &""
		if pose >= SaltWork.RAKE and pose < SaltWork.RAKE + 2.0:
			return &"salt_rake"
		if pose >= SaltWork.SKIM and pose < SaltWork.SKIM + 2.0:
			return &"skimmer"
	if pose >= TruffleWork.LEASH:
		return &"arm_truffles" if c.basket > 1 else &"arm_basket"
	if c.act == Citizen.Act.FEAST and pose < 30.0:
		return &""  # all tools stay at home
	if c.act == Citizen.Act.SHOP:
		return &"arm_basket" if c.errand_n == 0 else &""
	if pose >= MarketWork.LAY or outfit == &"harbour_office":
		return &""
	if pose >= HarbourWork.LIGHT:
		return &"mop" if pose >= HarbourWork.MOP else &"lamp_pole"
	if pose >= InnWork.PONDER:
		return &"mug" if InnWork.lifts(pose) else &""
	if pose >= TavernWork.FIDDLE:
		return &"fiddle" if pose < TavernWork.STORY else &"mug" if TavernWork.lifts(pose) else &""
	if pose >= BreweryWork.ROLL:
		if c.act == Citizen.Act.FEAST:
			return &"mug"
		return &"ladle" if pose >= BreweryWork.TASTE and pose < BreweryWork.WALK else &""
	if pose >= PUSHING:
		return &"shears" if pose >= PRUNING and pose < ON_LADDER else &""
	if pose >= ANVIL:
		return &"smith_hammer"
	if pose >= GranaryWork.SHOVEL and pose < GranaryWork.LAST:
		return &"" if pose >= GranaryWork.PULL else &"pitchfork" if outfit in [PastureModels.PASTURE, StyModels.PEN, CowModels.PASTURE, StudModels.STUD] else &"grain_shovel"
	if outfit == ApiaryModels.APIARY and floori(pose) == ApiaryWork.BUSY:
		return &"smoker"
	if outfit in [DairyModels.DAIRY, ApiaryModels.APIARY] and pose >= 140.0 and pose < 142.0:
		return &"pail_pour"
	if outfit == StyModels.PEN and pose >= 138.0:
		return &"pail_pour" if pose >= 140.0 and pose < 142.0 else &""
	if outfit == PastureModels.PASTURE and pose >= 138.0 and pose < 140.0:
		return &"shears"
	if pose >= 138.34 and pose < 140.0:
		return &""  # the trowel lies beside
	if pose >= 138.0:
		return ([&"trowel", &"watering_can", &"", &""] as Array[StringName])[clampi(floori((pose - 138.0) / 2.0), 0, 3)]
	if pose >= TailorWork.SEW:
		return &"shears" if pose >= TailorWork.CUT and pose < Idling.BLOW else &""
	if pose >= LeatherWork.SCRAPE:
		return &"scraper" if pose < LeatherWork.HAMMER else &"cobbler_hammer" if pose < LeatherWork.THREAD else &"paddle" if pose >= LeatherWork.STIR else &""
	if pose >= 80.0:
		pose = 0.0  # a gesture while standing
	if (pose >= 3.0 and pose < 5.0) or (pose >= 24.0 and pose < 26.0):
		return &"axe"
	if pose >= 5.0 and pose < 7.0:
		return &"saw"
	if pose >= 13.0 and pose < 15.0:
		return &"hoe"
	if pose >= 30.0:
		return [&"scythe", &"seed_bag", &"pickaxe", &"crowbar", &"chisel",
			&"mallet", &"caulking", &"brush", &"adze", &"", &"sledge", &"pole", &"", &"bow", &"bow_arrow" if fposmod(pose, 2.0) < 0.995 else &"bow", &"",
			&"bow_arrow" if fposmod(pose, 2.0) < 0.995 else &"bow", &"", &"", &"", &"", &"fiddle", &"flute", &"mug", &"drum"][clampi(floori((pose - 30.0) / 2.0), 0, 24)]
	match outfit:
		PersonMeshes.LAMPLIGHTER:
			return &"lamp_pole"
		&"woodcutter":
			return &"axe_back"
		&"hunter_lodge":
			return &"bow" if c.act == Citizen.Act.TRACK or c.act == Citizen.Act.GAME else &""
		&"gatherer_hut":
			return &"arm_basket" if c.act == Citizen.Act.PICK and c.basket == 0 and c.walk else &""
		&"storehouse":
			return &"frame"
		&"coop":
			return &"arm_basket" if pose >= 9.0 and pose < 11.0 else &""
		PastureModels.PASTURE:
			return &"crook" if pose < 3.0 or pose >= 17.0 and pose < 19.0 and c.act == Citizen.Act.WORK else &""
		CowModels.PASTURE:
			return &"stool" if pose < 3.0 and c.basket == 0 else &""
		StyModels.PEN:
			if c.basket and c.basket_good == Truffles.LEASH:
				return &""
			if c.basket and c.basket_good == PigKeeping.SCRAPS:
				return &"pail_full" if c.basket > PigKeeping.FULL else &"pail"
			return &"stick" if pose < 3.0 and c.basket == 0 else &""
		&"net_house":
			return &"net" if pose >= 1.0 and pose < 3.0 and c.act == Citizen.Act.CREW and c.id % 2 == 0 else &""
		&"fisher_hut":
			return &"net" if pose >= 1.0 and pose < 3.0 and c.id % 2 == 0 else &""
		PersonMeshes.ELDER:
			return &"stick" if pose < 3.0 else &""
	return &""


## The data for citizen.gdshader: colours of clothes, skin and hair picked once from the person's seed.
static func look_of(c: Citizen, pose: float) -> Color:
	var s := c.appearance_seed
	var old := c.stage == Citizen.Stage.ELDER
	var hair := 5 if old else (s >> 12) % 5
	return Color((s >> 16) % 8, (s >> 20) % 6 + 16 * ((s >> 24) % 4), hair + (128 if old else 0), pose)


func _ground(at: Vector2) -> float:
	var x := floori(at.x)
	var z := floori(at.y)
	if not _levels_hold or not _sim.region.in_bounds(x, z):
		return _find_ground(at)
	var cell := z * _sim.region.size + x
	var y := _levels[cell]
	if is_nan(y):
		y = _find_ground(at)
		_levels[cell] = y
	return y


## The heights of the ground are kept for a few seconds, as long as nothing is built.
func _hold_levels() -> void:
	_levels_hold = true
	var now := Vector2i(_sim.buildings.version, _sim.roads.version)
	if _levels.is_empty() or now != _levels_of or _frame % LEVELS_FRAMES == 0:
		_levels_of = now
		_levels.resize(_sim.region.size * _sim.region.size)
		_levels.fill(NAN)


func _find_ground(at: Vector2) -> float:
	if not _sim.gardens.cells.is_empty() and _sim.region.in_bounds(floori(at.x), floori(at.y)):
		var house: int = _sim.gardens.cells.get(_sim.region.index(floori(at.x), floori(at.y)), 0)
		if house:
			return _sim.gardens.level(_sim.gardens.plots[house]) * RegionMap.HEIGHT_STEP + 0.03
	if not _sim.buildings.decks.is_empty():
		var cell := Vector2i(at.floor())
		var b: Building = _sim.buildings.buildings.get(_sim.buildings.at(cell))
		if b and not b.stage.is_empty():
			# people cross its yard and its deck to the boats
			if b.stage.has(_sim.region.index(cell.x, cell.y)):
				return _sim.region.water_level_m() + FisherModels.STAGE
			return b.base_height * RegionMap.HEIGHT_STEP + BuildingModels.FLOOR_Y + 0.02
	return maxf(_sim.roads.height_m(floori(at.x), floori(at.y)), _sim.region.water_level_m() - 0.1)


func _on_water(pos: Vector3) -> bool:
	var x := floori(pos.x)
	var z := floori(pos.z)
	return _sim.region.in_bounds(x, z) and _sim.paths.is_water(_sim.region.index(x, z))


func _multimesh(mesh: ArrayMesh, material: Material, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	# fixed bounds: not worked out again each time somebody moves
	node.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(_sim.region.size + 4, 70, _sim.region.size + 4))
	add_child(node)
	return mm


## Room for at least n instances. Growing clears a MultiMesh, so what is there already is kept.
func _grow(mm: MultiMesh, n: int) -> void:
	if mm.instance_count >= n:
		return
	var old := mm.buffer
	mm.instance_count = maxi(32, mm.instance_count * 2)
	if not old.is_empty():
		var buffer := mm.buffer
		for i: int in old.size():
			buffer[i] = old[i]
		mm.buffer = buffer


# --- the camp -------------------------------------------------------------------------------------------------

func _update_camp() -> void:
	var tents := _sim.routine.tents
	var state := hash([_sim.routine.campfire, tents, _sim.logistics.camp_is_store(), _sim.routine.fire_burns()])
	if state != _camp_state:
		_camp_state = state
		for child: Node in _camp.get_children():
			child.queue_free()
		_flame = null
		_fire_light = null
		if _sim.routine.fire_burns():
			_build_camp(tents)
	if _flame and _clock and not _clock.paused:
		var t := Time.get_ticks_msec() / 1000.0
		var flicker := 1.0 + 0.12 * sin(t * 9.0) + 0.08 * sin(t * 23.0)
		_flame.scale = Vector3(1.0, flicker, 1.0)
		_fire_light.light_energy = 1.6 * flicker


func _build_camp(tents: Dictionary[int, int]) -> void:
	var fire := Walk.centre(_sim.routine.campfire, _sim.region.size)
	var at := Vector3(fire.x, _ground(fire), fire.y)
	_camp_mesh(CitizenMeshes.campfire(), _wood, at, 0.0)
	if _sim.logistics.camp_is_store():
		var p := fire + Vector2(1.9, -1.2)
		_camp_mesh(CitizenMeshes.camp_store(), _wood, Vector3(p.x, _ground(p), p.y), -0.4)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	_flame = _camp_mesh(CitizenMeshes.flame(), glow, at, 0.0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("#ffb84a")
	_fire_light.omni_range = 9.0
	_fire_light.position = at + Vector3(0.0, 1.2, 0.0)
	_camp.add_child(_fire_light)
	var mesh := CitizenMeshes.tent()
	for family: int in tents:
		if tents[family] == _sim.routine.campfire:
			continue
		var p := Walk.centre(tents[family], _sim.region.size)
		_camp_mesh(mesh, _wood, Vector3(p.x, _ground(p), p.y), atan2(fire.x - p.x, fire.y - p.y))


func _camp_mesh(mesh: ArrayMesh, material: Material, at: Vector3, yaw: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_camp.add_child(node)
	return node
