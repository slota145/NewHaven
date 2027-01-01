class_name WorkforceSystem
extends RefCounted
## Who works where (M6). Every grown-up can work, elders and people from the camp too.
## Buildings are staffed by themselves: first those with a higher priority; among equals the least staffed
## one gets the next worker, so with few hands every workshop gets someone. The player sets how many places
## a building offers and its priority. A paused building sends its people elsewhere.
## People keep their jobs unless their place is needed elsewhere; a free place goes to whoever lives nearest.
## Recounted only when something changed, never every tick.

enum Priority { LOW, NORMAL, HIGH }

var _sim: Simulation
var _dirty := true
## The people of each building, until somebody changes their work (or dies).
var _teams: Dictionary[int, Array] = {}
var _teams_known := false
## How many people there were then.
var _teams_of := 0


func _init(sim: Simulation) -> void:
	_sim = sim


## Something that matters for work changed (a building, a setting, someone grew up).
func mark_changed() -> void:
	_dirty = true
	_teams_known = false


func update() -> void:
	if _dirty:
		_dirty = false
		_assign()


## Everyone who can work, and is not in the castle.
func hands() -> int:
	return _sim.population.count() - _sim.population.count(Citizen.Stage.CHILD) - _sim.garrison.soldiers.size() - (1 if _sim.garrison.veteran.here() else 0)


func unemployed() -> int:
	var n := 0
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.stage != Citizen.Stage.CHILD and c.workplace_id == 0 and not _sim.garrison.has(c):
			n += 1
	return n


## Work places nobody could be found for.
func vacancies() -> int:
	var n := 0
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		n += maxi(places(b) - b.workers, 0)
	return n


## Places a building offers now.
func places(b: Building) -> int:
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	if not b.done or b.paused or def == null or not def.employs():
		return 0
	if def.sown() and not _sim.farming.needs_farmers(b, def):
		return 0  # between the sowing and the harvest there is other work for them
	return clampi(b.wanted_workers, 0, ProductionSystem.staff(b, def))


func workers_of(building_id: int) -> Array[Citizen]:
	var citizens := _sim.population.citizens
	if not _teams_known or _teams_of != citizens.size():
		_teams_known = true
		_teams_of = citizens.size()
		_teams.clear()
		for id: int in citizens:
			var c := citizens[id]
			if c.workplace_id:
				if not _teams.has(c.workplace_id):
					_teams[c.workplace_id] = []
				_teams[c.workplace_id].append(c)
	var out: Array[Citizen] = []
	out.assign(_teams.get(building_id, []))
	return out


func _forget_teams() -> void:
	_teams_known = false


## The building is gone: its people are free at once.
func on_building_removed(b: Building) -> void:
	for c: Citizen in workers_of(b.id):
		c.workplace_id = 0
		_sim.routine.replan(c)
	b.workers = 0
	mark_changed()


func _assign() -> void:
	var all := _sim.buildings.buildings
	var staff: Dictionary[int, Array] = {}
	var free: Array[Citizen] = []
	for id: int in all:
		staff[id] = []
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.stage == Citizen.Stage.CHILD or _sim.garrison.has(c):
			continue
		if c.workplace_id and staff.has(c.workplace_id):
			staff[c.workplace_id].append(c)
		else:
			c.workplace_id = 0
			free.append(c)
	var before: Dictionary[int, int] = {}
	for id: int in _sim.population.citizens:
		before[id] = _sim.population.citizens[id].workplace_id
	var target := _targets(hands())
	# buildings with too many people let go those who live farthest
	for id: int in all:
		var team: Array = staff[id]
		while team.size() > target.get(id, 0):
			var leaving := _by_distance(team, all[id], true)
			team.erase(leaving)
			leaving.workplace_id = 0
			free.append(leaving)
	for id: int in all:
		var team: Array = staff[id]
		while team.size() < target.get(id, 0):
			var hired := _by_distance(free, all[id], false)
			free.erase(hired)
			hired.workplace_id = id
			team.append(hired)
		all[id].workers = team.size()
	_forget_teams()
	for id: int in before:
		var c: Citizen = _sim.population.citizens[id]
		if c.workplace_id != before[id]:
			_sim.routine.replan(c)
	_forget_teams()
	_sim.events.workforce_changed.emit()


## How many workers each building gets out of the given number of hands.
func _targets(available: int) -> Dictionary[int, int]:
	var target: Dictionary[int, int] = {}
	for priority: int in [Priority.HIGH, Priority.NORMAL, Priority.LOW]:
		# every place as [how full its building is before it is taken, order of the building, building id]
		var offers: Array = []
		var order := 0
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			var count := places(b) if b.priority == priority else 0
			if count <= 0:
				continue
			target[id] = 0
			for k: int in count:
				offers.append([float(k) / count, order, id])
			order += 1
		offers.sort()
		for offer: Array in offers.slice(0, maxi(available, 0)):
			target[offer[2]] += 1
		available -= mini(offers.size(), maxi(available, 0))
	# whoever is left over helps on the fields
	var help: Array = []
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var count := _sim.farming.extra_places(b, _sim.building_defs.get(b.def_id)) if available > 0 and not b.cells.is_empty() else 0
		for k: int in count:
			help.append([float(k) / count, id])
	help.sort()
	for offer: Array in help.slice(0, maxi(available, 0)):
		target[offer[1]] = target.get(offer[1], 0) + 1
	return target


## Who of the list lives nearest to (or farthest from) the building; the camp counts as farthest.
func _by_distance(people: Array, b: Building, farthest: bool) -> Citizen:
	var best: Citizen = null
	var best_d := 0.0
	var site := ProductionSystem.centre(b)
	for c: Citizen in people:
		var home := _sim.population.home_of(c)
		var d := ProductionSystem.centre(home).distance_squared_to(site) if home else 1.0e12
		# equal distance: the older id keeps or gets the job
		if best == null or (d > best_d if farthest else d < best_d) \
				or (is_equal_approx(d, best_d) and (c.id > best.id) == farthest):
			best = c
			best_d = d
	return best
