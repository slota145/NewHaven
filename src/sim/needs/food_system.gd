class_name FoodSystem
extends RefCounted
## Eating (M8). Every evening each family takes bread from the stock: a grown-up eats a loaf, a child half of
## one. When there is not enough, the families that went hungry longest are served first. Nobody dies of
## hunger: hungry families only have no more children until they have eaten.

const SPICES := &"spices"
## A pinch seasons a pot for so many loaves, and saves this part of the food.
const POT := 15.0
const SAVED := 0.2

## The last supper was seasoned, and whether the chronicle knows about it.
var seasoned := false
var told_spices := false
## Half loaves already cut from the last loaf (0 or 1).
var leftover := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if _sim.calendar.minute_of_day(_sim.tick) == _sim.balance.meal_minute:
		_meal()


## What a family eats in a day, in half loaves.
func need_of(h: Household) -> int:
	var halves := 0
	for id: int in h.members():
		halves += 1 if _sim.population.citizens[id].stage == Citizen.Stage.CHILD else 2
	return halves


## Loaves the whole settlement eats in a day.
func daily_need() -> float:
	var halves := 0
	for id: int in _sim.population.households:
		halves += need_of(_sim.population.households[id])
	return halves * 0.5


## Loaves of all kinds of food in the stock.
func stock() -> int:
	var n := 0
	for good: StringName in _sim.balance.foods:
		n += _sim.stockpile.amount(good)
	return n


## For how many days the stock lasts (INF when nobody eats).
func days_left() -> float:
	var need := daily_need()
	return stock() / need if need > 0.0 else INF


## Loaves that the grain and the flour of the whole settlement would give, wherever they are.
func grain_reserve() -> int:
	var n := 0
	var carried := _sim.logistics.carried()
	for good: StringName in [&"grain", &"flour"]:
		n += _sim.stockpile.amount(good) + (carried.get(good, 0) as int)
		for b: Building in _sim.buildings.buildings.values():
			n += b.input.get(good, 0) + b.output.get(good, 0)
	return n


func hungry_families() -> int:
	var n := 0
	for id: int in _sim.population.households:
		if _sim.population.households[id].hungry_days > 0:
			n += 1
	return n


func _meal() -> void:
	var before := hungry_families()
	var table: Array[Household] = []
	for id: int in _sim.population.households:
		table.append(_sim.population.households[id])
	table.sort_custom(func(a: Household, b: Household) -> bool:
		return a.hungry_days > b.hungry_days if a.hungry_days != b.hungry_days else a.id < b.id)
	var have := stock() * 2 + leftover
	var eaten := 0
	var in_pots := 0
	for h: Household in table:
		var need := need_of(h)
		# first what somebody has brought from the market
		var own := mini(h.larder, need)
		h.larder -= own
		need -= own
		# and who has had thick soup in the castle is full
		need = maxi(need - 2 * h.members().filter(_sim.garrison.fed_today).size(), 0)
		if need <= have - eaten:
			eaten += need
			in_pots += need * _sim.comforts.kitchen(h)
			h.hungry_days = 0
		else:
			eaten = have  # they share what is left
			h.hungry_days += 1
	# in dishes of their own nothing sticks and nothing is left, and with oil it tastes twice as good
	_take(maxi(eaten - _season(eaten) - _sim.comforts.saved(in_pots), 0))
	var hungry := hungry_families()
	if hungry > 0 and before == 0:
		_sim.chronicle.add(&"hunger", [str(hungry)])
	elif hungry == 0 and before > 0:
		_sim.chronicle.add(&"fed", [])


## Puts spices in the pots, when there are any; a tasty soup goes further. Returns the half loaves that are saved.
func _season(halves: int) -> int:
	var pots := ceili(halves * 0.5 / POT)
	seasoned = pots > 0 and _sim.stockpile.amount(SPICES) >= pots
	if not seasoned:
		return 0
	_sim.stockpile.add(SPICES, -pots)
	if not told_spices:
		told_spices = true
		_sim.chronicle.add(&"first_spices", [])
	return maxi(floori(halves * SAVED), 1)


func _take(halves: int) -> void:
	var from_loaves := maxi(halves - leftover, 0)
	leftover = maxi(leftover - halves, 0) + from_loaves % 2
	@warning_ignore("integer_division")
	var loaves := (from_loaves + 1) / 2
	for good: StringName in _sim.balance.foods:
		var part := mini(loaves, _sim.stockpile.amount(good))
		_sim.stockpile.add(good, -part)
		loaves -= part
