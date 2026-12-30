class_name BreweryWork
extends RefCounted
## Who does what in the yard where cider and beer are made, by the progress of the work, and where everything lies then.
## Cider (the first recipe): one walks round with the bar of the apple mill while the other picks apples, both push the bar
## of the press, then the barrel is rolled into the shed. Beer (the second): one stirs the mash tun and the other keeps the
## fire and tips hops into the kettle; a barrel is filled at its spout and rolled away. Whoever has nothing to roll tastes,
## very seriously. Places are in the building before turning, as in LeatherWork, which asks this for the brewery.

## Poses of citizen.gdshader.
const ROLL := 178
const TASTE := 180
const WALK := 182
const HEAVE := 184
const KNEEL := 60
const TIP := 152
const REACH := 64
const BUSY := 9
const STEP := 1.3
## Cider: until when apples are milled, pressed; then the barrel rolls.
const MILLED := 0.42
const PRESSED := 0.8
const ROUNDS := 1.6
const WALK_R := 1.52
const BAR_AHEAD := 0.33
const HEAVE_SECONDS := 1.7
const BAR := 0.95
const AT_BASKETS := Vector3(5.12, 1.72, 90)
const AT_BAR := Vector3(4.0, 1.5, 90)
const AT_BAR_2 := Vector3(5.0, -0.4, -90)
const TASTES_CIDER := Vector3(4.25, 2.0, 0)
## Beer: until when the mash is stirred, and when the other one fetches the hops, tips them in, and tastes.
const STIRRED := 0.62
const TO_HOPS := 0.34
const TO_KETTLE := 0.42
const HOPPED := 0.62
const AT_TUN := Vector3(-0.4, -0.12, 180)
const AT_FIRE := Vector3(-2.5, 1.25, 180)
const AT_HOPS := Vector3(2.1, -0.4, 180)
const AT_HATCH := Vector3(-2.5, 1.12, 180)
const AT_SPOUT := Vector3(-1.15, 0.72, -135)
const TASTES_BEER := Vector3(-0.95, 0.1, 0)
## The way of a barrel into the shed, for whoever rolls it.
const FROM_PRESS: Array[Vector2] = [Vector2(3.3, 1.6), Vector2(2.3, 1.35), Vector2(-2.9, 1.35), Vector2(-4.3, 1.5)]
const FROM_KETTLE: Array[Vector2] = [Vector2(-1.1, 0.75), Vector2(-1.5, 1.35), Vector2(-2.9, 1.35), Vector2(-4.3, 1.5)]
const CASK_R := 0.24
## Where the empty barrel waits: beside the press, under the spout of the kettle.
const BY_PRESS := Vector3(2.75, 0.0, 1.45)
const UNDER_SPOUT := Vector3(-1.72, 0.0, 0.13)
## Barrels of each kind that find room on the racks, and how many goods one stands for.
const ON_RACK := 10
const EACH := 2
const RED := Color("#c23b2c", 0.0)
const YELLOW := Color("#e3b53c", 0.0)
const LEAF := Color("#4f8a34", 0.0)
const HOP := Color("#8fae45", 0.0)
const PULP := Color("#d99a55", 0.0)
const JUICE := Color("#e0982f", 0.0)


static func place(turn: int, p: float, beer: bool) -> Vector3:
	if turn == 0 and p >= PRESSED:
		return rolling(p, beer)
	if beer:
		if turn == 0:
			return AT_TUN if p < STIRRED else AT_SPOUT
		return AT_FIRE if p < TO_HOPS else AT_HOPS if p < TO_KETTLE else AT_HATCH if p < HOPPED else TASTES_BEER
	if turn == 0:
		return on_round(p) if p < MILLED else AT_BAR
	return AT_BASKETS if p < MILLED else AT_BAR_2 if p < PRESSED else TASTES_CIDER


