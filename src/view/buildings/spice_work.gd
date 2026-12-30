class_name SpiceWork
extends RefCounted
## What the two at the drying house do by the progress of the work, and where everything lies then. Spices (the first recipe):
## one hangs fresh bundles on the rack, grinds sitting at the mortar and pours it out on a tray, which never goes well: a
## sneeze, and a cloud over the table. The other fills the trays and weighs with one eye shut. Bags against moths (the
## second): one sews sitting, the other fills them, and sneezes too. Places are in the building before turning, as in
## LeatherWork, which asks this for the drying house.

## Poses of citizen.gdshader: grinds in a mortar sitting, holds up a pair of scales, sneezes.
const GRIND := 268
const WEIGH := 270
const SNEEZE := 272
const LAST := 274
const HUNG := 0.3
const GROUND := 0.74
## When the powder is poured, and when it happens.
const POURED := 0.8
const TRAYS := 0.5
## Of the sneeze: up to here it comes, then it is there.
const AT := 0.5
const BUNDLES := 6
const GRINDS := Vector3(-3.7, 1.12, 0)
const POURS := Vector3(-1.15, 3.2, 0)
const FILLS := Vector3(0.45, 3.2, 0)
const WEIGHS := Vector3(4.5, 0.86, 0)
const LILAC: Array[Color] = [Color("#b79ad8", 0.0), Color("#e8dcc0", 0.0), Color("#d98f8a", 0.0)]


static func place(turn: int, p: float, bags: bool) -> Vector3:
	if turn:
		return FILLS if bags or p < TRAYS else WEIGHS
	if bags:
		return GRINDS
	if p < HUNG:
		return Vector3(hook(clampi(floori(p / HUNG * BUNDLES), 0, BUNDLES - 1)).x, SpiceHouseModels.RACK.z - 0.62, 0)
	return GRINDS if p < GROUND else POURS


static func pose(turn: int, p: float, time: float, bags: bool) -> float:
	if turn:
		if bags:
			var t := fmod(time, 13.0)
			return SNEEZE + (t - 10.0) / 3.0 * 0.998 if t > 10.0 else BreweryWork.BUSY + fmod(t / 1.5, 1.0) * 0.998
		return BreweryWork.BUSY + fmod(time / 1.7, 1.0) * 0.998 if p < TRAYS else WEIGH + fmod(time / 5.0, 1.0) * 0.998
	if bags:
		return LeatherWork.THREAD + fmod(time / 1.7, 1.0) * 0.998
	if p < HUNG:
		return BreweryWork.REACH + 2.0 + fmod(time / 1.8, 1.0) * 0.998
	if p < GROUND:
		return GRIND + fmod(time / 1.5, 1.0) * 0.998
	return OilWork.POUR + clampf((p - GROUND) / (POURED - GROUND), 0.0, 1.0) * 0.4 if p < POURED else SNEEZE + sneeze(p) * 0.998


## How far the great sneeze is.
static func sneeze(p: float) -> float:
	return clampf((p - POURED) / (0.99 - POURED), 0.0, 1.0)


static func carries(turn: int, p: float, bags: bool) -> StringName:
	return &"spice_bowl" if turn == 0 and not bags and p >= GROUND else &""


