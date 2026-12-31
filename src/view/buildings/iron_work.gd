class_name IronWork
extends RefCounted
## What the two at the iron works do by the progress of the work. The first one fills a barrow with ore, pushes it up the ramp,
## tips it into the furnace, backs down again, wipes their forehead, opens the mouth with a bar and ladles iron along the
## moulds. The second one walks in the wheel that works the bellows; when the iron flows, the fire is just right for toast.
## Places are in the building before turning, as in LeatherWork, which asks this for the iron works.

## Poses of citizen.gdshader.
const TOAST := 250
const LAST := 252
const WALK := 1
const PUSH := 164
const TIP := 21
const DIG := 146
const WIPE := 86
const BREAK := 36
const LADLE := 118
## Until when: loading, up the ramp, tipping, down again, resting, opening the mouth, ladling.
const LOADED := 0.2
const UPHILL := 0.36
const TIPPED := 0.45
const DOWN := 0.59
const RESTED := 0.66
const OPENED := 0.72
const POURED := 0.95
const AT_HEAP := Vector3(4.05, 1.65, 125)
const LANE := 2.62
const FOOT := 2.55
const TOP := -3.75
const AT_REST := Vector3(1.0, 0.0, 180)
const AT_MOUTH := Vector3(0.2, -1.2, 212)
const LADLES := 3.05
const IN_WHEEL := Vector3(IronModels.WHEEL.x, IronModels.WHEEL.z, 0)
const AT_TOAST := Vector3(0.75, -1.2, 232)
## Metres a second in the wheel, and how long a slice takes.
const PACE := 1.0
const SLICE := 9.0
const IRON := &"iron"
const ORE := &"ore"
const LUMPS := 26
const ON_RACK := 24
## A gun: until when the furnace is as usual, the mould is filled, the iron is left alone, the clay is broken off; then the
## gun lies on trestles and both rub it until they can see themselves in it.
const CAST := 0.52
const FILLED := 0.66
const COLD := 0.74
const FREED := 0.84
const MOULD := Vector3(-2.7, 0, 4.35)
const TRESTLES := Vector3(-0.2, 0, 4.3)
const AT_MOULD := Vector3(-2.7, 3.35, 0)


## 0 = at the foot of the ramp, 1 = on the landing.
static func climbed(p: float) -> float:
	if p < LOADED:
		return 0.0
	if p < UPHILL:
		return (p - LOADED) / (UPHILL - LOADED)
	return 1.0 if p < TIPPED else 1.0 - clampf((p - TIPPED) / (DOWN - TIPPED), 0.0, 1.0)


## The barrow and whoever holds it: up with the wheel ahead, and down backwards.
static func with_barrow(p: float) -> Vector3:
	var turned := 90.0 * smoothstep(UPHILL - 0.02, UPHILL + 0.01, p) * (1.0 - smoothstep(TIPPED - 0.01, TIPPED + 0.02, p))
	return Vector3(LANE + turned / 90.0 * 0.35, lerpf(FOOT, TOP, climbed(p)), 180.0 + turned)


## The progress of iron in bars that looks like this progress of a gun.
static func as_iron(p: float) -> float:
	return minf(p / CAST, 0.999) * OPENED


static func _gun_place(turn: int, p: float) -> Vector3:
	if p < CAST:
		return place(turn, as_iron(p))
	if p < FREED:
		return AT_TOAST if turn else AT_MOULD
	var along := 0.55 * sin((p - FREED) * 60.0 + turn * 2.2)
	return Vector3(TRESTLES.x + along, TRESTLES.z + (0.72 if turn else -0.72), 180 if turn else 0)


static func _gun_pose(turn: int, p: float, time: float) -> float:
	if p < CAST:
		return pose(turn, as_iron(p), time)
	if p >= FREED:
		return BatteryView.RUB + fmod(time / 1.5 + turn * 0.4, 1.0) * 0.998
	if turn:
		return pose(1, OPENED, time)
	if p < FILLED:
		return LADLE + fmod(time / 2.4, 1.0) * 0.998
	return WIPE + fmod(time / 2.6, 1.0) * 0.998 if p < COLD else BREAK + fmod(time / 1.8, 1.0) * 0.998


static func place(turn: int, p: float, gun := false) -> Vector3:
	if gun:
		return _gun_place(turn, p)
	if turn:
		return IN_WHEEL if p < OPENED else AT_TOAST
	if p < LOADED - 0.02:
		return AT_HEAP
	if p < DOWN:
		return with_barrow(p)
	if p < RESTED:
		return AT_REST
	return AT_MOUTH if p < OPENED else Vector3(ladling(p), LADLES, 180)


