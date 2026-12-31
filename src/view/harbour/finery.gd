class_name Finery
extends RefCounted
## Things of the ship workshop (assets/concepts/ships/ship_workshop_v01.jpg): figureheads, stern lanterns, pennants and carved
## boards, about life-size for a small ship. Figures look along +z and stand on y = 0; lanterns stand on y = 0; pennants fly
## along +z from their pole; boards look along -z, are 1 m wide and stand on y = 0. Everything made once.

const WOOD := Color("#8a5a34", 0.0)
const WOOD_DARK := Color("#5e3b22", 0.0)
const GOLD := ShipMesh.GOLD
const GOLD_LIGHT := ShipMesh.GOLD_LIGHT
const GOLD_DARK := Color("#b07f24", 0.0)
const WHITE := Color("#f3f1ea", 0.0)
const GREY := Color("#8f99a3", 0.0)
const DARK := Color("#2b2320", 0.0)
const BEAK := Color("#e79a35", 0.0)
const SKIN := Color("#e8b58d", 0.0)
const HAIR := Color("#8c4f2b", 0.0)
const BLUE := Color("#2b4c8f", 0.0)
const TEAL := Color("#35908c", 0.0)
const LAMP := ShipMesh.LIGHT
const CREAM := Color("#efe5cb", 1.0)
const FLAG_BLUE := Color("#2b4f97", 1.0)
const FLAG_GOLD := ShipMesh.FLAG_GOLD
const FLAG_TEAL := Color("#2f8f86", 1.0)
const FLAG_GREEN := Color("#2f6b45", 1.0)

static var _made: Dictionary[StringName, ArrayMesh] = {}


static func mesh(slot: StringName, option: StringName) -> ArrayMesh:
	var key := StringName("%s/%s" % [slot, option])
	if not _made.has(key):
		var m := MeshBuilder.new()
		match slot:
			&"figure":
				_bracket(m)
				figure(m, option)
			&"lantern":
				lantern(m, option)
			&"pennant":
				pennant(m, option)
			&"carving":
				board(m, option)
		_made[key] = m.build()
	return _made[key]


