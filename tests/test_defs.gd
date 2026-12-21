extends "res://tests/test_base.gd"
## Definitions (DefDatabase): everything in res://data loads without errors, ids are unique,
## and broken definitions are reported instead of silently skipped.


func run() -> void:
	check(defs.errors.is_empty(), "definitions load without errors %s" % str(defs.errors))
	for id: StringName in [&"wood", &"planks", &"grain", &"flour", &"bread"]:
		check(defs.has_good(id), "good %s defined" % id)
	var planks: GoodDef = defs.good(&"planks")
	check(planks != null and planks.display_name == "Deski", "good looked up by id")
	check(defs.good(&"no_such_good") == null, "unknown id gives null")

	var dup := GoodDef.new()
	dup.id = &"wood"
	defs.add_good(dup)
	check(defs.errors.any(func(e: String) -> bool: return e.contains("duplicate")), "duplicate id reported")
	defs.add_good(GoodDef.new())
	check(defs.errors.any(func(e: String) -> bool: return e.contains("without an id")), "missing id reported")
	defs.load_all()
	check(defs.errors.is_empty(), "reload clears the errors")