static func pose(turn: int, p: float, time: float, beer: bool) -> float:
	if turn == 0 and p >= PRESSED:
		return ROLL + fposmod(rolled(p, beer) / STEP, 1.0) * 0.998
	if beer:
		if turn == 0:
			return LeatherWork.STIR + fmod(time / 2.5, 1.0) * 0.998 if p < STIRRED else BUSY + fmod(time / 2.4, 1.0) * 0.998
		if p < TO_HOPS:
			return KNEEL + fmod(time / 2.6, 1.0) * 0.998
		return BUSY + fmod(time / 1.3, 1.0) * 0.998 if p < TO_KETTLE else TIP + 0.55 if p < HOPPED else TASTE + fmod(time / 5.2, 1.0) * 0.998
	if p < MILLED:
		return WALK + fposmod(angle(p) * WALK_R / STEP, 1.0) * 0.998 if turn == 0 else REACH + fmod(time / 1.8, 1.0) * 0.998
	if p < PRESSED:
		return HEAVE + fmod(time / HEAVE_SECONDS, 1.0) * 0.998
	return TASTE + fmod(time / 5.2, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float, recipe: int) -> StringName:
	if p >= PRESSED:
		return &""
	if recipe:
		return (&"hops" if recipe == 1 else &"honey_pot_open") if turn == 1 and p >= TO_KETTLE and p < HOPPED else &""
	return &"pulp_pail" if p >= MILLED else &""


## How far (radians) the one at the mill's bar has come round.
static func angle(p: float) -> float:
	return clampf(p / MILLED, 0.0, 1.0) * TAU * ROUNDS - 1.1


static func on_round(p: float) -> Vector3:
	var a := angle(p)
	return Vector3(BreweryModels.MILL.x + cos(a) * WALK_R, BreweryModels.MILL.z + sin(a) * WALK_R, rad_to_deg(-a))


## Metres the barrel has been rolled.
static func rolled(p: float, beer: bool) -> float:
	return _length(FROM_KETTLE if beer else FROM_PRESS) * smoothstep(0.0, 1.0, clampf((p - PRESSED) / (0.97 - PRESSED), 0.0, 1.0))


static func rolling(p: float, beer: bool) -> Vector3:
	var way := FROM_KETTLE if beer else FROM_PRESS
	var left := rolled(p, beer)
	var i := 0
	while i < way.size() - 2 and left > way[i].distance_to(way[i + 1]):
		left -= way[i].distance_to(way[i + 1])
		i += 1
	var ahead := (way[i + 1] - way[i]).normalized()
	var at := way[i] + ahead * minf(left, way[i].distance_to(way[i + 1]))
	return Vector3(at.x, at.y, rad_to_deg(atan2(ahead.x, ahead.y)))


static func _length(way: Array[Vector2]) -> float:
	var sum := 0.0
	for i: int in way.size() - 1:
		sum += way[i].distance_to(way[i + 1])
	return sum


## A barrel being rolled by somebody at x, z who looks to z (degrees), after so many metres.
static func before(at: Vector3, metres: float, size := 1.0) -> Transform3D:
	var yaw := deg_to_rad(at.z)
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, metres / (CASK_R * size)) * Basis.from_scale(Vector3.ONE * size),
		Vector3(at.x, CASK_R * size, at.y) + ahead * (0.5 + CASK_R * size * 0.5))


## The k-th barrel of a kind on the racks: cider nearer to the house, beer nearer to the front, the lower ones first.
static func on_rack(k: int, beer: bool) -> Vector3:
	@warning_ignore("integer_division")
	return BreweryModels.RACK + Vector3(0, (k / 5) * BreweryModels.RACK_UP, (k % 5 + (5 if beer else 0)) * BreweryModels.RACK_STEP)


