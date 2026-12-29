class_name HullFitting
extends HullTarring
## Iron fittings from the forge for our own merchant ships: bands around the hull, rings and plates in the hold. Two sailors
## fetch them and nail them on, just as they tar a hull (HullTarring). It is done once for good, and a fitted ship takes more
## goods on board. A ship without them is as good as it always was.

const FITTINGS := &"fittings"
## How much more goes into its hold.
const ROOMIER := 1.25


func _init(sim: Simulation) -> void:
	super(sim)
	good = FITTINGS


func needs(boat: Boat) -> int:
	return _sim.fleet.def_of(boat.kind).fittings


func on_board(boat: Boat) -> int:
	return boat.fittings


func _store(boat: Boat, n: int) -> void:
	boat.fittings += n


func _has_it(boat: Boat) -> bool:
	return boat.fitted


func _others() -> bool:
	return _sim.tarring.ship != 0


## Goods that go into the hold of a ship.
func hold(boat: Boat) -> int:
	return roundi(_sim.fleet.def_of(boat.kind).hold * (ROOMIER if boat.fitted else 1.0))


func _done(boat: Boat) -> void:
	boat.fitted = true
	_sim.chronicle.add(&"ship_fitted", [boat.name])
	_end()
	_sim.events.fleet_changed.emit()
