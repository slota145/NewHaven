class_name PowderStowing
extends HullTarring
## Powder for the guns of our warships: two sailors fetch it barrel by barrel, as they fetch tar for the hull (HullTarring).
## What was fired is brought again as soon as there is some in the stores.

## Ticks until the barrels are stowed.
const STOW := 12


func _init(sim: Simulation) -> void:
	super(sim)
	good = Gunnery.POWDER


func needs(boat: Boat) -> int:
	return maxi(_sim.gunnery.magazine(boat) - boat.powder, 0)


func on_board(boat: Boat) -> int:
	return boat.kegs


func _store(boat: Boat, n: int) -> void:
	boat.kegs += n


func _has_it(boat: Boat) -> bool:
	return needs(boat) == 0


func paint_ticks(_boat: Boat) -> int:
	return STOW


func _done(boat: Boat) -> void:
	boat.powder = _sim.gunnery.magazine(boat)
	_end()
	_sim.events.fleet_changed.emit()
