class_name ApiaryWork
extends RefCounted
## What the beekeeper does by the progress of the work, and where bees, combs and honey are then: quiets a hive with smoke,
## takes a comb out of it, the same at the next one, presses the combs in a bowl, pours the honey into a pot and puts it
## on the shelf. Places are in the building before turning, as in LeatherWork, which asks this for the apiary.

const AT_HIVE := Vector3(2.35, -2.72, 180)
const AT_HIVE_2 := Vector3(3.3, -2.72, 180)
const AT_TABLE := Vector3(0.5, -2.75, -90)
const AT_SHELF := Vector3(0.72, -3.22, 180)
## Until when the first hive is smoked, its comb is out, the same at the second one, the honey is pressed and poured.
const SMOKED := 0.13
const TOOK := 0.28
const SMOKED_2 := 0.38
const TOOK_2 := 0.52
const PRESSED := 0.74
const POURED := 0.88
const BUSY := 9
const REACH := 64
const KNEAD := 26
const POUR := 140
## On the table: the bowl and the pot that is being filled.
const BOWL := Vector3(-0.27, ApiaryModels.TABLE_HIGH, -2.75)
const POT := Vector3(-0.2, ApiaryModels.TABLE_HIGH, -2.3)
const HONEY := Color("#e8962a", 0.0)
const COMB := Color("#efbd49", 0.0)
const CLAY := Color("#c98552", 0.0)
const LINEN := Color("#f2e8d0", 0.0)
const ON_SHELF := 15


static func place(p: float) -> Vector3:
	return AT_HIVE if p < TOOK else AT_HIVE_2 if p < TOOK_2 else AT_TABLE if p < POURED else AT_SHELF


static func smokes(p: float) -> bool:
	return p < SMOKED or p >= TOOK and p < SMOKED_2


static func pose(p: float, time: float) -> float:
	if smokes(p):
		return BUSY + fmod(time / 1.5, 1.0) * 0.998
	if p < TOOK_2:
		return REACH + fmod(time / 2.4, 1.0) * 0.998
	if p < PRESSED:
		return KNEAD + fmod(time / 1.5, 1.0) * 0.998
	return POUR + 0.25 if p < POURED else REACH + fmod(time / 2.0, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(p: float) -> StringName:
	return &"" if p < TOOK else &"comb" if p < PRESSED else &"honey_pot" if p >= POURED else &""


## Bees are out as long as the hive is worked at; in winter and at night they stay at home.
static func bees_fly(b: Building) -> bool:
	return b.status in [ProductionSystem.Status.WORKING, ProductionSystem.Status.OUTPUT_FULL]


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in mini(b.output.get(&"honey", 0), ON_SHELF):
		out.append([&"honey_pot", Transform3D(Basis(Vector3.UP, i * 1.1), on_shelf(i))])
	if bees_fly(b):
		for i: int in ApiaryModels.HIVES.size() + ApiaryModels.LOGS.size():
			var log_ := i - ApiaryModels.HIVES.size()
			var at := ApiaryModels.HIVES[i] + Vector3(0, 0.35, 0) if log_ < 0 else ApiaryModels.LOGS[log_] + Vector3(0, ApiaryModels.LOG_HOLE, 0)
			# the hive that is open is not amused
			var cross := 1.7 if b.cycle_active and not walking and p < TOOK_2 and i == (0 if p < TOOK else 1) else 1.0
			for k: int in 2:
				var way := 1.0 if k else -1.0
				var a := time * (0.9 + 0.23 * ((i * 3 + k) % 4)) * way * cross + i * 1.9
				out.append([&"bees", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35 * sin(time * 0.7 + i + k)) * Basis.from_scale(Vector3(way, 1, 1)), at + Vector3(0.1 * sin(time * 1.3 + i), 0.12 * sin(time * 1.7 + i * 2.0 + k) + 0.1 * k, 0.1 * cos(time * 1.1 + i)))])
		# and some see to the flowers
		for k: int in 3:
			var t := time * 0.22 + k * 2.1
			out.append([&"bees", Transform3D(Basis(Vector3.UP, time * 0.8 + k) * Basis.from_scale(Vector3(0.8, 0.5, 0.8)), Vector3(-2.1 + 1.9 * sin(t), 0.65 + 0.12 * sin(time * 1.9 + k), 2.75 + 0.9 * cos(t * 1.3)))])
	if not b.cycle_active:
		return out
	if not walking and smokes(p):
		var hive := ApiaryModels.HIVES[0 if p < TOOK else 1]
		for i: int in 6:
			var t := fposmod(time * 0.55 + i / 6.0, 1.0)
			out.append([&"puff", Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + 1.5 * t)), hive + Vector3(0.16 * sin(i * 2.3 + time * 0.4) * t, 0.5 + 0.75 * t, 0.42 - 0.3 * t))])
	if not walking and (p >= SMOKED + 0.05 and p < TOOK or p >= SMOKED_2 + 0.05 and p < TOOK_2):
		# the comb comes out of the hive
		var second := p >= SMOKED_2
		var u := clampf((p - (SMOKED_2 if second else SMOKED) - 0.05) / 0.08, 0.0, 1.0)
		out.append([&"comb", Transform3D(Basis(Vector3.RIGHT, 0.35), ApiaryModels.HIVES[1 if second else 0] + Vector3(0, 0.45 + 0.2 * u, 0.12 + 0.32 * u))])
	if p >= TOOK_2 and p < POURED and not (walking and p < PRESSED):
		var u := clampf((p - TOOK_2) / (PRESSED - TOOK_2), 0.0, 1.0)
		if u < 1.0:
			var push := 1.0 - 0.6 * u + 0.05 * sin(time * 4.2)
			out.append([&"comb", Transform3D(Basis.from_scale(Vector3(0.75, push, 0.75)), BOWL + Vector3(0, 0.08 + 0.13 * push, 0))])
		out.append([&"honey_pool", Transform3D(Basis.IDENTITY, BOWL + Vector3(0, 0.03 + 0.12 * u * (1.0 - smoothstep(PRESSED, POURED, p) * 0.9), 0))])
	if p >= TOOK_2 and p < POURED:
		out.append([&"honey_pot_open", Transform3D(Basis.IDENTITY, POT)])
		if p >= PRESSED and not walking:
			for i: int in 8:
				var t := fposmod(time * 1.3 + i / 8.0, 1.0)
				out.append([&"honey_drop", Transform3D(Basis.IDENTITY, Vector3(POT.x + 0.03 * sin(t * 9.0), POT.y + 0.5 - 0.3 * t, POT.z))])
	return out