## Where the k-th bundle hangs on the rack.
static func hook(k: int) -> Vector3:
	return SpiceHouseModels.RACK + Vector3(lerpf(-1.05, 1.05, k / (BUNDLES - 1.0)), SpiceHouseModels.RACK_TOP - 0.03, 0)


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var works := b.cycle_active
	var bags := works and b.second
	var dries := works and not b.second
	for i: int in mini(ceili(b.input.get(&"fresh_spices", 0) / 4.0), 5):
		out.append([&"spice_basket", Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(-5.85 + 0.55 * (i % 2), y, 2.05 + 0.55 * floorf(i / 2.0)))])
	if b.input.get(&"wool", 0) > 0:
		out.append([&"wool", Transform3D(Basis.IDENTITY, Vector3(-2.6, y + 0.18, 2.0))])
	# what waits to be fetched: crates by the wall, bags on the beam of the porch
	for i: int in mini(ceili(b.output.get(&"spices", 0) / 3.0), 4):
		out.append([&"spices", Transform3D(Basis(Vector3.UP, 0.04 * (i % 3 - 1)), Vector3(3.2 + 0.72 * (i % 2), y + 0.15 + 0.29 * floorf(i / 2.0), 0.55))])
	for i: int in mini(b.output.get(&"sachets", 0), 14):
		var at := Vector3(SpiceHouseModels.PORCH.position.x + 0.3 + i * 0.21, 1.98, SpiceHouseModels.PORCH.end.y - 0.04)
		out.append([StringName("sachet_%d" % (i % 3)), Transform3D(Basis(Vector3.RIGHT, 0.06 * sin(time * 1.3 + i)), at)])
	# the rack: fresh ones are hung, dry ones were there before
	var hung := clampi(floori(p / HUNG * BUNDLES), 0, BUNDLES) if dries else BUNDLES
	for k: int in BUNDLES:
		if k < hung:
			out.append([StringName("spice_bundle_%d" % (k % 4)), Transform3D(Basis(Vector3.UP, k * 1.1) * Basis(Vector3.RIGHT, 0.05 * sin(time * 1.1 + k * 1.7)), hook(k))])
	# trays: the heaps grow while somebody works at them
	var tray := SpiceHouseModels.TABLE + Vector3(0, SpiceHouseModels.TABLE_TOP + 0.03, 0.04)
	for i: int in 3:
		var full := 0.75
		if dries:
			full = clampf(p / TRAYS * 3.0 - (2 - i), 0.12, 1.0)
			if i == 0 and p < POURED:
				full = 0.3
		out.append([StringName("spice_heap_%d" % [0, 1, 3][i]), Transform3D(Basis.from_scale(Vector3(1, full, 1)), tray + Vector3(-0.8 + i * 0.8, 0, 0))])
	# the pestle goes round with the hands
	var grinds := dries and p >= HUNG and p < GROUND and not walking
	if grinds:
		var a := fmod(time / 1.5, 1.0) * TAU
		out.append([&"pestle", Transform3D(Basis(Vector3.FORWARD, 0.2 * sin(a)) * Basis(Vector3.RIGHT, 0.2 * cos(a)), SpiceHouseModels.MORTAR + Vector3(0, y + 0.3, 0))])
		out.append([&"spice_powder", Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.2 * sin(a), 1)), SpiceHouseModels.MORTAR + Vector3(0, y + 0.36, 0))])
	else:
		out.append([&"pestle", Transform3D(Basis(Vector3.FORWARD, 0.35), SpiceHouseModels.MORTAR + Vector3(0, y + 0.3, 0))])
	if dries and p >= GROUND and p < POURED and not walking:
		out.append([&"spice_bowl", _standing(POURS) * Transform3D(Basis(Vector3.RIGHT, 0.9 * smoothstep(GROUND, POURED, p)), Vector3(0, 1.2, 0.5))])
	if dries and p >= POURED and not walking:
		_cloud(out, sneeze(p), Transform3D(Basis.IDENTITY, SpiceHouseModels.TABLE + Vector3(-0.8, SpiceHouseModels.TABLE_TOP + 0.1, 0.0)), 14)
	if bags:
		var lap := _standing(GRINDS) * Vector3(0, 0.78, 0.36)
		out.append([&"sachet_0", Transform3D(Basis(Vector3.RIGHT, -1.2), lap)])
		for i: int in 5:
			out.append([StringName("sachet_%d" % (i % 3)), Transform3D(Basis(Vector3.UP, i * 0.8), tray + Vector3(0.12 + i * 0.13, 0.2, -0.33))])
		if not walking:
			var t := fmod(time, 13.0)
			if t > 10.0:
				_cloud(out, (t - 10.0) / 3.0, Transform3D(Basis.IDENTITY, SpiceHouseModels.TABLE + Vector3(0.8, SpiceHouseModels.TABLE_TOP + 0.1, 0.0)), 9)
	# the scales: in the hand, or on the table
	var weighs := dries and p >= TRAYS and not walking
	var shock := 0.0
	if weighs:
		var t := fmod(time / 5.0, 1.0)
		shock = smoothstep(AT, AT + 0.05, sneeze(p)) * (1.0 - smoothstep(0.75, 1.0, sneeze(p)))
		var hand := _standing(WEIGHS) * (PersonPose.hand(1, PersonPose.weigh(t)) + Vector3(0, -0.02, 0.06))
		scales(out, hand, 0.13 * sin(time * 1.6) * (1.0 - 0.6 * t) + shock * 0.42 * sin(time * 13.0), 0.4)
	else:
		out.append([&"scale_stand", Transform3D(Basis.IDENTITY, SpiceHouseModels.SCALES + Vector3(0.35, SpiceHouseModels.TABLE_TOP, 0))])
		scales(out, SpiceHouseModels.SCALES + Vector3(0.35, SpiceHouseModels.TABLE_TOP + 0.5, 0), 0.05, 0.0)
	for i: int in 3:
		out.append([StringName("spice_cup_%d" % i), Transform3D(Basis.IDENTITY, SpiceHouseModels.SCALES + Vector3(-0.6 + i * 0.28, SpiceHouseModels.TABLE_TOP, 0.1 - 0.12 * (i % 2)))])
	return out


