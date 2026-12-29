class_name SaltWork
extends RefCounted
## What the two salt makers do by the progress of the work, and where everything lies then. The first one turns the wheel
## that lifts sea water, rakes the white pan, carries two baskets on a yoke to the shed, hangs them up and tastes the salt,
## which is a mistake every time; or, when there is fish or cabbage, salts it at the table and brings the barrel or the crock
## to the others. The second one feeds the fire, skims the great pan and shovels wet salt from the dripping board. Places
## are in the building before turning, as in LeatherWork, which asks this for the salt works.

## Poses of citizen.gdshader.
const CRANK := 228
const LICK := 230
const YOKE := 232
const RAKE := 210
const SKIM := 118
const KNEEL := 60
const KNEAD := 26
const UP := 66
const REACH := 64
const BUSY := 9
const AT_WHEEL := Vector3(1.4, -2.55, -90)
const AT_PAN := Vector3(1.55, 4.35, -90)
const AT_SHED := Vector3(1.3, -3.45, 180)
const TASTES := Vector3(1.7, 0.6, 30)
const AT_TABLE := Vector3(1.6, 4.3, 90)
const AT_BARRELS := Vector3(1.75, -2.0, 90)
const AT_CROCKS := Vector3(1.75, -0.4, 90)
const AT_FIRE := Vector3(4.55, 2.3, 180)
const AT_KETTLE := Vector3(5.35, 2.2, 180)
const AT_BOARD := Vector3(3.45, 2.1, -90)
## The first one: until when the wheel turns, salt is raked, baskets are hung up; then a taste.
const PUMPED := 0.24
const RAKED := 0.56
const HUNG := 0.8
## With fish or cabbage: until when it is laid into the salt, pressed down, and put to the others.
const LAID := 0.36
const PRESSED := 0.62
const PUT := 0.78
## The second one: until when the fire is fed and the pan skimmed.
const FED := 0.2
const SKIMMED := 0.72
## Under the shed: the poles with baskets, and how many hang on each.
const POLE := 1.95
const POLES: Array[float] = [-4.35, -5.15]
const ON_POLE := 5
const EACH := 4
## Barrels of fish stand along the wall of the house, crocks on their low rack.
const RACK := Rect2(2.25, -1.3, 0.55, 2.3)
const BARRELS := 6
const CROCKS := 6
const PER_BARREL := 4
const CLAY := Color("#a9512f", 0.0)
const WICKER := Color("#b98a4c", 0.0)
const SACKING := Color("#d9c59c", 0.0)


static func salts(recipe: int) -> bool:
	return recipe > 0


static func place(turn: int, p: float, recipe: int) -> Vector3:
	if turn:
		return AT_FIRE if p < FED else AT_KETTLE if p < SKIMMED else AT_BOARD
	if salts(recipe):
		return AT_TABLE if p < PRESSED else (AT_BARRELS if recipe == 1 else AT_CROCKS) if p < PUT else TASTES
	return AT_WHEEL if p < PUMPED else AT_PAN if p < RAKED else AT_SHED if p < HUNG else TASTES


static func pose(turn: int, p: float, time: float, recipe: int) -> float:
	if turn:
		if p < FED:
			return KNEEL + fmod(time / 2.4, 1.0) * 0.998
		return SKIM + fmod(time / 2.8, 1.0) * 0.998 if p < SKIMMED else REACH + fmod(time / 1.9, 1.0) * 0.998
	if p >= (PUT if salts(recipe) else HUNG):
		return LICK + fmod(time / 5.5, 1.0) * 0.998
	if salts(recipe):
		return REACH + fmod(time / 1.7, 1.0) * 0.998 if p < LAID else KNEAD + fmod(time / 1.4, 1.0) * 0.998 if p < PRESSED else BUSY + fmod(time / 1.8, 1.0) * 0.998
	if p < PUMPED:
		return CRANK + turned(time) * 0.998
	return RAKE + fmod(time / 2.2, 1.0) * 0.998 if p < RAKED else UP + fmod(time / 2.0, 1.0) * 0.998


## Rounds of the wheel's crank, 0..1.
static func turned(time: float) -> float:
	return fposmod(time / 1.8, 1.0)


## In the arms, or on the shoulders, on the way from one place to the next.
static func carries(turn: int, p: float, recipe: int) -> StringName:
	if turn:
		return &""
	if salts(recipe):
		return (&"salt_barrel" if recipe == 1 else &"salt_crock") if p >= PRESSED and p < PUT else &""
	return &"salt_yoke" if p >= RAKED and p < HUNG else &""