## The place of one pot, the middle board first: that is where whoever carries them reaches.
static func on_shelf(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var level := [1, 2, 0][i / 5] as int
	return Vector3(ApiaryModels.SHELF.position.x + 0.15 + (i % 5) * 0.225, ApiaryModels.LEVELS[level], ApiaryModels.SHELF.get_center().y)


## A clay pot under a piece of linen, or open and full of honey; its bottom is at `at`.
static func pot(m: MeshBuilder, at: Vector3, r: float, open: bool) -> void:
	CoopWork._round(m, at, r * 0.8, r * 0.5, WorkshopModels._tint(CLAY, 0.92))
	CoopWork._round(m, at + Vector3(0, r * 0.5, 0), r, r * 1.1, CLAY)
	CoopWork._round(m, at + Vector3(0, r * 1.6, 0), r * 0.85, r * 0.3, WorkshopModels._tint(CLAY, 1.1))
	if open:
		CoopWork._round(m, at + Vector3(0, r * 1.9, 0), r * 0.68, r * 0.07, HONEY)
	else:
		CoopWork._round(m, at + Vector3(0, r * 1.85, 0), r * 0.95, r * 0.24, LINEN)
		m.box(at + Vector3(-r * 0.55, r * 0.7, r * 0.92), at + Vector3(r * 0.55, r * 1.35, r * 1.03), COMB, true)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"honey":
			# a crate with three pots
			m.box(Vector3(-0.32, -0.16, -0.17), Vector3(0.32, -0.12, 0.17), WorkshopModels.WOOD, true)
			for z: float in [-0.19, 0.16]:
				m.box(Vector3(-0.33, -0.16, z), Vector3(0.33, -0.03, z + 0.03), WorkshopModels.LIGHT, true)
			for i: int in 3:
				pot(m, Vector3(-0.21 + i * 0.21, -0.12, 0.0), 0.1, i == 1)
		&"honey_pot":
			pot(m, Vector3.ZERO, 0.1, false)
		&"honey_pot_open":
			pot(m, Vector3.ZERO, 0.12, true)
		&"honey_big":
			# for the icon: one great pot, a comb leaning on it
			pot(m, Vector3.ZERO, 0.36, true)
			m.box(Vector3(0.12, 0.66, 0.2), Vector3(0.24, 0.72, 0.4), HONEY)
			m.box(Vector3(0.13, 0.3, 0.35), Vector3(0.23, 0.7, 0.41), HONEY)
			var comb := MeshBuilder.new()
			_comb(comb)
			m.append(comb, Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3.ONE * 1.5), Vector3(0.32, 0.22, 0.42)))
		&"comb":
			_comb(m)
		&"honey_pool":
			CoopWork._round(m, Vector3.ZERO, 0.2, 0.012, HONEY)
		&"honey_drop":
			m.box(Vector3(-0.022, -0.05, -0.022), Vector3(0.022, 0.05, 0.022), HONEY, true)
		&"bees":
			for i: int in 5:
				var one := MeshBuilder.new()
				_bee(one)
				var a := i * TAU / 5.0 + 0.3 * (i % 2)
				var r := 0.42 + 0.09 * (i * 3 % 4)
				# they fly round the middle, head first
				m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * r, 0.16 * (i * 2 % 5 - 2) * 0.6, sin(a) * r)))
		&"gingerbread", &"gingerbread_heart", &"gingerbread_raw":
			if what != &"gingerbread":
				heart(m, Vector3.ZERO, 1.0, what == &"gingerbread_raw")
				return
			m.box(Vector3(-0.33, -0.12, -0.18), Vector3(0.33, -0.08, 0.18), Color("#8a6238", 0.0), true)
			for x: float in [-0.35, 0.31]:
				m.box(Vector3(x, -0.12, -0.18), Vector3(x + 0.04, -0.03, 0.18), Color("#a87846", 0.0), true)
			for i: int in 9:
				@warning_ignore("integer_division")
				heart(m, Vector3(-0.21 + (i % 3) * 0.21, -0.08 + (i / 3) * 0.036, 0.0), 0.95, false)


