class_name StoreWings
extends RefCounted
## The two open sheds that make a U of the storehouse, with a yard between them (assets/concepts/buildings/
## building_shapes_v01.jpg, number 5), and the goods that lie in them: as many as the settlement really has.
## Same local space as BuildingModels: 0 is the middle of the old storehouse. The left shed (-x) has wood, planks and stone,
## the right one a rack for everything else, and sacks.

const STORE := &"storehouse"
const X0 := 3.52
const X1 := 6.05
const Z0 := -0.08
const Z1 := 7.05
const TOP := 2.85
const PITCH := 0.8
const EAVES := 0.22
const PLOTS: Array[Rect2] = [Rect2(-6.45, -0.45, 2.9, 7.9), Rect2(3.55, -0.45, 2.9, 7.9)]
const FLOOR := BuildingModels.FLOOR_Y + 0.03
## Posts towards the yard; the last ones stand at the front.
const POSTS: Array[float] = [4.55, 6.93]
## The rack: its boards, and the middle of its first place.
const LEVELS: Array[float] = [0.42, 1.02, 1.62]
const RACK_X := 5.55
const RACK_Z := 0.45
const RACK_STEP := 0.63
const COLUMNS := 10
## How much of a good one bundle, crate or sack stands for.
const BUNDLE := 4
const CRATE := 10
const SACK := 12
## What lies on the rack, two places each.
const RACK: Array[StringName] = [&"hide", &"leather", &"shoes", &"coat", &"wool", &"fish", &"meat", &"bread", &"cabbages", &"carrots", &"onions", &"turnips", &"beans", &"pumpkins"]
const FORAGED: Array[StringName] = [&"berries", &"mushrooms", &"herbs", &"nuts", &"apples"]
## Rare things from far away (and fragrant hops, cider and beer) stand by themselves beside the stones, where everybody can admire them.
const FROM_AFAR: Array[StringName] = [&"spices", &"glass", &"seedlings", &"hops", &"cider", &"beer", &"honey", &"mead", &"salt", &"pots", &"bricks", &"clay", &"tar"]
## Bundles that find room.
const WOOD_MOST := 24
const PLANKS_MOST := 18
const STONE_MOST := 24
const SACKS_MOST := 7
## The first of the three stacks of planks; a passage is left between them and the yard.
const PLANKS_X := -4.8
const PLANKS_Z := 6.0


static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	for r: Rect2 in PLOTS:
		AnnexModels.plot_ground(m, r, b, BuildingModels.FLOOR_Y, -1, detail)


