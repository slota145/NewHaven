class_name FisherModels
extends RefCounted
## The wooden deck on piles that makes the fishers' hut an L: two racks with fish drying in the wind, oars, a lifebuoy
## (assets/concepts/port/decorations_v01.jpg, 5 and 9). Same local space as BuildingModels: 0 is the middle of the old hut.
## The fish, and what people do with them, come from FishWork.

const HUT := &"fisher_hut"
const PLOT := Rect2(2.95, 0.05, 3.0, 3.9)
const PILES_X: Array[float] = [3.08, 4.45, 5.82]
const PILES_Z: Array[float] = [0.18, 2.0, 3.82]
## Tops of the outer posts of the railing.
const RAIL := 0.95
## The landing stage: how high above the water, its boards, its mooring posts and where the steps end.
const STAGE := 0.3
const STAGE_PLOT := Rect2(5.98, 0.05, 0.94, 3.9)
const POSTS: Array[Vector2] = [Vector2(6.86, 0.14), Vector2(6.86, 2.0), Vector2(6.86, 3.86)]
const POST := 0.5
const LANTERN := Vector2(6.84, 0.16)
const STAIRS_END := 6.4
const BUOY := Vector3(5.88, 0.72, 2.9)


static func ground(m: MeshBuilder, b: Building, detail: bool, boards := true, rails := true) -> void:
	var y := BuildingModels.FLOOR_Y
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var stage := not b.stage.is_empty()
	if b.pier:
		# down to the bottom of the water
		drop = minf(drop, -b.over_water * RegionMap.HEIGHT_STEP - 3.0)
	if stage:
		_stage(m, b, detail, boards)
	if detail and boards and rails:
		_rails(m, stage, stage_y(b))
	for x: float in PILES_X:
		for z: float in PILES_Z:
			m.box(Vector3(x - 0.1, drop, z - 0.1), Vector3(x + 0.1, y - 0.06, z + 0.1), WorkshopModels.TIMBER)
	if not boards:
		return
	if not detail:
		m.box(Vector3(PLOT.position.x, y - 0.2, PLOT.position.y), Vector3(PLOT.end.x, y, PLOT.end.y), WorkshopModels.LIGHT)
		return
	for z: float in PILES_Z:
		m.box(Vector3(PLOT.position.x, y - 0.24, z - 0.08), Vector3(PLOT.end.x, y - 0.07, z + 0.08), WorkshopModels.WOOD)
	var rng := HouseModels._dice(9, 21)
	var n := 14
	for i: int in n:
		var z0 := lerpf(PLOT.position.y, PLOT.end.y, float(i) / n)
		var z1 := lerpf(PLOT.position.y, PLOT.end.y, (i + 1.0) / n)
		var out := rng.randf_range(-0.05, 0.04)
		m.box(Vector3(PLOT.position.x, y - 0.07, z0 + 0.012), Vector3(PLOT.end.x + out, y, z1 - 0.012), WorkshopModels._tint(WorkshopModels.LIGHT, rng.randf_range(0.88, 1.12)), true)


