class_name CatMeshes
extends RefCounted
## The cats of the settlement, looking to +z: sitting (the tail on either side), asleep in a ball, and walking.

## Fur, its darker stripes, and what is white on it.
const COATS: Array[Array] = [["#e08f3e", "#bb6a26", "#fbeeda"], ["#8d857c", "#5f5852", "#f4eee4"], ["#3b3634", "#292524", "#e9e2d8"]]
const PINK := Color("#e3a59b", 0.0)
const EYE := Color("#b9cf5a", 0.0)
const DARK := Color("#1f1b1a", 0.0)


static func add(m: MeshBuilder, what: String, coat: int) -> void:
	var fur := Color(COATS[coat][0], 0.0)
	var stripe := Color(COATS[coat][1], 0.0)
	var white := Color(COATS[coat][2], 0.0)
	match what:
		"sleep":
			_box(m, -0.2, 0.0, -0.15, 0.2, 0.1, 0.15, fur)
			_box(m, -0.15, 0.1, -0.12, 0.16, 0.15, 0.1, fur)
			for x: float in [-0.08, 0.02, 0.11]:
				_box(m, x, 0.1, -0.125, x + 0.035, 0.156, 0.06, stripe)
			# the head on the paws, the tail around it all
			_box(m, -0.25, 0.01, 0.02, -0.08, 0.13, 0.19, fur)
			_box(m, -0.21, 0.015, 0.15, -0.12, 0.06, 0.21, white)
			_box(m, -0.18, 0.05, 0.205, -0.15, 0.065, 0.215, PINK)
			for x: float in [-0.235, -0.13]:
				_box(m, x, 0.13, 0.08, x + 0.045, 0.175, 0.11, fur)
				_box(m, x + 0.005, 0.075, 0.19, x + 0.04, 0.083, 0.194, DARK)
			_box(m, -0.06, 0.0, 0.13, 0.2, 0.055, 0.2, stripe)
			_box(m, -0.1, 0.0, 0.15, -0.05, 0.05, 0.21, white)
		"sit", "sit_b":
			_box(m, -0.11, 0.0, -0.17, 0.11, 0.17, 0.07, fur)
			_box(m, -0.095, 0.1, -0.1, 0.095, 0.29, 0.08, fur)
			for y: float in [0.08, 0.16, 0.23]:
				_box(m, -0.115 if y < 0.17 else -0.1, y, -0.175 if y < 0.17 else -0.105, 0.115 if y < 0.17 else 0.1, y + 0.03, -0.03, stripe)
			_box(m, -0.06, 0.05, 0.075, 0.06, 0.27, 0.095, white)
			for x: float in [-0.08, 0.02]:
				_box(m, x, 0.0, 0.05, x + 0.06, 0.12, 0.11, fur)
				_box(m, x, 0.0, 0.05, x + 0.06, 0.03, 0.13, white)
			_head(m, Vector3(0, 0.27, 0.03), fur, stripe, white)
			var side := -1.0 if what == "sit_b" else 1.0
			_box(m, minf(side * 0.09, side * 0.15), 0.0, -0.17, maxf(side * 0.09, side * 0.15), 0.05, 0.02, stripe)
			_box(m, minf(side * 0.07, side * 0.14), 0.0, 0.02, maxf(side * 0.07, side * 0.14), 0.05, 0.12, fur)
			_box(m, minf(side * 0.02, side * 0.12), 0.0, 0.12, maxf(side * 0.02, side * 0.12), 0.045, 0.16, white)
		_:
			var k := 1.0 if what == "walk_a" else -1.0
			_box(m, -0.08, 0.13, -0.2, 0.08, 0.27, 0.16, fur)
			for z: float in [-0.16, -0.07, 0.02]:
				_box(m, -0.084, 0.17, z, 0.084, 0.275, z + 0.035, stripe)
			_box(m, -0.05, 0.125, -0.12, 0.05, 0.14, 0.1, white)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					var at := Vector2(x * 0.05, z * 0.13 + 0.045 * k * x * z)
					_box(m, at.x - 0.027, 0.03, at.y - 0.027, at.x + 0.027, 0.15, at.y + 0.027, fur)
					_box(m, at.x - 0.028, 0.0, at.y - 0.027, at.x + 0.028, 0.035, at.y + 0.04, white)
			_head(m, Vector3(0, 0.22, 0.19), fur, stripe, white)
			# the tail up, as cats do who are pleased with themselves
			_box(m, -0.022, 0.23, -0.25, 0.022, 0.28, -0.19, fur)
			_box(m, -0.022, 0.28, -0.27, 0.022, 0.44, -0.225, stripe)
			_box(m, -0.022 + 0.015 * k, 0.44, -0.265, 0.022 + 0.015 * k, 0.5, -0.215, white)


static func _head(m: MeshBuilder, at: Vector3, fur: Color, stripe: Color, white: Color) -> void:
	_box(m, at.x - 0.09, at.y, at.z - 0.07, at.x + 0.09, at.y + 0.145, at.z + 0.07, fur)
	_box(m, at.x - 0.05, at.y + 0.005, at.z + 0.07, at.x + 0.05, at.y + 0.06, at.z + 0.095, white)
	_box(m, at.x - 0.015, at.y + 0.045, at.z + 0.09, at.x + 0.015, at.y + 0.065, at.z + 0.102, PINK)
	_box(m, at.x - 0.02, at.y + 0.1, at.z - 0.072, at.x + 0.02, at.y + 0.15, at.z + 0.074, stripe)
	for s: int in [-1, 1]:
		_box(m, at.x + s * 0.062 - 0.026, at.y + 0.145, at.z - 0.02, at.x + s * 0.062 + 0.026, at.y + 0.185, at.z + 0.02, fur)
		_box(m, at.x + s * 0.062 - 0.013, at.y + 0.185, at.z - 0.015, at.x + s * 0.062 + 0.013, at.y + 0.205, at.z + 0.015, stripe)
		_box(m, at.x + s * 0.062 - 0.012, at.y + 0.147, at.z + 0.02, at.x + s * 0.062 + 0.012, at.y + 0.178, at.z + 0.023, PINK)
		_box(m, at.x + s * 0.047 - 0.018, at.y + 0.07, at.z + 0.07, at.x + s * 0.047 + 0.018, at.y + 0.1, at.z + 0.074, EYE)
		_box(m, at.x + s * 0.047 - 0.007, at.y + 0.07, at.z + 0.073, at.x + s * 0.047 + 0.007, at.y + 0.1, at.z + 0.076, DARK)


static func _box(m: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	m.box(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c, y0 > 0.001)
