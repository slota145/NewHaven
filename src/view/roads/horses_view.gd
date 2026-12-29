class_name HorsesView
extends RefCounted
## Horses without their carts: on the way to the forge and back behind their driver, at the post while they are shod, and the
## carts that wait for them at the shed (HorseShoes says who goes where). Also those on the rope of somebody on the way from
## a stud, and the second ones before a cart (HorseTeams). CitizensView asks for the people and draws the rest.

## From the driver to the middle of the horse on a slack rope.
const ROPE := 2.15
## Metres in a tick to its place and home to its cart.
const STEP := 0.55


class Horse:
	extends RefCounted
	var at := Vector2.ZERO
	var yaw := 0.0
	var gone := 0.0
	## How the head is turned and lowered.
	var head := Vector2(0.0, 0.2)
	var place := Transform3D.IDENTITY


var _sim: Simulation
var _view: CitizensView
var _alone: MultiMesh
var _waiting: MultiMesh
var _shown := 0
var _carts := 0
## By HorseShoes.key.
var _horses: Dictionary[int, Horse] = {}
## On somebody's rope, by person (HorseTeams.led).
var _led: Dictionary[int, Horse] = {}
## Which way the second horse of a cart pulls, by driver.
var _pulls: Dictionary[int, float] = {}


func _init(sim: Simulation, view: CitizensView, alone: MultiMesh, waiting: MultiMesh) -> void:
	_sim = sim
	_view = view
	_alone = alone
	_waiting = waiting


func begin() -> void:
	_shown = 0
	_carts = 0
	for who: int in _led.keys():
		if _sim.horse_teams.led.has(who):
			continue
		# at home: it walks to its place by itself
		var h: Vector2i = _sim.horse_shoes.riders.get(who, Vector2i(0, -1))
		if h.y >= 0 and _sim.horse_teams.has(h.x, h.y):
			_horses[HorseShoes.key(h.x, h.y + HorseTeams.SECOND)] = _led[who]
		_led.erase(who)


func finish() -> void:
	_alone.visible_instance_count = _shown
	_waiting.visible_instance_count = _carts


func coat_of(c: Citizen) -> int:
	var h: Vector2i = _sim.horse_shoes.riders.get(c.id, Vector2i(c.workplace_id, 0))
	return HorseShoes.coat(h.x, h.y)


## Where the cart of a horse stands at its shed.
static func stall(shed: Building, horse: int) -> Transform3D:
	@warning_ignore("integer_division")
	return BuildingModels.place(shed) * Transform3D(Basis.IDENTITY, Vector3(-2.2 if horse % 2 == 0 else 2.2, BuildingModels.FLOOR_Y, 0.9 - 3.0 * (horse / 2)))


## Where a horse stands at its shed: in the shafts, or beside those (a second one).
static func stand(shed: Building, horse: int) -> Transform3D:
	if horse < HorseTeams.SECOND:
		return stall(shed, horse) * Transform3D(Basis.IDENTITY, CartMesh.HORSE)
	var at := stall(shed, horse - HorseTeams.SECOND)
	return at * Transform3D(Basis.IDENTITY, CartMesh.HORSE + Vector3(1.3 if horse % 2 == 0 else -1.3, 0, 0.15))


## The second horse of a parked cart.
func second(shed: Building, horse: int, passed: float) -> void:
	var at := stand(shed, horse)
	if away(shed, horse, at, passed):
		return
	var one := Horse.new()
	one.at = Vector2(at.origin.x, at.origin.z)
	one.yaw = atan2(at.basis.z.x, at.basis.z.z)
	one.head = Vector2(0.0, 0.25 + 0.05 * sin(_view._seconds * 0.8 + horse))
	_show(HorseShoes.key(shed.id, horse), one, at.origin.y)


## The second horse before a cart that drives: `at` is the cart, `on` the way ahead as far as this horse is.
func tandem(who: int, h: Vector2i, at: Transform3D, on: Vector2, gone: float, passed: float) -> void:
	var hitch := at * Vector3(0, 0, 3.62)
	var straight := atan2(at.basis.z.x, at.basis.z.z)
	var way := on - Vector2(hitch.x, hitch.z)
	var wish := clampf(angle_difference(straight, atan2(way.x, way.y)), -0.8, 0.8) if way.length() > 0.8 else 0.0
	_pulls[who] = lerpf(_pulls.get(who, 0.0), wish, minf(passed * 0.3 + 0.02, 1.0))
	var yaw := straight + _pulls[who]
	var middle := Vector2(hitch.x, hitch.z) + Vector2(sin(yaw), cos(yaw)) * 1.62
	var one := Horse.new()
	one.at = middle
	one.yaw = yaw
	one.gone = gone + 0.7
	one.head = Vector2(0.0, 0.12 + 0.06 * sin(gone * 2.6))
	_show(HorseShoes.key(h.x, h.y + HorseTeams.SECOND), one, _view._smooth_ground(middle))
	_view._show_load(&"team_harness", one.place)


