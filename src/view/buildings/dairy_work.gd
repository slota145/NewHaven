class_name DairyWork
extends RefCounted
## What the cheesemaker does by the progress of the work, and where milk and cheese are then: stirs the kettle over the fire,
## ladles the curd into a mould, presses the whey out and puts the wheel on the shelf. Places are in the building before
## turning, as in LeatherWork, which asks this for the dairy.

const AT_KETTLE := Vector3(-2.5, 0.8, -90)
const AT_TABLE := Vector3(-0.15, 1.78, 180)
const AT_PRESS := Vector3(0.78, 1.3, 90)
const AT_SHELF := Vector3(3.02, 2.4, 90)
const STIRRED := 0.45
const POURED := 0.63
const PRESSED := 0.85
const POUR := 140
const PUSH := 26
const REACH := 64
## Where the mould stands on the table, and on the press.
const MOULD := Vector3(-0.2, DairyModels.TABLE_HIGH, 0.98)
## Shelves of the ripening room, and how many wheels they hold.
const RIPE: Array[float] = [0.6, 1.1, 1.6]
const ON_SHELF := 21
const WHEEL := 0.13


static func place(p: float) -> Vector3:
	return AT_KETTLE if p < STIRRED else AT_TABLE if p < POURED else AT_PRESS if p < PRESSED else AT_SHELF


static func pose(p: float, time: float) -> float:
	if p < STIRRED:
		return LeatherWork.STIR + fmod(time / 2.4, 1.0) * 0.998
	if p < POURED:
		return POUR + 0.25
	if p < PRESSED:
		return PUSH + fmod(time / 2.0, 1.0) * 0.998
	return REACH + fmod(time / 2.0, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(p: float) -> StringName:
	return &"" if p < STIRRED else &"milk_pail" if p < POURED else &"cheese_mould" if p < PRESSED else &"cheese_raw"


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in mini(ceili(b.input.get(CowKeeping.MILK, 0) / 4.0), 6):
		out.append([&"milk_can", Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(-4.15 + i * 0.33, BuildingModels.FLOOR_Y + 0.07, 2.06))])
	for i: int in mini(b.output.get(&"cheese", 0), ON_SHELF + 36):
		out.append([&"cheese_wheel", Transform3D(Basis(Vector3.UP, i * 1.3), wheel(i))])
	# the milk in the kettle sinks when it is ladled out
	if b.cycle_active:
		var left := 1.0 - 0.75 * smoothstep(STIRRED, POURED, p)
		out.append([&"kettle_milk", Transform3D(Basis(Vector3.UP, time * 1.1 if p < STIRRED and not walking else 0.0), DairyModels.KETTLE + Vector3(0, 0.1 + 0.3 * left, 0))])
		var flame := 0.55 + 0.12 * sin(time * 9.0) + 0.08 * sin(time * 23.0)
		if p < STIRRED:
			for i: int in 3:
				out.append([&"glow", Transform3D(Basis.from_scale(Vector3(3.0, flame * (0.8 + 0.2 * (i % 2)), 0.45)), DairyModels.HEARTH + Vector3(-0.16 + i * 0.16, BuildingModels.FLOOR_Y + 0.14, 0.12))])
	if b.cycle_active and not walking:
		if p >= STIRRED and p < POURED:
			var u := (p - STIRRED) / (POURED - STIRRED)
			out.append([&"cheese_mould", Transform3D(Basis.IDENTITY, MOULD)])
			out.append([&"curd", Transform3D(Basis.from_scale(Vector3(1, 0.1 + 0.9 * u, 1)), MOULD + Vector3(0, 0.02, 0))])
			for i: int in 9:
				var t := fposmod(time * 1.9 + i / 9.0, 1.0)
				out.append([&"milk_drop", Transform3D(Basis.IDENTITY, MOULD + Vector3(0.02 * sin(i * 2.0), 0.36 - 0.28 * t * t, 0.06 - 0.06 * t + 0.02 * cos(i * 3.0)))])
		elif p >= POURED and p < PRESSED:
			out.append([&"cheese_mould", Transform3D(Basis.IDENTITY, DairyModels.PRESS)])
	# the board of the press goes down on what lies there
	var down := 0.0
	if b.cycle_active and not walking and p >= POURED and p < PRESSED:
		var u := (p - POURED) / (PRESSED - POURED)
		down = smoothstep(0.0, 0.2, u) * (0.75 + 0.25 * u)
		for i: int in 4:
			var t := fposmod(time * 1.4 + i * 0.25, 1.0)
			out.append([&"milk_drop", Transform3D(Basis.IDENTITY, DairyModels.PRESS + Vector3(0.1 * (i - 1.5), 0.02 - 0.5 * t * t, 0.44 * (1 if i % 2 else -1)))])
	out.append([&"press_board", Transform3D(Basis(Vector3.UP, down * 9.0), DairyModels.PRESS + Vector3(0, 0.5 - 0.31 * down, 0))])
	if b.cycle_active and not walking and p >= PRESSED:
		out.append([&"cheese_raw", Transform3D(Basis.IDENTITY, Vector3(DairyModels.SHELF_X, DairyModels.LEVELS[1], AT_SHELF.y))])
	return out