## Along the moulds (x).
static func ladling(p: float) -> float:
	return lerpf(IronModels.mould_at(0).x, IronModels.mould_at(3).x, clampf((p - OPENED) / (POURED - OPENED), 0.0, 1.0))


static func pose(turn: int, p: float, time: float, gun := false) -> float:
	if gun:
		return _gun_pose(turn, p, time)
	if turn:
		return WALK + fposmod(time * PACE / 1.5, 1.0) * 0.998 if p < OPENED else TOAST + fposmod(time / SLICE, 1.0) * 0.998
	if p < LOADED - 0.02:
		return DIG + fmod(time / 2.3, 1.0) * 0.998
	if p < DOWN:
		if p >= UPHILL + 0.01 and p < TIPPED - 0.01:
			return PUSH
		return PUSH + fposmod((FOOT - with_barrow(p).y) / 1.3, 1.0) * 0.998
	if p < RESTED:
		return WIPE + fmod(time / 2.6, 1.0) * 0.998
	return BREAK + fmod(time / 1.8, 1.0) * 0.998 if p < OPENED else LADLE + fmod(time / 2.4, 1.0) * 0.998


## How far the slice is pulled back to be looked at (0 = in the glow), as in the shader.
static func looked_at(t: float) -> float:
	return smoothstep(0.6, 0.68, t) * (1.0 - smoothstep(0.93, 1.0, t))