static func works(b: Building) -> bool:
	return b.cycle_active and b.status == ProductionSystem.Status.WORKING


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := works(b)
	var recipe := b.recipe if b.cycle_active else 0
	# the wind never asks whether it is Sunday
	out.append([&"salt_sails", Transform3D(Basis(Vector3.BACK, time * 0.8), SaltModels.MILL)])
	var pumps := busy and not salts(recipe) and p < PUMPED and not walking
	out.append([&"salt_wheel", Transform3D(Basis(Vector3.RIGHT, (turned(time) if pumps else 0.1) * TAU), SaltModels.WHEEL)])
	if pumps:
		for i: int in 6:
			var t := fposmod(time * 1.4 + i / 6.0, 1.0)
			out.append([&"salt_drop", Transform3D(Basis.IDENTITY, SaltModels.WHEEL + Vector3(0.12 * sin(i * 2.6), 0.5 - 0.95 * t * t, SaltModels.WHEEL_R * 0.7 + 0.35 * t))])
	# baskets under the shed: a full one for some goods, nearer to where they are hung up first
	var full := mini(ceili(b.output.get(&"salt", 0) / float(EACH)), ON_POLE * 2)
	for i: int in full:
		var swing := 0.05 * sin(time * 1.1 + i * 1.7)
		out.append([&"salt_cone", Transform3D(Basis(Vector3.BACK, swing), hook(i))])
	for i: int in mini(ceili(b.output.get(&"salted_fish", 0) / float(PER_BARREL)), BARRELS):
		out.append([&"salt_barrel", Transform3D(Basis(Vector3.UP, i * 0.9), barrel(i))])
	for i: int in mini(ceili(b.output.get(&"sauerkraut", 0) / float(PER_BARREL)), CROCKS):
		out.append([&"salt_crock", Transform3D(Basis(Vector3.UP, i * 1.3), on_rack(i))])
	for i: int in mini(ceili(b.input.get(&"wood", 0) / 4.0), 4):
		@warning_ignore("integer_division")
		out.append([&"wood", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6.55, y + 0.2 + 0.36 * (i / 2), 1.1 - 1.3 * (i % 2)))])
	for i: int in mini(ceili(b.input.get(&"fish", 0) / 6.0), 2):
		out.append([&"fish", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.45, y + 0.17, 5.4 - i * 2.15))])
	for i: int in mini(ceili(b.input.get(&"cabbages", 0) / 6.0), 2):
		out.append([&"cabbages", Transform3D(Basis(Vector3.UP, 0.1), Vector3(2.45, y + 0.17, 5.4 - i * 2.15))])
	if not busy:
		return out
	_pan(out, b, p, walking, time, recipe)
	if not salts(recipe):
		# the heap at the edge of the white pan grows while somebody rakes
		var much := clampf((p - PUMPED) / (RAKED - PUMPED), 0.0, 1.0) * (1.0 - smoothstep(RAKED, RAKED + 0.05, p))
		if much > 0.02:
			out.append([&"salt_heap", Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + 0.65 * much)), Vector3(0.32, SaltModels.pan_y(2), 4.35))])
		return out
	if p < PRESSED + (0.05 if walking else 0.0):
		var table := Vector3(SaltModels.TABLE.get_center().x, SaltModels.TABLE_HIGH, SaltModels.TABLE.get_center().y)
		out.append([&"salt_barrel_open" if recipe == 1 else &"salt_crock_open", Transform3D(Basis.IDENTITY, table + Vector3(-0.05, 0, 0.0))])
		out.append([&"salt_bowl", Transform3D(Basis.IDENTITY, table + Vector3(0, 0, -0.48))])
		if p < LAID:
			# one after another goes in
			var left := ceili(4.0 * (1.0 - p / LAID))
			for i: int in left:
				out.append([&"salt_fish" if recipe == 1 else &"salt_cabbage", Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.2 * (i % 2)), table + Vector3(-0.2 + 0.15 * (i % 3), 0.02 + 0.05 * (i % 2), 0.4 + 0.08 * (i % 2)))])
	return out


