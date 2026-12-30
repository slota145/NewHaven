class_name PowderWork
extends RefCounted
## What the two at the powder mill do by the progress of the work. The first recipe is powder: one pushes the bar of the
## rollers round and round, the other fetches saltpetre, sieves and beats a barrel shut; then everything stops, one puts
## the fingers in the ears, and the other carries the barrel on tiptoe to the cellar. The second is saltpetre: dung is dug
## into the straw bed, the white one is raked. Places are in the building before turning, as in LeatherWork.

## Poses of citizen.gdshader.
const TIPTOE := 306
const COWER := 308
const SIEVE := 310
const COUGH := 312
const ADMIRE := 314
const EARS := 316
const LAST := 318
## Ticks a "puff" is seen.
const PUFF := 22.0
const DIG := 146
const RAKE := 210
const KNEEL := 60
## Powder: until when it is milled, saltpetre fetched, sieved, the barrel closed; from then on it is carried.
const MILLED := 0.74
const FETCHED := 0.12
const SIEVED := 0.6
const ROUNDS := 5
const WALK_R := 1.42
const STONES_AT := 0.52
const STEP := 0.9
const AT_BED := Vector3(-1.1, -3.25, 180)
const AT_STRAW := Vector3(1.55, -3.25, 180)
const AT_TUB := Vector3(-0.75, -0.32, 0)
const AT_BARREL := Vector3(-0.2, -0.32, 0)
const WAITS := Vector3(-1.75, 3.45, 100)
const WAY: Array[Vector2] = [Vector2(-0.1, 0.0), Vector2(0.75, 1.7), Vector2(1.5, 3.3), Vector2(2.55, 3.6)]
const NEW_BARREL := Vector3(-0.2, 0, 0.32)
const RAKED := 0.45
const ON_RACK := 12


static func place(turn: int, p: float, saltpetre: bool) -> Vector3:
	if saltpetre:
		return AT_BED if turn else AT_STRAW
	if turn == 0:
		return on_round(p) if p < MILLED else WAITS
	return AT_BED if p < FETCHED else AT_TUB if p < SIEVED else AT_BARREL if p < MILLED else carrying(p)


static func pose(turn: int, p: float, time: float, saltpetre: bool) -> float:
	if saltpetre:
		if turn == 0:
			return DIG + fmod(time / 2.6, 1.0) * 0.998
		return RAKE + fmod(time / 1.9, 1.0) * 0.998
	if turn == 0:
		return BreweryWork.WALK + fposmod(angle(p) * WALK_R / BreweryWork.STEP, 1.0) * 0.998 if p < MILLED else EARS + fmod(time / 4.0, 1.0) * 0.998
	if p < FETCHED:
		return DIG + fmod(time / 2.6, 1.0) * 0.998
	if p < SIEVED:
		return SIEVE + fmod(time / 1.1, 1.0) * 0.998
	return KNEEL + fmod(time / 1.0, 1.0) * 0.998 if p < MILLED else TIPTOE + fposmod(carried(p) / STEP, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float, saltpetre: bool) -> StringName:
	return &"saltpetre" if turn == 1 and not saltpetre and p >= FETCHED and p < SIEVED else &""


## How far (radians) the one at the bar has come round: from the doorway back to the doorway.
static func angle(p: float) -> float:
	return clampf(p / MILLED, 0.0, 1.0) * TAU * ROUNDS + PI * 0.25


static func on_round(p: float) -> Vector3:
	var a := angle(p)
	return Vector3(PowderMillModels.ROUND.x + cos(a) * WALK_R, PowderMillModels.ROUND.z + sin(a) * WALK_R, rad_to_deg(-a))


## Metres the barrel has come on tiptoe.
static func carried(p: float) -> float:
	return BreweryWork._length(WAY) * clampf((p - MILLED - 0.02) / (0.97 - MILLED), 0.0, 1.0)


