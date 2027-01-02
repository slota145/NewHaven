class_name PotteryWork
extends RefCounted
## What the two potters do by the progress of the work, and where everything lies then. The first one digs clay in the pit
## and treads it barefoot; or throws jugs on the wheel, puts them on the rack and wonders about the crooked one; or presses
## clay into a mould and carries the bricks to the rack. The second one feeds the kiln and paints plates with small ships.
## Places are in the building before turning, as in LeatherWork, which asks this for the pottery.

## Poses of citizen.gdshader.
const TREAD := 234
const THROW := 236
const PUZZLED := 238
const DIG := 146
const DIG_SECONDS := 2.6
const KNEEL := 60
const KNEAD := 26
const REACH := 64
const PAINT := 9
const AT_PIT := Vector3(-3.35, 2.55, -90)
const AT_BOX := Vector3(1.7, 1.15, 0)
const AT_WHEEL := Vector3(1.0, -1.8, 0)
const AT_RACK := Vector3(-4.7, -0.95, -90)
const AT_CROOKED := Vector3(-3.0, -0.75, 15)
const AT_TABLE := Vector3(-2.0, -3.33, 0)
const AT_FIRE := Vector3(4.65, -1.05, 180)
const AT_PLATES := Vector3(4.15, 0.9, -90)
## Until when is dug; jugs are thrown and put away; bricks are pressed; the fire is fed.
const DUG := 0.5
const THROWN := 0.62
const PUT := 0.8
const PRESSED := 0.6
const FED := 0.28
const POTS := &"pots"
const BRICKS := &"bricks"
## How many lie on the rack, and how much of a good each of them stands for.
const ON_RACK := 12
const EACH := 2
## The potters while the governor works here: one watches, the other one is at the rack.
const WATCHES := Vector3(-0.35, -0.85, 124)
## The pottery the governor works in, how far the wheel has turned and how high the fire is (view only), and where something
## half done waits (PotterWork).
static var lent := 0
static var turn := 0.0
static var fire := 0.0
static var cold := 0
const RAW := Color("#8d6f5c", 0.0)


static func place(turn: int, p: float, recipe: int) -> Vector3:
	if turn:
		return AT_FIRE if p < FED else AT_PLATES
	match recipe:
		1:
			return AT_WHEEL if p < THROWN else AT_RACK if p < PUT else AT_CROOKED
		2:
			return AT_TABLE if p < PRESSED else AT_RACK
	return AT_PIT if p < DUG else AT_BOX