## Something lies on this place of the lower row (cider and beer fill theirs from the other end than mead).
static func mead_below(b: Building, k: int, beers: bool) -> bool:
	var others := ceili(b.output.get(&"beer" if beers else &"cider", 0) / float(EACH))
	return k < others or ceili(b.output.get(&"mead", 0) / float(EACH)) > 0


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	for good: StringName in [&"cider", &"beer"]:
		for k: int in mini(ceili(b.output.get(good, 0) / float(EACH)), ON_RACK):
			out.append([StringName("cask_" + good), Transform3D(Basis(Vector3.RIGHT, 0.5 * (k * 7 % 5 - 2) * 0.12), on_rack(k, good == &"beer"))])
	# mead takes the places that are left, the lower ones first
	var mead := mini(ceili(b.output.get(&"mead", 0) / float(EACH)), ON_RACK)
	for slot: int in ON_RACK * 2:
		var beers := slot % 10 < 5
		@warning_ignore("integer_division")
		var k := slot / 10 * 5 + 4 - slot % 5
		var below := k < 5 or mead_below(b, k - 5, beers)
		if mead > 0 and below and k >= ceili(b.output.get(&"beer" if beers else &"cider", 0) / float(EACH)):
			out.append([&"cask_mead", Transform3D(Basis.IDENTITY, on_rack(k, beers))])
			mead -= 1
	for i: int in mini(ceili(b.input.get(&"apples", 0) / 4.0), 6):
		var at := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.1 * (i % 3 - 1)), Vector3(5.82, y + 0.16, -1.05 + i * 0.58))
		out.append([&"basket", at])
		out.append([&"heap_apples", at * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))])
	for i: int in mini(ceili(b.input.get(&"grain", 0) / 2.0), 3):
		out.append([&"grain_sack", Transform3D(Basis(Vector3.UP, 0.25 * (i - 1)), Vector3(1.12 + i * 0.46, y + 0.3, -0.62 - 0.05 * (i % 2)))])
	for i: int in mini(ceili(b.input.get(&"hops", 0) / 2.0), 3):
		out.append([&"hops", Transform3D(Basis(Vector3.UP, 0.4 * i), Vector3(2.05 + (i % 2) * 0.42, y + 0.18, -1.12 - (0.5 if i == 2 else 0.0)))])
	for i: int in mini(b.input.get(&"honey", 0), 4):
		out.append([&"honey_pot", Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(2.95 + (i % 2) * 0.26, y, -0.75 - (0.28 if i > 1 else 0.0)))])
	var works := b.cycle_active
	var mead_now := b.recipe == 2
	var cider := works and not b.second
	var beer := works and b.second
	# the mill: its stone runs round and turns
	var a := angle(p if cider else 1.0) + BAR_AHEAD
	var turn := Basis(Vector3.UP, -a)
	out.append([&"apple_bar", Transform3D(turn, BreweryModels.MILL)])
	out.append([&"apple_stone", Transform3D(turn, BreweryModels.MILL) * Transform3D(Basis(Vector3.RIGHT, a * 1.45), Vector3(0.6, 0.2 + 0.4, 0))])
	if cider and p < MILLED + 0.06:
		var done := clampf(p / MILLED, 0.0, 1.0)
		if done < 0.75:
			out.append([&"mill_apples", Transform3D(Basis.from_scale(Vector3(1, 1.0 - 0.6 * done, 1)), BreweryModels.MILL + Vector3(0, 0.2, 0))])
		if done > 0.25:
			out.append([&"mill_pulp", Transform3D(Basis.from_scale(Vector3(1, 0.4 + 0.6 * done, 1)), BreweryModels.MILL + Vector3(0, 0.2, 0))])
	# the press
	var down := 0.0
	var swing := 0.25
	if cider and p >= MILLED and p < 0.98:
		var u := clampf((p - MILLED) / (PRESSED - MILLED), 0.0, 1.0)
		down = 0.0 if walking and p < PRESSED else 0.25 * smoothstep(0.0, 0.12, u) + 0.75 * u
		swing = 0.21 * sin(time / HEAVE_SECONDS * TAU) if p < PRESSED else 0.25
		out.append([&"tub_pulp", Transform3D(Basis.from_scale(Vector3(1, 1.0 - 0.66 * down, 1)), BreweryModels.PRESS + Vector3(0, BreweryModels.PRESS_FLOOR, 0))])
		if down > 0.0 and p < PRESSED + 0.05:
			for i: int in 5:
				var t := fposmod(time * 1.5 + i * 0.2, 1.0)
				out.append([&"juice_drop", Transform3D(Basis.IDENTITY, BreweryModels.PRESS + Vector3(0.04 * sin(i * 2.4), BreweryModels.PRESS_FLOOR - 0.04 - 0.12 * t * t, 0.66 + 0.12 * t))])
	out.append([&"cider_press", Transform3D(Basis(Vector3.UP, swing), BreweryModels.PRESS + Vector3(0, lerpf(0.86, 0.52, down), 0))])
	if beer:
		var hot := p < PRESSED
		out.append([&"mash", Transform3D(Basis(Vector3.UP, time * 0.9 if p < STIRRED and not walking else 0.0), BreweryModels.TUN + Vector3(0, BreweryModels.TUN_HIGH - 0.12 - 0.3 * smoothstep(STIRRED, PRESSED, p), 0))])
		if hot:
			var flame := 0.55 + 0.12 * sin(time * 9.0) + 0.08 * sin(time * 23.0)
			for i: int in 3:
				out.append([&"glow", Transform3D(Basis.from_scale(Vector3(3.0, flame * (0.8 + 0.2 * (i % 2)), 0.5)), BreweryModels.HEARTH + Vector3(-0.17 + i * 0.17, y + 0.12, 0.2))])
			for i: int in 5:
				# it steams over the tun
				var t := fposmod(time * 0.35 + i * 0.2, 1.0)
				out.append([&"puff", Transform3D(Basis.from_scale(Vector3.ONE * (0.9 + 1.6 * t)), BreweryModels.TUN + Vector3(0.3 * sin(i * 2.3 + t), 0.95 + 0.9 * t, 0.28 * cos(i * 1.7) + 0.2 * t))])
		if p >= TO_KETTLE + 0.05 and p < HOPPED and b.workers > 1:
			out.append([&"honey_pot_open" if mead_now else &"hops", Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(AT_HATCH.x, 1.52, 0.66))])
			for i: int in 6:
				var t := fposmod(time * 1.6 + i / 6.0, 1.0)
				out.append([&"honey_drop" if mead_now else &"hop_bit", Transform3D(Basis(Vector3.UP, i * 1.3 + t * 5.0), BreweryModels.HATCH + Vector3(0.05 * sin(i * 2.0), 0.12 - 0.2 * t * t, 0.02 - 0.06 * t))])
		if p >= STIRRED and p < PRESSED and not walking:
			for i: int in 5:
				var t := fposmod(time * 1.7 + i * 0.2, 1.0)
				out.append([&"wort_drop", Transform3D(Basis.IDENTITY, Vector3(UNDER_SPOUT.x, 0.96 - 0.38 * t * t, UNDER_SPOUT.z))])
	# the barrel: first it waits to be filled, then it rolls
	if works and p >= (STIRRED if beer else MILLED):
		var kind := &"cask_mead" if mead_now else &"cask_beer" if beer else &"cask_cider"
		if p < PRESSED or walking and p < PRESSED + 0.04:
			var at := UNDER_SPOUT if beer else BY_PRESS
			out.append([kind, Transform3D(Basis(Vector3.UP, PI * 0.5 if beer else 0.3), at + Vector3(0, y + CASK_R, 0))])
		else:
			var t := before(rolling(p, beer), rolled(p, beer))
			t.origin.y += y
			out.append([kind, t])
	return out