static func carrying(p: float) -> Vector3:
	var left := carried(p)
	var i := 0
	while i < WAY.size() - 2 and left > WAY[i].distance_to(WAY[i + 1]):
		left -= WAY[i].distance_to(WAY[i + 1])
		i += 1
	var ahead := (WAY[i + 1] - WAY[i]).normalized()
	var at := WAY[i] + ahead * minf(left, WAY[i].distance_to(WAY[i + 1]))
	return Vector3(at.x, at.y, rad_to_deg(atan2(ahead.x, ahead.y)))


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := b.cycle_active and b.status == ProductionSystem.Status.WORKING
	var mills := b.cycle_active and not b.second
	for i: int in mini(b.output.get(BlackPowder.GOOD, 0), ON_RACK):
		out.append([&"powder_barrel", on_rack(i)])
	for i: int in mini(b.input.get(&"coal", 0), 4):
		@warning_ignore("integer_division")
		out.append([&"coal", Transform3D(Basis(Vector3.UP, 0.3 * i), PowderMillModels.COALS + Vector3(-0.5 * (i % 2), y + 0.17, -0.5 * (i / 2)))])
	# white crystals in one bed, dung under straw in the other
	var white: int = b.input.get(&"saltpetre", 0) + (1 if b.cycle_active and b.second and p > 0.6 else 0)
	var bed := PowderMillModels.BEDS[0]
	for i: int in mini(white, 6):
		@warning_ignore("integer_division")
		out.append([&"saltpetre_heap", Transform3D(Basis(Vector3.UP, i * 1.1), Vector3(bed.position.x + 0.45 + 0.72 * (i % 3), y + 0.19, bed.position.y + 0.5 + 0.85 * (i / 3)))])
	bed = PowderMillModels.BEDS[1]
	for i: int in mini(b.input.get(BlackPowder.DUNG, 0) + (1 if b.cycle_active and b.second else 0), 6):
		@warning_ignore("integer_division")
		out.append([&"dung_heap", Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(bed.position.x + 0.45 + 0.72 * (i % 3), y + 0.19, bed.position.y + 0.5 + 0.85 * (i / 3)))])
	# the rollers go round after the bar, on their own edges
	var a := (angle(p) if mills else PI * 0.25) + BreweryWork.BAR_AHEAD
	var turn := Basis(Vector3.UP, -a)
	var middle := PowderMillModels.ROUND
	out.append([&"powder_bar", Transform3D(turn, middle)])
	for s: float in [-1.0, 1.0]:
		out.append([&"powder_roller", Transform3D(turn, middle) * Transform3D(Basis(Vector3.RIGHT, s * a * 1.05), Vector3(s * STONES_AT, y + 0.31 + 0.5, 0))])
	if mills and p < MILLED:
		out.append([&"powder_mash", Transform3D(Basis.IDENTITY, Vector3(middle.x, y + 0.31, middle.z))])
		if busy:
			# a little dust, nothing more: the mash is damp
			for i: int in 5:
				var t := fmod(time * 0.4 + i * 0.2, 1.0)
				var r := a + i * 2.1
				out.append([&"powder_dust", Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + t) * (1.0 - t)), middle + Vector3(cos(r) * 0.75, y + 0.36 + 0.3 * t, sin(r) * 0.75))])
	if b.workers < 2 or not mills:
		out.append([&"powder_tub", Transform3D(Basis.IDENTITY, Vector3(PowderMillModels.TUB.x, y, PowderMillModels.TUB.z))])
		return out
	out.append([&"powder_tub", Transform3D(Basis.IDENTITY, Vector3(PowderMillModels.TUB.x, y, PowderMillModels.TUB.z))])
	if p >= FETCHED and p < SIEVED and not walking:
		out.append([&"powder_sieve", sieve(fmod(time / 1.1, 1.0))])
		for i: int in 8:
			var t := fmod(time * 2.0 + i / 8.0, 1.0)
			out.append([&"powder_grain", Transform3D(Basis.IDENTITY, PowderMillModels.TUB + Vector3(0.13 * sin(i * 2.4), y + lerpf(0.86, 0.45, t * t), 0.1 * cos(i * 1.7)))])
	elif p >= SIEVED:
		out.append([&"powder_sieve", Transform3D(Basis.IDENTITY, PowderMillModels.TUB + Vector3(0, y + 0.52, 0))])
	if p >= SIEVED and p < MILLED:
		out.append([&"powder_barrel", Transform3D(Basis.IDENTITY, NEW_BARREL + Vector3(0, y, 0))])
	return out


## One batch in a few goes "puff": a white cloud out of the doorway and over the low walls, so many ticks after it.
static func puff(t: float) -> Array[Array]:
	var out: Array[Array] = []
	var s := t * BlastWork.SECOND
	var from := PowderMillModels.ROUND + Vector3(0, BuildingModels.FLOOR_Y + 0.9, 0)
	if s < 0.18:
		out.append([&"flash", Transform3D(Basis.from_scale(Vector3.ONE * (0.4 + 3.0 * s)), from)])
	for i: int in 20:
		# through the three gaps
		var a := deg_to_rad(45.0 + [0.0, -45.0, 45.0][i % 3]) + 0.5 * (RegionGenerator.hash01(71, i, 0) - 0.5)
		var u := maxf(s - 0.3 * RegionGenerator.hash01(72, i, 0), 0.0)
		var far := lerpf(1.0, 3.6, RegionGenerator.hash01(73, i, 0)) * (1.0 - exp(-u * 1.6))
		var fades := 1.0 - smoothstep(0.4, 1.0, u / lerpf(3.4, 6.2, RegionGenerator.hash01(74, i, 0)))
		if u <= 0.0 or fades <= 0.02:
			continue
		out.append([&"smoke_white", Transform3D(Basis(Vector3.UP, i * 1.3 + u * 0.3).scaled(Vector3.ONE * (0.4 + 1.3 * (1.0 - exp(-u * 2.0))) * fades), from + Vector3(sin(a) * far, 0.15 + 0.4 * u + 0.12 * far, cos(a) * far))])
	return out


