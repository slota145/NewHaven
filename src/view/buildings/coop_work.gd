class_name CoopWork
extends RefCounted
## What the keeper of a coop does and what lies about there: grain is scattered over the yard, the eggs are taken out of the
## nests one after another, the yard is raked, and in the evening the small door is shut behind the last hen.
## Places are in the building before turning (the yard to +z), as in BuildingDef.work_spots.

const FEEDS := Vector3(-0.75, 2.2, -65.0)
const SHUTS := Vector3(-0.72, 0.62, 215.0)
const RAKES: Array[Vector3] = [Vector3(-0.45, 1.5, -80.0), Vector3(-0.5, 2.45, -100.0), Vector3(1.5, -0.62, 180.0)]
const WAITS := Vector3(-0.4, 2.1, 0.0)
## In front of the nests.
const NEST_Z := -0.78
## Where the basket stands while the eggs go into it, beside the feet.
const GRAINS := 14
## The door of the hens is shut from this part of the evening chore on.
const SHUT_AT := 0.72


## How much of the chore is done, 0..1.
static func share(f: Flock, time: float) -> float:
	return clampf((time - f.chore_from) / maxf(f.chore_until - f.chore_from, 1.0), 0.0, 1.0)


static func place(f: Flock, time: float) -> Vector3:
	var p := share(f, time)
	match f.chore:
		Flock.Chore.FEED:
			return FEEDS
		Flock.Chore.COLLECT:
			return Vector3(CoopModels.NESTS[mini(floori(p * 3.0), 2)].x, NEST_Z, 180.0)
		Flock.Chore.TIDY:
			return RAKES[mini(floori(p * 3.0), 2)]
		Flock.Chore.CLOSE:
			return SHUTS if p > 0.4 else WAITS
	return WAITS


## The pose of citizen.gdshader.
static func pose(f: Flock, time: float, beat: float) -> float:
	match f.chore:
		Flock.Chore.FEED:
			return 32.0 + minf(beat, 0.999)
		Flock.Chore.COLLECT:
			return 9.0 + beat
		Flock.Chore.TIDY:
			return 13.0 + beat
		Flock.Chore.CLOSE:
			return 9.0 + beat if share(f, time) > 0.6 else 0.0
	return 0.0


## Whether the small door is shut.
static func shut(f: Flock, calendar: GameCalendar, time: float) -> bool:
	if f.hens.is_empty():
		return true
	var day := calendar.day(floori(time))
	var minute := calendar.minute_of_day(floori(time))
	if f.chore == Flock.Chore.CLOSE and share(f, time) >= SHUT_AT:
		return true
	return f.closed_day == day and minute >= Poultry.CLOSING or f.closed_day == day - 1 and minute < Poultry.DAY_FROM


## Eggs seen in the nests: those the keeper has in the basket already are not.
static func eggs_left(f: Flock, time: float) -> int:
	return f.eggs if f.chore != Flock.Chore.COLLECT else ceili(f.eggs * (1.0 - share(f, time)))


## What to draw: [name of CitizenMeshes.load_of, place in the building].
static func things(f: Flock, calendar: GameCalendar, time: float, here: bool) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in eggs_left(f, time):
		var nest := CoopModels.NESTS[2 - i % 3]
		@warning_ignore("integer_division")
		var k := i / 3
		var d := Vector2.ZERO if k == 0 else Vector2.from_angle(k * 2.2) * 0.1
		out.append([&"egg", Transform3D(Basis(Vector3.UP, i * 1.3), nest + Vector3(d.x, 0.03, d.y))])
	var hinge := Vector3(CoopModels.DOOR_X + CoopModels.DOOR_HALF, CoopModels.DECK, CoopModels.HOUSE.end.y + 0.11)
	out.append([&"coop_door", Transform3D(Basis(Vector3.UP, 0.0 if shut(f, calendar, time) else PI * 0.93), hinge)])
	if here and f.chore == Flock.Chore.COLLECT:
		# one egg in the hands, on its way from the nest
		var at := place(f, time)
		out.append([&"egg", Transform3D(Basis.IDENTITY, Vector3(at.x, 1.2, at.y - 0.42))])
	# grain on the ground gets less while they peck
	var left := 0.0
	if f.chore == Flock.Chore.FEED:
		left = share(f, time)
	elif f.fed_until > time:
		left = 1.0 - (time - (f.fed_until - 13.0 * 60.0)) / 60.0
	for i: int in clampi(roundi(left * GRAINS * 2.0), 0, GRAINS * 2):
		var h := absi(hash(Vector2i(i, 77)))
		out.append([&"seed", Transform3D(Basis.IDENTITY, Vector3(-2.75 + (h % 100) * 0.0165, BuildingModels.FLOOR_Y + 0.015, 1.55 + (h / 100 % 100) * 0.0125))])
	return out


