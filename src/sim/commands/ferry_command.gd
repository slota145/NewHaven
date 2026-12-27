class_name FerryCommand
extends SimCommand
## One of our merchant ships goes to and fro between two settlements, with these goods for every voyage and these families for the
## next one; or it stops doing so.

var boat_id: int
var site: int
var load: Dictionary[StringName, int]
var back: Dictionary[StringName, int]
var families: int
var families_back: int
var ends := false


func _init(p_boat_id: int, p_site: int, p_load: Dictionary[StringName, int], p_back: Dictionary[StringName, int], p_families := 0, p_families_back := 0) -> void:
	boat_id = p_boat_id
	site = p_site
	load = p_load
	back = p_back
	families = p_families
	families_back = p_families_back


static func stop(p_boat_id: int) -> FerryCommand:
	var c := FerryCommand.new(p_boat_id, GameSetup.NOWHERE, {}, {})
	c.ends = true
	return c


func apply(sim: Simulation) -> void:
	if ends:
		sim.fleet.ferries.stop(boat_id)
	else:
		sim.fleet.ferries.order(boat_id, site, load, back, families, families_back)