## Where the sieve is, shaken from side to side over the tub.
static func sieve(t: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, 0.08 * sin(t * TAU)), Vector3(PowderMillModels.TUB.x + 0.05 * sin(t * TAU), BuildingModels.FLOOR_Y + 0.9, PowderMillModels.TUB.z - 0.14))


static func on_rack(i: int) -> Transform3D:
	var row := i % 6
	var r := PowderMillModels.RACK
	@warning_ignore("integer_division")
	var high := BuildingModels.FLOOR_Y + 0.14 + 0.2 + 0.36 * (i / 6)
	# lying down, one beside the other
	return Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(r.end.x - 0.28, high, r.position.y + 0.33 + 0.47 * row + (0.12 if i >= 6 else 0.0)))


# --- the things ---------------------------------------------------------------------------------------------

## A keg with hoops of wood (iron would make sparks) and a red ring.
static func keg(m: MeshBuilder, at: Vector3, k: float) -> void:
	WorkshopModels._barrel(m, at, 0.2 * k, 0.5 * k)
	for part: Array in [[0.09, 0.15, 1.0], [0.35, 0.41, 1.0]]:
		CoopWork._round(m, at + Vector3(0, float(part[0]) * k, 0), 0.212 * k, 0.06 * k, Color("#b98a4e", 0.0))
	CoopWork._round(m, at + Vector3(0, 0.215 * k, 0), 0.214 * k, 0.07 * k, Color("#a8392c", 0.0))
	CoopWork._round(m, at + Vector3(0, 0.5 * k, 0), 0.15 * k, 0.012 * k, WorkshopModels._tint(WorkshopModels.LIGHT, 1.1))


