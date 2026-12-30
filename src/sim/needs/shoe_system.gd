class_name ShoeSystem
extends WearSystem
## Shoes: hides from the hunters become leather at the tannery and shoes at the shoemaker's. In good shoes people walk a
## little faster; without them nothing bad happens to anybody (they only grumble).

const SHOES := &"shoes"
const TRY_ON := 12


func _init(sim: Simulation) -> void:
	_sim = sim
	good = SHOES
	act = Citizen.Act.SHOES
	try_on = TRY_ON
	first_kind = "first_shoes"
	all_kind = &"all_shod"


func until_of(c: Citizen) -> int:
	return c.shoes_until


func _wear(c: Citizen, until: int, _what: StringName) -> void:
	c.shoes_until = until


func _days(_what: StringName) -> int:
	return _sim.balance.shoe_days


func pace(c: Citizen) -> float:
	return _sim.balance.shoe_pace if wears(c) else 1.0
