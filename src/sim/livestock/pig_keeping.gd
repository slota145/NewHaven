class_name PigKeeping
extends Shepherding
## Pigs in a pen the player draws, the best source of meat: they multiply faster than all others. The keeper fetches a pail
## for them every morning: vegetables, when the settlement has more than it needs, and only peelings otherwise. On
## vegetables the litters are larger and there is more meat; without a pail nobody dies, but no piglets are born. Only
## what goes beyond the wanted herd becomes meat and a hide, in the evening and out of sight.
## In autumn and winter the keeper walks the oldest sow on a leash to where truffles grow (Truffles).
## How they come, how they are led home and the dung for the fields: Shepherding. A sow is an "ewe" here, a boar a "ram".

const PIGS := &"pigs"
const HIDE := &"hide"
## The pail on the keeper's arm (no good). Citizen.basket: 1 = empty, on the way to the store; otherwise FULL + vegetables.
const SCRAPS := &"scraps"
const FULL := 2
const PIG_LAND := 10
const PIG_MOST := 14
const PIG_GROWS := 5 * DAY
## Young ones beyond the wanted herd that may be fattened, at most.
const FATTENED := 10
const SOW_RESTS := 6 * DAY
const LITTER_GAP := DAY
const MEAT_PER_PIG := 20
const MEAT_PER_LEAN_PIG := 12
## One portion of vegetables a day is for so many grown pigs.
const PIGS_PER_PORTION := 3
## With so much meat waiting nobody becomes more of it.
const MEAT_FULL := 90
const FEED_FROM := 7 * 60
const PIG_TICKS: Dictionary[FarmHerd.Chore, int] = {FarmHerd.Chore.WATER: 20, FarmHerd.Chore.FEED: 34, FarmHerd.Chore.WET: 26, FarmHerd.Chore.SCRATCH: 40,
	FarmHerd.Chore.RAKE: 18, FarmHerd.Chore.CLOSE: 24}


func _init(sim: Simulation) -> void:
	super(sim)
	kind = PIGS
	tells = [&"pigs_landed", &"pigs_left", &"first_pigs"]
	awaited = ProductionSystem.Status.NO_PIGS


static func pigs(def: BuildingDef) -> bool:
	return def != null and def.harvest == PIGS


## Pigs there is land for.
@warning_ignore("integer_division")
static func pens(cells: int) -> int:
	return clampi(cells / PIG_LAND, LEAST, PIG_MOST)


func most(cells: int) -> int:
	return pens(cells)


func grow_ticks() -> int:
	return PIG_GROWS


static func meat_full(b: Building) -> bool:
	return b.output.get(MEAT, 0) >= MEAT_FULL


## The rain fills the wallow by itself.
func step() -> void:
	super()
	if _sim.weather.raining() and _sim.tick % EVERY == 0:
		for b: Building in _sim.buildings.buildings.values():
			if b.herd and pigs(_sim.building_defs[b.def_id]):
				b.herd.wet_until = maxi(b.herd.wet_until, _sim.tick + 20 * 60)


func stuffed(b: Building) -> bool:
	return meat_full(b)


## Nobody brought a pail.
func hungry(h: FarmHerd) -> bool:
	return _sim.tick >= h.fed_until and _sim.calendar.minute_of_day(_sim.tick) >= 11 * 60


## Vegetables for one day.
func portions(h: FarmHerd) -> int:
	var n := h.count(_sim.tick)
	return ceili((n.x + n.y + n.z * 0.5) / PIGS_PER_PORTION)


## Vegetables the settlement can spare: it keeps one for everybody.
func spare_vegetables() -> int:
	var sum := 0
	for good: StringName in Crops.KINDS:
		sum += _sim.stockpile.amount(good)
	return maxi(sum - _sim.population.citizens.size(), 0)


# --- the pigs -----------------------------------------------------------------------------------------------

func _grow(_b: Building, h: FarmHerd) -> void:
	var n := h.count(_sim.tick)
	h.dung = mini(h.dung + n.x + n.y, DUNG_LOAD)
	if _sim.tick >= h.next_lamb and n.y and not hungry(h) and h.sheep.size() < h.limit + mini(h.limit, FATTENED):
		_litter(h)


