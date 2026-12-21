extends SceneTree
## Writes the data files whose typed dictionaries are awkward to type by hand
## (buildings and game setups). Run once after changing this file:
##   godot --headless --path . -s res://tools/make_data.gd
## The .tres files are the source of truth afterwards; edit them in the inspector or here.


func _initialize() -> void:
	_building(&"house_small", "Mały dom", &"housing", Vector2i(5, 6), {&"wood": 8, &"planks": 4}, 240,
		"Dom dla jednej rodziny (4 miejsca).", Color(0.94, 0.89, 0.78), Color(0.71, 0.26, 0.18), 3.0, true, {}, [4])
	_building(&"house_medium", "Średni dom", &"housing", Vector2i(6, 7), {&"wood": 12, &"planks": 10}, 360,
		"Dom dla rodziny (5 miejsc).", Color(0.92, 0.86, 0.72), Color(0.55, 0.3, 0.2), 3.4, true, {}, [5])
	_building(&"house_large", "Duży dom", &"housing", Vector2i(7, 8), {&"wood": 16, &"planks": 18}, 480,
		"Duży dom dla licznej rodziny (6 miejsc).", Color(0.9, 0.9, 0.86), Color(0.3, 0.36, 0.45), 4.2, true, {}, [6])
	_building(&"woodcutter", "Chata drwala", &"production", Vector2i(5, 5), {&"wood": 6}, 180,
		"Drwal ścina drzewa w okolicy i przynosi drewno. Ścięte drzewa odrastają po kilku dniach.",
		Color(0.61, 0.43, 0.27), Color(0.6, 0.45, 0.25), 2.6, true,
		{"workers": 2, "outputs": {&"wood": 1}, "time": 120, "harvest": &"tree", "radius": 18,
		"jobs": ["drwal", "drwalka"]}, [],
		{"yard": 2.0, "spots": [Vector3(-0.35, 1.3, 270), Vector3(1.3, 1.35, 180)], "poses": ["split", "bench"]})
	_building(&"sawmill", "Tartak", &"production", Vector2i(8, 10), {&"wood": 12, &"planks": 4}, 420,
		"Przerabia drewno na deski: z jednej kłody dwie deski.", Color(0.75, 0.56, 0.38), Color(0.66, 0.46, 0.12), 3.6, false,
		{"workers": 3, "inputs": {&"wood": 1}, "outputs": {&"planks": 2}, "time": 90,
		"jobs": ["tracz", "traczka"]}, [],
		{"yard": 4.0, "open": true, "poses": ["saw", "saw_other", "bench"],
		"spots": [Vector3(-1.85, 3.5, 180), Vector3(-1.85, 1.7, 0), Vector3(-2.1, -1.4, 180)]})
	_building(&"storehouse", "Magazyn", &"storage", Vector2i(7, 9), {&"wood": 10, &"planks": 8}, 360,
		"Przechowuje towary osady.", Color(0.86, 0.79, 0.64), Color(0.36, 0.41, 0.47), 3.8, false)
	_setup("normal", "Normalna", "Kilka rodzin, trochę drewna i desek na pierwsze budynki.",
		{&"wood": 60, &"planks": 30, &"bread": 40}, 1.0, false, 3, 2)
	_setup("peaceful", "Spokojna", "Więcej zapasów i szybsza budowa — na spokojny start.",
		{&"wood": 150, &"planks": 80, &"bread": 100}, 0.5, false, 4, 3)
	_setup("sandbox", "Piaskownica", "Budowanie bez kosztów i bardzo szybko — do swobodnego tworzenia.",
		{&"wood": 999, &"planks": 999, &"bread": 999}, 0.1, true, 6, 4)
	quit()


func _building(id: StringName, name: String, category: StringName, footprint: Vector2i, cost: Dictionary,
		time: int, description: String, wall: Color, roof: Color, height: float, chimney: bool,
		production: Dictionary = {}, dwellings: Array = [], look: Dictionary = {}) -> void:
	var def := BuildingDef.new()
	def.id = id
	def.display_name = name
	def.description = description
	def.category = category
	def.footprint = footprint
	var typed: Dictionary[StringName, int] = {}
	typed.assign(cost)
	def.build_cost = typed
	def.build_time = time
	def.wall_color = wall
	def.roof_color = roof
	def.wall_height = height
	def.chimney = chimney
	def.dwellings.assign(dwellings)
	def.yard = look.get("yard", 0.0)
	def.open_walls = look.get("open", false)
	def.work_spots.assign(look.get("spots", []))
	def.work_poses.assign(look.get("poses", []))
	if not production.is_empty():
		def.workers = production["workers"]
		def.job_male = production["jobs"][0]
		def.job_female = production["jobs"][1]
		var inputs: Dictionary[StringName, int] = {}
		inputs.assign(production.get("inputs", {}))
		def.recipe_inputs = inputs
		var outputs: Dictionary[StringName, int] = {}
		outputs.assign(production.get("outputs", {}))
		def.recipe_outputs = outputs
		def.recipe_time = production["time"]
		def.harvest = production.get("harvest", &"")
		def.work_radius = production.get("radius", 0)
	_save(def, "res://data/buildings/%s.tres" % id)


func _setup(id: String, name: String, description: String, goods: Dictionary, build_mult: float, free: bool,
		families: int, children: int) -> void:
	var s := GameSetup.new()
	s.display_name = name
	s.description = description
	var typed: Dictionary[StringName, int] = {}
	typed.assign(goods)
	s.starting_goods = typed
	s.build_time_multiplier = build_mult
	s.free_building = free
	s.starting_families = families
	s.starting_children = children
	_save(s, "res://data/setup/%s.tres" % id)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print("%s %s" % ["saved" if err == OK else "FAILED", path])
