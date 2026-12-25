class_name ShipRig
extends Node3D
## Sails and whatever moves with them: set and taken in together, at sea and in the shipyard.


## wood: the material of the hull; the sails get their own.
func setup(_wood: Material, _water_y: float) -> void:
	pass


## k: 0 = furled, 1 = set. out: how far the sails are swung to the side (radians).
func pose(_k: float, _out: float) -> void:
	pass


static func cloth(water_y: float, what: StringName, much: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ShipView.SHADER
	m.set_shader_parameter("water_y", water_y)
	m.set_shader_parameter(what, much)
	return m