## The floor, the posts, and what the goods lie on.
static func base(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for side: float in [-1.0, 1.0]:
		var a := Vector2(minf(side * X0, side * X1), Z0)
		var b := Vector2(maxf(side * X0, side * X1), Z1)
		if detail:
			HouseModels._planks(m, a, b, FLOOR)
		else:
			m.quad(Vector3(a.x, FLOOR, a.y), Vector3(b.x, FLOOR, a.y), Vector3(b.x, FLOOR, b.y), Vector3(a.x, FLOOR, b.y), Vector3.UP, WorkshopModels.LIGHT)
		var places: Array[Vector2] = [Vector2(X1 - 0.12, Z1 - 0.12)]
		for z: float in POSTS:
			places.append(Vector2(X0 + 0.12, z))
		for p: Vector2 in places:
			_post(m, Vector3(side * p.x, y, p.y), detail)
		# the beams on them
		m.box(Vector3(a.x, TOP - 0.16, Z1 - 0.21), Vector3(b.x, TOP, Z1 - 0.03), WorkshopModels.WOOD, true)
		var inner := side * (X0 + 0.12)
		m.box(Vector3(inner - 0.09, TOP - 0.16, Z0), Vector3(inner + 0.09, TOP, Z1 - 0.2), WorkshopModels.WOOD, true)
		if not detail:
			continue
		for way: float in [-1.0, 1.0]:
			m.beam(Vector3(inner, TOP - 0.75, POSTS[0]), Vector3(inner, TOP - 0.12, POSTS[0] + way * 0.6), 0.11, WorkshopModels.LIGHT)
		m.beam(Vector3(inner, TOP - 0.75, POSTS[1]), Vector3(inner, TOP - 0.12, POSTS[1] - 0.6), 0.11, WorkshopModels.LIGHT)
		m.beam(Vector3(inner, TOP - 0.75, POSTS[1]), Vector3(inner + side * 0.6, TOP - 0.12, POSTS[1]), 0.11, WorkshopModels.LIGHT)
		m.beam(Vector3(side * (X1 - 0.12), TOP - 0.75, POSTS[1]), Vector3(side * (X1 - 0.72), TOP - 0.12, POSTS[1]), 0.11, WorkshopModels.LIGHT)
	if not detail:
		return
	# beams on the floor, so that the wood lies dry
	for z: float in [3.1, 3.9, 4.5, 5.2, 5.8, 6.6]:
		m.box(Vector3(-X1 + 0.12, FLOOR, z - 0.05), Vector3(-4.6, FLOOR + 0.07, z + 0.05), WorkshopModels.WOOD, true)
	# the rack
	var z1 := RACK_Z + (COLUMNS - 0.5) * RACK_STEP
	for i: int in 4:
		var z := lerpf(RACK_Z - 0.4, z1 - 0.08, i / 3.0)
		for x: float in [RACK_X - 0.3, RACK_X + 0.22]:
			m.box(Vector3(x, FLOOR, z), Vector3(x + 0.08, LEVELS[2] + 0.35, z + 0.08), WorkshopModels.WOOD)
	for h: float in LEVELS:
		m.box(Vector3(RACK_X - 0.29, h - 0.05, RACK_Z - 0.38), Vector3(RACK_X + 0.29, h, z1), WorkshopModels.LIGHT, true)
	# a lantern in each shed, a pair of steps for the top shelf
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 4.78, TOP - 0.5, Z1 - 0.12)
		m.box(at + Vector3(-0.015, 0.2, -0.015), at + Vector3(0.015, 0.36, 0.015), WorkshopModels.IRON)
		m.box(at + Vector3(-0.08, 0.17, -0.08), at + Vector3(0.08, 0.22, 0.08), WorkshopModels.IRON, true)
		m.box(at + Vector3(-0.06, 0.0, -0.06), at + Vector3(0.06, 0.17, 0.06), Color("#f5c65a", HouseModels.GLASS))
		m.box(at + Vector3(-0.08, -0.04, -0.08), at + Vector3(0.08, 0.0, 0.08), WorkshopModels.IRON, true)
	for i: int in 3:
		m.box(Vector3(3.7, FLOOR, 1.2 + i * 0.2), Vector3(4.15, FLOOR + 0.2 * (i + 1), 1.4 + i * 0.2), WorkshopModels.PALE, true)


## The boards outside and at the back.
static func wall(m: MeshBuilder, s: HouseModels.Look, direction: int, detail: bool) -> void:
	if direction == 2:
		return
	for side: float in [-1.0, 1.0]:
		if direction < 2 and direction != (0 if side > 0.0 else 1):
			continue
		var r := Rect2(minf(side * X0, side * X1), Z0, X1 - X0, Z1 - Z0)
		var f := HouseModels.Face.new(r, direction)
		var a := f.at(-f.half, BuildingModels.FLOOR_Y, -0.1)
		var b := f.at(f.half, TOP, 0.0)
		m.box(a.min(b), a.max(b), WorkshopModels.LIGHT)
		WorkshopModels._boards(m, f, HouseModels.BASE, TOP, detail, WorkshopModels.WOOD, WorkshopModels.TIMBER)
		if detail:
			HouseModels._stones(m, f, f.half, BuildingModels.FLOOR_Y, HouseModels.BASE, 0.08, 0.18, HouseModels._dice(direction + 2, 27))
			HouseModels._plate(m, f, -f.half, f.half, HouseModels.BASE - 0.02, HouseModels.BASE, 0.0, 0.08, HouseModels.STONES[3])
		else:
			HouseModels._flat(m, f, -f.half, f.half, BuildingModels.FLOOR_Y, HouseModels.BASE, 0.07, HouseModels.STONES[1])
		if direction < 2:
			for u: float in [-2.1, 0.0, 2.1]:
				# hatches for air
				HouseModels._plate(m, f, u - 0.3, u + 0.3, 1.72, 2.12, 0.0, 0.08, HouseModels.HOLE)
				if detail:
					for edge: float in [1.65, 2.1]:
						HouseModels._plate(m, f, u - 0.38, u + 0.38, edge, edge + 0.08, 0.0, 0.12, s.timber)
					for k: float in [-0.34, -0.1, 0.1, 0.34]:
						HouseModels._plate(m, f, u + k - 0.03, u + k + 0.03, 1.72, 2.12, 0.0, 0.11, s.timber)


