class_name AnnexPreview
extends MeshInstance3D
## The wing, tower or oven house an older building could get, see-through on its place, red where it cannot stand.

var _sim: Simulation
var _look := StandardMaterial3D.new()
var _shown := ""
## The cells it would take.
var _ground := MeshInstance3D.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.vertex_color_use_as_albedo = true
	_look.vertex_color_is_srgb = true
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	var flat := StandardMaterial3D.new()
	flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.vertex_color_use_as_albedo = true
	flat.vertex_color_is_srgb = true
	flat.no_depth_test = true
	flat.render_priority = -1
	_ground.material_override = flat
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.top_level = true
	add_child(_ground)


## id 0 = nothing.
func show_for(id: int, flip: bool) -> void:
	var b: Building = _sim.buildings.buildings.get(id)
	visible = b != null
	if b == null:
		_shown = ""
		return
	var problem := _sim.buildings.extend_problem(id, flip)
	var ok := problem in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]
	_look.albedo_color = Color(0.7, 1.0, 0.7, 0.85) if ok else Color(1.0, 0.45, 0.4, 0.75)
	var key := "%d %s %s" % [id, flip, ok]
	if key == _shown:
		return
	_shown = key
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var after := _sim.buildings.extended(b, def, flip)
	mesh = BuildingModels.annex(def, after, 1.0, 1.0)
	transform = BuildingModels.place(after)
	var m := MeshBuilder.new()
	var map := _sim.region
	var fill := Color(0.35, 0.95, 0.45, 0.45) if ok else Color(1.0, 0.3, 0.25, 0.5)
	for cell: int in after.shape:
		if cell >= 0 and cell < map.heights.size() and _sim.buildings.occupancy[cell] != id:
			@warning_ignore("integer_division")
			var p := Vector2i(cell % map.size, cell / map.size)
			var y := map.surface_m(p.x, p.y) + 0.04
			m.quad(Vector3(p.x + 0.04, y, p.y + 0.04), Vector3(p.x + 0.96, y, p.y + 0.04), Vector3(p.x + 0.96, y, p.y + 0.96), Vector3(p.x + 0.04, y, p.y + 0.96), Vector3.UP, fill)
	_ground.mesh = m.build()
	_ground.global_transform = Transform3D.IDENTITY