static func things(b: Building, p: float, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := b.cycle_active and b.status == ProductionSystem.Status.WORKING
	if not b.cycle_active:
		p = 0.0
	var gun := b.cycle_active and b.recipe == 2
	if gun or b.output.get(Battery.GUN, 0) > 0 or b.casting:
		_casting(out, b, p if gun else -1.0, time)
	if gun:
		p = as_iron(p) if p < CAST else OPENED
	elif b.output.get(Battery.GUN, 0) == 0 and b.casting:
		for i: int in mini(b.input.get(IRON, 0), 12):
			# the iron for it waits beside the ore
			@warning_ignore("integer_division")
			out.append([&"iron_bar", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.35, y + 0.02 + 0.15 * (i / 3), 2.0 + 0.3 * (i % 3)))])
	for i: int in clampi(b.output.get(IRON, 0), 0, ON_RACK):
		out.append([&"iron_bar", racked(i)])
	for i: int in clampi(b.input.get(ORE, 0), 0, LUMPS):
		var at := MineWork.heaped(i)
		at.origin += IronModels.HEAP - MineModels.HEAP
		out.append([&"ore_lump", at])
	for i: int in mini(b.input.get(&"wood", 0), 6):
		@warning_ignore("integer_division")
		out.append([&"wood", Transform3D(Basis.IDENTITY, Vector3(5.75, y + 0.2 + 0.36 * (i / 2), -1.72 + 0.42 * (i % 2)))])
	for i: int in mini(b.input.get(&"coal", 0), 3):
		out.append([&"coal", Transform3D(Basis(Vector3.UP, 0.15 * i), Vector3(4.15 + 0.7 * (i % 2), y + 0.17 + (0.3 if i == 2 else 0.0), -0.75))])
	# the wheel and the bellows: a step in the one is a breath of the other
	var turned := time * PACE / IronModels.WHEEL_R if busy and p < OPENED else 0.4
	out.append([&"iron_wheel", Transform3D(Basis(Vector3.RIGHT, turned), IronModels.WHEEL)])
	var breath := 0.5 + 0.5 * sin(turned * 2.0)
	var w := IronModels.BELLOWS
	out.append([&"iron_bellows", Transform3D(Basis(Vector3.BACK, -0.08 - 0.38 * breath), w + Vector3(0.75, 0.05, 0))])
	out.append([&"iron_folds", Transform3D(Basis.from_scale(Vector3(1, 0.25 + 0.75 * breath, 1)), w + Vector3(-0.05, 0.04, 0))])
	var back := w + Vector3(0.75, 0.05, 0) + Vector3(-1.45 * cos(0.08 + 0.38 * breath), 1.45 * sin(0.08 + 0.38 * breath), 0.0)
	var crank := Vector3(-3.7, IronModels.WHEEL.y + 0.3 * sin(turned * 2.0), IronModels.WHEEL.z + 0.3 * cos(turned * 2.0))
	out.append(_rod(&"iron_rod", Vector3(back.x + 0.05, back.y + 0.08, w.z + 0.4), crank))
	# the barrow
	var at := with_barrow(p)
	var stands := Transform3D(Basis(Vector3.UP, deg_to_rad(at.z)), Vector3(at.x, IronModels.floor_at(Vector2(at.x, at.y)), at.y))
	var tips := p >= UPHILL + 0.02 and p < TIPPED - 0.02
	if p > LOADED - 0.02 and p < DOWN and not tips:
		# along the slope of the ramp
		var ahead := stands * Vector3(0, 0, 1.85)
		var rise := IronModels.floor_at(Vector2(ahead.x, ahead.z)) - stands.origin.y
		stands.basis = stands.basis * Basis(Vector3.RIGHT, -atan2(rise, 1.85))
	elif tips:
		stands.basis = stands.basis * Basis(Vector3.RIGHT, 0.3 * sin(PI * clampf((p - UPHILL - 0.02) / (TIPPED - UPHILL - 0.04), 0.0, 1.0)))
	out.append([&"barrow", stands])
	var load := clampf(p / (LOADED - 0.03), 0.0, 1.0) if p < UPHILL + 0.03 else 0.0
	if busy and load > 0.15:
		out.append([&"iron_charge", stands * Transform3D(Basis.from_scale(Vector3(1, load, 1)), Vector3(0, 0.66, 1.2))])
	if not busy:
		return out
	# fire in the mouth, and the iron
	out.append([&"iron_fire", Transform3D.IDENTITY])
	for i: int in 5:
		var flame := 0.75 + 0.3 * sin(time * (5.0 + i) + i * 1.9)
		out.append([&"glow", Transform3D(Basis.from_scale(Vector3(4.0, flame * (1.5 if p < OPENED else 2.2), 0.5)), IronModels.ARCH + Vector3(-0.36 + i * 0.18, -0.62, 0.08))])
	if gun:
		return out
	if p >= OPENED and p < POURED:
		out.append([&"iron_stream", Transform3D.IDENTITY])
	for i: int in 8:
		var filled := OPENED + (POURED - OPENED) * ((i % 4) / 3.0) * 0.92
		if p >= filled:
			out.append([&"iron_hot" if p < filled + 0.08 else &"iron_warm" if p < filled + 0.17 else &"iron_set", Transform3D(Basis.IDENTITY, IronModels.mould_at(i))])
	if b.workers > 1 and p >= OPENED:
		var t := fposmod(time / SLICE, 1.0)
		var look := looked_at(t)
		var hand := Vector3(AT_TOAST.x - 0.38, lerpf(0.86, 1.12, look), AT_TOAST.y - 0.3)
		var tip := Vector3(IronModels.ARCH.x + 0.12, 0.98, IronModels.ARCH.z + 0.12).lerp(Vector3(AT_TOAST.x - 0.3, 1.62, AT_TOAST.y - 0.62), look)
		out.append(_rod(&"toast_fork", hand, tip))
		out.append([&"toast" if t < 0.35 else &"toast_done" if t < 0.75 or look > 0.5 else &"toast", Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.3), tip)])
		if look > 0.5:
			for i: int in 2:
				var s := fposmod(time * 0.6 + i * 0.5, 1.0)
				out.append([&"tar_smoke", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.25 + 0.3 * s) * (1.0 - smoothstep(0.7, 1.0, s))), tip + Vector3(0.05 * i, 0.1 + 0.5 * s, 0))])
	return out