## The place of one wheel: first on the shelf in the shed, the middle board last, then in the ripening room.
static func wheel(i: int) -> Vector3:
	if i < ON_SHELF:
		@warning_ignore("integer_division")
		var level := [0, 2, 1][i / 7] as int
		var z := 0.5 + (i % 7) * 0.51
		if level == 1 and absf(z - AT_SHELF.y) < 0.3:
			return Vector3(DairyModels.SHELF_X, DairyModels.LEVELS[0] + WHEEL, 0.5)
		return Vector3(DairyModels.SHELF_X, DairyModels.LEVELS[level], z)
	var n := i - ON_SHELF
	@warning_ignore("integer_division")
	return Vector3(-3.55 + (n % 12) * 0.52, RIPE[n / 12 % 3], -3.74)


## What is drawn by CitizenMeshes.load_of.
static func thing(b: MeshBuilder, what: StringName) -> void:
	match what:
		&"cheese":
			# held on a board: two wheels, and one already cut
			b.box(Vector3(-0.3, -0.13, -0.19), Vector3(0.3, -0.1, 0.19), WorkshopModels.LIGHT, true)
			_wheel(b, Vector3(-0.13, -0.1, 0.0), DairyModels.CHEESE)
			_wheel(b, Vector3(0.15, -0.1, 0.01), WorkshopModels._tint(DairyModels.CHEESE, 0.94))
			_wheel(b, Vector3(0.0, 0.03, 0.0), WorkshopModels._tint(DairyModels.CHEESE, 1.05))
		&"cheese_wheel":
			_wheel(b, Vector3.ZERO, DairyModels.CHEESE)
		&"cheese_raw":
			_wheel(b, Vector3.ZERO, DairyModels.CURD)
		&"cheese_cut":
			# for the icon: a large wheel with a wedge missing
			for i: int in 7:
				var one := MeshBuilder.new()
				var c := WorkshopModels._tint(DairyModels.CHEESE, 0.96 + 0.03 * (i % 3))
				var w := 0.3 * tan(PI / 8.0)
				one.quad(Vector3(0, 0.22, 0), Vector3(w, 0.22, 0.3), Vector3(-w, 0.22, 0.3), Vector3(0, 0.22, 0), Vector3.UP, c)
				one.quad(Vector3(-w, 0, 0.3), Vector3(w, 0, 0.3), Vector3(w, 0.22, 0.3), Vector3(-w, 0.22, 0.3), Vector3.BACK, WorkshopModels._tint(DairyModels.CHEESE_DARK, 1.0))
				b.append(one, Transform3D(Basis(Vector3.UP, (i + 1) * PI / 4.0), Vector3(0, -0.11, 0)))
			for s: float in [-1.0, 1.0]:
				var out := Vector3(sin(PI / 8.0) * s, 0, cos(PI / 8.0)) * 0.325
				var n := Vector3(-cos(PI / 8.0) * s, 0, sin(PI / 8.0))
				b.quad(Vector3(0, -0.11, 0), out + Vector3(0, -0.11, 0), out + Vector3(0, 0.11, 0), Vector3(0, 0.11, 0), n, Color("#f8dc86", 0.0))
				for k: int in 3:
					var at := out * (0.3 + 0.24 * k) + Vector3(0, [0.03, -0.05, 0.05][k], 0)
					b.box(at - Vector3.ONE * 0.018, at + Vector3.ONE * 0.018, DairyModels.CHEESE_DARK, true)
			# and there is the wedge
			var piece := MeshBuilder.new()
			piece.quad(Vector3(0, 0.2, -0.13), Vector3(0.13, 0.2, 0.15), Vector3(-0.13, 0.2, 0.15), Vector3(0, 0.2, -0.13), Vector3.UP, DairyModels.CHEESE)
			piece.quad(Vector3(-0.13, 0, 0.15), Vector3(0.13, 0, 0.15), Vector3(0.13, 0.2, 0.15), Vector3(-0.13, 0.2, 0.15), Vector3.BACK, DairyModels.CHEESE_DARK)
			piece.quad(Vector3(0.13, 0, 0.15), Vector3(0, 0, -0.13), Vector3(0, 0.2, -0.13), Vector3(0.13, 0.2, 0.15), Vector3(0.9, 0, -0.42), Color("#f8dc86", 0.0))
			piece.quad(Vector3(0, 0, -0.13), Vector3(-0.13, 0, 0.15), Vector3(-0.13, 0.2, 0.15), Vector3(0, 0.2, -0.13), Vector3(-0.9, 0, -0.42), Color("#f8dc86", 0.0))
			b.append(piece, Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.14, -0.11, 0.42)))
		&"cheese_mould":
			CowModels._staves(b, Vector3.ZERO, 0.17, 0.15)
		&"curd":
			b.box(Vector3(-0.13, 0.0, -0.1), Vector3(0.13, 0.12, 0.1), DairyModels.CURD)
			b.box(Vector3(-0.1, 0.0, -0.13), Vector3(0.1, 0.121, 0.13), DairyModels.CURD)
		&"kettle_milk":
			for i: int in 3:
				var one := MeshBuilder.new()
				var h := 0.42 * 0.42
				one.quad(Vector3(-0.4, 0, -h), Vector3(0.4, 0, -h), Vector3(0.4, 0, h), Vector3(-0.4, 0, h), Vector3.UP, CowModels.MILK)
				b.append(one, Transform3D(Basis(Vector3.UP, i * PI / 3.0), Vector3(0, i * 0.001, 0)))
			b.box(Vector3(0.1, 0.0, -0.06), Vector3(0.28, 0.008, 0.0), DairyModels.CURD)
			b.box(Vector3(-0.26, 0.0, 0.05), Vector3(-0.08, 0.008, 0.1), DairyModels.CURD)
		&"press_board":
			b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 0.05, 0.15), WorkshopModels.WOOD, true)
			b.box(Vector3(-0.045, 0.05, -0.045), Vector3(0.045, 0.62, 0.045), WorkshopModels.PALE, true)
			for i: int in 6:
				b.box(Vector3(-0.055, 0.1 + i * 0.08, -0.055), Vector3(0.055, 0.13 + i * 0.08, 0.055), WorkshopModels.LIGHT, true)
			b.box(Vector3(-0.26, 0.58, -0.03), Vector3(0.26, 0.64, 0.03), WorkshopModels.WOOD, true)


static func _wheel(b: MeshBuilder, at: Vector3, c: Color) -> void:
	for i: int in 2:
		var one := MeshBuilder.new()
		one.box(Vector3(-0.15, 0, -0.062), Vector3(0.15, WHEEL, 0.062), c, true)
		one.box(Vector3(-0.062, 0, -0.15), Vector3(0.062, WHEEL + 0.001, 0.15), c, true)
		b.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), at))
