class_name Farming
extends RefCounted
## The year on the fields. Grain is sown after the harvest (in summer and autumn), sleeps under the snow, grows in
## spring and is ripe on the first day of summer: one harvest a year. A field sown late is ripe at the same time.
## Farmers are needed only for sowing and for the harvest; between them WorkforceSystem gives them other work.
## Whoever has no work helps with the harvest. Ripe grain waits as long as it must: nothing is ever lost.
## Building.work counts the worker-minutes of the year, Building.sown_tick says when the sowing was done.

enum Stage { FALLOW, SOW, GROW, MOW, GATHER }
## The field's look by its progress (0..1): sowing up to SOWN, growing up to MOW_FROM, then the scythes go through it,
## and from GATHER_FROM the sheaves are carried to the gate, one after another. The same numbers are in crop.gdshader.
const SOWN := 0.18
const MOW_FROM := 0.62
const GATHER_FROM := 0.8
## Parts of the year's work after which everything is sown, and after which everything is mown.
const SOW_WORK := 1.0 / 7.0
const MOW_WORK := 0.5
## Grain in one sheaf.
const SHEAF := 12
const RIPE_SEASON := 1
const LAST_SOWING := 2
## How grown (0..1) the crop is when winter comes, and how many days it needs for that.
const BEFORE_WINTER := 0.16
const SPROUT_DAYS := 4
## Helpers for each farmer at harvest time, if there are people without work.
const HELPERS := 2
## Grain a field of 80 m² gave every day before the harvest came once a year (for old saves).
const OLD_DAILY := 24

## The last year (as in GameCalendar.year) somebody finished a harvest in (-1 = never).
var harvest_year := -1
var _sim: Simulation
## What each field offered in the last tick; when that changes, everyone's work is shared out again.
var _offers: Dictionary[int, int] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


# --- the year -----------------------------------------------------------------------------------------------

func stage(b: Building, def: BuildingDef) -> Stage:
	if b.sown_tick < 0:
		var season := _sim.calendar.season(_sim.tick)
		return Stage.SOW if b.work > 0 or (season >= RIPE_SEASON and season <= LAST_SOWING) else Stage.FALLOW
	if b.work >= _mown(b, def):
		return Stage.GATHER
	return Stage.MOW if b.work > _sown(b, def) or _sim.tick >= ripe_tick(b) else Stage.GROW


## All hands are needed on the field now.
func busy(b: Building, def: BuildingDef) -> bool:
	return def.field and stage(b, def) not in [Stage.FALLOW, Stage.GROW]


## The first midnight of a summer after the sowing (or after now, when it is not sown).
@warning_ignore("integer_division")
func ripe_tick(b: Building) -> int:
	var length := _sim.calendar.days_per_season
	var year := _sim.calendar.days_per_year()
	var day := _sim.calendar.day(b.sown_tick if b.sown_tick >= 0 else _sim.tick)
	var summer := RIPE_SEASON * length + day / year * year
	return (summer if day < summer else summer + year) * GameCalendar.MINUTES_PER_DAY


## Days until the next harvest begins (0 = it goes on, -1 = nothing is sown).
@warning_ignore("integer_division")
func days_to_harvest() -> int:
	var best := -1
	for b: Building in fields():
		if b.sown_tick < 0:
			continue
		var days := maxi(ripe_tick(b) / GameCalendar.MINUTES_PER_DAY - _sim.calendar.day(_sim.tick), 0)
		best = days if best < 0 else mini(best, days)
	return best


## Days until the next summer, when sowing begins.
@warning_ignore("integer_division")
func days_to_sowing() -> int:
	var day := _sim.calendar.day(_sim.tick) % _sim.calendar.days_per_year()
	return posmod(RIPE_SEASON * _sim.calendar.days_per_season - day, _sim.calendar.days_per_year())


## Finished fields.
func fields() -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in _sim.buildings.buildings.values():
		if b.done and (_sim.building_defs[b.def_id] as BuildingDef).field:
			out.append(b)
	return out


## 0..1 how far the crop has grown.
func _growth(b: Building) -> float:
	if b.sown_tick < 0:
		return 0.0
	var ripe := ripe_tick(b)
	var spring := ripe - _sim.calendar.days_per_season * GameCalendar.MINUTES_PER_DAY
	if _sim.tick >= spring:
		return lerpf(BEFORE_WINTER, 1.0, minf(float(_sim.tick - spring) / (ripe - spring), 1.0))
	return BEFORE_WINTER * minf(float(_sim.tick - b.sown_tick) / (SPROUT_DAYS * GameCalendar.MINUTES_PER_DAY), 1.0)


static func _sown(b: Building, def: BuildingDef) -> int:
	return roundi(ProductionSystem.cycle_work(b, def) * SOW_WORK)


static func _mown(b: Building, def: BuildingDef) -> int:
	return roundi(ProductionSystem.cycle_work(b, def) * MOW_WORK)


## 0..1 through the field's year, for the view. ahead: work done since the last tick.
static func progress(b: Building, def: BuildingDef, ahead := 0.0) -> float:
	var sown := _sown(b, def)
	if b.sown_tick < 0:
		return SOWN * clampf((b.work + ahead) / maxf(sown, 1.0), 0.0, 1.0)
	if b.work <= sown and b.grown < 1.0:
		return lerpf(SOWN, MOW_FROM, b.grown)
	var mown := _mown(b, def)
	if b.work < mown:
		return lerpf(MOW_FROM, GATHER_FROM, clampf((b.work + ahead - sown) / maxf(mown - sown, 1.0), 0.0, 1.0))
	return lerpf(GATHER_FROM, 1.0, clampf((b.work + ahead - mown) / maxf(ProductionSystem.cycle_work(b, def) - mown, 1.0), 0.0, 1.0))


