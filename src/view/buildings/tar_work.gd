class_name TarWork
extends RefCounted
## What the two tar makers do by the progress of the work, and how the kiln looks then. The first one stacks split wood in a
## cone, covers it with turf, listens at the kiln whether it burns as it should, and rakes out the charcoal. The second one
## splits wood, ladles the tar into barrels and loses a fight with a puddle. Places are in the building before turning, as in
## LeatherWork, which asks this for the tar yard.

## Poses of citizen.gdshader.
const LISTEN := 240
const STUCK := 242
const LAST := 244
const CHOP := 3
const KNEEL := 60
const REACH := 64
const DIG := 146
const LADLE := 118
const RAKE := 210
const AT_WOOD := Vector3(-1.2, -1.65, -90)
const AT_STACK := Vector3(-0.18, -0.04, 127)
const AT_TURF := Vector3(0.3, 1.35, 151)
const AT_EAR := Vector3(-0.02, -0.16, 127)
const AT_BLOCK := Vector3(-1.9, 0.62, 0)
const AT_POOL := Vector3(1.12, 2.75, 90)
const AT_PUDDLE := Vector3(0.75, 4.05, 20)
## Until when wood is stacked, covered, and burns; until when the other one splits wood.
const STACKED := 0.3
const COVERED := 0.46
const BURNT := 0.84
const SPLIT := 0.44
const ROUNDS := 3
## Of each round this is spent at the wood.
const TAKING := 0.35
const LOGS := 21
const TAR := &"tar"
const ON_RACK := 11


static func _round(p: float) -> float:
	return p / STACKED * ROUNDS


static func place(turn: int, p: float) -> Vector3:
	if turn:
		return AT_BLOCK if p < SPLIT else AT_POOL if p < BURNT else AT_PUDDLE
	if p < STACKED:
		return AT_WOOD if fmod(_round(p), 1.0) < TAKING else AT_STACK
	return AT_TURF if p < COVERED or p >= BURNT else AT_EAR


