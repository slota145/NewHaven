class_name CowKeeping
extends Shepherding
## Cows on a pasture the player draws: dear, slow to grow and in need of much land, but they give milk every day of the year.
## The keeper milks each of them in the morning and in the afternoon; the milk is drunk, or a dairy makes cheese of it. In
## winter they need hay (Shepherding), and a hungry cow gives only half. Calves grow up slowly; only what goes beyond the
## wanted herd becomes meat and hides, in the evening and out of sight.
## How they come, how they are led home, hay and dung: Shepherding. A cow is an "ewe" here, a bull a "ram", and
## Sheep.wool counts the ticks since she was milked.

const COWS := &"cows"
const MILK := &"milk"
const HIDE := &"hide"
const COW_LAND := 26
const COW_MOST := 10
const COW_GROWS := 12 * DAY
const COW_RESTS := 16 * DAY
const CALF_GAP := 4 * DAY
## So long after milking she can be milked again.
const UDDER := 9 * 60
const MILK_PER_COW := 2
const MEAT_PER_COW := 28
const HIDES_PER_COW := 2
## Portions of hay one mowing makes: a cow eats much more than a sheep.
const COW_HAY := 5
const MILK_FULL := 48
const COW_TICKS: Dictionary[FarmHerd.Chore, int] = {FarmHerd.Chore.WATER: 20, FarmHerd.Chore.HAY: 26, FarmHerd.Chore.MOW: 46, FarmHerd.Chore.MILK: 18,
	FarmHerd.Chore.TUG: 40, FarmHerd.Chore.WATCH: 40, FarmHerd.Chore.RAKE: 18, FarmHerd.Chore.CLOSE: 24}


func _init(sim: Simulation) -> void:
	super(sim)
	kind = COWS
	tells = [&"cows_landed", &"cows_left", &"first_cows"]
	awaited = ProductionSystem.Status.NO_COWS


static func cows(def: BuildingDef) -> bool:
	return def != null and def.harvest == COWS


@warning_ignore("integer_division")
func most(cells: int) -> int:
	return clampi(cells / COW_LAND, LEAST, COW_MOST)


func grow_ticks() -> int:
	return COW_GROWS


func stuffed(b: Building) -> bool:
	return b.output.get(MILK, 0) >= MILK_FULL


func _mown() -> int:
	return COW_HAY


func _grow(_b: Building, h: FarmHerd) -> void:
	var tick := _sim.tick
	var hunger := hungry(h)
	var n := h.count(tick)
	for s: FarmHerd.Sheep in h.sheep:
		s.wool = mini(s.wool + EVERY, UDDER)
		s.thin = s.thin or hunger
	h.dung = mini(h.dung + (n.x + n.y) * 2, DUNG_LOAD)
	if tick >= h.next_lamb and n.y and not hunger and h.sheep.size() < h.limit + SPARE:
		_calf(h)


func _calf(h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in h.sheep:
		if s.ram or not h.grown(s, _sim.tick) or _sim.tick - s.last_lamb < COW_RESTS:
			continue
		s.last_lamb = _sim.tick
		h.next_lamb = _sim.tick + CALF_GAP
		h.add(_sim.rng.randi_range(0, 2) == 0, _sim.tick, 0, s.id)
		_once(&"first_calf")
		return


func _buy(h: FarmHerd) -> void:
	h.grow = COW_GROWS
	h.add(true, _sim.tick - COW_GROWS * 2)
	for i: int in 2:
		var cow := h.add(false, _sim.tick - COW_GROWS * 2, UDDER)
		cow.last_lamb = _sim.tick - COW_RESTS + (3 + i * 5) * DAY
	h.next_lamb = _sim.tick + 3 * DAY
	h.hay = LEAST * HAY_DAYS


func _butcher(b: Building, h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in surplus(h):
		h.sheep.erase(s)
		b.output[MEAT] = b.output.get(MEAT, 0) + _sim.gifts.add(b, MEAT_PER_COW)
		b.output[HIDE] = b.output.get(HIDE, 0) + _sim.gifts.add(b, HIDES_PER_COW)


## The next cow to milk, the one that waits longest (null = none now).
func to_milk(h: FarmHerd) -> FarmHerd.Sheep:
	for s: FarmHerd.Sheep in h.sheep:
		if not s.ram and s.wool >= UDDER and h.grown(s, _sim.tick):
			return s
	return null


func _due(b: Building, h: FarmHerd, left: int) -> FarmHerd.Chore:
	if h.coming == FarmHerd.Coming.HOME and not b.paused and _sim.calendar.minute_of_day(_sim.tick) < CLOSING and left > 20 \
			and not stuffed(b) and to_milk(h) and not (_season() == 3 and h.hay > 0 and h.fed_slot < _slot()):
		return FarmHerd.Chore.MILK
	var chore := super(b, h, left)
	# one of them has a mind of her own, once a day
	if chore == FarmHerd.Chore.WATCH and h.watch_slot % 8 == 4:
		return FarmHerd.Chore.TUG
	return chore


func _target(h: FarmHerd, chore: FarmHerd.Chore) -> int:
	if chore == FarmHerd.Chore.MILK:
		return to_milk(h).id
	if chore == FarmHerd.Chore.TUG:
		var some := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return not s.ram and h.grown(s, _sim.tick))
		return (some[_sim.calendar.day(_sim.tick) % some.size()] as FarmHerd.Sheep).id if some.size() else 0
	return 0


func _ticks(chore: FarmHerd.Chore) -> int:
	return COW_TICKS[chore]


func _done(b: Building, h: FarmHerd) -> void:
	match h.chore:
		FarmHerd.Chore.MILK:
			var s := h.find(h.target)
			if s:
				b.output[MILK] = b.output.get(MILK, 0) + _sim.gifts.add(b, 1 if s.thin else MILK_PER_COW)
				s.wool = 0
				s.thin = false
				_once(&"first_milk")
			h.target = 0
		FarmHerd.Chore.TUG:
			@warning_ignore("integer_division")
			h.watch_slot = _sim.tick / 180
			h.target = 0
	super(b, h)
