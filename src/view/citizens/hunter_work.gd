class_name HunterWork
extends RefCounted
## How hunters on a hunt (Hunt) are seen: where each of them is, in which pose, with the arrow in the air and the game on
## the pole between them. CitizensView draws what comes out.

## How far apart the two walk with a deer on the pole, and beside each other otherwise (m).
const POLE := 2.5
const BESIDE := 0.7
const SNEAK_STEP := 1.0
## On the right shoulder.
const SHOULDER := Vector3(0.2, 1.42, 0.0)


## The place on a way, also before its beginning.
static func _along(walk: Walk, at: float, size: int) -> Vector2:
	if at >= 0.0 or walk.cells.size() < 2:
		return walk.point(at, size)
	var a := walk.point(0.0, size)
	return a + (a - walk.point(1.0, size)) * -at


## Returns [place as CitizensView.position_of gives it, pose of citizen.gdshader].
static func look(view: CitizensView, sim: Simulation, c: Citizen, h: Hunt, time: float) -> Array:
	var size := sim.region.size
	var second := h.party.find(c.id) > 0
	var prey: Animal = sim.wildlife.animals.get(h.prey)
	if c.walk:
		var p := c.walk.progress(time)
		var on_pole := h.stage == Hunt.Stage.CARRY and Hunt.big(h.kind)
		var back := (POLE if on_pole else 1.1) if second else 0.0
		var a := _along(c.walk, p - back - 0.4, size) if on_pole else c.walk.point(maxf(p - back - 0.4, 0.0), size)
		var b := _along(c.walk, minf(p - back + 0.4, c.walk.cells.size() - 1.0), size) if on_pole else c.walk.point(clampf(p - back + 0.4, 0.0, c.walk.cells.size() - 1.0), size)
		var dir := b - a
		if dir.length_squared() < 0.001:
			dir = c.walk.point(1.0, size) - c.walk.point(0.0, size)
		var pos := (a + b) * 0.5
		if second and not on_pole:
			pos += Vector2(-dir.y, dir.x).normalized() * BESIDE
		var step := fposmod(p - back, 1000.0)
		var pose := 1.0 + fmod(step / CitizensView.STEP_LENGTH, 1.0)
		if c.act == Citizen.Act.STALK:
			pose = 56.0 + fmod(step / SNEAK_STEP, 1.0) * 0.99
		elif on_pole:
			pose = 54.0 + fmod(step / CitizensView.STEP_LENGTH, 1.0) * 0.99
		return [Vector4(pos.x, view.ground_at(pos), pos.y, atan2(dir.x, dir.y)), pose]
	var at := Walk.centre(c.cell, size)
	var goal := prey.at(time) if prey else at + Vector2.DOWN
	if h.stage == Hunt.Stage.SHOT and not h.hit:
		goal = Vector2(h.mark) * 0.01
	var to := goal - at
	if to.length_squared() < 0.01:
		to = Vector2.DOWN
	if h.stage == Hunt.Stage.TIE and prey:
		# on both sides of it
		var yaw := view.wildlife.yaw_of(prey.id) if view.wildlife else 0.0
		var side := Vector2(cos(yaw), -sin(yaw)) * (0.95 if Hunt.big(h.kind) else 0.5) * (-1.0 if second else 1.0)
		var pos := goal + side
		return [Vector4(pos.x, view.ground_at(pos), pos.y, atan2(-side.x, -side.y)), 60.0 + fmod(Time.get_ticks_msec() / 1300.0 + (0.5 if second else 0.0), 1.0) * 0.99]
	if second:
		at += Vector2(-to.y, to.x).normalized() * 1.1 - to.normalized() * 0.4
	var place := Vector4(at.x, view.ground_at(at), at.y, atan2(to.x, to.y))
	match h.stage:
		Hunt.Stage.AIM:
			return [place, 56.0 if second else 58.0 + draw((time - h.since) / Hunting.AIM_TICKS)]
		Hunt.Stage.SHOT:
			return [place, 56.0 if second else 59.0]
	return [place, 56.0 if c.act == Citizen.Act.STALK or c.act == Citizen.Act.AIM else 0.0]


## How far the bow is drawn (0..0.99) in the course of aiming: takes an arrow, lifts the bow, draws and holds.
static func draw(part: float) -> float:
	return clampf(0.4 * smoothstep(0.1, 0.4, part) + 0.59 * smoothstep(0.45, 0.8, part), 0.0, 0.99)


## The arrow after a shot; it stays in the ground when it missed. Empty = none to be seen.
static func arrow(view: CitizensView, sim: Simulation, h: Hunt, time: float) -> Array[Transform3D]:
	if h.stage != Hunt.Stage.SHOT:
		return []
	var c: Citizen = sim.population.citizens.get(h.party[0])
	if c == null:
		return []
	var t := (time - h.since) / WildlifeView.ARROW_TICKS
	if t >= 1.0 and h.hit:
		return []
	var from2 := Walk.centre(c.cell, sim.region.size)
	var to2 := Vector2(h.mark) * 0.01
	var ahead := (to2 - from2).normalized()
	var from := Vector3(from2.x + ahead.x * 0.8, view.ground_at(from2) + 0.85, from2.y + ahead.y * 0.8)
	var to := Vector3(to2.x, view.ground_at(to2) + (0.6 if h.hit else 0.12), to2.y)
	return [fly(from, to, minf(t, 1.0))]


## Something shot from one place to another, in a low bow, pointing where it goes.
static func fly(from: Vector3, to: Vector3, t: float) -> Transform3D:
	var high := from.distance_to(to) * 0.05
	var at := from.lerp(to, t) + Vector3.UP * high * 4.0 * t * (1.0 - t)
	var dir := (to - from) + Vector3.UP * high * 4.0 * (1.0 - 2.0 * t)
	return Transform3D(Basis.looking_at(-dir.normalized(), Vector3.UP), at)


## The game being carried: [model, transform, data for animal.gdshader], and where the pole is (null = no pole).
static func carried(h: Hunt, first: Transform3D, second: Transform3D) -> Array:
	var model := WildlifeView.model_of(h.kind, h.female, true)
	if not Hunt.big(h.kind):
		# head down from the belt
		return [model, first * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.36, 0.72, -0.12)), Color(0, 0.3, 0, 0), null]
	var a := first * SHOULDER
	var b := second * SHOULDER
	var pole := Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), (a + b) * 0.5)
	# upside down, the feet tied to the pole
	var hangs := pole * Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 0.04, -0.05 if h.kind == Animal.Kind.BOAR else -0.18))
	return [model, hangs, Color(0, 0.42 if h.kind == Animal.Kind.DEER else 0.0, 0, 0), pole]