## A box between two corners, and the same on the other side when it is not in the middle.
static func _b(m: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	m.box(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c, true)
	if x0 > -0.001:
		m.box(Vector3(-x1, y0, z0), Vector3(-x0, y1, z1), c, true)


## In the middle, so wide.
static func _c(m: MeshBuilder, half: float, y0: float, z0: float, y1: float, z1: float, c: Color) -> void:
	m.box(Vector3(-half, y0, z0), Vector3(half, y1, z1), c, true)


static func _limb(m: MeshBuilder, a: Vector3, b: Vector3, thick: float, c: Color) -> void:
	m.beam(a, b, thick, c)
	if a.x != 0.0 or b.x != 0.0:
		m.beam(Vector3(-a.x, a.y, a.z), Vector3(-b.x, b.y, b.z), thick, c)


## The wood a figure stands on, reaching back to the stem.
static func _bracket(m: MeshBuilder) -> void:
	_c(m, 0.17, -0.12, -0.5, 0.0, 0.26, WOOD)
	m.beam(Vector3(0, -0.62, -0.5), Vector3(0, -0.1, 0.12), 0.2, WOOD_DARK)
	_c(m, 0.12, -0.17, 0.2, 0.03, 0.32, GOLD)


static func figure(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"gull":
			_b(m, 0.05, 0.0, -0.02, 0.09, 0.2, 0.02, BEAK)
			_b(m, 0.03, 0.0, -0.02, 0.12, 0.03, 0.12, BEAK)
			_c(m, 0.16, 0.2, -0.24, 0.46, 0.24, WHITE)
			_c(m, 0.12, 0.17, -0.14, 0.22, 0.18, WHITE.darkened(0.07))
			_c(m, 0.11, 0.28, -0.42, 0.4, -0.2, WHITE)
			_c(m, 0.09, 0.3, -0.52, 0.37, -0.4, DARK)
			_c(m, 0.12, 0.42, 0.1, 0.74, 0.34, WHITE)
			_c(m, 0.045, 0.53, 0.33, 0.61, 0.52, BEAK)
			_c(m, 0.035, 0.49, 0.44, 0.55, 0.54, BEAK.darkened(0.15))
			_b(m, 0.1, 0.6, 0.22, 0.13, 0.66, 0.28, DARK)
			# wings up and back
			for i: int in 5:
				var t := i / 4.0
				var x := 0.14 + i * 0.15
				_b(m, x, 0.4 + t * 0.62, -0.2 - t * 0.16, x + 0.17, 0.5 + t * 0.62, 0.14 - t * 0.14, GREY.lightened(0.25 - 0.1 * t) if i < 4 else DARK)
				_b(m, x, 0.33 + t * 0.62, -0.34 - t * 0.12, x + 0.17, 0.42 + t * 0.62, -0.1 - t * 0.16, WHITE if i < 3 else DARK)
		&"mermaid":
			# the tail curls around the stem
			_c(m, 0.17, 0.0, -0.2, 0.2, 0.2, TEAL)
			_c(m, 0.13, 0.02, -0.36, 0.18, -0.18, TEAL.darkened(0.1))
			_c(m, 0.09, 0.12, -0.5, 0.26, -0.34, TEAL)
			_limb(m, Vector3(0.02, 0.22, -0.46), Vector3(0.24, 0.46, -0.56), 0.11, TEAL.lightened(0.15))
			_c(m, 0.15, 0.2, -0.13, 0.32, 0.14, TEAL.lightened(0.1))
			_c(m, 0.16, 0.31, -0.12, 0.35, 0.13, GOLD)
			_c(m, 0.14, 0.35, -0.1, 0.66, 0.11, BLUE)
			_c(m, 0.07, 0.64, -0.05, 0.71, 0.07, BLUE.lightened(0.08))
			_c(m, 0.14, 0.7, -0.12, 0.98, 0.14, SKIN)
			_c(m, 0.165, 0.9, -0.16, 1.04, 0.12, HAIR)
			_c(m, 0.165, 0.42, -0.22, 0.96, -0.1, HAIR)
			_b(m, 0.12, 0.62, -0.12, 0.17, 0.92, 0.04, HAIR.darkened(0.08))
			_b(m, 0.05, 0.8, 0.14, 0.08, 0.85, 0.15, DARK)
			# one arm combs the long hair, the other holds on
			m.beam(Vector3(0.17, 0.6, 0.0), Vector3(0.3, 0.72, 0.12), 0.09, BLUE)
			m.beam(Vector3(0.3, 0.72, 0.12), Vector3(0.21, 0.92, 0.04), 0.08, SKIN)
			m.box(Vector3(0.17, 0.88, -0.02), Vector3(0.21, 1.02, 0.1), GOLD_LIGHT, true)
			m.beam(Vector3(-0.17, 0.6, 0.0), Vector3(-0.26, 0.42, 0.1), 0.09, BLUE)
			m.beam(Vector3(-0.26, 0.42, 0.1), Vector3(-0.15, 0.28, 0.18), 0.08, SKIN)
		&"lion":
			_c(m, 0.2, 0.0, -0.3, 0.34, 0.06, GOLD)
			_b(m, 0.1, 0.0, -0.1, 0.26, 0.16, 0.24, GOLD.darkened(0.06))
			_c(m, 0.17, 0.2, -0.14, 0.62, 0.16, GOLD)
			_b(m, 0.04, 0.0, 0.1, 0.16, 0.42, 0.22, GOLD_LIGHT.darkened(0.08))
			_b(m, 0.04, 0.0, 0.2, 0.17, 0.09, 0.32, GOLD_LIGHT)
			_c(m, 0.29, 0.5, -0.2, 1.0, 0.1, HAIR.lightened(0.05))
			_c(m, 0.24, 0.42, -0.12, 0.56, 0.16, HAIR)
			_c(m, 0.17, 0.6, 0.06, 0.92, 0.3, GOLD_LIGHT)
			_c(m, 0.1, 0.6, 0.28, 0.72, 0.38, GOLD_LIGHT.lightened(0.15))
			_c(m, 0.05, 0.7, 0.36, 0.75, 0.4, DARK)
			_b(m, 0.07, 0.78, 0.29, 0.11, 0.83, 0.31, DARK)
			_b(m, 0.18, 0.94, -0.02, 0.27, 1.04, 0.08, GOLD)
			_c(m, 0.15, 1.0, -0.12, 1.08, 0.14, GOLD_LIGHT)
			for x: float in [-0.13, 0.0, 0.13]:
				m.box(Vector3(x - 0.03, 1.08, 0.06), Vector3(x + 0.03, 1.2, 0.12), GOLD_LIGHT, true)
				m.box(Vector3(x - 0.03, 1.08, -0.11), Vector3(x + 0.03, 1.16, -0.05), GOLD_LIGHT, true)
			m.beam(Vector3(0.12, 0.1, -0.3), Vector3(0.34, 0.42, -0.4), 0.07, GOLD)
			m.box(Vector3(0.28, 0.4, -0.47), Vector3(0.41, 0.54, -0.34), HAIR, true)
		&"dolphin":
			var sea := Color("#4f93b0", 0.0)
			var pale := Color("#cfe3e6", 0.0)
			for part: Array in [[0.05, -0.12, 0.16, 0.1], [0.16, -0.12, 0.18, 0.13], [0.32, -0.06, 0.2, 0.16], [0.5, 0.04, 0.2, 0.17], [0.66, 0.18, 0.18, 0.16], [0.74, 0.34, 0.15, 0.14]]:
				_c(m, part[3], float(part[0]) - 0.1, float(part[1]) - 0.17, float(part[0]) + 0.16, float(part[1]) + 0.17, sea)
			_c(m, 0.11, 0.3, 0.1, 0.52, 0.24, pale)
			_c(m, 0.12, 0.5, 0.2, 0.6, 0.42, pale)
			_c(m, 0.065, 0.66, 0.48, 0.76, 0.68, sea.lightened(0.08))
			_c(m, 0.06, 0.62, 0.48, 0.66, 0.64, pale)
			_b(m, 0.13, 0.74, 0.32, 0.155, 0.79, 0.37, DARK)
			_limb(m, Vector3(0.14, 0.42, 0.12), Vector3(0.42, 0.2, 0.0), 0.1, sea.darkened(0.12))
			m.beam(Vector3(0, 0.72, -0.02), Vector3(0, 0.92, -0.24), 0.1, sea.darkened(0.12))
			_limb(m, Vector3(0.02, 0.02, -0.2), Vector3(0.26, -0.02, -0.38), 0.1, sea.darkened(0.12))
			_c(m, 0.22, 0.0, 0.0, 0.07, 0.24, Color("#eef6f4", 0.0))
		&"seahorse":
			var ring: Array[Vector2] = [Vector2(0.24, -0.02), Vector2(0.1, 0.1), Vector2(0.06, 0.26), Vector2(0.18, 0.36), Vector2(0.3, 0.28), Vector2(0.24, 0.2)]
			for i: int in ring.size() - 1:
				m.beam(Vector3(0, ring[i].x, ring[i].y - 0.1), Vector3(0, ring[i + 1].x, ring[i + 1].y - 0.1), 0.15 - i * 0.015, GOLD if i % 2 else GOLD_LIGHT)
			for i: int in 5:
				_c(m, 0.11 + 0.025 * sin(i * 0.8), 0.22 + i * 0.12, -0.2 + 0.03 * i, 0.33 + i * 0.12, 0.06 + 0.03 * i, GOLD_LIGHT if i % 2 else GOLD)
			_c(m, 0.12, 0.8, -0.08, 1.06, 0.22, GOLD_LIGHT)
			_c(m, 0.06, 0.82, 0.2, 0.92, 0.46, GOLD)
			_c(m, 0.08, 0.8, 0.44, 0.94, 0.52, GOLD_LIGHT)
			_b(m, 0.11, 0.94, 0.08, 0.14, 1.0, 0.14, DARK)
			for i: int in 5:
				_c(m, 0.035, 1.1 - i * 0.16, -0.18 - 0.05 * (i % 2), 1.22 - i * 0.16, -0.04 - 0.05 * i, GOLD_DARK)
			_limb(m, Vector3(0.1, 0.55, -0.1), Vector3(0.38, 0.68, -0.28), 0.12, GOLD)
			_limb(m, Vector3(0.1, 0.48, -0.1), Vector3(0.32, 0.5, -0.26), 0.1, GOLD_DARK)
		&"bear":
			var fur := Color("#7a4d2e", 0.0)
			_c(m, 0.23, 0.0, -0.3, 0.5, 0.12, fur)
			_c(m, 0.16, 0.06, 0.1, 0.42, 0.15, fur.lightened(0.14))
			_b(m, 0.08, 0.0, 0.06, 0.27, 0.13, 0.32, fur.darkened(0.08))
			_b(m, 0.11, 0.03, 0.32, 0.24, 0.12, 0.33, fur.lightened(0.2))
			_c(m, 0.2, 0.46, -0.22, 0.86, 0.12, fur)
			_c(m, 0.1, 0.52, 0.1, 0.68, 0.24, fur.lightened(0.2))
			_c(m, 0.05, 0.63, 0.22, 0.69, 0.26, DARK)
			_b(m, 0.08, 0.7, 0.12, 0.12, 0.75, 0.13, DARK)
			_b(m, 0.12, 0.84, -0.12, 0.22, 0.95, -0.02, fur.darkened(0.08))
			_limb(m, Vector3(0.22, 0.42, -0.02), Vector3(0.13, 0.28, 0.3), 0.13, fur.darkened(0.04))
			# the pot, and what comes over its edge
			_c(m, 0.13, 0.14, 0.2, 0.36, 0.44, Color("#c98a3a", 0.0))
			_c(m, 0.15, 0.34, 0.18, 0.39, 0.46, Color("#a86c2a", 0.0))
			_c(m, 0.1, 0.38, 0.23, 0.41, 0.41, Color("#f2b632", 0.0))
			m.box(Vector3(0.03, 0.22, 0.44), Vector3(0.09, 0.4, 0.47), Color("#f2b632", 0.0), true)
		&"herring":
			for part: Array in [[0.3, 0.42, 0.1, 0.12], [0.18, 0.3, 0.17, 0.2], [0.02, 0.18, 0.19, 0.25], [-0.16, 0.02, 0.18, 0.24], [-0.3, -0.16, 0.12, 0.17]]:
				var mid := 0.38
				_c(m, part[2], mid - float(part[3]), part[0], mid + float(part[3]), part[1], GOLD)
				_c(m, float(part[2]) + 0.012, mid - 0.06, part[0], mid + float(part[3]) * 0.55, part[1], GOLD_LIGHT)
			_c(m, 0.05, 0.28, 0.4, 0.36, 0.46, GOLD_DARK)
			_b(m, 0.165, 0.42, 0.2, 0.2, 0.51, 0.29, WHITE)
			_b(m, 0.2, 0.44, 0.23, 0.21, 0.49, 0.28, DARK)
			_c(m, 0.04, 0.36, -0.44, 0.62, -0.28, GOLD_DARK)
			_c(m, 0.04, 0.12, -0.44, 0.4, -0.28, GOLD_DARK)
			_c(m, 0.035, 0.6, -0.5, 0.7, -0.38, GOLD_DARK)
			_c(m, 0.035, 0.04, -0.5, 0.14, -0.38, GOLD_DARK)
			_c(m, 0.035, 0.62, -0.12, 0.76, 0.12, GOLD_DARK)
			_limb(m, Vector3(0.18, 0.3, 0.06), Vector3(0.32, 0.18, -0.06), 0.08, GOLD_DARK)
			_c(m, 0.06, 0.0, -0.08, 0.16, 0.08, WOOD)
		&"unicorn":
			_c(m, 0.17, 0.08, -0.36, 0.42, 0.1, WHITE)
			_b(m, 0.07, 0.0, -0.36, 0.16, 0.14, -0.2, WHITE.darkened(0.08))
			_c(m, 0.14, 0.3, -0.04, 0.68, 0.2, WHITE)
			_c(m, 0.11, 0.6, 0.04, 0.98, 0.26, WHITE)
			_c(m, 0.12, 0.84, 0.08, 1.06, 0.34, WHITE)
			_c(m, 0.085, 0.78, 0.3, 0.94, 0.52, WHITE.darkened(0.04))
			_c(m, 0.07, 0.78, 0.5, 0.88, 0.54, Color("#d9b7a8", 0.0))
			_b(m, 0.115, 0.93, 0.26, 0.135, 0.98, 0.31, DARK)
			_b(m, 0.05, 1.05, 0.08, 0.1, 1.17, 0.14, WHITE.darkened(0.06))
			m.beam(Vector3(0, 1.0, 0.3), Vector3(0, 1.42, 0.52), 0.07, GOLD_LIGHT)
			m.beam(Vector3(0, 1.0, 0.3), Vector3(0, 1.22, 0.415), 0.1, GOLD)
			for i: int in 5:
				_c(m, 0.05, 1.0 - i * 0.15, -0.06 - i * 0.02, 1.14 - i * 0.15, 0.12 - i * 0.03, GOLD if i % 2 else GOLD_LIGHT)
			# rearing: the fore legs in the air
			_limb(m, Vector3(0.1, 0.42, 0.16), Vector3(0.13, 0.5, 0.42), 0.1, WHITE)
			_limb(m, Vector3(0.13, 0.5, 0.42), Vector3(0.13, 0.3, 0.52), 0.08, WHITE.darkened(0.05))
			_b(m, 0.09, 0.22, 0.48, 0.17, 0.3, 0.57, GOLD)
			m.beam(Vector3(0, 0.38, -0.36), Vector3(0, 0.12, -0.54), 0.13, GOLD)
		&"governor":
			var coat := Color("#8a5834", 0.0)
			_b(m, 0.03, 0.0, -0.08, 0.14, 0.26, 0.06, coat.darkened(0.25))
			_c(m, 0.19, 0.2, -0.14, 0.4, 0.12, coat)
			_c(m, 0.17, 0.38, -0.12, 0.7, 0.12, coat)
			_c(m, 0.05, 0.3, 0.12, 0.68, 0.14, GOLD)
			_c(m, 0.18, 0.4, -0.13, 0.45, 0.13, coat.darkened(0.35))
			_c(m, 0.14, 0.7, -0.12, 0.96, 0.14, coat.lightened(0.18))
			_c(m, 0.15, 0.7, 0.06, 0.8, 0.16, coat.darkened(0.3))
			_c(m, 0.04, 0.8, 0.14, 0.86, 0.19, coat.lightened(0.18))
			_b(m, 0.06, 0.86, 0.14, 0.09, 0.9, 0.15, DARK)
			_c(m, 0.17, 0.72, -0.18, 0.94, -0.1, coat.darkened(0.3))
			_c(m, 0.29, 0.95, -0.24, 1.0, 0.26, coat.darkened(0.3))
			_c(m, 0.16, 1.0, -0.13, 1.14, 0.12, coat.darkened(0.3))
			_c(m, 0.165, 1.0, -0.135, 1.04, 0.125, GOLD)
			m.beam(Vector3(0.14, 1.06, 0.06), Vector3(0.24, 1.26, -0.16), 0.1, WHITE)
			m.beam(Vector3(0.24, 1.26, -0.16), Vector3(0.22, 1.2, -0.36), 0.08, WHITE.darkened(0.06))
			# there: new land, or at least lunch
			m.beam(Vector3(0.2, 0.62, 0.0), Vector3(0.22, 0.68, 0.34), 0.11, coat)
			m.beam(Vector3(0.22, 0.68, 0.34), Vector3(0.22, 0.7, 0.54), 0.06, coat.lightened(0.18))
			m.beam(Vector3(-0.2, 0.62, 0.0), Vector3(-0.32, 0.44, 0.04), 0.11, coat)
			m.beam(Vector3(-0.32, 0.44, 0.04), Vector3(-0.17, 0.4, 0.1), 0.09, coat)
			_b(m, 0.13, 0.64, -0.1, 0.24, 0.72, 0.1, GOLD)
		&"spoon":
			_c(m, 0.3, 0.0, -0.26, 0.1, 0.26, BLUE)
			_c(m, 0.24, 0.08, -0.2, 0.17, 0.2, BLUE.lightened(0.08))
			_b(m, 0.27, 0.0, 0.2, 0.34, 0.1, 0.28, GOLD)
			_b(m, 0.27, 0.0, -0.28, 0.34, 0.1, -0.2, GOLD)
			m.beam(Vector3(0, 0.2, -0.2), Vector3(0, 0.62, 0.12), 0.09, GOLD_LIGHT)
			_c(m, 0.14, 0.58, 0.02, 0.94, 0.1, GOLD_LIGHT)
			_c(m, 0.18, 0.64, 0.03, 0.88, 0.11, GOLD_LIGHT)
			_c(m, 0.12, 0.66, 0.1, 0.86, 0.125, GOLD_DARK)
			_c(m, 0.06, 0.14, -0.26, 0.24, -0.14, GOLD)


static func lantern(m: MeshBuilder, what: StringName) -> void:
	# [half of its width, height of the glass, roof, metal]
	var kind: Array = {&"iron": [0.1, 0.22, 1, Color("#3d3c3e", 0.0)], &"brass": [0.12, 0.26, 1, GOLD_DARK], &"slim": [0.1, 0.38, 2, GOLD_DARK],
		&"round": [0.15, 0.3, 2, GOLD], &"harbour": [0.15, 0.42, 3, GOLD], &"palace": [0.21, 0.5, 4, GOLD_LIGHT]}[what]
	var w: float = kind[0]
	var tall: float = kind[1]
	var roof: int = kind[2]
	var metal: Color = kind[3]
	_c(m, w + 0.03, 0.0, -w - 0.03, 0.06, w + 0.03, metal)
	_c(m, w - 0.02, 0.06, -w + 0.02, 0.06 + tall, w - 0.02, LAMP)
	if what == &"harbour" or what == &"palace":  # wider at the top
		_c(m, w + 0.03, 0.06 + tall * 0.5, -w - 0.03, 0.06 + tall, w + 0.03, LAMP)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.beam(Vector3(x * w, 0.05, z * w), Vector3(x * (w + 0.02), 0.08 + tall, z * (w + 0.02)), 0.045, metal)
	var y := 0.06 + tall
	for i: int in roof:
		var r := (w + 0.07) * (1.0 - i / float(roof + 0.6))
		_c(m, r, y, -r, y + 0.075, r, metal if i % 2 == 0 else metal.darkened(0.12))
		y += 0.075
	_c(m, 0.035, y, -0.035, y + 0.1, 0.035, metal)
	if what == &"palace":
		_c(m, 0.12, y + 0.05, -0.03, y + 0.1, 0.03, GOLD_LIGHT)
		_c(m, 0.035, y + 0.1, -0.035, y + 0.24, 0.035, GOLD_LIGHT)
		for i: int in 4:
			var out := Vector3(cos(i * PI / 2.0 + PI / 4.0), 0, sin(i * PI / 2.0 + PI / 4.0))
			m.beam(out * (w + 0.05) * 1.35 + Vector3(0, 0.06 + tall, 0), out * (w + 0.12) * 1.35 + Vector3(0, 0.2 + tall, 0), 0.05, GOLD)


## 24 × 9 cells of 7 cm.
static func pennant(m: MeshBuilder, what: StringName) -> void:
	const W := 24
	const H := 9
	const S := 0.07
	for r: int in H:
		var off := absi(r - 4)
		for c: int in W:
			var color := CREAM
			match what:
				&"band":
					if c >= W - (4 - off) * 2 + 0 and off < 4:
						continue
					color = FLAG_GOLD if off == 4 or off == 1 or off == 0 else FLAG_BLUE
				&"cream_tail":
					if c >= W - (4 - off) * 2:
						continue
					color = FLAG_GOLD if off == 4 or c == 0 or c >= W - (4 - off) * 2 - 1 else CREAM
				&"wedge":
					if c >= W - off * 5:
						continue
					color = FLAG_TEAL if c < 7 + (4 - off) * 2 else CREAM
				&"fringe":
					if off == 4 and c % 2 or c == W - 1 and r % 2:
						continue
					color = FLAG_BLUE.lightened(0.18) if off == 4 or c >= W - 2 else FLAG_BLUE
					if c in range(5, 10) and Vector2(c - 7, r - 4).length() < 2.3:
						color = FLAG_GOLD
				&"tails":
					# three tongues
					if c > 9 and r % 3 == 2 or c > 20 - off:
						continue
					color = FLAG_GOLD if r % 3 == 1 and c > 6 else FLAG_GREEN
				&"chess_tail":
					if c >= W - (4 - off) * 2:
						continue
					@warning_ignore("integer_division")
					color = FLAG_BLUE if (c / 3 + r / 3) % 2 else CREAM
			var y := (4.5 - r) * S
			m.quad(Vector3(0, y, c * S), Vector3(0, y, (c + 1) * S), Vector3(0, y - S, (c + 1) * S), Vector3(0, y - S, c * S), Vector3.RIGHT, color)


## A carved board of 1 × 0.5 m.
static func board(m: MeshBuilder, what: StringName) -> void:
	var gilded := what == &"scrolls"
	if not gilded:
		for i: int in 5:
			var half: float = [0.5, 0.5, 0.45, 0.36, 0.22][i]
			_c(m, half, i * 0.1, -0.03, i * 0.1 + 0.1, 0.05, WOOD if i % 2 else WOOD.darkened(0.08))
			_c(m, half + 0.025, i * 0.1 + (0.07 if i == 4 else 0.0), -0.02, i * 0.1 + 0.1, 0.04, GOLD)
		_c(m, 0.52, -0.02, -0.05, 0.035, 0.05, GOLD)
	var f := -0.07
	match what:
		&"sun_board":
			var c := Vector3(0, 0.24, f)
			m.box(c - Vector3(0.1, 0.1, 0.02), c + Vector3(0.1, 0.1, 0.04), GOLD_LIGHT, true)
			for i: int in 12:
				var a := i * TAU / 12.0
				var d := Vector3(cos(a), sin(a), 0)
				m.beam(c + d * 0.13, c + d * (0.23 if i % 2 == 0 else 0.18), 0.03, GOLD_LIGHT)
		&"ship_board":
			for part: Array in [[-0.2, 0.1, 0.2, 0.14], [-0.16, 0.06, 0.16, 0.1], [-0.02, 0.14, 0.02, 0.34], [-0.13, 0.17, 0.13, 0.23], [-0.1, 0.25, 0.1, 0.3], [0.17, 0.14, 0.24, 0.18], [-0.06, 0.37, 0.06, 0.4], [-0.06, 0.4, -0.03, 0.44], [-0.015, 0.4, 0.015, 0.45], [0.03, 0.4, 0.06, 0.44]]:
				m.box(Vector3(part[0], part[1], f), Vector3(part[2], part[3], 0.0), GOLD_LIGHT, true)
			for i: int in 7:
				m.box(Vector3(-0.35 + i * 0.1, 0.035 + 0.015 * (i % 2), f), Vector3(-0.28 + i * 0.1, 0.055 + 0.015 * (i % 2), 0.0), GOLD, true)
		&"horses_board":
			for part: Array in [[0.06, 0.32, 0.14, 0.4], [0.02, 0.33, 0.07, 0.36], [0.1, 0.24, 0.17, 0.33], [0.08, 0.14, 0.16, 0.25], [0.11, 0.07, 0.17, 0.15], [0.05, 0.05, 0.13, 0.09], [0.17, 0.24, 0.24, 0.3], [0.09, 0.4, 0.13, 0.43]]:
				_b(m, part[0], part[1], f, part[2], part[3], 0.0, GOLD_LIGHT)
		&"scrolls":
			_c(m, 0.5, 0.0, -0.05, 0.07, 0.05, GOLD)
			_c(m, 0.1, 0.07, f, 0.34, 0.03, GOLD_LIGHT)
			_c(m, 0.13, 0.12, f + 0.01, 0.28, 0.03, GOLD_LIGHT)
			_c(m, 0.05, 0.34, f, 0.48, 0.02, GOLD)
			_c(m, 0.09, 0.4, f + 0.01, 0.44, 0.02, GOLD_LIGHT)
			for turn: Array in [[0.24, 0.17, 0.09], [0.38, 0.12, 0.06], [0.22, 0.34, 0.06]]:
				for i: int in 7:
					var a := i * TAU / 8.0 + 0.6
					var b := (i + 1) * TAU / 8.0 + 0.6
					var c := Vector3(turn[0], turn[1], -0.02)
					var r: float = turn[2]
					_limb(m, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, 0.045, GOLD if i % 2 else GOLD_LIGHT)
