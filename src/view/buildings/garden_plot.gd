class_name GardenPlot
extends RefCounted
## The little gardens by the houses (HomeGardens; after assets/concepts/buildings/house_details_v01.jpg): a fence with an
## open gate, a raised bed of vegetables and a flower bed, with the season. One mesh for every kind. x = along the house
## (0..3), z = away from it (0..2), y = 0 the soil.

const FENCES := 3
const SETS := 3
const TALL := 0.55
const SOIL := Color("#5d3d25", 0.0)
const WHITE := Color("#e9e3d2", 0.0)
const BLUE := Color("#7fa3c7", 0.0)
const STRAW := Color("#d9ab4e", 0.0)
const LILAC := Color("#a06aa8", 0.0)
const RUST := Color("#c56a2c", 0.0)
## The middle of the path, where one stands to work.
const STAND := Vector3(1.5, 0, 1.12)


static func place(gardens: HomeGardens, p: Vector4i) -> Transform3D:
	var a := HomeGardens.along(p)
	var out := Vector2i(p.z, p.w)
	var corner := Vector2(p.x + 0.5, p.y + 0.5) - Vector2(a + out) * 0.5
	return Transform3D(Basis(Vector3(a.x, 0, a.y), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(corner.x, gardens.level(p) * RegionMap.HEIGHT_STEP, corner.y))


## Which mesh: the fence, the plants, and how far the year is (two for every season).
static func kind(house: int, calendar: GameCalendar, tick: int) -> StringName:
	var h := absi(hash(Vector2i(house, 16)))
	var late := 1 if calendar.day_of_season(tick) * 2 >= calendar.days_per_season else 0
	return StringName("plot_%d_%d_%d" % [h % FENCES, (h >> 4) % SETS, calendar.season(tick) * 2 + late])


## The fruit tree of HomeComforts: how far it has grown (0..2), the season, and whether apples hang on it.
static func tree_kind(sim: Simulation, house: int) -> StringName:
	return StringName("plot_tree_%d_%d_%d" % [floori(sim.comforts.grown(house) * 2.0), sim.calendar.season(sim.tick), int(sim.comforts.ripe(house))])


static func _tree(grown: int, season: int, ripe: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var at := Vector3(2.42, 0.1, 1.3)
	var tall: float = [0.7, 1.1, 1.45][grown]
	var thick: float = [0.04, 0.06, 0.09][grown]
	var wide: float = [0.24, 0.42, 0.66][grown]
	m.box(at + Vector3(-thick, -0.05, -thick), at + Vector3(thick, tall, thick), HouseModels.WOOD)
	if grown < 2:
		# tied to a stake
		m.box(at + Vector3(0.12, -0.05, -0.03), at + Vector3(0.18, tall * 0.9, 0.03), HouseModels.WOOD_LIGHT)
		m.box(at + Vector3(-0.07, tall * 0.62, -0.05), at + Vector3(0.19, tall * 0.68, 0.05), STRAW, true)
	var centre := at + Vector3(0, tall + wide * 0.55, 0)
	for s: int in 5:
		var d := Vector3(cos(s * TAU / 5.0 + 0.5), 0.5 + 0.25 * (s % 2), sin(s * TAU / 5.0 + 0.5)) * wide * 0.75
		m.beam(at + Vector3(0, tall * 0.85, 0), at + Vector3(0, tall * 0.85, 0) + d, thick * 1.1, HouseModels.WOOD)
	if season == 3:
		return m.build()
	var leaves: Array[Color] = [Color("#7fae5a", 0.0), Color("#8dbb66", 0.0), Color("#72a14f", 0.0)]
	if season == 1:
		leaves = [Color("#5c9447", 0.0), Color("#69a252", 0.0), Color("#50853d", 0.0)]
	elif season == 2:
		leaves = [Color("#8f9d3f", 0.0), Color("#a9a548", 0.0), Color("#7b9240", 0.0)]
	# a round crown of little cubes; blossoms and apples sit between the leaves
	var cube := wide / 3.2
	var inside := func(c: Vector3i) -> bool:
		return Vector3(c.x, c.y * 1.15, c.z).length() + 0.7 * (absi(hash(c)) % 100) / 100.0 < 3.75
	for x: int in range(-4, 5):
		for y: int in range(-4, 5):
			for z: int in range(-4, 5):
				var c := Vector3i(x, y, z)
				if not inside.call(c):
					continue
				var open := false
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					open = open or not inside.call(c + d)
				if not open:
					continue
				var p := centre + Vector3(c) * cube
				var own := absi(hash(c + Vector3i(7, 3, 1)))
				var half := Vector3.ONE * cube * 0.5
				m.box(p - half, p + half, leaves[own % 3], true)
				if own % (6 if ripe else 5) == 0 and (ripe or season == 0 and grown):
					var out := Vector3(c).normalized() * cube * 0.55
					m.box(p + out - half * 0.85, p + out + half * 0.85, Color("#d03a2c", 0.0) if ripe else Color("#f8dfe6", 0.0), true)
	return m.build()


static func model(what: StringName) -> ArrayMesh:
	if what.begins_with("plot_tree"):
		var look := String(what).split("_")
		return _tree(int(look[2]), int(look[3]), look[4] == "1")
	var m := MeshBuilder.new()
	var parts := String(what).split("_")
	var fence := int(parts[1])
	var plants := int(parts[2])
	var time := int(parts[3])
	# the ground, also where it falls away
	m.box(Vector3(0.05, -0.55, 0.02), Vector3(2.95, 0.03, 1.95), HouseModels.EARTH)
	for i: int in 3:
		m.box(Vector3(1.24 + 0.05 * (i % 2), 0.03, 0.62 + i * 0.46), Vector3(1.72 + 0.05 * (i % 2), 0.055, 0.98 + i * 0.46), HouseModels.STONES[i % 3])
	# the raised bed, and the flat one with stones around it
	m.box(Vector3(0.2, 0.03, 0.18), Vector3(1.0, 0.2, 1.72), SOIL)
	for x: float in [0.16, 0.98]:
		m.box(Vector3(x, 0, 0.14), Vector3(x + 0.06, 0.25, 1.76), HouseModels.WOOD_LIGHT)
	for z: float in [0.14, 1.7]:
		m.box(Vector3(0.16, 0, z), Vector3(1.04, 0.25, z + 0.06), HouseModels.WOOD)
	m.box(Vector3(2.02, 0.03, 0.2), Vector3(2.8, 0.1, 1.72), SOIL)
	for i: int in 7:
		m.box(Vector3(1.93, 0, 0.18 + i * 0.22), Vector3(2.05, 0.1 + 0.03 * (i % 2), 0.37 + i * 0.22), HouseModels.STONES[i % 3])
	_fence(m, fence)
	if time < 6:
		_vegetables(m, plants, time)
		_flowers(m, plants, time)
	else:
		# covered with straw until spring
		for i: int in 6:
			var z := 0.24 + i * 0.24
			m.box(Vector3(0.26 + 0.05 * (i % 2), 0.2, z), Vector3(0.9 + 0.05 * (i % 2), 0.24 + 0.02 * (i % 2), z + 0.2), STRAW, true)
	return m.build()


static func _fence(m: MeshBuilder, look: int) -> void:
	var sides: Array[Array] = [[Vector3(0.07, 0, 0.0), Vector3(0, 0, 1), 1.93], [Vector3(2.93, 0, 0.0), Vector3(0, 0, 1), 1.93],
		[Vector3(0.07, 0, 1.93), Vector3(1, 0, 0), 0.98], [Vector3(1.95, 0, 1.93), Vector3(1, 0, 0), 0.98]]
	for side: Array in sides:
		_run(m, look, side[0], side[1], side[2])
	# the gate stands open, along the path
	var hinge := Vector3(1.08, 0.08, 1.86)
	var c := WHITE if look == 2 else HouseModels.WOOD_LIGHT
	for i: int in 4:
		m.box(hinge + Vector3(-0.02, 0, -0.14 - i * 0.17), hinge + Vector3(0.02, TALL - 0.06 + 0.04 * (i % 2), -0.02 - i * 0.17), c)
	for y: float in [0.1, 0.36]:
		m.box(hinge + Vector3(0.02, y, -0.66), hinge + Vector3(0.05, y + 0.06, 0.0), HouseModels._shade(c, 0.85), true)


static func _run(m: MeshBuilder, look: int, from: Vector3, way: Vector3, long: float) -> void:
	var across := Vector3(way.z, 0, way.x)
	var posts := roundi(long) + 1
	var c := WHITE if look == 2 else HouseModels.TIMBER
	for i: int in posts:
		var p := from + way * long * i / (posts - 1)
		m.box(p - Vector3(0.05, 0.55, 0.05), p + Vector3(0.05, TALL + 0.1, 0.05), c)
		m.box(p + Vector3(-0.065, TALL + 0.1, -0.065), p + Vector3(0.065, TALL + 0.14, 0.065), HouseModels._shade(c, 1.12))
	match look:
		0:
			# rails, one of them never quite straight
			for y: float in [0.2, 0.44]:
				m.beam(from + Vector3(0, y, 0), from + way * long + Vector3(0, y + (0.04 if y < 0.3 else 0.0), 0), 0.055, HouseModels.WOOD_LIGHT)
		1:
			for i: int in roundi(long):
				var part := long / roundi(long)
				GardenModels.fence(m, from + way * part * i, way * part, i % 2 == 1, TALL - 0.06)
		2:
			for y: float in [0.16, 0.4]:
				m.box(from + Vector3(0, y, 0) - across * 0.02, from + way * long + across * 0.02 + Vector3(0, y + 0.05, 0), HouseModels._shade(WHITE, 0.9), true)
			var n := roundi(long / 0.16)
			for i: int in n:
				var p := from + way * (i + 0.5) * long / n
				m.box(p - way * 0.045 - across * 0.035 + Vector3(0, 0.06, 0), p + way * 0.045 + across * 0.035 + Vector3(0, TALL - 0.03 * (i % 2), 0), WHITE)


## time: early and late spring, summer, autumn.
static func _vegetables(m: MeshBuilder, plants: int, time: int) -> void:
	var grown: float = [0.3, 0.6, 0.85, 1.0, 1.0, 0.8][time]
	for i: int in 8:
		var at := Vector3(0.4 + 0.4 * (i % 2), 0.2, 0.36 + floori(i / 2.0) * 0.4)
		if time == 5 and i % 3 == 1:
			continue  # eaten
		if grown < 0.5:
			for s: float in [-0.04, 0.04]:
				m.box(at + Vector3(s - 0.03, 0, -0.02), at + Vector3(s + 0.03, 0.07, 0.02), HouseModels.GREEN, true)
			continue
		match plants:
			0:
				var fresh := MeshBuilder.new()
				GardenModels.cabbage(fresh, Vector3.ZERO, 1.25 * grown)
				_plain(fresh)
				m.append(fresh, Transform3D(Basis(Vector3.UP, i * 0.7), at))
			1:
				# beans on a stick each
				var tall := 1.05 * grown
				m.beam(at, at + Vector3(0.02, 1.1, 0), 0.035, HouseModels.WOOD_LIGHT)
				for k: int in roundi(tall / 0.17):
					var turn := k * 2.1 + i
					var leaf := at + Vector3(cos(turn) * 0.08, 0.08 + k * 0.17, sin(turn) * 0.08)
					m.box(leaf - Vector3(0.075, 0, 0.06), leaf + Vector3(0.075, 0.09, 0.06), HouseModels.GREEN if k % 2 else HouseModels.GREEN_DARK, true)
					if time in [3, 4] and k % 3 == 1:
						m.box(leaf + Vector3(0.05, -0.14, 0.02), leaf + Vector3(0.08, 0.02, 0.05), HouseModels.PETALS[1], true)
			2:
				for s: int in 3:
					var leaf := at + Vector3(cos(s * 2.1 + i) * 0.1, 0.02, sin(s * 2.1 + i) * 0.1)
					m.box(leaf - Vector3(0.08, 0, 0.08) * grown, leaf + Vector3(0.08, 0.12, 0.08) * grown, HouseModels.GREEN if s else HouseModels.GREEN_DARK, true)
				if time >= 3 and i % 3 != 2:
					var ripe := MeshBuilder.new()
					GardenModels.pumpkin(ripe, Vector3.ZERO, 0.75 if time == 3 else 1.0)
					_plain(ripe)
					m.append(ripe, Transform3D(Basis(Vector3.UP, i * 1.1), at + Vector3(0.02, 0.02, 0.03)))


static func _flowers(m: MeshBuilder, plants: int, time: int) -> void:
	var colours := _colours(plants, time)
	var grown: float = [0.45, 0.9, 1.0, 1.1, 1.0, 0.7][time]
	for i: int in 18:
		var h := hash(Vector2i(i, plants + 40))
		var at := Vector3(2.14 + 0.24 * (i % 3) + (h & 15) / 200.0, 0.1, 0.3 + floori(i / 3.0) * 0.25 + (h >> 4 & 15) / 200.0)
		var tall := (0.2 + (h >> 8 & 15) / 80.0) * grown
		m.box(at - Vector3(0.06, 0, 0.05), at + Vector3(0.06, 0.1 * grown, 0.05), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK, true)
		m.box(at - Vector3(0.012, 0, 0.012), at + Vector3(0.012, tall, 0.012), HouseModels.GREEN_DARK)
		if time == 0 and i % 2 or time == 5 and i % 3 == 0:
			continue  # not yet, or over
		var c := colours[(i + (h >> 12)) % colours.size()]
		m.box(at + Vector3(-0.06, tall, -0.06), at + Vector3(0.06, tall + 0.07, 0.06), c, true)
		m.box(at + Vector3(-0.025, tall + 0.07, -0.025), at + Vector3(0.025, tall + 0.09, 0.025), HouseModels.PETALS[3 if c != HouseModels.PETALS[3] else 1], true)
	if plants != 1 and time in [2, 3, 4]:
		# they look over the fence, away from the house
		var tall := MeshBuilder.new()
		GardenModels.sunflowers(tall, Vector3.ZERO, Vector3(0, 0, 1), 3)
		_plain(tall)
		m.append(tall, Transform3D(Basis.from_scale(Vector3(0.8, 0.72 if time == 2 else 0.9, 0.8)), Vector3(2.42, 0.08, 0.26)))


static func _colours(plants: int, time: int) -> Array[Color]:
	if time >= 4:
		return [LILAC, RUST, HouseModels.PETALS[3]]
	match plants:
		0:
			return [HouseModels.PETALS[1], HouseModels.PETALS[0], HouseModels.PETALS[2]]
		1:
			return [BLUE, HouseModels.PETALS[4], HouseModels.PETALS[2]]
	return [HouseModels.PETALS[3], HouseModels.PETALS[1], HouseModels.PETALS[4]]


## Without the marks of the garden shader.
static func _plain(m: MeshBuilder) -> void:
	for i: int in m.colors.size():
		m.colors[i].a = 0.0