static func roof(m: MeshBuilder, s: HouseModels.Look, detail: bool, share: float) -> void:
	var half := (X1 - X0) * 0.5
	var middle := (X0 + X1) * 0.5
	for side: float in [-1.0, 1.0]:
		var one := MeshBuilder.new()
		HouseModels._slopes(one, s, half + EAVES, TOP - EAVES * PITCH + 0.06, (Z1 - Z0) * 0.5 + 0.3, 0.0, PITCH, detail, share, HouseModels._dice(15 + roundi(side), 5))
		m.append(one, Transform3D(Basis.IDENTITY, Vector3(side * middle, 0, (Z0 + Z1) * 0.5)))
		# boards under the ridge, at both ends
		var r := Rect2(side * middle - half, Z0, half * 2.0, Z1 - Z0)
		for end: int in [2, 3]:
			var f := HouseModels.Face.new(r, end)
			var rows := 5 if detail else 3
			var step := half * PITCH / rows
			for i: int in rows:
				var wide := half - i * step / PITCH - 0.04
				HouseModels._plate(m, f, -wide, wide, TOP + i * step, TOP + (i + 1) * step - (0.02 if detail else 0.0), -0.1, 0.03, WorkshopModels._tint(WorkshopModels.WOOD, 0.95 + 0.1 * (i % 2)))
				HouseModels._flat(m, f.inner(), -wide, wide, TOP + i * step, TOP + (i + 1) * step, 0.0, WorkshopModels.LIGHT)


static func site(m: MeshBuilder, b: Building, s: HouseModels.Look, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.15:
		return
	base(m, true)
	if progress >= 0.45:
		for direction: int in 4:
			wall(m, s, direction, true)
	if progress >= 0.8:
		roof(m, s, true, 0.7)


# --- the stock ---------------------------------------------------------------------------------------------

## What lies in the sheds: [name of CitizenMeshes.load_of, place in the building]. stock: what of each good belongs here.
static func goods(stock: Dictionary[StringName, int]) -> Array[Array]:
	var out: Array[Array] = []
	var along := Basis(Vector3.UP, PI * 0.5)
	for i: int in bundles(stock, &"wood", BUNDLE, WOOD_MOST):
		# three stacks along the wall, two bundles wide
		@warning_ignore("integer_division")
		var high := i / 6
		out.append([&"wood", Transform3D(along, Vector3(-5.68 + (i % 2) * 0.42, FLOOR + 0.25 + high * 0.36, 6.2 - (i / 2 % 3) * 1.35))])
	for i: int in bundles(stock, &"planks", BUNDLE, PLANKS_MOST):
		out.append([&"planks", planks(i)])
	for i: int in bundles(stock, &"stone", BUNDLE, STONE_MOST):
		@warning_ignore("integer_division")
		var high := i / 8
		@warning_ignore("integer_division")
		var row := i / 2 % 4
		out.append([&"stone", Transform3D(Basis(Vector3.UP, 0.09 * (i * 7 % 5 - 2)), Vector3(-5.6 + (i % 2) * 0.6, FLOOR + 0.17 + high * 0.33, 0.45 + row * 0.46))])
	for k: int in RACK.size():
		for i: int in bundles(stock, RACK[k], CRATE, 2):
			out.append([RACK[k], on_rack(k * 2 + i)])
	# one place is left for cheese, milk, eggs, pancakes and what was gathered: the first of them that there is
	for good: StringName in [&"amber", &"truffles", &"cheese", &"milk", &"eggs", &"raisins", &"grapes", &"olives", &"gingerbread", &"pancakes", &"salted_fish", &"sauerkraut", &"soup"] + FORAGED:
		if stock.get(good, 0) > 0:
			out.append([good, on_rack(RACK.size() * 2)])
			break
	if stock.get(Letters.GOLD, 0) > 0:
		out.append([Letters.GOLD, on_rack(RACK.size() * 2 + 1)])  # the chest in the corner
	for i: int in FROM_AFAR.size():
		for k: int in bundles(stock, FROM_AFAR[i], CRATE, 1 if i >= 2 else 2):
			out.append([FROM_AFAR[i], Transform3D(Basis.IDENTITY, Vector3(-4.05, FLOOR + 0.18 + k * 0.45, 0.42 + i * 0.49))])
	if stock.get(&"wine", 0) > 0:
		# on the cider, or in its place
		out.append([&"wine", Transform3D(Basis.IDENTITY, Vector3(-4.05, FLOOR + (0.63 if stock.get(&"cider", 0) > 0 else 0.18), 0.42 + FROM_AFAR.find(&"cider") * 0.49))])
	for pair: Array in [[&"iron", &"bricks"], [&"ore", &"clay"], [&"coal", &"tar"], [&"tools", &"salt"], [&"fittings", &"pots"], [&"oil", &"seedlings"], [&"soap", &"honey"], [&"fresh_spices", &"hops"], [&"sachets", &"beer"], [&"woad", &"mead"]]:
		if stock.get(pair[0], 0) > 0:
			out.append([pair[0], Transform3D(Basis.IDENTITY, Vector3(-4.05, FLOOR + (0.63 if stock.get(pair[1], 0) > 0 else 0.18), 0.42 + FROM_AFAR.find(pair[1]) * 0.49))])
	for three: Array in [[&"blue_dye", &"clay", &"ore"], [&"blue_cloth", &"salt", &"tools"], [&"blue_coat", &"pots", &"fittings"], [&"powder", &"tar", &"coal"], [&"saltpetre", &"bricks", &"iron"], [&"dung", &"honey", &"soap"], [&"gambeson", &"hops", &"fresh_spices"], [&"arms", &"beer", &"sachets"]]:
		# the third one up, or lower if there is less below
		if stock.get(three[0], 0) > 0:
			var below := int(stock.get(three[1], 0) > 0) + int(stock.get(three[2], 0) > 0)
			out.append([three[0], Transform3D(Basis.IDENTITY, Vector3(-4.05, FLOOR + 0.18 + 0.45 * below, 0.42 + FROM_AFAR.find(three[1]) * 0.49))])
	if stock.get(Battery.GUN, 0) > 0:
		# a gun waits in the yard, on its own wheels
		out.append([&"cannon_gun", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-2.2, BuildingModels.FLOOR_Y, 4.88))])
	for i: int in bundles(stock, &"horse", 1, 2):
		# horses from another settlement, tied to a post of the yard until somebody comes for them
		var side := 1.0 if i == 0 else -1.0
		out.append([&"horse", Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 2.05, BuildingModels.FLOOR_Y, 5.75))])
	for i: int in bundles(stock, &"grain", SACK, SACKS_MOST):
		out.append([&"grain_sack", _sack(i, 4.95, 0.3)])
	for i: int in bundles(stock, &"flour", SACK, SACKS_MOST):
		out.append([&"flour_sack", _sack(i, 2.6, 0.0)])
	return out