static func pose(turn: int, p: float, time: float) -> float:
	if turn:
		return CHOP + fmod(time / 1.5, 1.0) * 0.998 if p < SPLIT else LADLE + fmod(time / 2.6, 1.0) * 0.998 if p < BURNT else STUCK + fmod(time / 5.0, 1.0) * 0.998
	if p < STACKED:
		return KNEEL + fmod(time / 2.0, 1.0) * 0.998 if fmod(_round(p), 1.0) < TAKING else REACH + fmod(time / 1.8, 1.0) * 0.998
	return DIG + fmod(time / 2.6, 1.0) * 0.998 if p < COVERED else LISTEN + fmod(time / 7.0, 1.0) * 0.998 if p < BURNT else RAKE + fmod(time / 1.9, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float) -> StringName:
	return &"tar_wood" if turn == 0 and p < STACKED and fmod(_round(p), 1.0) >= TAKING else &""


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := b.cycle_active and b.status == ProductionSystem.Status.WORKING
	for i: int in mini(b.output.get(TAR, 0), ON_RACK):
		out.append([&"tar_barrel", Transform3D(Basis(Vector3.UP, i * 0.9), on_rack(i))])
	for i: int in mini(b.output.get(&"coal", 0), 5):
		out.append([&"coal", Transform3D(Basis(Vector3.UP, 0.2 * (i % 3 - 1)), Vector3(-3.55, y + 0.17, 3.0) + [Vector3(0.6, 0, -0.45), Vector3(1.25, 0, -0.4), Vector3(0.65, 0, 0.1), Vector3(1.3, 0, 0.15), Vector3(0.95, 0.3, -0.15)][i] as Vector3)])
	for i: int in mini(b.input.get(&"wood", 0), 4):
		@warning_ignore("integer_division")
		out.append([&"wood", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(TarModels.SHED.position.x + 0.6, y + 0.2 + 0.36 * (i / 2), TarModels.SHED.get_center().y - 0.2 + 0.4 * (i % 2)))])
	if not b.cycle_active:
		_turf(out, TarModels.TURF.size())
		out.append(_pool(0.15))
		return out
	# the kiln
	if p < COVERED:
		for i: int in floori(LOGS * clampf(floorf(_round(p) + 1.0 - TAKING - (0.12 if walking else 0.0)) / ROUNDS, 0.0, 1.0)):
			out.append([&"tar_log", stacked(i)])
	if p >= STACKED and p < BURNT:
		_turf(out, clampi(ceili((p - STACKED) / (COVERED - STACKED) * TarModels.TURF.size()), 0, TarModels.TURF.size()))
	if p >= BURNT:
		# opened: first the hood is gone, then the charcoal
		var open := (p - BURNT) / (1.0 - BURNT)
		_turf(out, clampi(roundi((0.5 - open) * 4.0), 0, 2))
		out.append([&"tar_coals", Transform3D(Basis.from_scale(Vector3(1.0, 1.0 - 0.75 * open, 1.0)), Vector3(TarModels.KILN.x, TarModels.FLOOR, TarModels.KILN.y))])
	var flows := p >= COVERED + 0.04 and p < BURNT + 0.05
	var full := clampf((p - COVERED - 0.05) / (BURNT - COVERED), 0.0, 1.0)
	out.append(_pool(0.1 + 0.8 * full if p < BURNT else 0.9 - 0.6 * (p - BURNT) / (1.0 - BURNT)))
	if flows:
		out.append([&"tar_stream", Transform3D(Basis.IDENTITY, Vector3(TarModels.KILN.x, 0, 0))])
		for i: int in 3:
			# lumps slide down the gutter
			var t := fmod(time * 0.16 + i / 3.0, 1.0)
			out.append([&"tar_drop", Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.5)), Vector3(TarModels.KILN.x, lerpf(0.68, 0.61, t), lerpf(TarModels.GUTTER.x, TarModels.GUTTER.y, t)))])
	if busy and p >= COVERED and p < BURNT:
		for i: int in 7:
			var a := (i + 1) * PI / 4.0
			var glow := 0.55 + 0.25 * sin(time * (2.1 + 0.3 * i) + i * 2.0)
			out.append([&"glow", Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.75, glow * 0.45, 0.35)), Vector3(TarModels.KILN.x, 0.63, TarModels.KILN.y) + Basis(Vector3.UP, a) * Vector3(0, 0, TarModels.KILN_R + 0.01))])
		for i: int in 9:
			var t := fmod(time * 0.13 + i / 9.0, 1.0)
			out.append([&"tar_smoke", Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * (0.7 + 2.2 * t) * (1.0 - smoothstep(0.75, 1.0, t))), Vector3(TarModels.KILN.x + 0.9 * t * t + 0.15 * sin(i * 2.3 + time * 0.5), TarModels.TOP_OF_KILN + 2.9 * t, TarModels.KILN.y + 0.15 * cos(i * 1.9 + time * 0.4)))])
	if p >= SPLIT and b.workers > 1:
		# the barrel that is being filled
		out.append([&"tar_barrel" if p >= BURNT else &"tar_barrel_open", Transform3D(Basis.IDENTITY, Vector3(1.2, y, 3.5))])
	if busy and b.workers > 1 and p >= BURNT and not walking:
		out.append([&"tar_strands", Transform3D(Basis.from_scale(Vector3(1.0, clampf(sole(fmod(time / 5.0, 1.0)), 0.02, 1.0), 1.0)), Vector3(AT_PUDDLE.x - 0.13, y + 0.012, AT_PUDDLE.y + 0.1))])
	return out


## How high the boot is pulled out of the tar (0..1), as in the shader.
static func sole(t: float) -> float:
	var tug := smoothstep(0.08, 0.3, t) * (0.55 + 0.2 * sin(t * 40.0)) + 0.45 * smoothstep(0.5, 0.62, t)
	return tug * (1.0 - smoothstep(0.7, 0.78, t))


