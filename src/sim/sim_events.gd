class_name SimEvents
extends RefCounted
## Rare, meaningful events from the simulation to the view and the UI (docs/ARCHITECTURE.md, section 3).
## Owned by one Simulation, not a global bus: the view gets it when it is set up.
## Nothing that happens every tick for many objects goes through here.

signal day_started(day: int)
signal season_changed(season: int, year: int)
signal year_started(year: int)

signal building_placed(id: int)
signal building_completed(id: int)
signal building_removed(id: int)
## Something is being added to a building, or was.
signal building_changed(id: int)
## Cell indices of trees that disappeared (cleared for a building, later cut by woodcutters).
signal trees_removed(cells: PackedInt32Array)
## The ground height changed inside the rectangle of cells (dug out for a building, later earthworks).
signal terrain_changed(rect: Rect2i)
## People dug a little deeper there, or filled it up (MoatSystem): often, so the view takes its time.
signal ground_dug(rect: Rect2i)
## Water came into these cells of a moat, or it is gone from them.
signal moat_filled(cells: PackedInt32Array)
## Roads or bridges were built or removed on these cells.
signal roads_changed(cells: PackedInt32Array)
## Population (rare: a few per game day).
signal citizen_born(id: int)
signal citizen_grew_up(id: int)
signal couple_formed(household_id: int)
## People were hired, let go or moved between buildings.
signal workforce_changed
## A family moved into a dwelling or back to the camp.
signal household_moved(household_id: int)
## A new line in the settlement's chronicle ({t, k, p}).
signal chronicle_added(entry: Dictionary)
## Trees that grew back (cell indices).
signal trees_grown(cells: PackedInt32Array)
## A ship came, moored or left, settlers landed, goods were bartered, or a berth is ready.
signal harbour_changed
## A ship of ours was ordered, launched, or found its place.
signal fleet_changed
## Somebody set out to explore, came home, or found something.
signal explorers_changed
## A player command could not be done; the text is shown to the player.
signal command_failed(reason: String)


## Nobody listens any more: another settlement is shown now.
func forget_listeners() -> void:
	for one: Dictionary in get_script().get_script_signal_list():
		for link: Dictionary in get_signal_connection_list(one["name"]):
			disconnect(one["name"], link["callable"])
