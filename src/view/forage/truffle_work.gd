class_name TruffleWork
extends RefCounted
## How a walk for truffles looks (Truffles): the sow pulls ahead on the leash with her nose on the ground, digs under a tree,
## the keeper hauls her away at the last moment and kneels down for the truffle, or stands there and thinks about it.
## PigsView draws the sow from this, CitizensView the keeper, the leash and what is found.

## Poses of citizen.gdshader: walking on a leash (.0 = standing), hauling, on both knees, thinking.
const LEASH := 226.0
const HAUL := 160.0
const KNEEL := 60.0
const THINK := 84.0
## How far ahead of the keeper the sow goes (m), and from her middle to her collar and to her snout.
const AHEAD := 2.0
const COLLAR := Vector3(0, 0.78, 0.5)
const SNOUT := 0.92
## From the trunk to the hole, from there to the keeper.
const HOLE := 0.85
const KEEPER := 1.05
## The parts of the digging, 0..1.
const DIGS := 0.12
const HAULS := 0.42
const FREE := 0.62
const DONE := 0.93
const DARK := Color("#3b2a20", 0.0)
const LIGHT := Color("#5d4636", 0.0)
const FLESH := Color("#8a6a50", 0.0)
const VEIN := Color("#e6d3b4", 0.0)
const EARTH := Color("#4f3824", 0.0)


static func hole(o: Truffles.Outing, size: int) -> Vector2:
	var trunk := Walk.centre(o.tree, size)
	return trunk + (Walk.centre(o.cell, size) - trunk).normalized() * HOLE


static func part(o: Truffles.Outing, time: float) -> float:
	return clampf((time - o.since) / Truffles.DIG, 0.0, 1.0) if o.since >= 0 else 0.0


## Where the sow stands while she digs, and her direction.
static func sow_place(o: Truffles.Outing, size: int, u: float) -> Vector3:
	var h := hole(o, size)
	var out := (Walk.centre(o.cell, size) - Walk.centre(o.tree, size)).normalized()
	var side := out.rotated(PI * 0.5 if o.tree % 2 else -PI * 0.5)
	var back := 0.55 * smoothstep(HAULS + 0.08, FREE, u)
	var at := h + side * (SNOUT + back)
	return Vector3(at.x, at.y, atan2(-side.x, -side.y))


## Where the sow walks: ahead of the keeper, from one side of the way to the other, at last to the hole.
static func sow_walk(c: Citizen, o: Truffles.Outing, time: float, size: int) -> Vector2:
	var p := c.walk.progress(time)
	var last := c.walk.cells.size() - 1.0
	var at := c.walk.point(minf(p + AHEAD, last), size)
	var way := (at - c.walk.point(maxf(minf(p + AHEAD, last) - 0.8, 0.0), size)).normalized()
	at += way.orthogonal() * 0.32 * sin(p * 0.9)
	if o.tree >= 0 and p + AHEAD > last:
		var goal := sow_place(o, size, 0.0)
		at = at.lerp(Vector2(goal.x, goal.y), smoothstep(0.0, 1.0, (p + AHEAD - last) / AHEAD))
	return at


## Where the keeper stands while she digs, and the direction.
static func keeper_place(o: Truffles.Outing, size: int, u: float) -> Vector3:
	var h := hole(o, size)
	var out := (Walk.centre(o.cell, size) - Walk.centre(o.tree, size)).normalized()
	var at := h + out * (KEEPER - 0.35 * smoothstep(FREE - 0.02, FREE + 0.06, u) * (1.0 - smoothstep(DONE - 0.03, 1.0, u)) * float(o.last != 0))
	at = Walk.centre(o.cell, size).lerp(at, smoothstep(0.0, DIGS, u))
	return Vector3(at.x, at.y, atan2(-out.x, -out.y))


static func pose(u: float, eaten: bool, seconds: float) -> float:
	var hauls := HAUL + fposmod(seconds / 1.9, 1.0) * 0.998
	if eaten:
		return LEASH if u < 0.3 else hauls if u < 0.68 else THINK + clampf((u - 0.68) / 0.3, 0.0, 0.998)
	return LEASH if u < HAULS or u >= DONE else hauls if u < FREE else KNEEL + fposmod(seconds * 0.7, 1.0) * 0.99


## The hand with the leash, from the feet of the keeper.
static func hand(now: float) -> Vector3:
	if now >= HAUL and now < HAUL + 1.0:
		var a := PersonPose.tug(now - HAUL)
		return (PersonPose.hand(0, a) + PersonPose.hand(1, a)) * 0.5
	if now >= LEASH:
		var a := PersonPose.Angles.new()
		a.arm = Vector2(-0.35, -1.05)
		a.elbow = Vector2(-1.2, -0.25)
		a.bend = -0.09
		return PersonPose.hand(1, a)
	return Vector3(0.3, 0.45, 0.2)