static func _turf(out: Array[Array], n: int) -> void:
	for i: int in n:
		out.append([StringName("tar_turf%d" % i), Transform3D.IDENTITY])


static func _pool(full: float) -> Array:
	return [&"tar_pool", Transform3D(Basis.IDENTITY, Vector3(TarModels.POOL.x, lerpf(0.51, TarModels.POOL.y - 0.02, full), TarModels.POOL.z))]


## A log of the cone: they lean against each other, the outer ones more.
static func stacked(i: int) -> Transform3D:
	var ring := 0 if i < 7 else 1
	var a := i * TAU / 7.0 if ring == 0 else (i - 7) * TAU / 14.0
	var r := 0.5 if ring == 0 else 1.35
	return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.18 if ring == 0 else -0.62), Vector3(TarModels.KILN.x, TarModels.FLOOR, TarModels.KILN.y) + Vector3(sin(a), 0, cos(a)) * r)


static func on_rack(i: int) -> Vector3:
	var below := i < 6
	return Vector3(TarModels.RACK.position.x + 0.3 + 0.5 * (i if below else i - 6) + (0.0 if below else 0.25), BuildingModels.FLOOR_Y + (0.14 if below else 0.7), TarModels.RACK.get_center().y)


# --- the things ---------------------------------------------------------------------------------------------

## A barrel with tar running down its side.
static func barrel(m: MeshBuilder, at: Vector3, k: float, open := false) -> void:
	WorkshopModels._barrel(m, at, 0.22 * k, 0.55 * k)
	CoopWork._round(m, at + Vector3(0, 0.55 * k, 0), 0.16 * k, 0.012 * k, TarModels.TAR if open else WorkshopModels._tint(WorkshopModels.LIGHT, 1.1))
	for drip: Array in [[-0.05, 0.03, 0.3], [0.03, 0.09, 0.42], [-0.12, -0.08, 0.44]]:
		m.box(at + Vector3(float(drip[0]), float(drip[2]), 0.14) * k, at + Vector3(float(drip[1]), 0.555, 0.232) * k, TarModels.TAR, true)
	m.box(at + Vector3(0.14, 0.36, -0.06) * k, at + Vector3(0.232, 0.555, 0.02) * k, TarModels.TAR, true)


static func bucket(m: MeshBuilder, at: Vector3) -> void:
	CoopWork._round(m, at, 0.14, 0.24, WorkshopModels.LIGHT)
	CoopWork._round(m, at + Vector3(0, 0.06, 0), 0.15, 0.035, WorkshopModels.IRON)
	CoopWork._round(m, at + Vector3(0, 0.241, 0), 0.115, 0.004, TarModels.TAR)
	m.box(at + Vector3(0.03, 0.1, 0.12), at + Vector3(0.08, 0.242, 0.152), TarModels.TAR, true)