## The clay mould in its ring of stones, and the gun that comes out of it. p < 0: nothing is being cast.
static func _casting(out: Array[Array], b: Building, p: float, time: float) -> void:
	var y := BuildingModels.FLOOR_Y
	out.append([&"mould_pit", Transform3D(Basis.IDENTITY, MOULD + Vector3(0, y, 0))])
	out.append([&"trestle", Transform3D(Basis.IDENTITY, TRESTLES + Vector3(-0.62, y, 0))])
	out.append([&"trestle", Transform3D(Basis.IDENTITY, TRESTLES + Vector3(0.62, y, 0))])
	var lies := Transform3D(Basis(Vector3.UP, PI * 0.5), TRESTLES + Vector3(-0.1, y + 0.95, 0))
	if b.output.get(Battery.GUN, 0) > 0 or p >= FREED:
		out.append([&"cannon_barrel" if p < FREED or p > 0.93 else &"cannon_raw", lies])
	if p < 0.0 or p >= FREED:
		return
	var stands := MOULD + Vector3(0, y, 0)
	if p < COLD:
		out.append([&"mould_clay", Transform3D(Basis.IDENTITY, stands)])
		if p >= CAST and p < FILLED + 0.05:
			out.append([&"mould_glow", Transform3D(Basis.IDENTITY, stands + Vector3(0, 2.02, 0))])
			for i: int in 3:
				var s := fposmod(time * 0.5 + i * 0.33, 1.0)
				out.append([&"tar_smoke", Transform3D(Basis(Vector3.UP, i * 2.0).scaled(Vector3.ONE * (0.4 + 0.5 * s) * (1.0 - smoothstep(0.7, 1.0, s))), stands + Vector3(0.1 * i - 0.1, 2.15 + 0.9 * s, 0.05))])
		return
	# half of the clay is off already, and lies there
	out.append([&"cannon_raw", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), stands + Vector3(0, 0.98, 0))])
	var off := smoothstep(COLD, COLD + 0.05, p)
	out.append([&"mould_half", Transform3D(Basis(Vector3.RIGHT, -1.25 * off), stands + Vector3(0, 0.02, -0.12 - 0.12 * off))] if off < 1.0 else [&"mould_bits", Transform3D(Basis.IDENTITY, stands + Vector3(0, 0, 0))])
	if p < FREED - 0.03:
		out.append([&"mould_half", Transform3D(Basis(Vector3.UP, PI), stands + Vector3(0, 0.02, 0.1))])


## A stick (one metre along z) from here to there.
static func _rod(what: StringName, from: Vector3, to: Vector3) -> Array:
	var way := to - from
	return [what, Transform3D(Basis.looking_at(way, Vector3.UP, true).scaled_local(Vector3(1, 1, way.length())), from)]


## Bars across each other, six in a layer.
static func racked(i: int) -> Transform3D:
	@warning_ignore("integer_division")
	var layer := i / 6
	var k := i % 6
	var u := -0.75 + 0.3 * k
	var y := BuildingModels.FLOOR_Y + 0.14 + 0.15 * layer
	if layer % 2 == 0:
		return Transform3D(Basis.from_scale(Vector3(1, 1, 1.75)), IronModels.RACK + Vector3(u, y, 0))
	return Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(0.85, 1, 2.0)), IronModels.RACK + Vector3(0, y, u * 0.8))


# --- the things -------------------------------------------------------------------------------------------------