static func pose(turn: int, p: float, time: float, recipe: int) -> float:
	if turn:
		return KNEEL + fmod(time / 2.4, 1.0) * 0.998 if p < FED else PAINT + fmod(time / 2.6, 1.0) * 0.998
	match recipe:
		1:
			return (THROW + fmod(time / 3.2, 1.0) * 0.998) if p < THROWN else (REACH + fmod(time / 1.8, 1.0) * 0.998) if p < PUT else PUZZLED + fmod(time / 6.0, 1.0) * 0.998
		2:
			return KNEAD + fmod(time / 1.5, 1.0) * 0.998 if p < PRESSED else REACH + fmod(time / 1.8, 1.0) * 0.998
	return DIG + fmod(time / DIG_SECONDS, 1.0) * 0.998 if p < DUG else TREAD + fmod(time / 1.25, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float, recipe: int) -> StringName:
	if turn:
		return &""
	match recipe:
		1:
			return &"" if p < THROWN else &"pot_tray" if p < PUT else &"pot_crooked"
		2:
			return &"brick_tray" if p >= PRESSED else &""
	return &"clay" if p >= DUG else &""


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := b.cycle_active and b.status == ProductionSystem.Status.WORKING
	var recipe := b.recipe if b.cycle_active else 0
	# jugs on the upper board, bricks and tiles on the lower one
	for i: int in mini(ceili(b.output.get(POTS, 0) / float(EACH)), ON_RACK):
		out.append([[&"pot_jug", &"pot_bowl", &"pot_jug", &"pot_plates"][i % 4], Transform3D(Basis(Vector3.UP, i * 1.1), on_rack(i, 1))])
	for i: int in mini(ceili(b.output.get(BRICKS, 0) / float(EACH * 2)), ON_RACK):
		out.append([&"brick_pile" if i % 3 else &"tile_pile", Transform3D(Basis(Vector3.UP, PI * 0.5), on_rack(i, 0))])
	for i: int in mini(b.input.get(&"wood", 0), 4):
		@warning_ignore("integer_division")
		out.append([&"wood", Transform3D(Basis(Vector3.UP, 0.0), Vector3(5.75, y + 0.2 + 0.36 * (i / 2), -0.55 + 0.6 * (i % 2)))])
	# clay that is ready, in a wet heap by the box
	var ready: int = b.input.get(&"clay", 0) + b.output.get(&"clay", 0)
	if ready:
		out.append([&"clay_heap", Transform3D(Basis.from_scale(Vector3.ONE * clampf(0.55 + ready * 0.06, 0.6, 1.2)), Vector3(1.75, y, 2.35))])
	var hers := b.id == lent
	var throws := busy and recipe == 1 and p < THROWN and not hers
	var spin := time * 7.0 if throws else -turn if hers else 0.4
	out.append([&"pot_wheel", Transform3D(Basis(Vector3.UP, spin), Vector3(PotteryModels.WHEEL.x, 0, PotteryModels.WHEEL.z))])
	if not busy and not (hers and fire > 0.0):
		return out
	for i: int in 5:
		# tongues of different height, each with its own rhythm
		var flame := (0.4 + 1.5 * fire if hers and fire > 0.0 else 1.0) * [0.35, 0.6, 0.85, 0.55, 0.4][i] * (1.0 + 0.22 * sin(time * (7.0 + i * 1.7) + i * 2.0)) as float
		out.append([&"glow", Transform3D(Basis.from_scale(Vector3(1.5, flame, 0.5)), Vector3(PotteryModels.KILN.x - 0.2 + i * 0.1, y + 0.05, PotteryModels.FIRE_Z + 0.05 + 0.02 * (i % 2)))])
	if not busy:
		return out
	if b.workers > 1 and (p >= FED or hers):
		_plates(out, maxf(p - FED, 0.0) / (1.0 - FED))
	if hers:
		return out
	match recipe:
		0:
			if p < DUG:
				# what comes off the spade flies onto the heap behind
				var t := (fmod(time / 2.6, 1.0) - 0.5) / 0.32
				if t > 0.0 and t < 1.0 and not walking:
					out.append([&"clay_lump", Transform3D(Basis(Vector3.UP, t * 3.0), Vector3(-4.0, 0.75, 2.6).lerp(Vector3(-4.75, 0.3, 1.0), t) + Vector3(0, 1.6 * t * (1.0 - t), 0))])
			elif not walking:
				var squeeze := 0.06 * sin(time / 1.25 * TAU * 2.0)
				out.append([&"clay_mash", Transform3D(Basis.from_scale(Vector3(1.0 + squeeze * 0.5, 1.0 - squeeze * 2.0, 1.0 + squeeze * 0.5)), Vector3(PotteryModels.BOX.get_center().x, y, PotteryModels.BOX.get_center().y))])
		1:
			if p < THROWN:
				# three jugs, one after another; each grows out of a lump, and the last one is not quite what it should be
				var q := p / THROWN * 3.0
				var n := mini(floori(q), 2)
				var grown := smoothstep(0.1, 0.8, q - n)
				var wobble := 0.16 * smoothstep(0.5, 1.0, q - n) if n == 2 else 0.02
				out.append([&"pot_raw", Transform3D(Basis(Vector3.UP, spin) * Basis(Vector3.BACK, wobble) * Basis.from_scale(Vector3(1.35 - 0.35 * grown, 0.35 + 0.65 * grown, 1.35 - 0.35 * grown)), PotteryModels.WHEEL)])
				for i: int in n:
					out.append([&"pot_raw", Transform3D(Basis.IDENTITY, Vector3(-1.45 - i * 0.34, PotteryModels.HIGH, PotteryModels.TABLE.get_center().y))])
			elif p >= PUT and not walking:
				out.append([&"pot_crooked", in_hand(AT_CROOKED)])
		2:
			if p < PRESSED + (0.03 if walking else 0.0):
				var table := Vector3(PotteryModels.TABLE.get_center().x, PotteryModels.HIGH, PotteryModels.TABLE.get_center().y)
				out.append([&"brick_mould", Transform3D(Basis.IDENTITY, table + Vector3(0.05, 0, -0.14))])
				for i: int in floori(p / PRESSED * 6.0):
					@warning_ignore("integer_division")
					out.append([&"brick_raw", Transform3D(Basis.IDENTITY, table + Vector3(-0.68 + 0.27 * (i % 3), 0.09 * (i / 3), 0.2))])
	return out


