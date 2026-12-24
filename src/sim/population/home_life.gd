class_name HomeLife
extends RefCounted
## What a family has made of its home: the longer it lives there, the more small things stand by the house
## (docs/VISION.md: houses grow with the family). Nothing here is saved, it all follows from when they moved in.

const DAY := GameCalendar.MINUTES_PER_DAY
## Whole days after moving in.
const BENCH := 1
const MORE_FLOWERS := 2
const BARREL := 3
const GARDEN := 2
## How many sit on a bench.
const SEATS := 2


## The family of a house (null = nobody lives there).
static func family(sim: Simulation, b: Building) -> Household:
	for w: Dwelling in sim.population.dwellings_of(b.id):
		if w.household_id:
			return sim.population.households.get(w.household_id)
	return null


static func days(sim: Simulation, h: Household) -> int:
	@warning_ignore("integer_division")
	return maxi(sim.tick - h.settled_tick, 0) / DAY


## Whether somebody of this family can sit down before the house now.
static func has_bench(sim: Simulation, h: Household) -> bool:
	return h != null and h.dwelling_id > 0 and days(sim, h) >= BENCH and sim.calendar.season(sim.tick) != 3


## People of the family who rest on the bench or are on their way to it.
static func resting(sim: Simulation, h: Household) -> Array[int]:
	var out: Array[int] = []
	for id: int in h.members():
		if (sim.population.citizens[id] as Citizen).act == Citizen.Act.REST:
			out.append(id)
	return out
