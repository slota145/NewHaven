class_name Quayside
extends RefCounted
## A place at the water between the stores and a ship: porters bring goods here and fetch what is to go ashore
## (LogisticsSystem). Trips to it have a negative number where others have the number of a building.

const ANY := 1 << 30


## Where porters put their loads down and pick them up (-1 = it cannot be reached).
func porter_cell() -> int:
	return -1


## All goods to bring or to fetch.
func goods() -> Array[StringName]:
	return []


## How many more should be brought; less than 0 = so many should go to the stores.
func short(_good: StringName) -> int:
	return 0


## A load that is on its way is still welcome.
func accepts(good: StringName) -> bool:
	return short(good) > 0


## How many the stores can give.
func spare(_good: StringName) -> int:
	return 0


## Goods of all kinds that still fit in.
func room() -> int:
	return ANY


func put(_good: StringName, _n: int) -> void:
	pass


func take(_good: StringName, _n: int) -> void:
	pass