## Plates on the painting table: one after another gets its ship.
static func _plates(out: Array[Array], q: float) -> void:
	var r := PotteryModels.PAINTING
	for i: int in 4:
		var at := Vector3(r.get_center().x - 0.02, PotteryModels.HIGH, r.position.y + 0.2 + i * 0.27)
		out.append([&"pot_plate" if q * 4.0 > i + 0.7 else &"pot_plain", Transform3D(Basis(Vector3.UP, PI * 0.5), at)])
	out.append([&"pot_paints", Transform3D(Basis.IDENTITY, Vector3(r.end.x - 0.13, PotteryModels.HIGH, r.end.y - 0.12))])


## In the left hand, held out to be looked at.
static func in_hand(at: Vector3) -> Transform3D:
	var turned := Basis(Vector3.UP, deg_to_rad(at.z))
	return Transform3D(turned, Vector3(at.x, BuildingModels.FLOOR_Y, at.y) + turned * Vector3(0.28, 0.98, 0.52))


static func on_rack(i: int, board: int) -> Vector3:
	return Vector3(PotteryModels.RACK.get_center().x + 0.04, PotteryModels.BOARDS[board], PotteryModels.RACK.end.y - 0.26 - i * 0.325)


# --- the things ---------------------------------------------------------------------------------------------

static func jug(m: MeshBuilder, at: Vector3, k: float, c: Color) -> void:
	for ring: Array in [[0.0, 0.05, 0.085, 0.88], [0.05, 0.14, 0.12, 1.0], [0.14, 0.24, 0.135, 1.05], [0.24, 0.3, 0.105, 1.0], [0.3, 0.38, 0.07, 0.94], [0.38, 0.42, 0.09, 1.1]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[2]) * k, (float(ring[1]) - float(ring[0])) * k, WorkshopModels._tint(c, ring[3]))
	CoopWork._round(m, at + Vector3(0, 0.42 * k, 0), 0.055 * k, 0.004, HouseModels.HOLE)
	# the handle
	var dark := WorkshopModels._tint(c, 0.85)
	m.box(at + Vector3(0.12, 0.33, -0.02) * k, at + Vector3(0.21, 0.37, 0.02) * k, dark, true)
	m.box(at + Vector3(0.17, 0.17, -0.02) * k, at + Vector3(0.21, 0.35, 0.02) * k, dark, true)


static func bowl(m: MeshBuilder, at: Vector3, k: float, c: Color) -> void:
	CoopWork._round(m, at, 0.07 * k, 0.03 * k, WorkshopModels._tint(c, 0.88))
	CoopWork._round(m, at + Vector3(0, 0.03 * k, 0), 0.12 * k, 0.05 * k, c)
	CoopWork._round(m, at + Vector3(0, 0.08 * k, 0), 0.15 * k, 0.05 * k, WorkshopModels._tint(c, 1.08))
	CoopWork._round(m, at + Vector3(0, 0.13 * k, 0), 0.115 * k, 0.004, WorkshopModels._tint(c, 0.6))


## A plate lying flat, its top towards +z: a red rim, blue sea and a small ship.
static func plate(m: MeshBuilder, at: Vector3, k: float, painted := true) -> void:
	CoopWork._round(m, at, 0.125 * k, 0.02 * k, FIRED_RIM if painted else RAW)
	CoopWork._round(m, at + Vector3(0, 0.02 * k, 0), 0.1 * k, 0.006 * k, Color("#efe6d0", 0.0) if painted else WorkshopModels._tint(RAW, 1.15))
	if not painted:
		return
	var y := 0.0265
	for part: Array in [[-0.075, 0.075, 0.03, 0.055, "#3f76a8"], [-0.05, 0.05, 0.008, 0.03, "#7a4a2c"], [-0.006, 0.006, -0.07, 0.01, "#7a4a2c"], [-0.045, -0.01, -0.055, -0.005, "#4a6fa0"], [0.01, 0.05, -0.065, -0.005, "#4a6fa0"]]:
		m.level(Vector2(at.x + float(part[0]) * k, at.z + float(part[2]) * k), Vector2(at.x + float(part[1]) * k, at.z + float(part[3]) * k), at.y + y * k, Color(str(part[4]), 0.0))


