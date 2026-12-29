class_name HorseKeeping
extends Shepherding
## Horses of the ordinary land on a large pasture with a stable: a stallion, some mares and their foals. A foal grows slowly,
## and before it is grown the groom teaches it three times to go around on a long rope. The best mares stay, the others wait
## for a new home: a second horse in front of a cart (HorseTeams), or a voyage across the sea. Nobody ever makes meat of them.
## A horse that waits is one of the goods in the stores (HORSE), but it lives here until somebody comes for it, and whoever
## fetches it leads it on a rope. How the first ones come, hay and dung: Shepherding.
## Of a FarmHerd.Sheep here: ram = a stallion; thin = it is taught and waits; wool = lessons; last_lamb of a young one = its
## last lesson.

const HORSES := &"horses"
## The good: one trained horse.
const HORSE := &"horse"
const LAND_FOR_ONE := 32
const HORSE_MOST := 8
const HORSE_GROWS := 10 * DAY
const MARE_RESTS := 8 * DAY
const FOAL_GAP := 2 * DAY
const HAY_FOR_HORSES := 6
## So many lessons, one a day, from such a part of growing up.
const LESSONS := 3
const TAUGHT_FROM := 0.7
const HORSE_TICKS: Dictionary[FarmHerd.Chore, int] = {FarmHerd.Chore.WATER: 20, FarmHerd.Chore.HAY: 26, FarmHerd.Chore.MOW: 46, FarmHerd.Chore.TUG: 40,
	FarmHerd.Chore.WATCH: 40, FarmHerd.Chore.RAKE: 18, FarmHerd.Chore.CLOSE: 24, FarmHerd.Chore.BRUSH: 34, FarmHerd.Chore.HOOF: 26, FarmHerd.Chore.LUNGE: 60}
## Brown, dark, light and grey, as in cart.gdshader, and names that suit them. A look is a coat + 4 × which name.
const NAMES: Array[Array] = [["Rudzielec", "Orzeszek", "Szarlotka", "Miedziak"], ["Jagoda", "Kminek", "Burza", "Smołka"],
	["Miodek", "Sianko", "Kluska", "Karmelek"], ["Mgiełka", "Śnieżek", "Chmurka", "Perełka"]]
const LOOKS := 16


func _init(sim: Simulation) -> void:
	super(sim)
	kind = HORSES
	tells = [&"horses_landed", &"horses_left", &"first_horses"]
	awaited = ProductionSystem.Status.NO_HORSES


static func horses(def: BuildingDef) -> bool:
	return def != null and def.harvest == HORSES


static func look_of(building_id: int, horse: int) -> int:
	return (horse * 5 + building_id) % LOOKS


static func coat(look: int) -> int:
	return look % NAMES.size()


static func name_of(look: int) -> String:
	@warning_ignore("integer_division")
	return NAMES[look % NAMES.size()][(look / NAMES.size()) % 4]


@warning_ignore("integer_division")
func most(cells: int) -> int:
	return clampi(cells / LAND_FOR_ONE, LEAST, HORSE_MOST)


func grow_ticks() -> int:
	return HORSE_GROWS


## A new stud keeps few, so that the first foals can already go out into the world.
func herd(b: Building) -> FarmHerd:
	if b.herd == null:
		super(b).limit = LEAST
	return b.herd


func stuffed(_b: Building) -> bool:
	return false


func to_shear(_h: FarmHerd) -> FarmHerd.Sheep:
	return null


func surplus(_h: FarmHerd) -> Array[FarmHerd.Sheep]:
	return []


func _butcher(_b: Building, _h: FarmHerd) -> void:
	pass


func _mown() -> int:
	return HAY_FOR_HORSES


# --- the herd -----------------------------------------------------------------------------------------------

## Those who stay: the oldest stallion and the oldest mares, as many as the player wants to keep.
func stays(h: FarmHerd) -> Array[int]:
	var out: Array[int] = []
	var old := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return not s.thin and h.grown(s, _sim.tick))
	old.sort_custom(func(a: FarmHerd.Sheep, b: FarmHerd.Sheep) -> bool: return a.born < b.born or a.born == b.born and a.id < b.id)
	var stallion := false
	for s: FarmHerd.Sheep in old:
		if s.ram and not stallion:
			stallion = true
			out.append(s.id)
	for s: FarmHerd.Sheep in old:
		if not s.ram and out.size() < h.limit:
			out.append(s.id)
	return out


## Those who are taught now.
func pupils(h: FarmHerd) -> Array[FarmHerd.Sheep]:
	var stay := stays(h)
	var out: Array[FarmHerd.Sheep] = []
	for s: FarmHerd.Sheep in h.sheep:
		if not s.thin and s.id not in stay and _sim.tick - s.born >= roundi(h.grow * TAUGHT_FROM):
			out.append(s)
	return out


func waiting(h: FarmHerd) -> int:
	var n := 0
	for s: FarmHerd.Sheep in h.sheep:
		n += 1 if s.thin else 0
	return n


func _grow(b: Building, h: FarmHerd) -> void:
	var tick := _sim.tick
	var n := h.count(tick)
	h.guests = maxi(h.sheep.size() - h.limit, 0)
	h.dung = mini(h.dung + (n.x + n.y) * 2, DUNG_LOAD)
	if tick >= h.next_lamb and n.y and not hungry(h) and h.sheep.size() < most(b.cells.size()) + SPARE:
		_foal(h)
	for s: FarmHerd.Sheep in pupils(h):
		if s.wool >= LESSONS and h.grown(s, tick):
			s.thin = true
			_sim.stockpile.add(HORSE, 1)
			if not _told.has(&"first_trained"):
				_told[&"first_trained"] = true
				_sim.chronicle.add(&"first_trained", [name_of(look_of(b.id, s.id))])