## A piece of comb: rows of cells, some of them open.
static func _comb(m: MeshBuilder) -> void:
	m.box(Vector3(-0.17, -0.13, -0.035), Vector3(0.17, 0.13, 0.035), COMB, true)
	for row: int in 4:
		for i: int in 5:
			var x := -0.14 + i * 0.066 + 0.03 * (row % 2)
			var y := -0.1 + row * 0.063
			for z: float in [-0.036, 0.036]:
				m.box(Vector3(x - 0.02, y - 0.02, minf(z, z * 1.12)), Vector3(x + 0.02, y + 0.02, maxf(z, z * 1.12)), HONEY if (row * 3 + i) % 4 else Color("#8a4f18", 0.0), true)


static func _bee(m: MeshBuilder) -> void:
	m.box(Vector3(-0.022, -0.02, -0.045), Vector3(0.022, 0.024, 0.045), Color("#f0b92c", 0.0), true)
	for z: float in [-0.028, 0.004]:
		m.box(Vector3(-0.024, -0.022, z), Vector3(0.024, 0.026, z + 0.014), Color("#33241a", 0.0), true)
	m.box(Vector3(-0.02, -0.018, 0.045), Vector3(0.02, 0.02, 0.064), Color("#33241a", 0.0), true)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(minf(s * 0.015, s * 0.065), 0.026, -0.02), Vector3(maxf(s * 0.015, s * 0.065), 0.031, 0.016), Color("#f4f6f4", 0.0), true)


## A gingerbread heart with icing, lying flat, about 0.18 m wide.
static func heart(m: MeshBuilder, at: Vector3, k: float, raw: bool) -> void:
	var c := Color("#c99a62", 0.0) if raw else Color("#8e4f26", 0.0)
	for part: Array in [[-0.09, 0.09, -0.05, 0.02], [-0.075, -0.012, -0.075, -0.05], [0.012, 0.075, -0.075, -0.05], [-0.065, 0.065, 0.02, 0.045], [-0.04, 0.04, 0.045, 0.07], [-0.016, 0.016, 0.07, 0.09]]:
		m.box(at + Vector3(part[0], 0.0, part[2]) * k, at + Vector3(part[1], 0.03, part[3]) * k, c, true)
	if raw:
		return
	for part: Array in [[-0.076, -0.064, -0.045, 0.015], [0.064, 0.076, -0.045, 0.015], [-0.055, 0.055, 0.022, 0.032], [-0.066, -0.02, -0.062, -0.052], [0.02, 0.066, -0.062, -0.052]]:
		m.box(at + Vector3(part[0], 0.03, part[2]) * k, at + Vector3(part[1], 0.035, part[3]) * k, LINEN)
	m.box(at + Vector3(-0.016, 0.03, -0.022) * k, at + Vector3(0.016, 0.038, 0.01) * k, Color("#c23b2c", 0.0))