const FIRED_RIM := Color("#b9573a", 0.0)


static func _brick(m: MeshBuilder, at: Vector3, c: Color, k := 1.0) -> void:
	m.box(at + Vector3(-0.115, 0, -0.055) * k, at + Vector3(0.115, 0.075, 0.055) * k, c, true)


static func _bricks(m: MeshBuilder, at: Vector3, k: float, rows: int) -> void:
	for row: int in rows:
		for i: int in 4:
			var one := MeshBuilder.new()
			_brick(one, Vector3((i % 2) * 0.24 - 0.12, 0, floorf(i / 2.0) * 0.12 - 0.06), PotteryModels.BRICK[(i * 3 + row) % 4], 0.97)
			m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5 * (row % 2)) * Basis.from_scale(Vector3.ONE * k), at + Vector3(0, row * 0.078 * k, 0)))


## Curved tiles leaning in a row.
static func _tiles(m: MeshBuilder, at: Vector3, k: float, n: int) -> void:
	for i: int in n:
		var z := (i - n * 0.5) * 0.05 * k
		var c := PotteryModels.BRICK[(i * 3) % 4]
		m.box(at + Vector3(-0.1 * k, 0, z), at + Vector3(0.1 * k, 0.22 * k, z + 0.03 * k), WorkshopModels._tint(c, 1.08), true)
		for x: float in [-0.12, 0.09]:
			m.box(at + Vector3(x * k, 0, z - 0.02 * k), at + Vector3((x + 0.03) * k, 0.22 * k, z + 0.02 * k), c, true)


static func _tray(m: MeshBuilder) -> void:
	m.box(Vector3(-0.36, -0.12, -0.2), Vector3(0.36, -0.08, 0.2), Color("#8a6238", 0.0), true)
	for x: float in [-0.38, 0.34]:
		m.box(Vector3(x, -0.12, -0.2), Vector3(x + 0.04, -0.03, 0.2), Color("#a87846", 0.0), true)