## A knobbly lump, about `r` in every direction from its middle; `cut` shows the marble inside.
static func truffle(m: MeshBuilder, at: Vector3, r: float, seed_ := 0, cut := false) -> void:
	m.box(at + Vector3(-0.8, -0.72, -0.8) * r, at + Vector3(0.8, 0.72, 0.8 if not cut else 0.45) * r, DARK)
	m.box(at + Vector3(-1.0, -0.45, -0.55) * r, at + Vector3(1.0, 0.45, 0.45) * r, DARK.lightened(0.05))
	m.box(at + Vector3(-0.5, -0.95, -0.5) * r, at + Vector3(0.5, 0.95, 0.4) * r, DARK.lightened(0.04))
	if not cut:
		m.box(at + Vector3(-0.5, -0.45, -1.0) * r, at + Vector3(0.5, 0.45, 1.0) * r, DARK.lightened(0.03))
	for i: int in 9:
		var d := Vector3(RegionGenerator.hash01(seed_ + 3, i, 1) - 0.5, RegionGenerator.hash01(seed_ + 3, i, 2) - 0.3, RegionGenerator.hash01(seed_ + 3, i, 3) - 0.5).normalized()
		if cut and d.z > 0.2:
			continue
		var p := at + d * r * 0.88
		m.box(p - Vector3.ONE * r * 0.2, p + Vector3.ONE * r * 0.2, LIGHT if i % 2 else DARK.lightened(0.09))
	if cut:
		m.box(at + Vector3(-0.7, -0.62, 0.45) * r, at + Vector3(0.7, 0.62, 0.5) * r, FLESH)
		for v: Array in [[-0.55, 0.3, 0.1, 0.42], [-0.1, -0.05, 0.6, 0.07], [-0.6, -0.35, -0.15, -0.24], [0.05, -0.5, 0.17, 0.0], [-0.35, 0.0, -0.24, 0.32], [0.3, 0.1, 0.41, 0.5]]:
			m.box(at + Vector3(v[0], v[1], 0.5) * r, at + Vector3(v[2], v[3], 0.54) * r, VEIN)


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"truffle":
			truffle(m, Vector3(0, 0.06, 0), 0.085)
		&"truffles", &"heap_truffles":
			m.box(Vector3(-0.23, -0.06, -0.15), Vector3(0.23, 0.0, 0.15), Color("#c9b98a", 0.0))
			for i: int in 6:
				truffle(m, Vector3(-0.15 + (i % 3) * 0.15, 0.05 + 0.02 * (i % 2), -0.07 + (i / 3) * 0.14), 0.075, i)
		&"truffles_big":
			for i: int in 3:
				var one := MeshBuilder.new()
				truffle(one, Vector3.ZERO, [0.4, 0.34, 0.36][i], i * 7, i == 2)
				m.append(one, Transform3D(Basis(Vector3.UP, [0.4, -0.3, 0.15][i]), [Vector3(-0.42, 0.38, -0.1), Vector3(0.12, 0.34, -0.45), Vector3(0.4, 0.34, 0.3)][i] as Vector3))
			for i: int in 3:
				m.box(Vector3(-0.5 + i * 0.2, 0.0, 0.42 + 0.05 * (i % 2)), Vector3(-0.25 + i * 0.2, 0.04, 0.66 + 0.05 * (i % 2)), Color("#7f9a3f") if i % 2 else Color("#c08a3a"))
		&"truffle_hole":
			for i: int in 11:
				var a := i * TAU / 11.0
				var r := 0.26 + 0.05 * (i % 3)
				var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
				m.box(at + Vector3(-0.08, -0.04, -0.08), at + Vector3(0.08, 0.04 + 0.03 * (i % 3), 0.08), EARTH.lightened(0.05 * (i % 3)))
			m.box(Vector3(-0.22, -0.03, -0.22), Vector3(0.22, 0.012, 0.22), EARTH.darkened(0.45))
		&"plate_truffles":
			# scrambled eggs with dark slices on top
			m.box(Vector3(-0.16, 0, -0.13), Vector3(0.16, 0.02, 0.13), WorkshopModels.LIGHT)
			m.box(Vector3(-0.11, 0.02, -0.08), Vector3(0.1, 0.05, 0.08), Color("#f3cf5a", 0.0))
			m.box(Vector3(-0.07, 0.05, -0.05), Vector3(0.06, 0.075, 0.05), Color("#f8dc7c", 0.0))
			for at: Vector3 in [Vector3(-0.05, 0.075, 0.02), Vector3(0.03, 0.075, -0.03), Vector3(0.07, 0.05, 0.05), Vector3(-0.09, 0.05, -0.05)]:
				m.box(at + Vector3(-0.024, 0, -0.024), at + Vector3(0.024, 0.012, 0.024), DARK)
				m.box(at + Vector3(-0.01, 0.012, -0.01), at + Vector3(0.012, 0.014, 0.006), VEIN)