## A bar, 0.8 m long and narrower at the top.
static func bar(m: MeshBuilder, at: Vector3, k: float, c: Color) -> void:
	m.box(at + Vector3(-0.13, 0, -0.4) * k, at + Vector3(0.13, 0.08, 0.4) * k, WorkshopModels._tint(c, 0.9), true)
	m.box(at + Vector3(-0.095, 0.08, -0.36) * k, at + Vector3(0.095, 0.14, 0.36) * k, WorkshopModels._tint(c, 1.12), true)


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"iron":
			for i: int in 5:
				@warning_ignore("integer_division")
				var at := Vector3(0, -0.14 + 0.1 * (i / 3), -0.15 + 0.15 * (i % 3) + 0.075 * (i / 3))
				m.box(at + Vector3(-0.34, 0, -0.065), at + Vector3(0.34, 0.055, 0.065), WorkshopModels._tint(IronModels.BAR, 0.88 + 0.05 * (i % 3)), true)
				m.box(at + Vector3(-0.31, 0.055, -0.045), at + Vector3(0.31, 0.095, 0.045), WorkshopModels._tint(IronModels.BAR, 1.12 + 0.05 * (i % 3)), true)
		&"iron_big":
			for i: int in 3:
				bar(m, Vector3(-0.42 + 0.42 * i, 0, 0), 1.5, WorkshopModels._tint(IronModels.BAR, 0.95 + 0.06 * i))
			for i: int in 2:
				bar(m, Vector3(-0.21 + 0.42 * i, 0.21, 0.02), 1.5, WorkshopModels._tint(IronModels.BAR, 1.05 + 0.06 * i))
		&"iron_bar":
			bar(m, Vector3.ZERO, 1.0, IronModels.BAR)
		&"iron_hot", &"iron_warm", &"iron_set":
			var c := IronModels.HOTTER if what == &"iron_hot" else IronModels.EMBER if what == &"iron_warm" else IronModels.COOL
			m.box(Vector3(-0.19, 0.0, -0.39), Vector3(0.19, 0.05, 0.39), c)
			if what != &"iron_set":
				m.box(Vector3(-0.12, 0.05, -0.3), Vector3(0.1, 0.055, 0.25), IronModels.HOTTER if what == &"iron_warm" else Color("#ffdf90", HouseModels.GLOWS))
		&"iron_fire":
			var at := IronModels.ARCH + Vector3(0, 0, 0.065)
			m.box(at + Vector3(-0.55, -0.65, -0.02), at + Vector3(0.55, 0.05, 0.0), IronModels.EMBER)
			m.box(at + Vector3(-0.42, -0.65, -0.01), at + Vector3(0.42, -0.2, 0.012), IronModels.HOT)
			m.box(at + Vector3(-0.25, -0.65, 0.0), at + Vector3(0.25, -0.38, 0.024), IronModels.HOTTER)
		&"iron_stream":
			m.beam(Vector3(IronModels.ARCH.x, 0.73, IronModels.TROUGH.x - 0.12), Vector3(IronModels.ARCH.x, 0.57, IronModels.TROUGH.y + 0.25), 0.15, IronModels.HOT)
			m.beam(Vector3(IronModels.ARCH.x + 0.02, 0.79, IronModels.TROUGH.x - 0.12), Vector3(IronModels.ARCH.x + 0.02, 0.63, IronModels.TROUGH.y + 0.25), 0.06, IronModels.HOTTER)
			m.box(Vector3(IronModels.ARCH.x - 0.07, 0.35, IronModels.TROUGH.y + 0.22), Vector3(IronModels.ARCH.x + 0.07, 0.62, IronModels.TROUGH.y + 0.34), IronModels.HOT, true)
			m.level(Vector2(IronModels.BED.position.x + 0.3, IronModels.BED.position.y + 0.08), Vector2(IronModels.BED.end.x - 0.3, IronModels.BED.position.y + 0.2), BuildingModels.FLOOR_Y + 0.108, IronModels.HOT)
		&"iron_wheel":
			YardParts.add_treadwheel(m, IronModels.WHEEL_R, IronModels.WHEEL_WIDE)
			m.beam(Vector3(0.9, 0, 0), Vector3(1.55, 0, 0), 0.16, HouseModels.IRON)
		&"iron_bellows":
			# the upper board, its hinge at the furnace
			m.box(Vector3(-1.5, 0.0, -0.6), Vector3(0.02, 0.09, 0.6), WorkshopModels.LIGHT, true)
			for x: float in [-1.35, -0.75, -0.15]:
				m.box(Vector3(x - 0.05, 0.09, -0.62), Vector3(x + 0.05, 0.12, 0.62), HouseModels.IRON, true)
			for i: int in 7:
				m.box(Vector3(-1.4 + 0.2 * i, 0.03, 0.6), Vector3(-1.36 + 0.2 * i, 0.07, 0.625), Color("#d9a441", 0.0), true)
		&"iron_folds":
			# leather in folds, high at the back
			for i: int in 5:
				var t := i / 5.0
				m.box(Vector3(-0.66, 0.6 * t * 0.9, -0.55 + 0.03 * (i % 2)), Vector3(0.72 - 1.3 * t, 0.6 * (t + 0.2) * 0.9, 0.55 - 0.03 * (i % 2)), WorkshopModels._tint(Color("#7b4a2c", 0.0), 0.88 + 0.14 * (i % 2)), true)
		&"iron_rod":
			m.box(Vector3(-0.045, -0.045, 0), Vector3(0.045, 0.045, 1), WorkshopModels.LIGHT, true)
		&"iron_charge":
			m.box(Vector3(-0.32, 0, -0.32), Vector3(0.32, 0.18, 0.36), MineModels.DARK)
			for i: int in 7:
				MineWork.lump(m, Vector3(-0.18 + 0.18 * (i % 3), 0.24 + 0.05 * (i % 2), -0.24 + 0.08 * i), 0.13, i)
		&"toast_fork":
			m.box(Vector3(-0.015, -0.015, -0.3), Vector3(0.015, 0.015, 1), HouseModels.IRON, true)
		&"toast", &"toast_done":
			var c := Color("#e9c88a", 0.0) if what == &"toast" else Color("#8a5328", 0.0)
			m.box(Vector3(-0.13, -0.1, -0.025), Vector3(0.13, 0.1, 0.025), c, true)
			m.box(Vector3(-0.11, 0.1, -0.025), Vector3(0.11, 0.14, 0.025), WorkshopModels.CRUST, true)
