class_name Stockpile
extends RefCounted
## The goods a settlement holds (for now one shared stock; storehouses and carrying come in M10).

signal changed

var amounts: Dictionary[StringName, int] = {}


func amount(good: StringName) -> int:
	return amounts.get(good, 0)


func add(good: StringName, count: int) -> void:
	if count == 0:
		return
	amounts[good] = amount(good) + count
	changed.emit()


func has_all(cost: Dictionary[StringName, int]) -> bool:
	for good: StringName in cost:
		if amount(good) < cost[good]:
			return false
	return true


## Goods of the cost that are missing: {good: how many more are needed}.
func missing(cost: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for good: StringName in cost:
		var short := cost[good] - amount(good)
		if short > 0:
			out[good] = short
	return out


## Takes the whole cost, or nothing when something is missing.
func take_all(cost: Dictionary[StringName, int]) -> bool:
	if not has_all(cost):
		return false
	for good: StringName in cost:
		amounts[good] = amount(good) - cost[good]
	changed.emit()
	return true


func add_all(goods: Dictionary[StringName, int]) -> void:
	for good: StringName in goods:
		amounts[good] = amount(good) + goods[good]
	changed.emit()


func to_dict() -> Dictionary:
	return amounts.duplicate()


func from_dict(d: Dictionary) -> void:
	amounts.clear()
	for good: Variant in d:
		amounts[StringName(good)] = int(d[good])
	changed.emit()