# --- the things ---------------------------------------------------------------------------------------------

## An apple or a hop cone painted on something flat: u along it, n out of it.
static func mark(m: MeshBuilder, at: Vector3, u: Vector3, n: Vector3, hop: bool, size: float, comb := false) -> void:
	var parts: Array[Array] = [[-0.08, 0.08, -0.05, 0.06, RED], [-0.055, 0.055, -0.075, -0.04, RED], [-0.055, 0.055, 0.05, 0.075, RED], [-0.012, 0.012, 0.07, 0.12, WorkshopModels.WOOD], [0.012, 0.07, 0.085, 0.12, LEAF]]
	if hop:
		parts = [[-0.03, 0.03, -0.11, -0.07, HOP], [-0.055, 0.055, -0.07, -0.02, HOP], [-0.075, 0.075, -0.02, 0.04, WorkshopModels._tint(HOP, 1.12)], [-0.05, 0.05, 0.04, 0.08, HOP], [-0.012, 0.012, 0.08, 0.12, LEAF], [-0.09, -0.015, 0.075, 0.11, LEAF]]
	if comb:
		parts = []
		for cell: Vector2 in [Vector2(-0.048, 0.03), Vector2(0.048, 0.03), Vector2(0, -0.05)]:
			parts.append([cell.x - 0.02, cell.x + 0.02, cell.y - 0.04, cell.y + 0.04, ApiaryWork.HONEY])
			parts.append([cell.x - 0.04, cell.x + 0.04, cell.y - 0.022, cell.y + 0.022, ApiaryWork.HONEY])
	for part: Array in parts:
		var a := at + (u * float(part[0]) + Vector3.UP * float(part[2])) * size
		var b := at + (u * float(part[1]) + Vector3.UP * float(part[3])) * size + n * 0.012
		m.box(a.min(b), a.max(b), part[4], true)