## How many bundles, crates or sacks of a good are seen.
static func bundles(stock: Dictionary[StringName, int], good: StringName, each: int, most: int) -> int:
	return mini(ceili(stock.get(good, 0) / float(each)), most)


## The place of one bundle of planks: three stacks, filled evenly.
static func planks(i: int) -> Transform3D:
	@warning_ignore("integer_division")
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(PLANKS_X, FLOOR + 0.2 + i / 3 * 0.27, PLANKS_Z - (i % 3) * 1.6))


## The places of the rack, from below and from the front; the loads stand with their long side along it.
static func on_rack(place: int) -> Transform3D:
	@warning_ignore("integer_division")
	var level := place / COLUMNS
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(RACK_X, LEVELS[level] + 0.16, RACK_Z + (COLUMNS - 1 - place % COLUMNS) * RACK_STEP - 0.03))


## Four on the floor along the yard, three on them.
static func _sack(i: int, z: float, up: float) -> Transform3D:
	var on_top := 1 if i >= 4 else 0
	return Transform3D(Basis(Vector3.UP, 0.2 * (i * 7 % 5 - 2)), Vector3(4.07, FLOOR + up + on_top * 0.55, z + (i - on_top * 3.5) * 0.45))


static func _post(m: MeshBuilder, at: Vector3, detail: bool) -> void:
	m.box(at + Vector3(-0.16, 0, -0.16), at + Vector3(0.16, 0.35, 0.16), HouseModels.STONES[1])
	m.box(at + Vector3(-0.1, 0.35, -0.1), at + Vector3(0.1, TOP - at.y - 0.1, 0.1), WorkshopModels.WOOD)
	if detail:
		m.box(at + Vector3(-0.14, 0.35, -0.14), at + Vector3(0.14, 0.41, 0.14), HouseModels.STONES[3])
