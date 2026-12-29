class_name OilWork
extends RefCounted
## What the two at the oil mill do by the progress of the work, and where everything lies then. Oil (the first recipe): one
## pushes the bar of the basin round while the other layers crushed olives between round mats, both lean on the bar of the
## press, and in the end one pours the oil in a very thin stream while the other does not dare to breathe. Soap (the
## second): one stirs the kettle, the other cuts bars at the table, and bubbles fly about. Places are in the building
## before turning, as in LeatherWork, which asks this for the oil mill.

## Pose of citizen.gdshader: pours from a jug held in both hands, a leg in the air.
const POUR := 258
const LAST := 260
## Until when it is crushed, and pressed.
const CRUSHED := 0.46
const PRESSED := 0.76
const ROUNDS := 2.2
const WALK_R := 1.52
const HEAVE := 1.7
const LAYS := Vector3(-2.92, 1.98, 209)
const POURS := Vector3(4.78, 2.35, 90)
const WATCHES := Vector3(4.85, 3.2, 145)
const STIRS := Vector3(5.25, 2.02, 180)
const CUTS := Vector3(2.75, 1.62, 180)
const OIL := Color("#e3bd3a", 0.0)
const OIL_DARK := Color("#b99427", 0.0)
const PULP := Color("#5b5a33", 0.0)
const MAT := Color("#c3a262", 0.0)
const SOAP: Array[Color] = [Color("#cdd183", 0.0), Color("#dbdc9a", 0.0), Color("#bcc171", 0.0)]
const MATS := 6
const BARS := 24


static func place(turn: int, p: float, soap: bool) -> Vector3:
	if soap:
		return CUTS if turn else STIRS
	if p < CRUSHED:
		return LAYS if turn else on_round(p)
	if p < PRESSED:
		var press := OilMillModels.PRESS
		return Vector3(press.x + 0.62, press.z - 1.05, -90) if turn else Vector3(press.x - 0.62, press.z + 1.05, 90)
	return WATCHES if turn else POURS


static func pose(turn: int, p: float, time: float, soap: bool) -> float:
	if soap:
		return BreweryWork.BUSY + fmod(time / 1.6, 1.0) * 0.998 if turn else LeatherWork.STIR + fmod(time / 2.6, 1.0) * 0.998
	if p < CRUSHED:
		return BreweryWork.BUSY + fmod(time / 1.7, 1.0) * 0.998 if turn else BreweryWork.WALK + fposmod(angle(p) * WALK_R / BreweryWork.STEP, 1.0) * 0.998
	if p < PRESSED:
		return BreweryWork.HEAVE + fmod(time / HEAVE, 1.0) * 0.998
	return 0.0 if turn else POUR + fmod(time / 7.0, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float, soap: bool) -> StringName:
	if soap:
		return &""
	return &"oil_jug" if turn == 0 and p >= PRESSED else &"olive_pail" if turn == 0 and p >= CRUSHED else &""


static func angle(p: float) -> float:
	return clampf(p / CRUSHED, 0.0, 1.0) * TAU * ROUNDS - 1.2


static func on_round(p: float) -> Vector3:
	var a := angle(p)
	return Vector3(OilMillModels.BASIN.x + cos(a) * WALK_R, OilMillModels.BASIN.z + sin(a) * WALK_R, rad_to_deg(-a))