static func _sack(m: MeshBuilder, k: float) -> void:
	m.box(Vector3(-0.2, -0.18, -0.15) * k, Vector3(0.2, 0.12, 0.15) * k, WorkshopModels.SACKING, true)
	m.box(Vector3(-0.17, 0.12, -0.12) * k, Vector3(0.17, 0.17, 0.12) * k, WorkshopModels._tint(WorkshopModels.SACKING, 1.08))
	m.box(Vector3(-0.13, 0.17, -0.09) * k, Vector3(0.13, 0.22, 0.09) * k, PowderMillModels.WHITE)
	m.box(Vector3(-0.07, 0.22, -0.05) * k, Vector3(0.06, 0.26, 0.05) * k, Color("#ffffff", 0.0))
	for i: int in 3:
		m.box(Vector3(0.21 + 0.06 * i, -0.18, 0.1 - 0.07 * i) * k, Vector3(0.27 + 0.06 * i, -0.14, 0.15 - 0.07 * i) * k, PowderMillModels.WHITE)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"powder":
			keg(m, Vector3(0, -0.22, 0.02), 0.95)
		&"powder_big":
			keg(m, Vector3.ZERO, 2.1)
		&"powder_barrel":
			keg(m, Vector3.ZERO, 0.95)
		&"saltpetre":
			_sack(m, 1.0)
		&"saltpetre_big":
			var one := MeshBuilder.new()
			_sack(one, 2.4)
			m.append(one, Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0)))
		&"dung_big":
			_dung(m, 2.3)
		&"saltpetre_heap":
			WorkshopModels._heap(m, Vector3.ZERO, 0.32, 0.22, PowderMillModels.WHITE)
			for i: int in 5:
				var a := i * 2.4
				m.box(Vector3(cos(a) * 0.17 - 0.03, 0.1, sin(a) * 0.17 - 0.03), Vector3(cos(a) * 0.17 + 0.03, 0.2, sin(a) * 0.17 + 0.03), Color("#ffffff", 0.0), true)
		&"dung_heap":
			_dung(m, 1.0)
		&"powder_bar":
			var y := BuildingModels.FLOOR_Y
			m.box(Vector3(-1.0, y + 0.74, -0.05), Vector3(1.0, y + 0.88, 0.05), WorkshopModels.WOOD, true)
			m.box(Vector3(-0.16, y + 0.62, -0.16), Vector3(0.16, y + 1.05, 0.16), WorkshopModels.LIGHT, true)
			m.box(Vector3(0.1, y + 0.92, -0.045), Vector3(1.78, y + 1.01, 0.045), WorkshopModels.PALE, true)
		&"powder_roller":
			# standing on its edge: the axle runs along x
			for k: int in 4:
				var one := MeshBuilder.new()
				var h := 0.5 * tan(PI / 8.0)
				one.box(Vector3(-0.15 + 0.001 * k, -0.5, -h), Vector3(0.15 - 0.001 * k, 0.5, h), WorkshopModels._tint(HouseModels.STONES[3], 1.0 - 0.04 * k), true)
				m.append(one, Transform3D(Basis(Vector3.RIGHT, k * PI / 4.0), Vector3.ZERO))
			for s: float in [-0.165, 0.135]:
				m.box(Vector3(s, -0.1, -0.1), Vector3(s + 0.03, 0.1, 0.1), WorkshopModels.WOOD, true)
			for s: float in [-0.156, 0.152]:
				m.box(Vector3(s, 0.2, -0.03), Vector3(s + 0.004, 0.42, 0.03), HouseModels.STONES[2], true)
		&"powder_mash":
			for i: int in 12:
				var a := i * TAU / 12.0
				var one := MeshBuilder.new()
				one.box(Vector3(-0.18, 0, 0.36), Vector3(0.18, 0.025 + 0.02 * (i % 3), 0.74), WorkshopModels._tint(PowderMillModels.POWDER, 1.0 + 0.2 * (i % 3)))
				m.append(one, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		&"powder_dust":
			m.box(Vector3.ONE * -0.05, Vector3.ONE * 0.05, Color("#8a857f", 0.0), true)
		&"powder_grain":
			m.box(Vector3.ONE * -0.013, Vector3.ONE * 0.013, PowderMillModels.POWDER, true)
		&"powder_tub":
			CoopWork._round(m, Vector3.ZERO, 0.3, 0.4, WorkshopModels.LIGHT)
			CoopWork._round(m, Vector3(0, 0.07, 0), 0.31, 0.05, Color("#b98a4e", 0.0))
			CoopWork._round(m, Vector3(0, 0.29, 0), 0.31, 0.05, Color("#b98a4e", 0.0))
			CoopWork._round(m, Vector3(0, 0.401, 0), 0.25, 0.004, PowderMillModels.POWDER)
		&"powder_sieve":
			CoopWork._round(m, Vector3(0, -0.05, 0), 0.27, 0.1, WorkshopModels.PALE)
			CoopWork._round(m, Vector3(0, 0.051, 0), 0.23, 0.004, WorkshopModels._tint(PowderMillModels.POWDER, 1.5))
			CoopWork._round(m, Vector3(0.03, 0.055, 0), 0.12, 0.03, PowderMillModels.POWDER)
		&"smoke_white":
			# shines a little, so that its shaded side does not look like ice
			for i: int in 15:
				var a := i * 2.39996
				var up := 1.0 - 2.0 * (i + 0.5) / 15.0
				var at := Vector3(cos(a) * sqrt(1.0 - up * up), up * 0.85, sin(a) * sqrt(1.0 - up * up)) * (0.27 + 0.05 * (i % 3))
				var r := 0.1 + 0.022 * (i * 7 % 4)
				m.box(at - Vector3.ONE * r, at + Vector3.ONE * r, Color(["#b9b5ac", "#a8a49b", "#99958d", "#c6c2b9"][i % 4], HouseModels.GLOWS), true, 0.93)
			m.box(Vector3.ONE * -0.24, Vector3.ONE * 0.24, Color("#a19d95", HouseModels.GLOWS), true, 0.93)
		&"smoke_dark":
			for part: Array in [[0.0, 0.0, 0.0, 0.05], [0.04, 0.05, 0.02, 0.035], [-0.03, 0.09, -0.02, 0.025]]:
				var at := Vector3(part[0], part[1], part[2])
				m.box(at - Vector3.ONE * float(part[3]), at + Vector3.ONE * float(part[3]), Color("#77736f", 0.0), true)


static func _dung(m: MeshBuilder, k: float) -> void:
	WorkshopModels._heap(m, Vector3.ZERO, 0.32 * k, 0.24 * k, Color("#5b4027", 0.0))
	for i: int in 9:
		var a := i * 2.4
		var r := (0.05 + 0.028 * i) * k
		var high := (0.24 - 0.5 * r / k) * k
		var one := MeshBuilder.new()
		one.box(Vector3(-0.1, 0, -0.012) * k, Vector3(0.1, 0.025, 0.012) * k, WorkshopModels._tint(WorkshopModels.HAY, 0.85 + 0.08 * (i % 3)), true)
		m.append(one, Transform3D(Basis(Vector3.UP, a * 1.7), Vector3(cos(a) * r, high, sin(a) * r)))
