class_name SimEvents
extends RefCounted
## Rare, meaningful events from the simulation to the view and the UI (docs/ARCHITECTURE.md, section 3).
## Owned by one Simulation, not a global bus: the view gets it when it is set up.
## Nothing that happens every tick for many objects goes through here.

signal day_started(day: int)
signal season_changed(season: int, year: int)
signal year_started(year: int)