## Where the k-th jar of oil waits: along the wall of the taller wing.
static func _jar_at(k: int) -> Vector3:
	return Vector3(-0.78 + 0.02 * (k % 2), BuildingModels.FLOOR_Y, 1.62 + k * 0.42)


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var works := b.cycle_active
	var soap := works and b.second
	var oil := works and not b.second
	for k: int in mini(ceili(b.output.get(&"oil", 0) / 2.0), 5):
		out.append([&"amphora", Transform3D(Basis(Vector3.UP, 0.5 * k), _jar_at(k))])
	for i: int in mini(ceili(b.input.get(&"olives", 0) / 4.0), 5):
		out.append([&"olives", Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(-2.02 - 0.5 * (i % 2), y + 0.12 + (0.0 if i < 4 else 0.3), 0.0 - 0.0 * i + 0.55 * floorf((i % 4) / 2.0) - 0.2))])
	if soap:
		# crushed olives for the kettle
		out.append([&"olive_pail", Transform3D(Basis.IDENTITY, Vector3(4.55, y + 0.16, 1.75))])
	if b.input.get(&"wood", 0) > 0:
		out.append([&"wood", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.28, y + 0.42, 0.82))])
	# soap stands on the table in little towers, criss-cross
	var bars := mini(b.output.get(&"soap", 0), BARS)
	for k: int in bars:
		out.append([StringName("soap_bar_%d" % (k % 3)), bar(k)])
	# the basin: its stone runs round and turns
	var a := angle(p if oil else 1.0) + BreweryWork.BAR_AHEAD
	var turn := Basis(Vector3.UP, -a)
	var basin := OilMillModels.BASIN
	out.append([&"apple_bar", Transform3D(turn, basin)])
	out.append([&"apple_stone", Transform3D(turn, basin) * Transform3D(Basis(Vector3.RIGHT, a * 1.45) * Basis.from_scale(Vector3(1.25, 1.12, 1.12)), Vector3(0.6, 0.2 + 0.45, 0))])
	if oil and p < CRUSHED + 0.08:
		var done := clampf(p / CRUSHED, 0.0, 1.0)
		if done < 0.8:
			out.append([&"mill_olives", Transform3D(Basis.from_scale(Vector3(1, 1.0 - 0.6 * done, 1)), basin + Vector3(0, 0.2, 0))])
		if done > 0.2:
			out.append([&"olive_pulp", Transform3D(Basis.from_scale(Vector3(1, 0.4 + 0.6 * done, 1)), basin + Vector3(0, 0.2, 0))])
	# mats grow into a tower and are pressed flat
	var press := OilMillModels.PRESS
	var down := 0.0
	var swing := 0.25
	var mats := 0
	if oil:
		mats = MATS if p >= CRUSHED else clampi(floori(p / CRUSHED * (MATS + 1)), 0, MATS)
		if p >= CRUSHED and p < 0.99:
			var u := clampf((p - CRUSHED) / (PRESSED - CRUSHED), 0.0, 1.0)
			down = 0.0 if walking and p < PRESSED else 0.2 * smoothstep(0.0, 0.12, u) + 0.8 * u
			swing = 0.21 * sin(time / HEAVE * TAU) if p < PRESSED else 0.25
	for i: int in mats:
		var tall := 0.115 * (1.0 - 0.42 * down)
		out.append([&"press_mat", Transform3D(Basis(Vector3.UP, i * 0.7) * Basis.from_scale(Vector3(1.0 + 0.06 * down, tall / 0.115, 1.0 + 0.06 * down)), press + Vector3(0.02 * sin(i * 2.0), OilMillModels.PRESS_FLOOR + 0.05 + i * tall, 0.02 * cos(i * 3.0)))])
	out.append([&"oil_press", Transform3D(Basis(Vector3.UP, swing), press + Vector3(0, lerpf(1.1, 0.8, down), 0))])
	if oil and down > 0.05 and p < PRESSED + 0.04:
		for i: int in 5:
			var t := fposmod(time * 1.4 + i * 0.2, 1.0)
			out.append([&"oil_drop", Transform3D(Basis.IDENTITY, press + Vector3(0.02 * sin(i * 2.4), OilMillModels.PRESS_FLOOR - 0.02 * t, 0.74 + 0.12 * t) - Vector3(0, 0.1 * t * t, 0))])
	if oil and p >= CRUSHED + 0.05:
		out.append([&"oil_pool", Transform3D(Basis.from_scale(Vector3.ONE * 0.17), press + Vector3(0, y + 0.12 * clampf((p - CRUSHED) / 0.25, 0.1, 1.0), 0.86))])
	if oil and p >= PRESSED and not walking:
		# the thinnest stream in the world
		var t := fmod(time / 7.0, 1.0)
		var who := Transform3D(Basis(Vector3.UP, deg_to_rad(POURS.z)), Vector3(POURS.x, y, POURS.y))
		var angles := PersonPose.pour(t)
		var hands := (PersonPose.hand(0, angles) + PersonPose.hand(1, angles)) * 0.5 + Vector3(0, 0, 0.1)
		var tilt := Basis(Vector3.RIGHT, 0.2 + 1.15 * smoothstep(0.02, 0.14, t) * (1.0 - smoothstep(0.86, 0.97, t)))
		out.append([&"oil_jug", who * Transform3D(tilt, hands)])
		if t > 0.12 and t < 0.86:
			var mouth := who * (hands + tilt * Vector3(0, 0.2, 0.06))
			var jar := OilMillModels.JAR + Vector3(0, y + 0.6, 0)
			var grown := smoothstep(0.12, 0.2, t)
			var last := mouth
			for i: int in 5:
				var u := (i + 1) / 5.0 * grown
				var next := Vector3(lerpf(mouth.x, jar.x, sqrt(u)), lerpf(mouth.y, jar.y, u * u), jar.z)
				var way := next - last
				if way.length() > 0.005:
					out.append([&"oil_thread", Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1)), last)])
				last = next
	# the kettle
	var kettle := OilMillModels.KETTLE + Vector3(0, y + 0.72, 0)
	if soap:
		out.append([&"soap_mash", Transform3D(Basis(Vector3.UP, time * 0.8), kettle)])
		for i: int in 3:
			var flame := 0.5 + 0.12 * sin(time * 9.0 + i) + 0.08 * sin(time * 23.0)
			out.append([&"glow", Transform3D(Basis.from_scale(Vector3(3.0, flame, 0.5)), OilMillModels.KETTLE + Vector3(-0.15 + i * 0.15, y + 0.05, 0.2))])
		for i: int in 12:
			# bubbles rise, wobble and burst
			var t := fposmod(time * 0.24 + i / 12.0, 1.0)
			var h := absi(hash(Vector2i(i, floori(time * 0.24 + i / 12.0))))
			var size := (0.5 + (h & 7) / 7.0) * minf(t * 6.0, 1.0)
			if t < 0.72 + (h >> 4 & 3) * 0.08:
				out.append([&"soap_bubble", Transform3D(Basis.from_scale(Vector3.ONE * size), kettle + Vector3(((h >> 6 & 7) / 7.0 - 0.5) * 0.5 - 0.5 * t + 0.12 * sin(time * 2.0 + i), 0.05 + 1.9 * t, ((h >> 9 & 7) / 7.0 - 0.5) * 0.5 + 0.1 * cos(time * 1.7 + i)))])
		out.append([&"soap_block", Transform3D(Basis.from_scale(Vector3(1.0 - 0.75 * p, 1, 1)), OilMillModels.TABLE + Vector3(-0.1, OilMillModels.TABLE_TOP, 0.07))])
	return out