## Fire, steam and the crust on the great pan.
static func _pan(out: Array[Array], b: Building, p: float, _walking: bool, time: float, _recipe: int) -> void:
	var k := SaltModels.KETTLE
	var y := BuildingModels.FLOOR_Y
	var flame := 0.55 + 0.12 * sin(time * 9.0) + 0.08 * sin(time * 23.0)
	for i: int in 3:
		out.append([&"glow", Transform3D(Basis.from_scale(Vector3(3.0, flame * (0.8 + 0.2 * (i % 2)), 0.5)), Vector3(SaltModels.FIRE_X - 0.17 + i * 0.17, y + 0.08, SaltModels.HEARTH.end.y + 0.05))])
	for i: int in 9:
		var t := fposmod(time * 0.3 + i / 9.0, 1.0)
		var a := i * 2.399
		out.append([&"puff", Transform3D(Basis.from_scale(Vector3.ONE * (1.2 + 2.6 * t)), k + Vector3(0.7 * cos(a) + 0.35 * t, 0.36 + 1.5 * t, 0.7 * sin(a) + 0.12 * sin(time + i)))])
	out.append([&"salt_crust", Transform3D(Basis(Vector3.UP, time * 0.12), k + Vector3(0, 0.32, 0))])
	# wet salt on the board, more of it while the pan is skimmed
	var much := 0.35 + 0.65 * (clampf((p - FED) / (SKIMMED - FED), 0.0, 1.0) if p < SKIMMED else 1.0 - (p - SKIMMED) / (1.0 - SKIMMED))
	if b.workers > 1:
		out.append([&"salt_heap", Transform3D(Basis.from_scale(Vector3(0.6, 0.7, 1.0) * much), Vector3(SaltModels.BOARD.get_center().x, 0.78, SaltModels.BOARD.get_center().y))])


## Where the i-th basket hangs (its rope).
static func hook(i: int) -> Vector3:
	@warning_ignore("integer_division")
	return Vector3(SaltModels.SHED.end.x - 0.55 - (i % ON_POLE) * 0.98, POLE, POLES[i / ON_POLE])


static func barrel(i: int) -> Vector3:
	return Vector3(2.55, BuildingModels.FLOOR_Y, -1.75 - i * 0.62)


static func on_rack(i: int) -> Vector3:
	return Vector3(RACK.get_center().x, BuildingModels.FLOOR_Y + 0.27, RACK.end.y - 0.22 - i * 0.37)


# --- the things ---------------------------------------------------------------------------------------------

static func sack(m: MeshBuilder, at: Vector3, k: float) -> void:
	CoopWork._round(m, at, 0.2 * k, 0.12 * k, WorkshopModels._tint(SACKING, 0.92))
	CoopWork._round(m, at + Vector3(0, 0.1 * k, 0), 0.23 * k, 0.24 * k, SACKING)
	CoopWork._round(m, at + Vector3(0, 0.34 * k, 0), 0.19 * k, 0.06 * k, WorkshopModels._tint(SACKING, 1.05))
	CoopWork._round(m, at + Vector3(0, 0.4 * k, 0), 0.22 * k, 0.05 * k, WorkshopModels._tint(SACKING, 0.95))
	CoopWork._round(m, at + Vector3(0, 0.43 * k, 0), 0.17 * k, 0.06 * k, SaltModels.SALT)
	CoopWork._round(m, at + Vector3(0, 0.48 * k, 0), 0.1 * k, 0.05 * k, SaltModels.SALT)


## A big-bellied pot with a lid, handles and a stone on top: that is how cabbage learns patience.
static func crock(m: MeshBuilder, at: Vector3, k: float, open := false) -> void:
	CoopWork._round(m, at, 0.12 * k, 0.06 * k, WorkshopModels._tint(CLAY, 0.85))
	CoopWork._round(m, at + Vector3(0, 0.05 * k, 0), 0.17 * k, 0.2 * k, CLAY)
	CoopWork._round(m, at + Vector3(0, 0.24 * k, 0), 0.14 * k, 0.06 * k, WorkshopModels._tint(CLAY, 1.1))
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(s * 0.19 * k - 0.025 * k, 0.15 * k, -0.04 * k), at + Vector3(s * 0.19 * k + 0.025 * k, 0.22 * k, 0.04 * k), WorkshopModels._tint(CLAY, 0.85), true)
	if open:
		CoopWork._round(m, at + Vector3(0, 0.295 * k, 0), 0.115 * k, 0.012 * k, Color("#cfe0a0", 0.0))
		return
	CoopWork._round(m, at + Vector3(0, 0.3 * k, 0), 0.165 * k, 0.04 * k, WorkshopModels._tint(CLAY, 0.92))
	m.box(at + Vector3(-0.05, 0.335, -0.04) * k, at + Vector3(0.05, 0.4, 0.04) * k, HouseModels.STONES[1], true)