static func _standing(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(at.z)), Vector3(at.x, BuildingModels.FLOOR_Y, at.y))


## A beam on a string with two pans; tilt in radians.
static func scales(out: Array[Array], at: Vector3, tilt: float, turned: float) -> void:
	var basis := Basis(Vector3.UP, turned) * Basis(Vector3.BACK, tilt)
	out.append([&"scale_beam", Transform3D(basis, at + Vector3(0, -0.1, 0))])
	for s: float in [-1.0, 1.0]:
		out.append([&"scale_pan", Transform3D(Basis(Vector3.UP, turned), at + Vector3(0, -0.1, 0) + basis * Vector3(s * 0.22, 0, 0))])


## Powder in the air: nothing until the sneeze (t = AT), then away from who sneezes (+z), wide and slowly down.
static func _cloud(out: Array[Array], t: float, at: Transform3D, n: int) -> void:
	if t < AT:
		return
	var u := (t - AT) / (1.0 - AT)
	for i: int in n:
		var h := absi(hash(Vector2i(i, 31)))
		var far := (0.4 + (h & 15) / 15.0) * (1.0 - pow(1.0 - u, 3.0))
		var side := ((h >> 4 & 15) / 15.0 - 0.5) * 1.5 * far
		var size := (0.6 + (h >> 8 & 7) / 6.0) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.55, 1.0, u))
		if size > 0.02:
			out.append([StringName("spice_dust_%d" % (i % 3)), at * Transform3D(Basis(Vector3.UP, i + u) * Basis.from_scale(Vector3.ONE * size), Vector3(side, 0.1 + 0.55 * far * (h >> 11 & 7) / 7.0 + 0.2 * u - 0.35 * u * u, far * 0.8))])


# --- the things ---------------------------------------------------------------------------------------------