## The racks and what stands around them.
static func base(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for x: float in FishWork.POLES:
		for z: float in [0.36, 3.04]:
			m.box(Vector3(x - 0.06, y, z - 0.06), Vector3(x + 0.06, FishWork.HIGH + 0.14, z + 0.06), WorkshopModels.WOOD)
			if detail:
				var out := -1.0 if x < 4.45 else 1.0
				m.beam(Vector3(x + out * 0.42, y, z), Vector3(x, 1.35, z), 0.07, WorkshopModels.LIGHT)
		for h: float in [FishWork.LOW, FishWork.HIGH]:
			m.beam(Vector3(x, h, 0.2), Vector3(x, h, 3.2), 0.07, WorkshopModels.PALE)
	m.beam(Vector3(FishWork.POLES[0] - 0.12, FishWork.HIGH + 0.1, 0.36), Vector3(FishWork.POLES[1] + 0.12, FishWork.HIGH + 0.1, 0.36), 0.09, WorkshopModels.WOOD)
	if not detail:
		return
	# oars against the crossbeam, a lifebuoy
	for i: int in 3:
		var foot := Vector3(3.95 + i * 0.32, y, 0.62)
		var top := foot + Vector3(0.06, 1.95 + 0.06 * (i % 2), -0.24)
		m.beam(foot, top, 0.05, WorkshopModels.PALE)
		var blade := foot.lerp(top, 0.86)
		m.box(blade + Vector3(-0.08, -0.26, -0.02), blade + Vector3(0.08, 0.3, 0.03), WorkshopModels.LIGHT if i % 2 else PortMeshes.BLUE, true)
	for i: int in 8:
		var a := i * PI / 4.0
		var c := a + PI / 4.0
		m.beam(BUOY + Vector3(0, sin(a), cos(a)) * 0.24, BUOY + Vector3(0, sin(c), cos(c)) * 0.24, 0.12, PortMeshes.RED if i % 2 else PortMeshes.WHITE)


## The railing: posts and a rope that sags, open where steps lead down to the stage. A lobster pot.
static func _rails(m: MeshBuilder, stage: bool, low: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var posts: Array[Vector3] = [Vector3(3.08, y, 0.18), Vector3(4.45, y, 0.18), Vector3(5.82, y, 0.18), Vector3(5.82, y, 2.0)]
	if stage:
		posts.append(Vector3(5.82, y, 3.08))  # beside the steps
	posts.append_array([Vector3(5.82, y, 3.86), Vector3(4.6, y, 3.82)] as Array[Vector3])
	for i: int in posts.size():
		var p := posts[i]
		m.box(p + Vector3(-0.09, -0.06, -0.09), p + Vector3(0.09, RAIL - y, 0.09), WorkshopModels.TIMBER)
		m.box(p + Vector3(-0.11, RAIL - y - 0.06, -0.11), p + Vector3(0.11, RAIL - y, 0.11), WorkshopModels.PALE)
		if i and not (stage and i == 5):
			for h: float in [0.36, 0.6]:
				var a := posts[i - 1] + Vector3(0, h, 0)
				var c := p + Vector3(0, h, 0)
				var mid := (a + c) * 0.5 - Vector3(0, 0.09, 0)
				m.beam(a, mid, 0.04, HouseModels.ROPE)
				m.beam(mid, c, 0.04, HouseModels.ROPE)
	PortMeshes._pot(m, Vector3(6.36, low, 0.36) if stage else Vector3(5.4, y, 3.5))


## The top of the landing stage, counted from the ground of the hut.
static func stage_y(b: Building) -> float:
	return STAGE - b.over_water * RegionMap.HEIGHT_STEP


## The low stage at the water where the boats are moored, and the steps down to it.
static func _stage(m: MeshBuilder, b: Building, detail: bool, boards: bool) -> void:
	var y := stage_y(b)
	for post: Vector2 in POSTS:
		m.box(Vector3(post.x - 0.09, y - 3.0, post.y - 0.09), Vector3(post.x + 0.09, y + POST, post.y + 0.09), WorkshopModels.TIMBER)
		m.box(Vector3(post.x - 0.11, y + POST, post.y - 0.11), Vector3(post.x + 0.11, y + POST + 0.06, post.y + 0.11), WorkshopModels.PALE)
		if detail:
			for k: int in 3:
				m.box(Vector3(post.x - 0.12, y + 0.24 + k * 0.06, post.y - 0.12), Vector3(post.x + 0.12, y + 0.285 + k * 0.06, post.y + 0.12), HouseModels.ROPE, true)
	if not boards:
		return
	if not detail:
		m.box(Vector3(STAGE_PLOT.position.x, y - 0.16, STAGE_PLOT.position.y), Vector3(STAGE_PLOT.end.x, y, STAGE_PLOT.end.y), WorkshopModels.LIGHT)
	else:
		for x: float in [6.12, 6.78]:
			m.box(Vector3(x - 0.07, y - 0.22, 0.05), Vector3(x + 0.07, y - 0.07, 3.95), WorkshopModels.WOOD)
		var rng := HouseModels._dice(7, 23)
		var n := 15
		for i: int in n:
			var z0 := lerpf(STAGE_PLOT.position.y, STAGE_PLOT.end.y, float(i) / n)
			var z1 := lerpf(STAGE_PLOT.position.y, STAGE_PLOT.end.y, (i + 1.0) / n)
			m.box(Vector3(STAGE_PLOT.position.x, y - 0.07, z0 + 0.012), Vector3(STAGE_PLOT.end.x + rng.randf_range(-0.05, 0.03), y, z1 - 0.012), WorkshopModels._tint(WorkshopModels.LIGHT, rng.randf_range(0.82, 1.08)), true)
	# steep steps between two strings
	var drop := BuildingModels.FLOOR_Y - y
	var steps := maxi(ceili(drop / 0.24), 2)
	for i: int in range(1, steps):
		var top := BuildingModels.FLOOR_Y - drop * i / steps
		var x := lerpf(5.95, STAIRS_END, (i - 1.0) / maxf(steps - 1, 1))
		m.box(Vector3(x, top - 0.06, 3.22), Vector3(x + 0.2, top, 3.8), WorkshopModels.PALE, true)
	if steps > 2:
		for z: float in [3.2, 3.82]:
			m.beam(Vector3(5.95, BuildingModels.FLOOR_Y - 0.1, z), Vector3(STAIRS_END + 0.12, y, z), 0.09, WorkshopModels.WOOD)


static func site(m: MeshBuilder, b: Building, progress: float) -> void:
	ground(m, b, true, progress >= 0.35, progress >= 0.7)
	if progress >= 0.7:
		base(m, true)


## The foot of the lantern at the end of the landing stage; its arm reaches over the boards.
static func lantern(b: Building) -> Transform3D:
	return BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(LANTERN.x, stage_y(b), LANTERN.y)))