## A standing barrel; open: with fish looking out.
static func _barrel(m: MeshBuilder, at: Vector3, r: float, high: float, open: bool) -> void:
	var wood := Color("#9a6a3e", 0.0)
	for ring: Array in [[0.0, 0.2, 0.88, wood], [0.2, 0.8, 1.0, WorkshopModels._tint(wood, 1.08)], [0.8, 1.0, 0.88, wood], [0.08, 0.16, 0.95, WorkshopModels.IRON], [0.84, 0.92, 0.95, WorkshopModels.IRON], [0.3, 0.37, 1.04, WorkshopModels.IRON], [0.63, 0.7, 1.04, WorkshopModels.IRON]]:
		BreweryModels._ring(m, at, high * float(ring[0]), high * float(ring[1]), r * float(ring[2]), ring[3])
	if not open:
		BreweryModels._ring(m, at, high, high + 0.012, r * 0.76, WorkshopModels.PALE)
		_fish(m, at + Vector3(0, high + 0.02, 0), r * 1.6, 0.4)
		return
	BreweryModels._ring(m, at, high, high + 0.006, r * 0.74, SaltModels.SALT)
	for i: int in 3:
		_fish(m, at + Vector3(0, high + 0.012, (i - 1) * r * 0.42), r * 1.25, 0.15 * (i - 1))


## A fish lying flat along x.
static func _fish(m: MeshBuilder, at: Vector3, long: float, turn: float) -> void:
	var one := MeshBuilder.new()
	var c := Color("#8fa3b0", 0.0)
	one.box(Vector3(-0.34, 0, -0.09), Vector3(0.2, 0.05, 0.09), c, true)
	one.box(Vector3(-0.22, 0, -0.13), Vector3(0.08, 0.045, 0.13), WorkshopModels._tint(c, 1.12), true)
	one.box(Vector3(-0.42, 0, -0.05), Vector3(-0.34, 0.045, 0.05), WorkshopModels._tint(c, 0.9), true)
	one.box(Vector3(0.2, 0, -0.045), Vector3(0.3, 0.04, 0.045), c, true)
	one.box(Vector3(0.28, 0, -0.13), Vector3(0.42, 0.035, 0.13), WorkshopModels._tint(c, 0.85), true)
	one.box(Vector3(-0.33, 0.045, -0.05), Vector3(-0.28, 0.058, 0.0), HouseModels.HOLE, true)
	m.append(one, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * long), at))


## A wicker cone full of salt under a rope; the rope's end is the origin.
static func _cone(m: MeshBuilder, k: float) -> void:
	var y := -0.95
	for i: int in 4:
		CoopWork._round(m, Vector3(0, y + i * 0.1, 0) * k, (0.14 + i * 0.045) * k, 0.1 * k, WorkshopModels._tint(WICKER, 0.9 + 0.12 * (i % 2)))
	CoopWork._round(m, Vector3(0, y + 0.4, 0) * k, 0.3 * k, 0.04 * k, WorkshopModels._tint(WICKER, 0.8))
	for i: int in 4:
		CoopWork._round(m, Vector3(0, y + 0.43 + i * 0.05, 0) * k, (0.25 - i * 0.065) * k, 0.055 * k, WorkshopModels._tint(SaltModels.SALT, 1.0 - 0.02 * (i % 2)))
	for a: float in [0.3, 2.4, 4.5]:
		m.beam(Vector3(cos(a) * 0.28, y + 0.42, sin(a) * 0.28) * k, Vector3.ZERO, 0.025, HouseModels.ROPE)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"salt":
			for x: float in [-0.17, 0.17]:
				sack(m, Vector3(x, -0.16, 0.0), 0.72)
		&"salt_big":
			sack(m, Vector3.ZERO, 1.5)
		&"salted_fish":
			_barrel(m, Vector3(0, -0.16, 0), 0.19, 0.36, true)
		&"salted_fish_big":
			_barrel(m, Vector3.ZERO, 0.34, 0.62, true)
		&"sauerkraut":
			for x: float in [-0.17, 0.17]:
				crock(m, Vector3(x, -0.16, 0.0), 0.9)
		&"sauerkraut_big":
			crock(m, Vector3.ZERO, 2.0)
		&"salt_barrel":
			_barrel(m, Vector3.ZERO, 0.23, 0.5, false)
		&"salt_barrel_open":
			_barrel(m, Vector3.ZERO, 0.23, 0.36, true)
		&"salt_crock":
			crock(m, Vector3.ZERO, 1.0)
		&"salt_crock_open":
			crock(m, Vector3.ZERO, 1.15, true)
		&"salt_cone":
			_cone(m, 1.0)
		&"salt_yoke":
			# held in the arms' place (CitizensView.LOAD), so the pole has to come up behind the neck
			var up := SHOULDERS
			m.beam(up + Vector3(-0.85, 0, 0), up + Vector3(0.85, 0, 0), 0.07, WorkshopModels.LIGHT)
			for s: float in [-1.0, 1.0]:
				var one := MeshBuilder.new()
				_cone(one, 0.8)
				m.append(one, Transform3D(Basis.IDENTITY, up + Vector3(s * 0.8, 0, 0)))
		&"salt_heap":
			for i: int in 4:
				CoopWork._round(m, Vector3(0, i * 0.08, 0), 0.42 - i * 0.11, 0.085, WorkshopModels._tint(SaltModels.SALT, 0.97 + 0.01 * i))
		&"salt_bowl":
			CoopWork._round(m, Vector3.ZERO, 0.14, 0.1, Color("#8f6238", 0.0))
			CoopWork._round(m, Vector3(0, 0.1, 0), 0.11, 0.03, SaltModels.SALT)
		&"salt_fish":
			_fish(m, Vector3.ZERO, 0.4, 0.0)
		&"salt_cabbage":
			CoopWork._round(m, Vector3.ZERO, 0.1, 0.13, Color("#a9cc78", 0.0))
			CoopWork._round(m, Vector3(0, 0.13, 0), 0.06, 0.03, Color("#c6de9a", 0.0))
		&"salt_drop":
			m.box(Vector3(-0.03, -0.07, -0.03), Vector3(0.03, 0.07, 0.03), Color("#bfe6e4", 0.0), true)
		&"salt_crust":
			for i: int in 11:
				var a := i * 2.399
				var r := 0.12 + 0.075 * i
				m.box(Vector3(cos(a) * r - 0.1, 0, sin(a) * r - 0.06), Vector3(cos(a) * r + 0.1, 0.02, sin(a) * r + 0.06), SaltModels.SALT)
		&"salt_wheel":
			_wheel(m)
		&"salt_sails":
			_sails(m)