## A horse behind somebody who leads it (their place).
func lead(who: int, place: Vector4, passed: float) -> void:
	if not _led.has(who):
		var one := Horse.new()
		var back := Vector2(sin(place.w), cos(place.w))
		one.at = Vector2(place.x, place.z) - back * ROPE
		one.yaw = place.w
		_led[who] = one
	var horse := _led[who]
	_pull(horse, Vector2(place.x, place.z), passed)
	_show_as(horse, _view._smooth_ground(horse.at), float(HorseKeeping.coat(_sim.horse_teams.led[who])))


func forget(shed: int, horse: int) -> void:
	_horses.erase(HorseShoes.key(shed, horse))


func show_cart(at: Transform3D) -> void:
	_view._grow(_waiting, _carts + 1)
	_waiting.set_instance_transform(_carts, at)
	_waiting.set_instance_custom_data(_carts, Color(0, 0, 0, 0))
	_carts += 1


func _show(k: int, horse: Horse, y: float, lift := 0.0, left := false) -> void:
	@warning_ignore("integer_division")
	_show_as(horse, y, _sim.horse_shoes.look_at(k / HorseShoes.PLACES, k % HorseShoes.PLACES) + 0.45 * lift + (0.5 if left else 0.0))


func _show_as(horse: Horse, y: float, look: float) -> void:
	horse.place = Transform3D(Basis(Vector3.UP, horse.yaw), Vector3(horse.at.x, y, horse.at.y))
	_view._grow(_alone, _shown + 1)
	_alone.set_instance_transform(_shown, horse.place * Transform3D(Basis.IDENTITY, -CartMesh.HORSE))
	_alone.set_instance_custom_data(_shown, Color(horse.gone, look, horse.head.x, horse.head.y))
	_shown += 1


## The ground under a horse: the yard of a building, or the land.
func _ground(at: Vector2, b: Building) -> float:
	if b and Rect2(b.rect()).grow(-0.1).has_point(at):
		return b.base_height * RegionMap.HEIGHT_STEP + BuildingModels.FLOOR_Y
	return _view._smooth_ground(at)


## Where the driver is and how they move, and the horse on the rope: [place, pose (-1 = as usual)].
func driver(c: Citizen, time: float, passed: float, usual: Vector4) -> Array:
	var v := _sim.horse_shoes.visits[c.id]
	var k := HorseShoes.key(v.shed, v.horse)
	var shed: Building = _sim.buildings.buildings.get(v.shed)
	if shed == null:
		return [usual, -1.0]
	if not _horses.has(k):
		var from := stand(shed, v.horse)
		var one := Horse.new()
		one.at = Vector2(from.origin.x, from.origin.z)
		one.yaw = atan2(from.basis.z.x, from.basis.z.z)
		_horses[k] = one
	var horse := _horses[k]
	var forge: Building = _sim.buildings.buildings.get(v.forge)
	if forge and c.walk == null and c.cell == _sim.routine.door_cell(forge):
		var stand := BuildingModels.within(forge, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(ForgeModels.HORSE.x, BuildingModels.FLOOR_Y, ForgeModels.HORSE.y)))
		var q := clampf((time - v.since) / HorseShoes.WORK, 0.0, 1.0) if v.since >= 0 else 0.0
		var there := _walk_to(horse, stand, passed)
		var lift := ForgeWork.lifted(q) if there and v.since >= 0 else 0.0
		var head := ForgeWork.head(q, v.hat, _view._seconds)
		horse.head = horse.head.lerp(Vector2(-head.x if forge.flip else head.x, head.y) * Vector2(-1, 1), minf(passed * 0.4 + 0.05, 1.0))
		_show(k, horse, stand.origin.y, lift, forge.flip)
		var at := BuildingModels.within(forge, Transform3D(Basis(Vector3.UP, deg_to_rad(ForgeWork.AT_HEAD.z)), Vector3(ForgeWork.AT_HEAD.x, BuildingModels.FLOOR_Y + 0.02, ForgeWork.AT_HEAD.y)))
		return [Vector4(at.origin.x, at.origin.y, at.origin.z, atan2(at.basis.z.x, at.basis.z.z)), TruffleWork.LEASH]
	# pulled along: it stays where it is until the rope is tight
	_pull(horse, Vector2(usual.x, usual.z), passed)
	_show(k, horse, _ground(horse.at, forge if forge else shed))
	return [usual, TruffleWork.LEASH + fposmod(c.walk.progress(time) / CitizensView.STEP_LENGTH, 1.0) * 0.998 if c.walk else TruffleWork.LEASH]