## Pieces of charcoal lying across each other.
static func _coals(m: MeshBuilder, at: Vector3, k: float) -> void:
	for i: int in 9:
		var one := MeshBuilder.new()
		var c := WorkshopModels._tint(TarModels.COAL, 1.0 + 0.22 * (i % 3))
		one.box(Vector3(-0.15, -0.05, -0.05) * k, Vector3(0.15, 0.05, 0.05) * k, c, true)
		one.box(Vector3(0.15, -0.04, -0.04) * k, Vector3(0.16, 0.04, 0.04) * k, Color("#6d6763", 0.0), true)
		var a := i * 2.4
		m.append(one, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.2 * (i % 3 - 1)), at + Vector3(cos(a) * 0.2, 0.05 * (i % 3), sin(a) * 0.14) * k))


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"tar":
			barrel(m, Vector3(0, -0.2, 0.02), 0.86)
		&"tar_big":
			barrel(m, Vector3.ZERO, 1.9)
		&"coal":
			_coals(m, Vector3(0, 0.02, 0), 0.62)
		&"coal_big":
			_coals(m, Vector3(0, 0.12, 0), 2.1)
			_coals(m, Vector3(0.05, 0.42, 0), 1.4)
		&"tar_barrel":
			barrel(m, Vector3.ZERO, 1.0)
		&"tar_barrel_open":
			barrel(m, Vector3.ZERO, 1.0, true)
		&"tar_bucket":
			bucket(m, Vector3.ZERO)
		&"tar_wood":
			for i: int in 5:
				@warning_ignore("integer_division")
				var at := Vector3(0, -0.12 + 0.13 * (i / 3), -0.1 + 0.14 * (i % 3) + 0.07 * (i / 3))
				m.box(at + Vector3(-0.42, 0, -0.06), at + Vector3(0.42, 0.12, 0.06), WorkshopModels._tint(WorkshopModels.PLANK, 0.85 + 0.07 * (i % 3)), true)
		&"tar_log":
			m.box(Vector3(-0.13, 0, -0.1), Vector3(0.13, 1.5, 0.1), WorkshopModels.PLANK, true)
			m.box(Vector3(-0.11, 0.0, 0.08), Vector3(0.11, 1.49, 0.13), WorkshopModels.BARK, true)
		&"tar_turf0", &"tar_turf1", &"tar_turf2", &"tar_turf3":
			TarModels.sods(m, String(what).right(1).to_int())
		&"tar_coals":
			var i := 0
			for ring: Array in [[0.0, 0.3, 1.7], [0.3, 0.6, 1.3], [0.6, 0.85, 0.8]]:
				CoopWork._round(m, Vector3(0, ring[0], 0), ring[2], float(ring[1]) - float(ring[0]), WorkshopModels._tint(TarModels.COAL, 0.9 + 0.15 * i))
				i += 1
			for k: int in 14:
				var a := k * 2.4
				var r := 0.3 + 0.1 * k
				var at := Vector3(cos(a) * r, 0.95 - 0.5 * r, sin(a) * r)
				m.box(at + Vector3(-0.16, -0.05, -0.05), at + Vector3(0.16, 0.07, 0.05), WorkshopModels._tint(TarModels.COAL, 1.0 + 0.25 * (k % 3)), true)
		&"tar_stream":
			m.beam(Vector3(0, 0.62, TarModels.GUTTER.x - 0.05), Vector3(0, 0.555, TarModels.GUTTER.y + 0.02), 0.1, TarModels.TAR)
			m.box(Vector3(-0.045, 0.5, TarModels.GUTTER.y), Vector3(0.045, 0.6, TarModels.GUTTER.y + 0.08), TarModels.TAR, true)
		&"tar_drop":
			CoopWork._round(m, Vector3(0, -0.02, 0), 0.07, 0.05, Color("#3a302c", 0.0))
		&"tar_pool":
			CoopWork._round(m, Vector3.ZERO, TarModels.POOL_R - 0.05, 0.004, TarModels.TAR)
			m.box(Vector3(-0.2, 0.004, -0.12), Vector3(0.02, 0.008, -0.05), Color("#6a625e", 0.0))
		&"tar_smoke":
			for part: Array in [[0.0, 0.0, 0.0, 0.13], [0.11, 0.06, 0.03, 0.09], [-0.1, 0.05, -0.05, 0.08], [0.02, 0.15, 0.04, 0.07]]:
				var at := Vector3(part[0], part[1], part[2])
				m.box(at - Vector3.ONE * float(part[3]), at + Vector3.ONE * float(part[3]), Color("#c9c4ba", 0.0), true)
		&"tar_strands":
			for s: Array in [[-0.07, -0.08], [0.05, -0.05], [-0.04, 0.06], [0.07, 0.09], [0.0, 0.0]]:
				m.box(Vector3(float(s[0]) - 0.012, 0, float(s[1]) - 0.012), Vector3(float(s[0]) + 0.012, 0.24, float(s[1]) + 0.012), TarModels.TAR, true)
