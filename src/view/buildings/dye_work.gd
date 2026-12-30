class_name DyeWork
extends RefCounted
## What the two at the dye house do by the progress of the work, and where everything lies then. Dye (the first recipe): one
## stirs the green vat, sits down at the mortar and fills a sack; the other kneads leaves into balls and stirs. Cloth (the
## second): one stirs, lifts the cloth out of the vat, and it turns from green to blue in the air; it is hung on the rack, and
## only then somebody notices what their hands look like, after scratching a cheek. The other rinses. Places are in the
## building before turning, as in LeatherWork, which asks this for the dye house.

## Poses of citizen.gdshader: lifts something wet out of a vat, looks at blue hands and scratches a cheek.
const LIFT := 274
const SMEAR := 276
const LAST := 278
const STIRRED := 0.3
const LIFTED := 0.6
const HUNG := 0.82
const GROUND := 0.72
const FILLED := 0.85
const HALF := 0.5
## Steps from green to blue.
const STEPS := 5
const STRIPS := 4
const STRIP := Vector2(0.62, 1.55)
const AT_VAT := 3.06
const GRINDS := Vector3(-2.75, 4.04, 0)
const FILLS := Vector3(0.3, 3.95, 90)
const HANGS := Vector3(4.55, 0.12, 180)
const NOTICES := Vector3(4.55, 0.12, 20)
const KNEADS := Vector3(3.45, 2.86, 180)
const RINSES := Vector3(4.5, 2.05, 90)
const SACK := Vector3(0.95, 0, 3.9)


static func place(turn: int, p: float, cloth: bool) -> Vector3:
	if turn:
		if cloth:
			return _before(2) if p < HALF else RINSES
		return KNEADS if p < HALF else _before(2)
	if cloth:
		return _before(0) if p < LIFTED else HANGS if p < HUNG else NOTICES
	return _before(1) if p < STIRRED else GRINDS if p < GROUND else FILLS if p < FILLED else Vector3(FILLS.x, FILLS.y, 0)


static func _before(vat: int) -> Vector3:
	return Vector3(DyeHouseModels.VATS[vat].x, AT_VAT, 180)


static func pose(turn: int, p: float, time: float, cloth: bool) -> float:
	var stir := LeatherWork.STIR + fmod(time / 2.6, 1.0) * 0.998
	if turn:
		return stir if cloth == (p < HALF) else BreweryWork.BUSY + fmod(time / 1.6, 1.0) * 0.998
	if p < STIRRED:
		return stir
	if cloth:
		if p < LIFTED:
			return LIFT + lifted(p) * 0.998
		return 66.0 + fmod(time / 1.8, 1.0) * 0.998 if p < HUNG else SMEAR + clampf((p - HUNG) / (0.99 - HUNG), 0.0, 1.0) * 0.998
	if p < GROUND:
		return SpiceWork.GRIND + fmod(time / 1.5, 1.0) * 0.998
	return BreweryWork.BUSY + fmod(time / 1.8, 1.0) * 0.998 if p < FILLED else SMEAR + clampf((p - FILLED) / (0.99 - FILLED), 0.0, 1.0) * 0.998


static func lifted(p: float) -> float:
	return clampf((p - STIRRED) / (LIFTED - STIRRED), 0.0, 1.0)


static func carries(turn: int, p: float, cloth: bool) -> StringName:
	if turn:
		return &""
	return &"wet_cloth" if cloth and p >= LIFTED and p < HUNG else &"dye_bowl" if not cloth and p >= GROUND and p < FILLED else &""