## A little bag tied with a ribbon; it hangs from the origin.
static func sachet(m: MeshBuilder, at: Vector3, k: float, tone: int) -> void:
	var c := LILAC[tone % 3]
	m.box(at + Vector3(-0.008, -0.05, -0.008) * k, at + Vector3(0.008, 0.0, 0.008) * k, HouseModels.ROPE)
	m.box(at + Vector3(-0.045, -0.09, -0.02) * k, at + Vector3(0.045, -0.05, 0.02) * k, WorkshopModels._tint(c, 1.05), true)
	m.box(at + Vector3(-0.028, -0.11, -0.026) * k, at + Vector3(0.028, -0.085, 0.026) * k, Color("#a8323a", 0.0), true)
	m.box(at + Vector3(-0.065, -0.21, -0.04) * k, at + Vector3(0.065, -0.11, 0.04) * k, c, true)
	m.box(at + Vector3(-0.045, -0.235, -0.03) * k, at + Vector3(0.045, -0.21, 0.03) * k, WorkshopModels._tint(c, 0.92), true)
	m.box(at + Vector3(-0.022, -0.175, 0.04) * k, at + Vector3(0.022, -0.135, 0.044) * k, SpiceModels.PETAL[2] if tone % 3 == 1 else LILAC[1], true)