func _litter(h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in h.sheep:
		if s.ram or not h.grown(s, _sim.tick) or _sim.tick - s.last_lamb < SOW_RESTS:
			continue
		s.last_lamb = _sim.tick
		h.next_lamb = _sim.tick + LITTER_GAP
		var many := _sim.rng.randi_range(2, 3) if s.thin else _sim.rng.randi_range(3, 5)
		for i: int in mini(many, h.limit + mini(h.limit, FATTENED) - h.sheep.size()):
			h.add(_sim.rng.randi_range(0, 2) == 0, _sim.tick, 0, s.id)
		_once(&"first_piglets")
		return


func _buy(h: FarmHerd) -> void:
	h.grow = PIG_GROWS
	h.add(true, _sim.tick - PIG_GROWS * 2)
	for i: int in 2:
		h.add(false, _sim.tick - PIG_GROWS * 2)
	h.next_lamb = _sim.tick + 30 * 60
	h.fed_until = _sim.tick + 30 * 60


func _butcher(b: Building, h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in surplus(h):
		if meat_full(b):
			return
		h.sheep.erase(s)
		b.output[MEAT] = b.output.get(MEAT, 0) + _sim.gifts.add(b, MEAT_PER_LEAN_PIG if s.thin else MEAT_PER_PIG)
		b.output[HIDE] = b.output.get(HIDE, 0) + 1


# --- the keeper ---------------------------------------------------------------------------------------------

func next(c: Citizen, b: Building, left: int) -> bool:
	if c.basket and c.basket_good == Truffles.LEASH and _sim.truffles.next(c, b):
		return true
	if c.basket == 0 or c.basket_good != SCRAPS:
		return super(c, b, left)
	var h := herd(b)
	var door := _sim.routine.door_cell(b)
	if c.basket == 1:
		var store := _sim.logistics.store_near(door, Crops.KINDS[0])
		if c.cell != store:
			_sim.routine.stay(c, Citizen.Act.GATHER, store, 1, b.id)
			return true
		c.basket = FULL + _fill(mini(portions(h), spare_vegetables()))
	if c.cell != door:
		_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, b.id)
		return true
	h.pail = c.basket
	_empty_hands(c)
	return super(c, b, left)


## Takes so many vegetables from the store, always of what there is most.
func _fill(wanted: int) -> int:
	for i: int in wanted:
		var best := Crops.KINDS[0]
		for good: StringName in Crops.KINDS:
			if _sim.stockpile.amount(good) > _sim.stockpile.amount(best):
				best = good
		_sim.stockpile.take_all({best: 1} as Dictionary[StringName, int])
	return maxi(wanted, 0)


func _due(b: Building, h: FarmHerd, left: int) -> FarmHerd.Chore:
	if h.coming != FarmHerd.Coming.HOME or b.paused:
		return FarmHerd.Chore.NONE
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var day := _sim.calendar.day(_sim.tick)
	if minute >= CLOSING:
		return FarmHerd.Chore.CLOSE if h.closed_day < day else FarmHerd.Chore.NONE
	if h.pail:
		return FarmHerd.Chore.FEED
	if h.watered_day < day:
		return FarmHerd.Chore.WATER
	if left > 150 and h.dung >= DUNG_LOAD and _field_near(b):
		return FarmHerd.Chore.RAKE
	if left > 90 and minute >= 11 * 60 and _season() < 2 and _sim.tick >= h.wet_until:
		return FarmHerd.Chore.WET
	@warning_ignore("integer_division")
	if h.watch_slot < _sim.tick / 180 and minute >= 9 * 60:
		return FarmHerd.Chore.SCRATCH
	return FarmHerd.Chore.NONE


## Off to the store with an empty pail; when all is done in the pen, to the woods with the best nose (Truffles).
func _errand(c: Citizen, b: Building, h: FarmHerd, left: int) -> bool:
	var day := _sim.calendar.day(_sim.tick)
	if h.coming == FarmHerd.Coming.HOME and not b.paused and h.pail == 0 and h.fed_slot >= day and h.watered_day >= day \
			and _sim.truffles.set_out(c, b, h):
		return true
	if h.coming != FarmHerd.Coming.HOME or b.paused or h.pail or left < 90 or h.fed_slot >= _sim.calendar.day(_sim.tick) \
			or _sim.calendar.minute_of_day(_sim.tick) < FEED_FROM:
		return false
	c.basket = 1
	c.basket_good = SCRAPS
	_sim.routine.stay(c, Citizen.Act.GATHER, _sim.logistics.store_near(_sim.routine.door_cell(b), Crops.KINDS[0]), 1, b.id)
	return true


## Each of them wants to be scratched now and then.
func _target(h: FarmHerd, chore: FarmHerd.Chore) -> int:
	@warning_ignore("integer_division")
	return h.sheep[(_sim.tick / 180) % h.sheep.size()].id if chore == FarmHerd.Chore.SCRATCH else 0


func _ticks(chore: FarmHerd.Chore) -> int:
	return PIG_TICKS[chore]


func _done(b: Building, h: FarmHerd) -> void:
	match h.chore:
		FarmHerd.Chore.FEED:
			var good := h.pail - FULL >= portions(h)
			for s: FarmHerd.Sheep in h.sheep:
				s.thin = not good
			h.well_fed = good
			h.pail = 0
			h.fed_slot = _sim.calendar.day(_sim.tick)
			h.fed_until = _sim.tick + 30 * 60
		FarmHerd.Chore.WET:
			h.wet_until = _sim.tick + 20 * 60
		FarmHerd.Chore.SCRATCH:
			@warning_ignore("integer_division")
			h.watch_slot = _sim.tick / 180
			h.target = 0
	super(b, h)