## The k-th strip on the racks; the first ones hang at the front.
static func strip(k: int, time: float) -> Transform3D:
	var rail := floori(k / float(STRIPS))
	var x := lerpf(DyeHouseModels.RAIL_X.x + 0.45, DyeHouseModels.RAIL_X.y - 0.45, (k % STRIPS) / (STRIPS - 1.0))
	return Transform3D(Basis(Vector3.RIGHT, 0.07 * sin(time * 1.2 + k * 1.3) + 0.03 * sin(time * 2.9 + k)), Vector3(x, DyeHouseModels.RAIL_Y + 0.05, DyeHouseModels.RAILS[rail]))


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var dyes := b.cycle_active and not b.second
	var cloth := b.cycle_active and b.second
	for i: int in mini(ceili(b.input.get(&"woad", 0) / 4.0), 5):
		out.append([&"woad_basket", Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(-4.15 + 0.52 * (i % 2), y, 3.95 + 0.52 * floorf(i / 2.0)))])
	for i: int in mini(ceili(b.input.get(&"wool", 0) / 3.0), 2):
		out.append([&"wool", Transform3D(Basis(Vector3.UP, 0.3 * i), Vector3(2.1, y + 0.18, 4.15 + 0.5 * i))])
	for i: int in mini(ceili(b.output.get(&"blue_dye", 0) / 2.0), 6):
		out.append([&"dye_sack", Transform3D(Basis(Vector3.UP, 0.8 * i), Vector3(1.0 + 0.48 * (i % 2), y, 4.4 + 0.42 * floorf(i / 2.0)))])
	# cloth on the racks: what is ready to be fetched, and three samples at the back
	var ready: int = b.output.get(&"blue_cloth", 0)
	var hangs := cloth and p >= LIFTED and not walking
	var own := 1 if hangs else -1
	var shown := 0
	for k: int in STRIPS * 2:
		if k == own or shown >= ready:
			continue
		shown += 1
		out.append([StringName("dyed_%d" % (k * 5 % 3)), strip(k, time)])
	if hangs:
		var at := strip(own, time)
		at.origin.x = HANGS.x
		var u := smoothstep(LIFTED + 0.03, HUNG - 0.05, p)
		out.append([&"dyed_1", at * Transform3D(Basis.from_scale(Vector3(lerpf(0.55, 1.0, u), lerpf(0.5, 1.0, u), 1)), Vector3.ZERO)])
		_drops(out, at.origin + Vector3(0, -STRIP.y * lerpf(0.5, 1.0, u), 0), time, 3, STEPS)
	for i: int in 3:
		out.append([StringName("dyed_%d" % i), strip(STRIPS * 2 + i + int(i > 0), time)])
	for i: int in clampi(ceili((ready - STRIPS * 2) / 2.0), 0, 4):
		out.append([&"blue_cloth", Transform3D(Basis(Vector3.UP, 0.05 * i), Vector3(3.85, y + DyeHouseModels.TABLE_TOP + 0.1 + 0.2 * i, 2.1))])
	# the kneading table: leaves become balls
	var table := DyeHouseModels.TABLE + Vector3(0, y + DyeHouseModels.TABLE_TOP - BuildingModels.FLOOR_Y, 0)
	out.append([&"woad_tray", Transform3D(Basis.IDENTITY, table + Vector3(-0.42, 0, 0))])
	var balls := clampi(ceili(p / HALF * 8.0), 1, 8) if dyes else 5
	for i: int in balls:
		out.append([&"woad_ball", Transform3D(Basis(Vector3.UP, i * 1.1), table + Vector3(-0.56 + 0.14 * (i % 3), 0.03 + (0.09 if i > 5 else 0.0), -0.14 + 0.15 * floorf((i % 6) / 3.0)))])
	if dyes and p < HALF:
		out.append([&"woad_mash", Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.25 * sin(time * 3.9), 1)), table + Vector3(0.12, 0, 0.1))])
	# the mortar
	var grinds := dyes and p >= STIRRED and p < GROUND and not walking
	var mortar := DyeHouseModels.MORTAR + Vector3(0, y + 0.3, 0)
	if grinds:
		var a := fmod(time / 1.5, 1.0) * TAU
		out.append([&"pestle", Transform3D(Basis(Vector3.FORWARD, 0.2 * sin(a)) * Basis(Vector3.RIGHT, 0.2 * cos(a)), mortar)])
		out.append([&"dye_powder", Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.2 * sin(a), 1)), mortar + Vector3(0, 0.06, 0))])
	else:
		out.append([&"pestle", Transform3D(Basis(Vector3.FORWARD, 0.35), mortar)])
	if dyes and p >= GROUND:
		out.append([&"dye_sack", Transform3D(Basis.from_scale(Vector3(1, lerpf(0.6, 1.0, smoothstep(GROUND, FILLED, p)), 1)), SACK + Vector3(0, y, 0))])
	# the cloth comes out of the vat
	if cloth and p >= STIRRED and p < LIFTED and not walking:
		var t := lifted(p)
		var a := PersonPose.lift(t)
		var up := smoothstep(0.05, 0.42, t) * (1.0 - smoothstep(0.9, 1.0, t))
		var hand := (PersonPose.hand(0, a) + PersonPose.hand(1, a)) * 0.5
		var at := _standing(_before(0))
		out.append([&"dye_stick", at * Transform3D(Basis(Vector3.RIGHT, -0.12 - 0.3 * up), hand)])
		var hem := hand + Vector3(0, 0.1 + 0.18 * up, 0.42)
		var step := clampi(floori((t - 0.3) / 0.6 * (STEPS + 1)), 0, STEPS)
		out.append([StringName("turning_%d" % step), at * Transform3D(Basis(Vector3.RIGHT, 0.04 * sin(time * 2.0)), hem)])
		if t > 0.3:
			_drops(out, at * (hem - Vector3(0, 1.05, 0)), time, 4, step)
	# steam over the vats, and a fire under them
	for i: int in 3 if b.cycle_active else 0:
		var vat := DyeHouseModels.VATS[i] + Vector3(0, y, 0)
		out.append([&"dye_fire", Transform3D(Basis.from_scale(Vector3(1, 0.8 + 0.3 * sin(time * 9.0 + i * 2.0), 1)), vat + Vector3(0, 0.05, DyeHouseModels.VAT_R + 0.08))])
		for k: int in 3:
			var u := fposmod(time / 3.4 + k / 3.0 + i * 0.21, 1.0)
			out.append([&"dye_steam", Transform3D(Basis(Vector3.UP, k + u * 2.0) * Basis.from_scale(Vector3.ONE * (0.4 + 0.9 * u) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.55, 1.0, u)) + Vector3.ONE * 0.001),
				vat + Vector3(0.3 * sin(k * 2.4 + i), DyeHouseModels.VAT_TOP + 0.75 * u, 0.25 * cos(k * 2.4) + 0.3 * u))])
	if cloth and p >= HALF:
		# what is rinsed swims to and fro
		out.append([&"rinsed", Transform3D(Basis(Vector3.UP, 0.12 * sin(time * 1.6)), Vector3(5.4, y + 0.27, 2.05 + 0.12 * sin(time * 3.9)))])
	return out