func _pull(horse: Horse, to: Vector2, passed: float) -> void:
	var way := to - horse.at
	var far := way.length()
	if far > ROPE:
		var step := far - ROPE
		horse.at += way / far * step
		horse.gone += minf(step, 1.5)
	if far > 0.3:
		horse.yaw = lerp_angle(horse.yaw, atan2(way.x, way.y), minf(passed * 0.35 + 0.02, 1.0))
	horse.head = horse.head.lerp(Vector2(0.0, 0.12 + 0.06 * sin(horse.gone * 2.6)), minf(passed * 0.3, 1.0))


## Turns and goes to a place of its own (a stand or its cart). True when it is there.
func _walk_to(horse: Horse, stand: Transform3D, passed: float) -> bool:
	var goal := Vector2(stand.origin.x, stand.origin.z)
	var way := goal - horse.at
	var far := way.length()
	if far > 14.0:
		horse.at = goal
	elif far > 0.02:
		var step := minf(passed * STEP, far)
		horse.at += way / far * step
		horse.gone += step
	var along := atan2(way.x, way.y) if far > 0.7 else atan2(stand.basis.z.x, stand.basis.z.z)
	horse.yaw = lerp_angle(horse.yaw, along, minf(passed * 0.3 + 0.02, 1.0))
	return far < 0.1


## The rope from the hand of the driver to the halter.
func rope(c: Citizen, body: Transform3D, pose: float) -> void:
	var v: HorseShoes.Visit = _sim.horse_shoes.visits.get(c.id)
	var horse: Horse = _horses.get(HorseShoes.key(v.shed, v.horse)) if v else _led.get(c.id)
	if horse:
		_view._show_load(&"rope", GranaryWork.between(body * TruffleWork.hand(pose), horse.place * (CartMesh.nose(horse.head) - Vector3(0, 0.12, 0.1))))


## Whether a horse is not at its cart: on a visit, or on its last steps home, which are drawn here.
func away(shed: Building, horse: int, home: Transform3D, passed: float) -> bool:
	var k := HorseShoes.key(shed.id, horse)
	for who: int in _sim.horse_shoes.visits:
		var v := _sim.horse_shoes.visits[who]
		if v.shed == shed.id and v.horse == horse:
			return true
	var one: Horse = _horses.get(k)
	if one == null:
		return false
	if _walk_to(one, home, passed) and absf(angle_difference(one.yaw, atan2(home.basis.z.x, home.basis.z.z))) < 0.05:
		_horses.erase(k)
		return false
	one.head = one.head.lerp(Vector2.ZERO, 0.1)
	_show(k, one, _ground(one.at, shed))
	return true


## The hat on the post of a forge, or in a mouth, and the new shoe.
func post(b: Building, v: HorseShoes.Visit, time: float, _seconds: float) -> void:
	var q := clampf((time - v.since) / HorseShoes.WORK, 0.0, 1.0) if v and v.since >= 0 else 0.0
	var state := ForgeWork.hat_state(1.0 if v and v.shod else q, v != null and v.hat)
	if state == 0:
		_view._show_load(&"straw_hat", BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, 0.12), ForgeModels.POST)))
	elif state == 1:
		var horse: Horse = _horses.get(HorseShoes.key(v.shed, v.horse))
		if horse:
			_view._show_load(&"straw_hat", horse.place * Transform3D(Basis(Vector3.RIGHT, 1.2).scaled(Vector3.ONE * (1.0 - 0.5 * smoothstep(0.66, 0.82, q))), CartMesh.nose(horse.head) + Vector3(0, -0.02, 0.1)))