## Where the k-th bar of soap stands.
static func bar(k: int) -> Transform3D:
	@warning_ignore("integer_division")
	var tower := k / 12
	@warning_ignore("integer_division")
	var layer := k % 12 / 2
	var side := (k % 2) * 2 - 1
	var middle := OilMillModels.TABLE + Vector3(0.42 - tower * 0.32, OilMillModels.TABLE_TOP + layer * 0.075, -0.1)
	return Transform3D(Basis(Vector3.UP, PI * 0.5 * (layer % 2)), middle + (Vector3(0, 0, side * 0.055) if layer % 2 == 0 else Vector3(side * 0.055, 0, 0)))


# --- the things ---------------------------------------------------------------------------------------------

## Tall, with two handles and a cork; the foot at y = 0.
static func amphora(m: MeshBuilder, at: Vector3, k: float) -> void:
	var c := PotteryModels.FIRED
	for ring: Array in [[0.0, 0.05, 0.09, 0.85], [0.05, 0.18, 0.12, 0.94], [0.18, 0.4, 0.165, 1.0], [0.4, 0.5, 0.14, 1.06], [0.5, 0.56, 0.085, 0.98], [0.56, 0.68, 0.06, 0.94], [0.68, 0.72, 0.09, 1.1]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[2]) * k, (float(ring[1]) - float(ring[0])) * k, WorkshopModels._tint(c, ring[3]))
	CoopWork._round(m, at + Vector3(0, 0.72 * k, 0), 0.05 * k, 0.06 * k, WorkshopModels.PALE)
	var dark := WorkshopModels._tint(c, 0.82)
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(minf(s * 0.05, s * 0.16), 0.63, -0.022) * k, at + Vector3(maxf(s * 0.05, s * 0.16), 0.67, 0.022) * k, dark, true)
		m.box(at + Vector3(minf(s * 0.12, s * 0.16), 0.45, -0.022) * k, at + Vector3(maxf(s * 0.12, s * 0.16), 0.65, 0.022) * k, dark, true)