func _foal(h: FarmHerd) -> void:
	var stay := stays(h)
	for s: FarmHerd.Sheep in h.sheep:
		if s.ram or s.id not in stay or _sim.tick - s.last_lamb < MARE_RESTS:
			continue
		s.last_lamb = _sim.tick
		h.next_lamb = _sim.tick + FOAL_GAP
		h.add(_sim.rng.randi_range(0, 1) == 0, _sim.tick, 0, s.id)
		_once(&"first_foal")
		return


## A stallion, two mares and a foal that is half grown.
func _buy(h: FarmHerd) -> void:
	h.grow = HORSE_GROWS
	var old := _sim.tick - HORSE_GROWS * 2
	h.add(true, old)
	for i: int in 2:
		h.add(false, old).last_lamb = _sim.tick - MARE_RESTS + (2 + i * 4) * DAY
	var foal := h.add(true, _sim.tick - HORSE_GROWS / 2, 0, h.sheep[1].id)
	foal.last_lamb = foal.born
	h.next_lamb = _sim.tick + 2 * DAY
	h.hay = LEAST * HAY_DAYS


func settle(b: Building) -> void:
	super(b)
	b.herd.guests = maxi(b.herd.sheep.size() - b.herd.limit, 0)


func step() -> void:
	super()
	if _sim.tick % EVERY == 0:
		_even()


## As many wait on the pastures as the stores have: some came over the sea, or went another way than through a gate.
func _even() -> void:
	var studs: Array[Building] = []
	var there := 0
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.done and b.herd and b.herd.coming == FarmHerd.Coming.HOME and horses(_sim.building_defs.get(b.def_id)):
			studs.append(b)
			there += waiting(b.herd)
	if studs.is_empty():
		return
	while there < _sim.stockpile.amount(HORSE):
		var few := studs[0]
		for b: Building in studs:
			few = b if b.herd.sheep.size() < few.herd.sheep.size() else few
		few.herd.add(false, _sim.tick - few.herd.grow * 2, LESSONS).thin = true
		there += 1
	while there > _sim.stockpile.amount(HORSE):
		for b: Building in studs:
			if waiting(b.herd):
				_take(b)
				break
		there -= 1


## The one that waits longest goes: its look.
func _take(b: Building) -> int:
	for s: FarmHerd.Sheep in b.herd.sheep:
		if s.thin:
			b.herd.sheep.erase(s)
			return look_of(b.id, s.id)
	return -1


## Somebody at this door takes a horse out of the stores (whose number there is changed by them).
func leaves(cell: int) -> int:
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.herd and horses(_sim.building_defs.get(b.def_id)) and _sim.routine.door_cell(b) == cell:
			var look := _take(b)
			if look >= 0:
				return look
	return absi(hash(Vector2i(cell, _sim.tick))) % LOOKS


## The gate where horses are fetched and brought to, nearest to a cell (-1 = there is no stud).
func gate_near(cell: int) -> int:
	var best := -1
	var least := INF
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done or b.herd == null or b.herd.coming != FarmHerd.Coming.HOME or not horses(_sim.building_defs.get(b.def_id)):
			continue
		var door := _sim.routine.door_cell(b)
		# rather one where a horse waits
		var far := _sim.logistics.metres(cell, door) + (0.0 if waiting(b.herd) else 1000.0)
		if far < least:
			least = far
			best = door
	return best


# --- the groom ----------------------------------------------------------------------------------------------

func _due(b: Building, h: FarmHerd, left: int) -> FarmHerd.Chore:
	var chore := super(b, h, left)
	if h.coming != FarmHerd.Coming.HOME or b.paused or chore in [FarmHerd.Chore.CLOSE, FarmHerd.Chore.HAY, FarmHerd.Chore.WATER]:
		return chore
	if left > 100 and _to_teach(h):
		return FarmHerd.Chore.LUNGE
	if chore != FarmHerd.Chore.WATCH:
		return chore
	match h.watch_slot % 8:
		2, 4:
			return FarmHerd.Chore.BRUSH
		3:
			# one of them has a mind of its own, once a day
			return FarmHerd.Chore.TUG
		5:
			return FarmHerd.Chore.HOOF
	return chore


## The next one for a lesson today (null = none).
func _to_teach(h: FarmHerd) -> FarmHerd.Sheep:
	for s: FarmHerd.Sheep in pupils(h):
		if s.wool < LESSONS and _sim.calendar.day(s.last_lamb) < _sim.calendar.day(_sim.tick):
			return s
	return null


func _target(h: FarmHerd, chore: FarmHerd.Chore) -> int:
	if chore == FarmHerd.Chore.LUNGE:
		return _to_teach(h).id
	if chore in [FarmHerd.Chore.TUG, FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF]:
		var some := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return h.grown(s, _sim.tick))
		@warning_ignore("integer_division")
		return (some[absi(hash(_sim.tick / 180)) % some.size()] as FarmHerd.Sheep).id if some.size() else 0
	return 0


func _ticks(chore: FarmHerd.Chore) -> int:
	return HORSE_TICKS[chore]


func _done(b: Building, h: FarmHerd) -> void:
	match h.chore:
		FarmHerd.Chore.LUNGE:
			var s := h.find(h.target)
			if s:
				s.wool += 1
				s.last_lamb = _sim.tick
			h.target = 0
		FarmHerd.Chore.TUG, FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF:
			@warning_ignore("integer_division")
			h.watch_slot = _sim.tick / 180
			h.target = 0
	super(b, h)
