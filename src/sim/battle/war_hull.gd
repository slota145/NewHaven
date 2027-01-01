class_name WarHull
extends RefCounted
## What cannonballs can hit of a kind of ship: the outline of its hull at the water, how high its sides are, how far up the
## sails go, and what it bears. In metres; the ship looks towards +z, y = 0 is the water.

var half_long := 10.0
var half_width := 3.0
## The top of the side amidships, behind this z that of the stern deck, before that one the bow's.
var rail := 2.8
var stern_from := -5.0
var stern_rail := 4.0
var bow_from := 6.0
var bow_rail := 3.2
var rig_top := 14.0
## Points it bears before its captain has had enough.
var strength := 110
var guns := 4
## How much faster than others with our own captain, and whether it has only the one gun at its bow.
var quick := 1.1
var bow_gun := false
## How much faster it turns than others of its length (ShipDef.nimble).
var nimble := 1.0
## Our other ships load quicker beside it (SeaBattle.pace).
var admiral := false

static var _known: Dictionary[StringName, WarHull] = {}


static func of(kind: StringName) -> WarHull:
	if not _known.has(kind):
		var h := WarHull.new()
		if kind == &"galleon":
			h.half_long = 13.2
			h.half_width = 3.8
			h.rail = 3.3
			h.stern_from = -5.4
			h.stern_rail = 5.0
			h.bow_from = 7.2
			h.bow_rail = 4.2
			h.rig_top = 18.0
			h.strength = 160
			h.guns = 6
			h.quick = 1.0
		elif kind == &"schooner":
			h.half_long = 6.4
			h.half_width = 1.8
			h.rail = 1.8
			h.stern_from = -3.0
			h.stern_rail = 2.1
			h.bow_from = 3.6
			h.bow_rail = 2.1
			h.rig_top = 11.5
			h.strength = 75
			h.guns = 2
			h.quick = 1.3
		elif kind == &"gunboat":
			h.half_long = 5.2
			h.half_width = 1.85
			h.rail = 1.35
			h.stern_from = -3.4
			h.stern_rail = 1.6
			h.bow_from = 2.8
			h.bow_rail = 1.6
			h.rig_top = 9.0
			h.strength = 65
			h.guns = 1
			h.quick = 1.15
			h.bow_gun = true
		elif kind == &"frigate":
			h.half_long = 13.2
			h.half_width = 3.4
			h.rail = 3.1
			h.stern_from = -6.4
			h.stern_rail = 4.0
			h.bow_from = 8.0
			h.bow_rail = 3.4
			h.rig_top = 20.0
			h.strength = 130
			h.guns = 8
			h.quick = 1.25
			h.nimble = 1.1
		elif kind == &"corvette":
			h.half_long = 10.4
			h.half_width = 2.9
			h.rail = 2.4
			h.stern_from = -6.5
			h.stern_rail = 2.7
			h.bow_from = 6.5
			h.bow_rail = 2.7
			h.rig_top = 15.0
			h.strength = 100
			h.guns = 4
			h.quick = 1.2
			h.nimble = 1.7
		elif kind == &"fluyt":
			h.half_long = 11.9
			h.half_width = 3.5
			h.rail = 3.1
			h.stern_from = -5.4
			h.stern_rail = 4.6
			h.bow_from = 7.0
			h.bow_rail = 3.5
			h.rig_top = 16.0
			h.strength = 125
			h.guns = 4
			h.quick = 0.85
			h.nimble = 0.85
		elif kind == &"carrack":
			h.half_long = 12.7
			h.half_width = 3.95
			h.rail = 3.0
			h.stern_from = -4.6
			h.stern_rail = 5.6
			h.bow_from = 7.2
			h.bow_rail = 6.0
			h.rig_top = 19.0
			h.strength = 210
			h.guns = 6
			h.quick = 0.8
			h.nimble = 0.75
		elif kind == &"liner":
			h.half_long = 16.4
			h.half_width = 4.5
			h.rail = 4.9
			h.stern_from = -7.2
			h.stern_rail = 7.0
			h.bow_from = 9.6
			h.bow_rail = 5.7
			h.rig_top = 27.0
			h.strength = 190
			h.guns = 16
			h.quick = 0.85
			h.nimble = 0.8
			h.admiral = true
		elif kind == &"raven":
			h.strength = 115
			h.quick = 1.15
		_known[kind] = h
	return _known[kind]


func top(z: float) -> float:
	return stern_rail if z < stern_from else bow_rail if z > bow_from else rail


## Half of the width there (0 = before the bow or behind the stern).
func width(z: float) -> float:
	if absf(z) >= half_long:
		return 0.0
	var t := maxf(absf(z) / half_long - 0.4, 0.0) / 0.6
	return half_width * pow(1.0 - pow(t, 2.4), 0.6 if z > 0.0 else 0.25)


## A place in the ship's own space: x to its left (+x), y up, z ahead.
static func within(p: Vector3, at: Vector2, yaw: float) -> Vector3:
	var d := Vector2(p.x, p.z) - at
	return Vector3(d.x * cos(yaw) - d.y * sin(yaw), p.y, d.x * sin(yaw) + d.y * cos(yaw))


static func out_of(p: Vector3, at: Vector2, yaw: float) -> Vector3:
	return Vector3(at.x + p.x * cos(yaw) + p.z * sin(yaw), p.y, at.y - p.x * sin(yaw) + p.z * cos(yaw))