static func _standing(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(at.z)), Vector3(at.x, BuildingModels.FLOOR_Y, at.y))


## It drips from the lower edge (the middle of it at `at`).
static func _drops(out: Array[Array], at: Vector3, time: float, n: int, step: int) -> void:
	for i: int in n:
		var u := fposmod(time * 1.1 + i * 0.37, 1.0)
		var fall := at.y - u * u * 1.1
		if fall > BuildingModels.FLOOR_Y + 0.02:
			out.append([&"drop_blue" if step >= 3 else &"drop_green", Transform3D(Basis.IDENTITY, Vector3(at.x + (i / maxf(n - 1.0, 1.0) - 0.5) * 0.46, fall, at.z))])


# --- the things ---------------------------------------------------------------------------------------------

## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	var name := String(what)
	var tone := name.right(1).to_int() if name[-1].is_valid_int() else 0
	var blues := DyeHouseModels.BLUES
	var gold := Color("#e2b13c", 0.0)
	match name.trim_suffix("_%d" % tone):
		"woad":
			WoadModels.basket(m, Vector3(0, -0.14, 0), 1.2)
		"woad_basket":
			WoadModels.basket(m, Vector3.ZERO, 1.05)
		"woad_big":
			WoadModels.basket(m, Vector3.ZERO, 2.5)
		"one_woad":
			WoadModels.leaf(m, Vector3(0, -0.12, 0), Vector3(0.05, 0.22, 0.02), 0.09, 0)
			WoadModels.leaf(m, Vector3(0, -0.12, 0), Vector3(-0.09, 0.15, 0.03), 0.08, 1)
		"woad_ball":
			CoopWork._round(m, Vector3(0, 0.0, 0), 0.05, 0.03, WoadModels.DARK)
			CoopWork._round(m, Vector3(0, 0.03, 0), 0.065, 0.045, WoadModels.DARK.lightened(0.08))
			CoopWork._round(m, Vector3(0, 0.075, 0), 0.045, 0.025, WoadModels.DARK.lightened(0.14))
		"woad_tray":
			m.box(Vector3(-0.25, 0, -0.27), Vector3(0.25, 0.03, 0.27), WorkshopModels.WOOD)
			for s: float in [-1.0, 1.0]:
				m.box(Vector3(-0.26, 0, s * 0.27 - 0.018), Vector3(0.26, 0.08, s * 0.27 + 0.018), WorkshopModels.PALE)
				m.box(Vector3(s * 0.25 - 0.018, 0, -0.27), Vector3(s * 0.25 + 0.018, 0.08, 0.27), WorkshopModels.PALE)
		"woad_mash":
			CoopWork._round(m, Vector3.ZERO, 0.16, 0.05, WoadModels.DARK)
			CoopWork._round(m, Vector3(0, 0.05, 0), 0.1, 0.04, Color(WoadModels.LEAF[1], 0.0))
		"dye_sack", "blue_dye":
			sack(m, Vector3(0, -0.14 if name == "blue_dye" else 0.0, 0), 1.15 if name == "blue_dye" else 1.0)
		"dye_big":
			sack(m, Vector3.ZERO, 2.6)
			CoopWork._round(m, Vector3(0.62, 0, 0.3), 0.26, 0.09, blues[0])
			CoopWork._round(m, Vector3(0.62, 0.09, 0.3), 0.15, 0.08, blues[1])
			for i: int in 5:
				var a := i * 1.7
				m.box(Vector3(0.6 + cos(a) * 0.4, 0, 0.32 + sin(a) * 0.24), Vector3(0.65 + cos(a) * 0.4, 0.04, 0.37 + sin(a) * 0.24), blues[i % 2])
		"dye_bowl":
			for ring: Array in [[0.0, 0.05, 0.09], [0.05, 0.12, 0.16]]:
				CoopWork._round(m, Vector3(0, float(ring[0]), 0), ring[2], float(ring[1]) - float(ring[0]), PotteryModels.FIRED)
			CoopWork._round(m, Vector3(0, 0.12, 0), 0.13, 0.035, blues[0])
		"dye_powder":
			CoopWork._round(m, Vector3.ZERO, 0.2, 0.05, blues[1])
		"blue_cloth":
			folded(m, Vector3(0, -0.1, 0), 1.0)
		"cloth_big":
			# a pile, and a roll with a golden edge before it
			folded(m, Vector3(-0.15, 0, -0.12), 2.3)
			for i: int in 6:
				var a := i * PI / 6.0
				var one := MeshBuilder.new()
				one.box(Vector3(-0.75, -0.16, -0.045), Vector3(0.75, 0.16, 0.045), blues[i % 2])
				one.box(Vector3(-0.8, -0.165, -0.05), Vector3(-0.68, 0.165, 0.05), gold, true)
				one.box(Vector3(0.68, -0.165, -0.05), Vector3(0.8, 0.165, 0.05), gold, true)
				m.append(one, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, a), Vector3(0.12, 0.17, 0.62)))
			m.box(Vector3(-0.55, 0.0, 0.7), Vector3(0.85, 0.03, 1.15), blues[1])
			m.box(Vector3(-0.55, 0.0, 1.1), Vector3(0.85, 0.035, 1.18), gold)
		"wet_cloth":
			m.box(Vector3(-0.36, -0.06, -0.1), Vector3(0.36, 0.06, 0.12), blues[1], true)
			m.box(Vector3(-0.3, -0.42, 0.1), Vector3(-0.02, 0.05, 0.15), blues[0], true)
			m.box(Vector3(0.02, -0.34, 0.1), Vector3(0.28, 0.05, 0.16), blues[1], true)
		"dyed":
			_strip(m, STRIP, func(row: int) -> Color: return WorkshopModels._tint(blues[tone], 1.0 + 0.05 * (row % 2)), 6)
		"turning":
			# the air turns it blue, from the top down
			_strip(m, Vector2(0.56, 1.05), func(row: int) -> Color:
				return blues[0] if row + 1 < tone else blues[1].lerp(Color("#3f9a86", 0.0), 0.5) if row < tone else DyeHouseModels.GREEN.lightened(0.07 * (row % 2)), STEPS)
		"dye_stick":
			m.beam(Vector3(0, 0.03, -0.16), Vector3(0, 0.03, 0.62), 0.045, WorkshopModels.LIGHT)
			m.beam(Vector3(-0.3, 0.06, 0.42), Vector3(0.3, 0.06, 0.42), 0.04, WorkshopModels.LIGHT)
		"rinsed":
			for i: int in 4:
				m.box(Vector3(-0.24, 0, -0.42 + i * 0.21), Vector3(0.24, 0.035 + 0.02 * (i % 2), -0.21 + i * 0.21), blues[1 + i % 2], true)
		"drop_blue", "drop_green":
			m.box(Vector3(-0.014, -0.035, -0.014), Vector3(0.014, 0.035, 0.014), blues[1] if name == "drop_blue" else DyeHouseModels.GREEN, true)
		"dye_fire":
			for i: int in 3:
				m.box(Vector3(-0.15 + i * 0.11, 0, -0.03), Vector3(-0.07 + i * 0.11, 0.1 + 0.06 * (i % 2), 0.02), Color(Color("#ffb347") if i == 1 else Color("#ff7a2a"), HouseModels.GLOWS), true)
		"dye_steam":
			for i: int in 3:
				var at := Vector3([-0.08, 0.07, 0.0][i], [0.0, 0.05, 0.13][i], [0.02, -0.05, 0.05][i])
				m.box(at - Vector3.ONE * 0.075, at + Vector3.ONE * 0.075, Color("#e9eef0", 0.0), true)
	if name not in ["woad", "blue_dye", "blue_cloth"]:
		# nobody lets it snow on the cloth
		for i: int in m.colors.size():
			if m.colors[i].a >= 1.0 or m.colors[i].a <= 0.0:
				m.colors[i].a = BuildingModels.INSIDE