## A cut bar with a stamp of an olive leaf.
static func soap_bar(m: MeshBuilder, at: Vector3, k: float, tone: int) -> void:
	m.box(at + Vector3(-0.1, 0, -0.045) * k, at + Vector3(0.1, 0.07, 0.045) * k, SOAP[tone % 3], true)
	m.box(at + Vector3(-0.055, 0.07, -0.018) * k, at + Vector3(0.055, 0.073, 0.018) * k, WorkshopModels._tint(SOAP[tone % 3], 0.82), true)


## A little lamp of clay with its flame; the bottom at y = 0.
static func lamp(m: MeshBuilder, k: float, lit: bool) -> void:
	var c := PotteryModels.FIRED
	CoopWork._round(m, Vector3.ZERO, 0.06 * k, 0.025 * k, WorkshopModels._tint(c, 0.85))
	CoopWork._round(m, Vector3(0, 0.025 * k, 0), 0.1 * k, 0.055 * k, c)
	CoopWork._round(m, Vector3(0, 0.08 * k, 0), 0.055 * k, 0.004, HouseModels.HOLE)
	m.box(Vector3(0.08, 0.04, -0.03) * k, Vector3(0.17, 0.085, 0.03) * k, WorkshopModels._tint(c, 1.06), true)
	m.box(Vector3(-0.15, 0.035, -0.015) * k, Vector3(-0.09, 0.055, 0.015) * k, c, true)
	m.box(Vector3(-0.16, 0.035, -0.015) * k, Vector3(-0.14, 0.1, 0.015) * k, c, true)
	if lit:
		m.box(Vector3(0.135, 0.085, -0.018) * k, Vector3(0.171, 0.15, 0.018) * k, Color("#ff9a30", HouseModels.GLOWS), true)
		m.box(Vector3(0.143, 0.14, -0.01) * k, Vector3(0.163, 0.195, 0.01) * k, Color("#ffd673", HouseModels.GLOWS), true)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"oil":
			# two in a low crate with straw
			for i: int in 2:
				amphora(m, Vector3(-0.13 + 0.26 * i, -0.12, 0), 0.66)
			m.box(Vector3(-0.28, -0.13, -0.15), Vector3(0.28, 0.0, 0.15), WorkshopModels.LIGHT, true)
			m.box(Vector3(-0.25, 0.0, -0.12), Vector3(0.25, 0.03, 0.12), OliveModels.DRY[1])
		&"amphora":
			amphora(m, Vector3.ZERO, 0.92)
		&"oil_big":
			amphora(m, Vector3(-0.12, 0, -0.05), 1.7)
			var one := MeshBuilder.new()
			CoopWork._round(one, Vector3.ZERO, 0.16, 0.05, WorkshopModels._tint(PotteryModels.FIRED, 0.9))
			CoopWork._round(one, Vector3(0, 0.05, 0), 0.24, 0.08, PotteryModels.FIRED)
			CoopWork._round(one, Vector3(0, 0.13, 0), 0.2, 0.005, OIL)
			m.append(one, Transform3D(Basis.IDENTITY, Vector3(0.36, 0, 0.38)))
			OliveModels.olive(m, Vector3(0.05, 0.07, 0.55), 0.07, OliveModels.BLACK)
			OliveModels.olive(m, Vector3(-0.12, 0.07, 0.46), 0.07, OliveModels.GREEN)
		&"soap":
			m.box(Vector3(-0.27, -0.13, -0.17), Vector3(0.27, 0.0, 0.17), WorkshopModels.LIGHT, true)
			for k: int in 8:
				@warning_ignore("integer_division")
				soap_bar(m, Vector3(-0.13 + 0.26 * (k % 2), 0.0 + 0.09 * (k / 4), -0.07 + 0.14 * (k / 2 % 2)), 1.15, k)
		&"soap_big":
			for k: int in 3:
				var at: Vector3 = [Vector3(-0.32, 0, 0.1), Vector3(0.34, 0, 0.02), Vector3(0.0, 0.29, 0.06)][k]
				soap_bar(m, at, 4.0, k)
		&"soap_bar_0", &"soap_bar_1", &"soap_bar_2":
			soap_bar(m, Vector3.ZERO, 1.0, String(what).right(1).to_int())
		&"soap_block":
			m.box(Vector3(-0.5, 0, -0.09), Vector3(0.0, 0.16, 0.09), SOAP[0])
		&"soap_mash":
			CoopWork._round(m, Vector3.ZERO, 0.36, 0.02, SOAP[2])
			for i: int in 9:
				var a := i * 2.4
				var r := 0.05 + 0.03 * i
				CoopWork._round(m, Vector3(cos(a) * r, 0.015, sin(a) * r), 0.04 + 0.012 * (i % 3), 0.035, Color("#eef4e4", 0.0))
		&"soap_bubble":
			# only its edges, and a glint
			var c := Color("#dff0f2", 0.0)
			for i: int in 3:
				var one := MeshBuilder.new()
				for k: int in 8:
					var a := k * TAU / 8.0
					var b := (k + 1) * TAU / 8.0
					one.beam(Vector3(cos(a), sin(a), 0) * 0.07, Vector3(cos(b), sin(b), 0) * 0.07, 0.011, c)
				m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 3.0), Vector3.ZERO))
			m.box(Vector3(0.025, 0.03, 0.03), Vector3(0.05, 0.055, 0.05), Color.WHITE, true)
		&"mill_olives":
			for i: int in 60:
				var a := i * 2.399
				var r := 0.34 + 0.44 * fposmod(i * 0.618, 1.0)
				OliveModels.olive(m, Vector3(cos(a) * r, 0.05 + 0.05 * (i % 3), sin(a) * r), 0.05, OliveModels.GREEN if i % 3 == 0 else OliveModels.BLACK)
		&"olive_pulp":
			for i: int in 16:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.14, 0.0, 0.3), Vector3(0.14, 0.06 + 0.02 * (i % 3), 0.78), WorkshopModels._tint(PULP, 0.92 + 0.07 * (i % 3)))
				m.append(one, Transform3D(Basis(Vector3.UP, i * TAU / 16.0), Vector3.ZERO))
		&"olive_pail":
			CowModels._staves(m, Vector3(0, -0.16, 0), 0.19, 0.26)
			m.box(Vector3(-0.14, 0.0, -0.14), Vector3(0.14, 0.07, 0.14), PULP)
		&"press_mat":
			CoopWork._round(m, Vector3.ZERO, 0.42, 0.075, MAT)
			CoopWork._round(m, Vector3(0, 0.02, 0), 0.435, 0.03, WorkshopModels._tint(MAT, 0.84))
			CoopWork._round(m, Vector3(0, 0.075, 0), 0.38, 0.04, PULP)
		&"oil_press":
			# the screw, the board under it and the long bar
			CoopWork._round(m, Vector3(0, 0.06, 0), 0.4, 0.09, WorkshopModels.LIGHT)
			CoopWork._round(m, Vector3(0, 0.15, 0), 0.085, 1.0, WorkshopModels.PALE)
			for i: int in 9:
				CoopWork._round(m, Vector3(0, 0.36 + i * 0.09, 0), 0.105, 0.035, WorkshopModels.LIGHT)
			m.box(Vector3(-0.13, 0.17, -0.13), Vector3(0.13, 0.33, 0.13), WorkshopModels.WOOD, true)
			m.beam(Vector3(-1.05, 0.25, 0), Vector3(1.05, 0.25, 0), 0.08, WorkshopModels.WOOD)
		&"oil_drop":
			m.box(Vector3(-0.025, -0.04, -0.025), Vector3(0.025, 0.04, 0.025), OIL, true)
		&"oil_thread":
			m.box(Vector3(-0.016, 0, -0.016), Vector3(0.016, 1.0, 0.016), OIL)
		&"oil_pool":
			CoopWork._round(m, Vector3.ZERO, 1.0, 0.03, OIL)
		&"oil_jug":
			PotteryWork.jug(m, Vector3(0, -0.2, 0), 0.95, PotteryModels.FIRED)
		&"oil_lamp":
			lamp(m, 1.0, false)
		&"oil_lamp_lit":
			lamp(m, 1.0, true)