## A barrel lying across, around its middle: painted on both ends.
static func _cask(m: MeshBuilder, r: float, half: float, hop: bool, comb := false) -> void:
	var one := MeshBuilder.new()
	var wood := Color("#9a6a3e", 0.0)
	for ring: Array in [[-1.0, -0.62, 0.87, wood], [-0.62, 0.62, 1.0, WorkshopModels._tint(wood, 1.08)], [0.62, 1.0, 0.87, wood], [-0.86, -0.72, 0.93, WorkshopModels.IRON], [0.72, 0.86, 0.93, WorkshopModels.IRON], [-0.36, -0.24, 1.035, WorkshopModels.IRON], [0.24, 0.36, 1.035, WorkshopModels.IRON]]:
		BreweryModels._ring(one, Vector3.ZERO, float(ring[0]) * half, float(ring[1]) * half, r * float(ring[2]), ring[3])
	m.append(one, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
	for way: float in [-1.0, 1.0]:
		var x := way * (half + 0.002)
		m.box(Vector3(minf(x, x - way * 0.02), -r * 0.62, -r * 0.62), Vector3(maxf(x, x - way * 0.02), r * 0.62, r * 0.62), WorkshopModels.PALE, true)
		mark(m, Vector3(x, 0, 0), Vector3(0, 0, -way), Vector3(way, 0, 0), hop, r * 4.6, comb)
	# the bung
	m.box(Vector3(-0.03, r, -0.03), Vector3(0.03, r + 0.035, 0.03), WorkshopModels.WOOD)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"cider", &"beer", &"mead":
			_cask(m, 0.19, 0.27, what == &"beer", what == &"mead")
		&"cask_cider", &"cask_beer", &"cask_mead":
			_cask(m, CASK_R, 0.33, what == &"cask_beer", what == &"cask_mead")
		&"apple_bar":
			m.beam(Vector3(-0.25, 0.62, 0), Vector3(1.78, 1.02, 0), 0.075, WorkshopModels.LIGHT)
			m.box(Vector3(-0.1, 0.56, -0.1), Vector3(0.1, 0.78, 0.1), WorkshopModels.WOOD, true)
		&"apple_stone":
			var one := MeshBuilder.new()
			BreweryModels._ring(one, Vector3.ZERO, -0.09, 0.09, 0.4, HouseModels.STONES[3])
			BreweryModels._ring(one, Vector3.ZERO, -0.11, 0.11, 0.12, HouseModels.STONES[0])
			m.append(one, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
			for way: float in [-1.0, 1.0]:
				m.box(Vector3(way * 0.095 - 0.006, 0.18, -0.03), Vector3(way * 0.095 + 0.006, 0.34, 0.03), HouseModels.STONES[2], true)
		&"mill_apples":
			for i: int in 26:
				var a := i * 2.399
				var r := 0.36 + 0.4 * fposmod(i * 0.618, 1.0)
				var s := 0.055
				m.box(Vector3(cos(a) * r - s, 0.0, sin(a) * r - s), Vector3(cos(a) * r + s, 0.1 + 0.05 * (i % 3), sin(a) * r + s), RED if i % 3 else YELLOW)
		&"mill_pulp":
			for i: int in 16:
				var a := i * TAU / 16.0
				var one := MeshBuilder.new()
				one.box(Vector3(-0.14, 0.0, 0.3), Vector3(0.14, 0.06 + 0.02 * (i % 3), 0.78), WorkshopModels._tint(PULP, 0.92 + 0.07 * (i % 3)))
				m.append(one, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		&"pulp_pail":
			CowModels._staves(m, Vector3(0, -0.16, 0), 0.19, 0.26)
			m.box(Vector3(-0.14, 0.0, -0.14), Vector3(0.14, 0.07, 0.14), PULP)
			m.box(Vector3(-0.06, 0.06, -0.09), Vector3(0.05, 0.1, 0.03), RED)
		&"tub_pulp":
			m.box(Vector3(-0.33, 0.02, -0.18), Vector3(0.33, 0.5, 0.18), PULP)
			m.box(Vector3(-0.18, 0.02, -0.33), Vector3(0.18, 0.501, 0.33), PULP)
			for i: int in 5:
				m.box(Vector3(-0.24 + i * 0.1, 0.5, -0.14 + 0.11 * (i % 3)), Vector3(-0.17 + i * 0.1, 0.515, -0.08 + 0.11 * (i % 3)), RED)
		&"cider_press":
			# the board at the origin, the screw up through the beam, and the long bar along z
			m.box(Vector3(-0.32, 0.0, -0.17), Vector3(0.32, 0.07, 0.17), WorkshopModels.WOOD, true)
			m.box(Vector3(-0.17, 0.0, -0.32), Vector3(0.17, 0.071, 0.32), WorkshopModels.WOOD, true)
			m.box(Vector3(-0.1, 0.07, -0.1), Vector3(0.1, 0.44, 0.1), WorkshopModels.LIGHT)
			m.box(Vector3(-0.045, 0.44, -0.045), Vector3(0.045, 1.5, 0.045), HouseModels.IRON)
			for i: int in 9:
				m.box(Vector3(-0.06, 0.48 + i * 0.11, -0.06), Vector3(0.06, 0.52 + i * 0.11, 0.06), WorkshopModels.STEEL, true)
			m.box(Vector3(-0.035, 0.28, -BAR - 0.12), Vector3(0.035, 0.35, BAR + 0.12), WorkshopModels.PALE, true)
		&"juice_drop", &"wort_drop":
			m.box(Vector3(-0.02, -0.04, -0.02), Vector3(0.02, 0.04, 0.02), JUICE if what == &"juice_drop" else Color("#c98a3a", 0.0), true)
		&"mash":
			var c := Color("#d9ad62", 0.0)
			var r := BreweryModels.TUN_R - 0.05
			for i: int in 3:
				var one := MeshBuilder.new()
				one.quad(Vector3(-r, 0, -r * 0.42), Vector3(r, 0, -r * 0.42), Vector3(r, 0, r * 0.42), Vector3(-r, 0, r * 0.42), Vector3.UP, c)
				m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 3.0), Vector3(0, i * 0.001, 0)))
			for i: int in 9:
				var a := i * 2.4
				var at := Vector3(cos(a), 0, sin(a)) * (0.12 + 0.045 * i)
				m.box(at + Vector3(-0.05, 0.0, -0.03), at + Vector3(0.05, 0.012, 0.03), Color("#f3e3b8", 0.0) if i % 2 else Color("#b9853f", 0.0))
		&"hop_bit":
			m.box(Vector3(-0.025, -0.03, -0.025), Vector3(0.025, 0.03, 0.025), HOP, true)