## A coat (CitizenMeshes.load_of), but dyed.
static func in_blue(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in colors.size():
		var c := colors[i]
		# leather and wool are brown, fur is pale, the belt is nearly black
		if c.s > 0.5 and c.v > 0.4 and c.v < 0.7:
			colors[i] = Color(DyeHouseModels.BLUES[1] if c.v > 0.53 else DyeHouseModels.BLUES[0], c.a)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Cloth hanging down from the origin, in rows of different colours.
static func _strip(m: MeshBuilder, size: Vector2, colour: Callable, rows: int) -> void:
	var high := size.y / rows
	m.box(Vector3(-size.x * 0.5, -0.02, -0.075), Vector3(size.x * 0.5, 0.025, 0.075), colour.call(0) as Color, true)
	for side: float in [-1.0, 1.0]:
		for i: int in rows if side > 0.0 else ceili(rows * 0.7):
			var z := side * (0.06 - 0.012 * (i % 3))
			var c := colour.call(i) as Color
			for half: int in 2:
				# a fold in the middle
				var x0 := -size.x * 0.5 + half * size.x * 0.5
				var out := 0.014 * (half if side > 0.0 else 1 - half)
				m.box(Vector3(x0, -(i + 1) * high, z - 0.012 + out * side), Vector3(x0 + size.x * 0.5, -i * high, z + 0.012 + out * side), WorkshopModels._tint(c, 1.0 - 0.06 * half), true)


static func folded(m: MeshBuilder, at: Vector3, k: float) -> void:
	for i: int in 3:
		m.box(at + Vector3(-0.27, i * 0.075, -0.19) * k, at + Vector3(0.27 - 0.01 * i, i * 0.075 + 0.068, 0.19) * k, DyeHouseModels.BLUES[1] if i % 2 == 0 else DyeHouseModels.BLUES[1].lightened(0.08), true)
		m.box(at + Vector3(-0.255, i * 0.075 + 0.03, 0.17) * k, at + Vector3(0.255, i * 0.075 + 0.04, 0.194) * k, DyeHouseModels.BLUES[0], true)


## An open sack of blue powder.
static func sack(m: MeshBuilder, at: Vector3, k: float) -> void:
	var c := Color("#cdb68a", 0.0)
	for ring: Array in [[0.0, 0.17, 0.92], [0.08, 0.2, 1.0], [0.2, 0.17, 1.04], [0.28, 0.2, 1.1]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[1]) * k, (0.12 if float(ring[0]) < 0.25 else 0.05) * k, WorkshopModels._tint(c, ring[2]))
	CoopWork._round(m, at + Vector3(0, 0.32 * k, 0), 0.165 * k, 0.03 * k, DyeHouseModels.BLUES[0])
	CoopWork._round(m, at + Vector3(0, 0.35 * k, 0), 0.09 * k, 0.05 * k, DyeHouseModels.BLUES[1])