static func _lumps(m: MeshBuilder, k: float) -> void:
	for lump: Array in [[-0.14, 0.0, 0.03, 0.16, 0.95], [0.13, 0.0, -0.02, 0.17, 1.05], [0.0, 0.0, 0.1, 0.13, 0.9], [0.0, 0.13, 0.0, 0.15, 1.1], [0.02, 0.25, 0.01, 0.09, 1.0]]:
		CoopWork._round(m, Vector3(lump[0], lump[1], lump[2]) * k, float(lump[3]) * k, 0.15 * k, WorkshopModels._tint(PotteryModels.CLAY, lump[4]))


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"clay":
			_tray(m)
			var one := MeshBuilder.new()
			_lumps(one, 0.8)
			m.append(one, Transform3D(Basis.IDENTITY, Vector3(0, -0.08, 0)))
		&"clay_big":
			_lumps(m, 2.0)
		&"clay_heap":
			_lumps(m, 1.4)
		&"clay_lump":
			CoopWork._round(m, Vector3.ZERO, 0.09, 0.09, PotteryModels.CLAY)
		&"clay_mash":
			m.box(Vector3(-0.44, 0, -0.44), Vector3(0.44, 0.12, 0.44), PotteryModels.WET)
			for i: int in 6:
				var at := Vector3(0.3 * cos(i * 2.4), 0.1, 0.3 * sin(i * 2.4))
				CoopWork._round(m, at, 0.11, 0.06, WorkshopModels._tint(PotteryModels.CLAY, 0.9 + 0.06 * (i % 3)))
		&"pots":
			_tray(m)
			jug(m, Vector3(-0.2, -0.08, 0.02), 0.75, PotteryModels.FIRED)
			bowl(m, Vector3(0.05, -0.08, 0.02), 0.9, WorkshopModels._tint(PotteryModels.FIRED, 0.92))
			jug(m, Vector3(0.23, -0.08, 0.0), 0.62, WorkshopModels._tint(PotteryModels.FIRED, 1.08))
		&"pots_big":
			jug(m, Vector3(-0.16, 0, -0.08), 1.9, PotteryModels.FIRED)
			bowl(m, Vector3(0.36, 0, 0.2), 1.5, WorkshopModels._tint(PotteryModels.FIRED, 0.9))
		&"pot_tray":
			_tray(m)
			for x: float in [-0.23, 0.0, 0.23]:
				jug(m, Vector3(x, -0.08, 0), 0.72, RAW)
		&"pot_jug":
			jug(m, Vector3.ZERO, 0.95, PotteryModels.FIRED)
		&"pot_raw":
			jug(m, Vector3.ZERO, 0.8, RAW)
		&"pot_bowl":
			bowl(m, Vector3.ZERO, 0.95, WorkshopModels._tint(PotteryModels.FIRED, 0.93))
			bowl(m, Vector3(0, 0.08, 0), 0.9, PotteryModels.FIRED)
		&"pot_plates":
			for i: int in 4:
				plate(m, Vector3(0.005 * (i % 2), i * 0.028, 0), 1.05, i == 3)
		&"pot_plate":
			plate(m, Vector3.ZERO, 0.95)
		&"pot_plain":
			plate(m, Vector3.ZERO, 0.95, false)
		&"pot_paints":
			for i: int in 3:
				var at := Vector3(0, 0, -0.09 * i)
				CoopWork._round(m, at, 0.035, 0.05, PotteryModels.FIRED)
				CoopWork._round(m, at + Vector3(0, 0.05, 0), 0.026, 0.005, Color(["#3f76a8", "#e3b94c", "#b9573a"][i], 0.0))
		&"pot_crooked":
			# every part of it went its own way
			var x := 0.0
			for ring: Array in [[0.0, 0.05, 0.075, 0.88, 0.0], [0.05, 0.13, 0.115, 1.0, 0.012], [0.13, 0.22, 0.125, 1.05, 0.035], [0.22, 0.28, 0.095, 1.0, 0.035], [0.28, 0.37, 0.06, 0.94, 0.035], [0.37, 0.41, 0.085, 1.1, 0.02]]:
				x += ring[4]
				CoopWork._round(m, Vector3(x, ring[0], x * 0.3), ring[2], float(ring[1]) - float(ring[0]), WorkshopModels._tint(PotteryModels.FIRED, ring[3]))
			m.box(Vector3(-0.1, 0.12, -0.02), Vector3(-0.06, 0.3, 0.02), WorkshopModels._tint(PotteryModels.FIRED, 0.85), true)
			m.box(Vector3(-0.09, 0.27, -0.02), Vector3(0.05, 0.31, 0.02), WorkshopModels._tint(PotteryModels.FIRED, 0.85), true)
		&"pot_wheel":
			var c := WorkshopModels.LIGHT
			var y := BuildingModels.FLOOR_Y
			CoopWork._round(m, Vector3(0, y + 0.08, 0), 0.34, 0.09, WorkshopModels._tint(c, 0.85))
			CoopWork._round(m, Vector3(0, y + 0.17, 0), 0.05, PotteryModels.WHEEL.y - y - 0.23, WorkshopModels.WOOD)
			CoopWork._round(m, Vector3(0, PotteryModels.WHEEL.y - 0.06, 0), 0.21, 0.06, WorkshopModels.PALE)
			m.box(Vector3(0.2, y + 0.171, -0.05), Vector3(0.31, y + 0.18, 0.05), WorkshopModels.WOOD)
		&"bricks":
			_bricks(m, Vector3(-0.02, -0.14, 0), 0.95, 3)
			_tiles(m, Vector3(-0.02, 0.085, 0), 0.75, 4)
		&"bricks_big":
			_bricks(m, Vector3(-0.2, 0, 0), 1.6, 4)
			_tiles(m, Vector3(0.45, 0, 0.1), 2.0, 5)
		&"brick_tray":
			_tray(m)
			_bricks(m, Vector3(0, -0.08, 0), 0.8, 2)
		&"brick_pile":
			_bricks(m, Vector3.ZERO, 0.62, 4)
		&"tile_pile":
			_tiles(m, Vector3.ZERO, 1.2, 5)
		&"brick_raw":
			_brick(m, Vector3.ZERO, PotteryModels.CLAY)
		&"brick_mould":
			for z: float in [-0.1, 0.07]:
				m.box(Vector3(-0.22, 0, z), Vector3(0.22, 0.09, z + 0.03), WorkshopModels.LIGHT)
			for x: float in [-0.17, 0.14]:
				m.box(Vector3(x, 0, -0.07), Vector3(x + 0.03, 0.09, 0.07), WorkshopModels.LIGHT)
			m.box(Vector3(-0.14, 0, -0.07), Vector3(0.14, 0.07, 0.07), PotteryModels.CLAY)