## A mug of something hot, with a stick of cinnamon; the bottom at y = 0.
static func hot_mug(m: MeshBuilder, at: Vector3, k: float) -> void:
	var c := Color("#a8322c", 0.0)
	m.box(at + Vector3(-0.05, 0, -0.05) * k, at + Vector3(0.05, 0.125, 0.05) * k, c)
	m.box(at + Vector3(-0.056, 0.1, -0.056) * k, at + Vector3(0.056, 0.13, 0.056) * k, WorkshopModels._tint(c, 1.12))
	m.box(at + Vector3(0.05, 0.03, -0.012) * k, at + Vector3(0.09, 0.1, 0.012) * k, WorkshopModels._tint(c, 0.9), true)
	m.box(at + Vector3(-0.042, 0.13, -0.042) * k, at + Vector3(0.042, 0.134, 0.042) * k, Color("#5e1f38", 0.0))
	m.beam(at + Vector3(0.0, 0.1, 0.0) * k, at + Vector3(0.045, 0.21, -0.02) * k, 0.018 * k, SpiceModels.BARK)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	var name := String(what)
	var tone := name.right(1).to_int() if name[-1].is_valid_int() else 0
	match name.trim_suffix("_%d" % tone):
		"fresh_spices":
			SpiceModels.basket(m, Vector3(0, -0.14, 0), 1.2)
		"spice_basket":
			SpiceModels.basket(m, Vector3.ZERO, 1.1)
		"fresh_big":
			SpiceModels.basket(m, Vector3.ZERO, 2.3)
			for i: int in 3:
				var one := MeshBuilder.new()
				SpiceModels.single(one, [SpiceModels.SAFFRON, SpiceModels.POPPIES, SpiceModels.SAFFRON][i])
				m.append(one, Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.3) * Basis.from_scale(Vector3.ONE * 2.0), Vector3(-0.25 + 0.24 * i, 0.68 + 0.08 * (i % 2), 0.12)))
		"sachets":
			m.box(Vector3(-0.27, -0.13, -0.17), Vector3(0.27, 0.0, 0.17), WorkshopModels.LIGHT, true)
			for k: int in 6:
				sachet(m, Vector3(-0.17 + 0.17 * (k % 3), 0.17, -0.07 + 0.14 * floorf(k / 3.0)), 1.0, k)
		"sachets_big":
			sachet(m, Vector3(-0.2, 1.0, 0), 4.2, 0)
			sachet(m, Vector3(0.36, 0.72, 0.16), 3.0, 1)
			SpiceModels.single(m, SpiceModels.SAFFRON)
		"sachet":
			sachet(m, Vector3.ZERO, 1.0, tone)
		"spice_bundle":
			SpiceHouseModels.bundle(m, Vector3.ZERO, [2, 1, 0, 5][tone], 1.15)
		"spice_bowl":
			for ring: Array in [[0.0, 0.05, 0.09], [0.05, 0.12, 0.16]]:
				CoopWork._round(m, Vector3(0, float(ring[0]), 0), ring[2], float(ring[1]) - float(ring[0]), PotteryModels.FIRED)
			CoopWork._round(m, Vector3(0, 0.12, 0), 0.13, 0.03, SpiceModels.HEAPS[3])
		"spice_cup":
			SpiceModels.pot(m, Vector3.ZERO, 0.5, tone, false)
		"spice_heap":
			for i: int in 4:
				var r := 0.27 - 0.07 * i
				CoopWork._round(m, Vector3(0, 0.055 * i, 0), r, 0.055, SpiceModels.HEAPS[tone].lightened(0.05 * i))
		"spice_powder":
			CoopWork._round(m, Vector3.ZERO, 0.2, 0.05, SpiceModels.HEAPS[3].lightened(0.12))
		"spice_dust":
			var c := SpiceModels.HEAPS[[3, 0, 1][tone]].lightened(0.2)
			m.box(Vector3(-0.045, -0.045, -0.045), Vector3(0.045, 0.045, 0.045), c, true)
			m.box(Vector3(0.05, 0.03, -0.02), Vector3(0.09, 0.07, 0.02), c.lightened(0.1), true)
			m.box(Vector3(-0.1, -0.01, 0.04), Vector3(-0.06, 0.03, 0.08), c.lightened(0.15), true)
		"pestle":
			CoopWork._round(m, Vector3(0, 0.0, 0), 0.085, 0.13, SpiceHouseModels.STONE[2])
			CoopWork._round(m, Vector3(0, 0.13, 0), 0.05, 0.42, SpiceHouseModels.STONE[0])
			CoopWork._round(m, Vector3(0, 0.55, 0), 0.065, 0.06, SpiceHouseModels.STONE[2])
		"scale_stand":
			var gold := Color("#d6a63a", 0.0)
			CoopWork._round(m, Vector3.ZERO, 0.12, 0.03, gold)
			m.box(Vector3(-0.015, 0.03, -0.015), Vector3(0.015, 0.5, 0.015), gold)
		"scale_beam":
			var gold := Color("#d6a63a", 0.0)
			m.box(Vector3(-0.23, -0.012, -0.012), Vector3(0.23, 0.012, 0.012), gold, true)
			m.box(Vector3(-0.012, 0.0, -0.012), Vector3(0.012, 0.1, 0.012), gold)
			m.box(Vector3(-0.025, -0.02, -0.02), Vector3(0.025, 0.02, 0.02), gold.lightened(0.15), true)
		"scale_pan":
			var gold := Color("#d6a63a", 0.0)
			for i: int in 3:
				var a := i * TAU / 3.0
				m.beam(Vector3.ZERO, Vector3(cos(a) * 0.09, -0.24, sin(a) * 0.09), 0.009, HouseModels.ROPE)
			CoopWork._round(m, Vector3(0, -0.26, 0), 0.1, 0.022, gold)
			CoopWork._round(m, Vector3(0, -0.24, 0), 0.05, 0.03, SpiceModels.HEAPS[0])
		"hot_mug":
			hot_mug(m, Vector3.ZERO, 1.0)
		"steam_puff":
			m.box(Vector3(-0.022, -0.03, -0.022), Vector3(0.022, 0.03, 0.022), Color("#f4f6f4", 0.0), true)
		"one_saffron", "one_pepper", "one_ginger", "one_fennel", "one_poppies":
			SpiceModels.single(m, StringName(name.trim_prefix("one_")))
		"tiny_ginger":
			var one := MeshBuilder.new()
			SpiceModels.single(one, SpiceModels.GINGER)
			m.append(one, Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3.ZERO))
	if name.begins_with("spice_") or name.begins_with("sachet"):
		# what is dry stays dry: nobody lets it snow on the spices
		for i: int in m.colors.size():
			if m.colors[i].a >= 1.0 or m.colors[i].a <= 0.0:
				m.colors[i].a = BuildingModels.INSIDE