## Where gulls like to sit: the posts of the railing at the corners, and the end of a rack.
static func perches(b: Building) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for at: Vector3 in [Vector3(5.82, RAIL, 0.18), Vector3(5.82, RAIL, 3.82), Vector3(4.6, RAIL, 3.82), Vector3(FishWork.POLES[0], FishWork.HIGH + 0.14, 3.04)]:
		out.append(BuildingModels.within(b, Transform3D(Basis.IDENTITY, at)).origin)
	if not b.stage.is_empty():
		out.append(lantern(b) * Vector3(0, PortMeshes.LANTERN_HEIGHT + 0.28, 0))
	return out


## In front of a hut with its deck: a net on its trestles, two tables for gutting, barrels, an anchor. No fish lies
## about here but what somebody has brought (FishWork).
static func yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	var rack := MeshBuilder.new()
	PortMeshes._nets(rack, false)
	m.append(rack, Transform3D(Basis(Vector3.UP, PI), Vector3(-1.3, y, 2.65)))
	WorkshopModels._bench(m, Vector3(0.8, y, 0.7), Vector3(2.75, FishWork.TABLE, 1.42))
	WorkshopModels._bench(m, Vector3(0.95, y, 3.24), Vector3(2.8, FishWork.TABLE, 3.92))
	for at: Vector2 in [Vector2(1.72, 1.3), Vector2(1.95, 3.36)]:
		m.box(Vector3(at.x - 0.13, FishWork.TABLE, at.y - 0.02), Vector3(at.x + 0.06, FishWork.TABLE + 0.015, at.y + 0.03), WorkshopModels.STEEL)
		m.box(Vector3(at.x + 0.06, FishWork.TABLE, at.y - 0.02), Vector3(at.x + 0.17, FishWork.TABLE + 0.03, at.y + 0.025), WorkshopModels.WOOD)
	WorkshopModels._barrel(m, Vector3(-2.6, y, 1.0), 0.28, 0.78)
	WorkshopModels._barrel(m, Vector3(-2.02, y, 0.95), 0.25, 0.7)
	PortMeshes._bucket(m, Vector3(2.62, y, 2.3))
	m.beam(Vector3(0.3, y + 0.05, 0.75), Vector3(0.3, y + 0.05, 1.6), 0.08, WorkshopModels.IRON)
	m.beam(Vector3(0.02, y + 0.05, 1.45), Vector3(0.3, y + 0.05, 1.65), 0.08, WorkshopModels.IRON)
	m.beam(Vector3(0.58, y + 0.05, 1.45), Vector3(0.3, y + 0.05, 1.65), 0.08, WorkshopModels.IRON)
	m.beam(Vector3(0.1, y + 0.05, 0.85), Vector3(0.5, y + 0.05, 0.85), 0.07, WorkshopModels.WOOD)