## Meshes of CitizenMeshes.load_of that belong to the hens.
static func thing(b: MeshBuilder, what: StringName) -> void:
	match what:
		&"egg":
			_egg(b, Vector3.ZERO, Color("#f6ead2", 0.0))
		&"coop_door":
			# from its hinge to -x
			var w := CoopModels.DOOR_HALF * 2.0
			for i: int in 4:
				var x := -w * (i + 1) / 4.0
				var high := CoopModels.DOOR_HIGH - (0.12 if i in [0, 3] else 0.03)
				b.box(Vector3(x + 0.006, 0.02, -0.02), Vector3(x + w / 4.0 - 0.006, high, 0.02), Color("#7d5531" if i % 2 else "#89603a", 0.0), true)
			for y: float in [0.16, 0.5]:
				b.box(Vector3(-w * 0.8, y, -0.032), Vector3(0.0, y + 0.05, 0.032), HouseModels.IRON, true)
		&"hen_crate":
			# held at its middle; two heads look out
			var wood := Color("#a87846", 0.0)
			b.box(Vector3(-0.33, -0.2, -0.22), Vector3(0.33, -0.15, 0.22), wood, true)
			b.box(Vector3(-0.31, -0.15, -0.2), Vector3(0.31, -0.08, 0.2), CoopModels.STRAW)
			for x: float in [-0.33, -0.17, -0.01, 0.15, 0.29]:
				for z: float in [-0.22, 0.19]:
					b.box(Vector3(x, -0.15, z), Vector3(x + 0.04, 0.17, z + 0.03), wood, true)
			for x: float in [-0.33, 0.3]:
				b.box(Vector3(x, -0.03, -0.2), Vector3(x + 0.03, 0.02, 0.2), wood, true)
			for z: float in [-0.225, 0.185]:
				b.box(Vector3(-0.34, 0.15, z), Vector3(0.34, 0.21, z + 0.04), Color("#8a6238", 0.0), true)
			for i: int in 4:
				b.box(Vector3(-0.33 + i * 0.18, 0.17, -0.2), Vector3(-0.25 + i * 0.18, 0.2, 0.2), wood, true)
			for hen: Array in [[Vector3(-0.17, 0, 0.02), Color("#f1ece0", 0.0)], [Vector3(0.14, 0, -0.03), Color("#b35425", 0.0)]]:
				var at: Vector3 = hen[0]
				b.box(at + Vector3(-0.1, -0.1, -0.12), at + Vector3(0.1, 0.12, 0.12), hen[1], true)
				b.box(at + Vector3(-0.05, 0.12, 0.02), at + Vector3(0.05, 0.36, 0.12), hen[1], true)
				b.box(at + Vector3(-0.015, 0.35, 0.03), at + Vector3(0.015, 0.41, 0.11), Color("#d3322b", 0.0), true)
				b.box(at + Vector3(-0.02, 0.27, 0.12), at + Vector3(0.02, 0.3, 0.17), Color("#efbb45", 0.0), true)
				for s: float in [-1.0, 1.0]:
					b.box(at + Vector3(s * 0.054 - 0.004, 0.29, 0.07), at + Vector3(s * 0.054 + 0.004, 0.32, 0.1), AnimalMeshes.EYE, true)
		&"eggs", &"heap_eggs":
			if what == &"eggs":
				# a crate with straw
				b.box(Vector3(-0.32, -0.14, -0.2), Vector3(0.32, 0.04, 0.2), Color("#b98a58", 0.0), true)
				for y: float in [-0.13, 0.0]:
					b.box(Vector3(-0.335, y, -0.215), Vector3(0.335, y + 0.045, 0.215), Color("#8a6238", 0.0), true)
				b.box(Vector3(-0.29, 0.03, -0.17), Vector3(0.29, 0.07, 0.17), CoopModels.STRAW)
			for i: int in 12:
				@warning_ignore("integer_division")
				_egg(b, Vector3(-0.22 + (i % 4) * 0.145, 0.07, -0.11 + (i / 4) * 0.11), Color(["#f6ead2", "#e9cfa6", "#f8f0df"][i * 5 % 3], 0.0))
		&"cake_raw", &"cake":
			# one pancake; the middle of its underside is the origin
			var c := Color("#f2e0b0", 0.0) if what == &"cake_raw" else Color("#d9953c", 0.0)
			_round(b, Vector3.ZERO, 0.1, 0.025, c)
			_round(b, Vector3(0, 0.025, 0), 0.075, 0.006, c.lightened(0.12))
		&"pancakes":
			# a tray with three stacks
			b.box(Vector3(-0.33, -0.12, -0.18), Vector3(0.33, -0.08, 0.18), Color("#8a6238", 0.0), true)
			for x: float in [-0.35, 0.31]:
				b.box(Vector3(x, -0.12, -0.18), Vector3(x + 0.04, -0.03, 0.18), Color("#a87846", 0.0), true)
			for i: int in 3:
				for k: int in 5:
					_round(b, Vector3(-0.2 + i * 0.2 + 0.008 * (k % 3 - 1), -0.08 + k * 0.034, 0.01 * (k % 2)), 0.092, 0.03, Color(["#d9953c", "#e2a64f", "#cf8730"][(k + i) % 3], 0.0))
				b.box(Vector3(-0.225 + i * 0.2, 0.09, -0.025), Vector3(-0.175 + i * 0.2, 0.115, 0.025), Color("#f7e08a", 0.0))


static func _egg(b: MeshBuilder, at: Vector3, c: Color) -> void:
	b.box(at + Vector3(-0.035, 0.008, -0.035), at + Vector3(0.035, 0.07, 0.035), c, true, 0.92)
	b.box(at + Vector3(-0.024, 0.0, -0.024), at + Vector3(0.024, 0.09, 0.024), c.lightened(0.05), true, 0.92)


## A low eight-sided disc.
static func _round(b: MeshBuilder, at: Vector3, r: float, high: float, c: Color) -> void:
	for i: int in 4:
		var one := MeshBuilder.new()
		var h := r * tan(PI / 8.0)
		one.box(Vector3(-r, 0, -h), Vector3(r, high - 0.0005 * i, h), c, true)
		b.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), at))