## Up from CitizensView.LOAD to the shoulders.
const SHOULDERS := Vector3(0, 0.14, -0.66)


## A wheel of paddles turning around x, its crank towards +x.
static func _wheel(m: MeshBuilder) -> void:
	var r := SaltModels.WHEEL_R
	m.beam(Vector3(-0.5, 0, 0), Vector3(0.55, 0, 0), 0.1, WorkshopModels.WOOD)
	for i: int in 10:
		var turn := Transform3D(Basis(Vector3.RIGHT, i * TAU / 10.0), Vector3.ZERO)
		var one := MeshBuilder.new()
		var half := r * tan(PI / 10.0)
		for x: float in [-0.2, 0.2]:
			one.box(Vector3(x - 0.03, r - 0.1, -half), Vector3(x + 0.03, r, half), WorkshopModels.LIGHT, true)
			if i % 2 == 0:
				one.box(Vector3(x - 0.02, 0.0, -0.03), Vector3(x + 0.02, r - 0.08, 0.03), WorkshopModels.WOOD, true)
		one.box(Vector3(-0.2, r - 0.17, -0.02), Vector3(0.2, r + 0.09, 0.02), WorkshopModels._tint(WorkshopModels.LIGHT, 0.85), true)
		m.append(one, turn)
	# the crank
	m.box(Vector3(0.53, -0.04, -0.04), Vector3(0.58, 0.3, 0.04), HouseModels.IRON, true)
	m.box(Vector3(0.55, 0.24, -0.03), Vector3(0.86, 0.3, 0.03), WorkshopModels.PALE, true)


## Eight arms with a piece of canvas each; they turn around z.
static func _sails(m: MeshBuilder) -> void:
	m.box(Vector3(-0.13, -0.13, -0.3), Vector3(0.13, 0.13, 0.1), WorkshopModels.WOOD, true)
	for i: int in 8:
		var one := MeshBuilder.new()
		one.box(Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 1.32, 0.03), WorkshopModels.LIGHT, true)
		one.box(Vector3(0.03, 0.5, -0.012), Vector3(0.36, 1.27, 0.012), WorkshopModels._tint(HouseModels.LINEN, 0.95 + 0.05 * (i % 2)), true)
		one.box(Vector3(0.0, 0.47, -0.02), Vector3(0.38, 0.51, 0.02), WorkshopModels.LIGHT, true)
		one.box(Vector3(0.0, 1.25, -0.02), Vector3(0.38, 1.29, 0.02), WorkshopModels.LIGHT, true)
		m.append(one, Transform3D(Basis(Vector3.BACK, i * TAU / 8.0) * Basis(Vector3.UP, 0.25), Vector3.ZERO))