## Puts a field to that place in its year (for tests, pictures and the benchmark).
static func put(b: Building, def: BuildingDef, p: float, now: int) -> void:
	var all := ProductionSystem.cycle_work(b, def)
	b.sown_tick = -1 if p < SOWN else now
	b.grown = clampf(inverse_lerp(SOWN, MOW_FROM, p), 0.0, 1.0)
	b.cycle_active = true
	if p < SOWN:
		b.work = roundi(_sown(b, def) * p / SOWN)
	elif p <= MOW_FROM:
		b.work = _sown(b, def)
	elif p < GATHER_FROM:
		b.work = roundi(lerpf(_sown(b, def), _mown(b, def), inverse_lerp(MOW_FROM, GATHER_FROM, p)))
	else:
		b.work = roundi(lerpf(_mown(b, def), all, inverse_lerp(GATHER_FROM, 1.0, p)))
		b.gathered = floori(inverse_lerp(GATHER_FROM, 1.0, p) * sheaves(b, def))


## Sheaves a field gives in one harvest.
static func sheaves(b: Building, def: BuildingDef) -> int:
	var all := 0
	for n: int in ProductionSystem.outputs(b, def).values():
		all += n
	return maxi(ceili(float(all) / SHEAF), 1)


# --- the work -----------------------------------------------------------------------------------------------

## Whether the farmers' own places are offered now.
func needs_farmers(b: Building, def: BuildingDef) -> bool:
	return busy(b, def)


## Places only for people who have nothing else to do: helpers at the harvest, and somebody with a hoe in spring.
func extra_places(b: Building, def: BuildingDef) -> int:
	if not def.field or not b.done or b.paused or b.wanted_workers <= 0:
		return 0
	match stage(b, def):
		Stage.MOW, Stage.GATHER:
			return b.wanted_workers * HELPERS
		Stage.GROW:
			return 1 if _sim.calendar.season(_sim.tick) == 0 else 0
	return 0


## One tick of a field; hands = the people working on it now.
func work(b: Building, def: BuildingDef, working_hours: bool, hands: int) -> ProductionSystem.Status:
	b.grown = _growth(b)
	var offers := _sim.workforce.places(b) * 100 + extra_places(b, def)
	if _offers.get(b.id, -1) != offers:
		_offers[b.id] = offers
		_sim.workforce.mark_changed()
	if b.paused:
		return ProductionSystem.Status.PAUSED
	if b.wanted_workers <= 0:
		return ProductionSystem.Status.CLOSED
	var now := stage(b, def)
	if now == Stage.FALLOW:
		return ProductionSystem.Status.FALLOW
	if now == Stage.GROW:
		return ProductionSystem.Status.GROWING
	if b.workers <= 0:
		return ProductionSystem.Status.NO_WORKERS
	if not working_hours:
		return ProductionSystem.Status.OFF_HOURS
	b.cycle_active = true
	var all := ProductionSystem.cycle_work(b, def)
	# each kind of work is finished before the next one begins
	b.work = mini(b.work + hands, _sown(b, def) if now == Stage.SOW else _mown(b, def) if now == Stage.MOW else all)
	if now == Stage.SOW and b.work >= _sown(b, def):
		b.sown_tick = _sim.tick
	elif now == Stage.GATHER:
		_gather(b, def)
		if b.work >= all:
			_finish(b)
	return ProductionSystem.Status.WORKING


## Grain counts when its sheaf is at the gate, not all at once.
func _gather(b: Building, def: BuildingDef) -> void:
	var n := sheaves(b, def)
	var here := clampi(floori((progress(b, def) - GATHER_FROM) / (1.0 - GATHER_FROM) * n + 0.001), 0, n)
	if here <= b.gathered:
		return
	var made := ProductionSystem.outputs(b, def)
	for good: StringName in made:
		@warning_ignore("integer_division")
		b.output[good] = b.output.get(good, 0) + made[good] * here / n - made[good] * b.gathered / n
	b.gathered = here


func _finish(b: Building) -> void:
	b.gathered = 0  # it is all at the gate
	b.cycle_active = false
	b.work = 0
	b.sown_tick = -1
	b.grown = 0.0
	b.harvested = true
	if harvest_year < 0:
		_sim.chronicle.add(&"first_harvest", [])
	harvest_year = _sim.calendar.year(_sim.tick)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"year": harvest_year}


func from_dict(d: Dictionary) -> void:
	_offers.clear()
	harvest_year = int(d.get("year", -1))
	for b: Building in fields():
		b.grown = _growth(b)


## A game saved when a field gave grain every day: the fields are sown and ripen next summer, and what they would have
## given until then is in the store, so that nobody goes hungry because of the change.
func from_daily_harvests() -> void:
	var reserve := 0
	for b: Building in fields():
		var def: BuildingDef = _sim.building_defs[b.def_id]
		b.sown_tick = _sim.tick
		b.work = _sown(b, def)
		b.cycle_active = true
		b.gathered = 0
		b.grown = _growth(b)
		@warning_ignore("integer_division")
		var days := ripe_tick(b) / GameCalendar.MINUTES_PER_DAY - _sim.calendar.day(_sim.tick)
		reserve += ceili(OLD_DAILY * ProductionSystem.share(b, def) * days * minf(float(b.workers) / ProductionSystem.staff(b, def), 1.0))
	if reserve:
		_sim.stockpile.add(&"grain", reserve)
		_sim.chronicle.add(&"grain_reserve", [str(reserve)])
