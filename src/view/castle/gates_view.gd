class_name GatesView
extends Node3D
## What moves in the gates of the castle: the portcullis on its chains, the oak leaves, the drum above, the drawbridge, the
## chain of a water gate and the doors of posterns. Open by day; shut at night or when the governor turned the windlass, but
## whoever comes is let through. Only to look at: the simulation counts every gate as a way.

const FAR := 170.0
const POSTERN := 2.35
## Seconds the portcullis takes, how near somebody is waited for (m), and how long it stays open behind them (s).
const SLOW := 3.0
const COMES := 8.0
const STAYS := 4.0
const SHIP_COMES := 45.0
const LINK := 0.24
const SEA_LINK := 0.62
## Height of the sea chain over the water at the towers, and how deep it hangs open and shut (m).
const HOOK := 2.6
const SAG := Vector2(7.5, 1.3)
const LIFTED := 1.36
const IVY: Array[Color] = [Color("#4f7a35"), Color("#5f8c3e"), Color("#436a2f")]

class Gate:
	var key := 0
	var root: Node3D
	var tower: CastleTower
	var at := Vector2.ZERO
	## 1 = open.
	var open := 1.0
	var shown := -1.0
	var wanted := 1.0
	var wait := 0.0
	var grate: Node3D
	var leaves: Array[Node3D] = []
	var drum: Node3D
	var deck: Node3D
	var chains: Array[MultiMeshInstance3D] = []


## Set by the game.
var people: CitizensView
var ears: SoundView
var _sim: Simulation
var _region: RegionView
## By the number of the gate, posterns by their cell as a negative number.
var _gates: Dictionary[int, Gate] = {}
var _look := 0.0
var _links: Dictionary[float, ArrayMesh] = {}


func setup(sim: Simulation, region: RegionView) -> void:
	_sim = sim
	_region = region


func rebuild() -> void:
	var now: Dictionary[int, int] = {}
	var towers := _sim.walls.towers
	for t: CastleTower in towers.list.values():
		if t.is_gate() or t.shape == CastleTower.Shape.CHAIN:
			now[t.id] = hash([t.at, t.shape, t.turn, t.floor_cm, t.sill, t.bridge])
	for p: CastleTowers.Postern in towers.posterns:
		now[-1 - p.cell] = hash([p.out, p.cells.size()])
	for id: int in _gates.keys():
		if not now.has(id) or _gates[id].key != now[id]:
			_gates[id].root.free()
			_gates.erase(id)
	for id: int in now:
		if not _gates.has(id):
			var g := Gate.new()
			g.key = now[id]
			g.root = Node3D.new()
			add_child(g.root)
			_gates[id] = g
			if id < 0:
				for p: CastleTowers.Postern in towers.posterns:
					if p.cell == -1 - id:
						_make_postern(g, p)
			else:
				g.tower = towers.list[id]
				_make(g)
			g.open = _by_clock(g)
			_show(g)
		elif id > 0:
			_gates[id].tower = towers.list[id]


func _process(delta: float) -> void:
	if _sim == null or _gates.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_look -= delta
	var look := _look <= 0.0
	if look:
		_look = 0.25
	var fast := float(people._clock.speed()) if people and people._clock else 1.0
	if people and people._clock and people._clock.paused and people.walker == Vector3.INF:
		fast = 0.0
	for g: Gate in _gates.values():
		if g.root.position.distance_squared_to(camera.global_position) > FAR * FAR * 1.5:
			g.open = _by_clock(g)
			g.wanted = g.open
			g.root.visible = false
			continue
		g.root.visible = true
		g.wait -= delta * fast
		if look:
			var wanted := _by_clock(g)
			if wanted < 1.0:
				if _comes(g, COMES * (1.0 if fast <= 1.0 else 1.6)):
					g.wait = STAYS
				if g.wait > 0.0:
					wanted = 1.0
			if wanted != g.wanted:
				g.wanted = wanted
				_hear(g)
		if g.open != g.wanted:
			g.open = move_toward(g.open, g.wanted, delta * fast / (SLOW if g.tower else 0.9))
		if g.open != g.shown:
			_show(g)


func _hear(g: Gate) -> void:
	if ears == null:
		return
	ears.play(&"gate_door" if g.tower == null else &"portcullis", g.root.position + Vector3(0, 2, 0), maxf(ears.work_volume(), 0.25))


## 1 by day, 0 at night or when the governor wants it shut.
func _by_clock(g: Gate) -> float:
	return 0.0 if PortLifeView.night_of(_sim) > 0.75 or g.tower and g.tower.shut else 1.0


func _comes(g: Gate, far: float) -> bool:
	if g.tower and g.tower.shape == CastleTower.Shape.CHAIN:
		var time := _sim.tick + 0.0
		if _sim.harbour.ship and _flat(_sim.harbour.ship.pose(time)).distance_to(g.at) < SHIP_COMES:
			return true
		for boat: Boat in _sim.fleet.boats.values():
			if boat.phase != Boat.Phase.MOORED and boat.phase != Boat.Phase.AWAY and _flat(boat.pose(time)).distance_to(g.at) < SHIP_COMES:
				return true
		return false
	return people != null and people.someone_near(g.at, far)


static func _flat(pose: Vector3) -> Vector2:
	return Vector2(pose.x, pose.y)


# --- moving ------------------------------------------------------------------------------------------------

func _show(g: Gate) -> void:
	g.shown = g.open
	if g.tower == null:
		g.leaves[0].rotation.y = -smoothstep(0.0, 1.0, g.open) * 1.75
		return
	if g.tower.shape == CastleTower.Shape.CHAIN:
		var sag := lerpf(SAG.y, SAG.x, smoothstep(0.0, 1.0, g.open))
		_hang(g.chains[0], Vector3(-CastleTower.STRAIT + 0.1, HOOK, 0), Vector3(CastleTower.STRAIT - 0.1, HOOK, 0), sag, SEA_LINK)
		return
	# first the leaves come to, then the portcullis falls; the other way round when it opens
	var up := smoothstep(0.0, 0.75, g.open)
	var wide := smoothstep(0.45, 1.0, g.open)
	g.grate.position.y = up * (CastleTower.ARCH - 0.42)
	for i: int in 2:
		g.leaves[i].rotation.y = (-1.0 if i else 1.0) * wide * 1.52
	g.drum.rotation.x = up * 11.0
	var deep := g.tower.deep_m()
	var beam := (g.tower.floor_cm + CastleTower.STOREY) / 100.0 - 0.75 - g.root.position.y
	var head := g.grate.position.y + 3.6
	for i: int in 2:
		var x := 1.1 if i else -1.1
		_hang(g.chains[i], Vector3(x, head, deep - TowerModels.GROOVE), Vector3(x, maxf(beam, head), deep - TowerModels.GROOVE), 0.0, LINK)
	if g.deck:
		var turn := (1.0 - smoothstep(0.1, 1.0, g.open)) * LIFTED
		g.deck.rotation.x = -turn
		for i: int in 2:
			var x := 1.5 if i else -1.5
			var hole := Vector3(x, 4.28, deep)
			var ring := g.deck.transform * Vector3(x, 0.1, CastleTower.BRIDGE - 0.35)
			_hang(g.chains[2 + i], hole, ring, 0.25 * (1.0 - turn / LIFTED), LINK)


## Links in a row from a to b, hanging a little.
func _hang(chain: MultiMeshInstance3D, a: Vector3, b: Vector3, sag: float, link: float) -> void:
	var n := maxi(8, ceili(a.distance_to(b)))
	var points := PackedVector3Array()
	for i: int in n * 4 + 1:
		var u := i / (n * 4.0)
		points.append(a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0))
	var k := 0
	var left := 0.0
	var mm := chain.multimesh
	for i: int in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var far := p.distance_to(q)
		while left <= far and far > 0.0001:
			if k < mm.instance_count:
				var way := (q - p) / far
				var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.BACK).normalized()
				if k % 2:
					side = side.cross(way).normalized()
				mm.set_instance_transform(k, Transform3D(Basis(side, way, side.cross(way)), p + way * left))
			k += 1
			left += link
		left -= far
	mm.visible_instance_count = mini(k, mm.instance_count)


# --- making ------------------------------------------------------------------------------------------------

func _node(m: MeshBuilder, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	for i: int in m.colors.size():
		if m.colors[i].a > 0.5:
			m.colors[i].a = 0.0
	var node := MeshInstance3D.new()
	node.mesh = m.build()
	node.material_override = _region.lit_material if _region else null
	node.position = at
	parent.add_child(node)
	return node


func _chain(g: Gate, most: int, link: float) -> void:
	if not _links.has(link):
		var m := MeshBuilder.new()
		var r := link * 0.2
		var w := link * 0.11
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * r - w, -link * 0.6, -w), Vector3(s * r + w, link * 0.6, w), TowerModels.IRON)
			m.box(Vector3(-r - w, s * link * 0.6 - w, -w), Vector3(r + w, s * link * 0.6 + w, w), TowerModels.IRON.lightened(0.07), true)
		for i: int in m.colors.size():
			m.colors[i].a = 0.0
		_links[link] = m.build()
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = _links[link]
	node.multimesh.instance_count = most
	node.material_override = _region.lit_material if _region else null
	g.root.add_child(node)
	g.chains.append(node)


func _make(g: Gate) -> void:
	var t := g.tower
	g.at = t.middle()
	var f := t.front()
	g.root.basis = Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y))
	if t.shape == CastleTower.Shape.CHAIN:
		g.root.position = Vector3(g.at.x, _sim.region.water_level_m(), g.at.y)
		_chain(g, 48, SEA_LINK)
		var rings := MeshBuilder.new()
		for s: float in [-1.0, 1.0]:
			var x := s * (CastleTower.STRAIT - 0.02)
			rings.box(Vector3(minf(x, x + s * 0.25), HOOK - 0.4, -0.4), Vector3(maxf(x, x + s * 0.25), HOOK + 0.4, 0.4), WallsView.COPING)
			rings.box(Vector3(x - 0.12, HOOK - 0.2, -0.2), Vector3(x + 0.12, HOOK + 0.2, 0.2), TowerModels.IRON)
		_node(rings, g.root)
		return
	g.root.position = Vector3(g.at.x, t.sill / 100.0, g.at.y)
	var deep := t.deep_m()
	g.grate = _node(grate(), g.root, Vector3(0, 0, deep - TowerModels.GROOVE))
	for s: int in [-1, 1]:
		g.leaves.append(_node(_leaf(s), g.root, Vector3(s * (CastleTower.WAY - 0.04), 0.04, deep - TowerModels.LEAVES)))
	var drum := MeshBuilder.new()
	for k: int in 4:
		var a := k * PI / 4.0
		drum.append(_bar_of(Vector3(-0.95, -0.2, -0.08), Vector3(0.95, 0.2, 0.08), TowerModels.WOOD[k % 3]), Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO))
	for k: int in 12:
		drum.box(Vector3(-0.6 + k * 0.1, -0.235, -0.235), Vector3(-0.54 + k * 0.1, 0.235, 0.235), TowerModels.IRON)
	for s: float in [-1.0, 1.0]:
		for k: int in 2:
			drum.append(_bar_of(Vector3(s * 1.34 - 0.05, -0.62, -0.05), Vector3(s * 1.34 + 0.05, 0.62, 0.05), TowerModels.TIMBER), Transform3D(Basis(Vector3.RIGHT, k * PI / 2.0), Vector3.ZERO))
		drum.box(Vector3(minf(s * 0.95, s * 1.42), -0.06, -0.06), Vector3(maxf(s * 0.95, s * 1.42), 0.06, 0.06), TowerModels.IRON)
	g.drum = _node(drum, g.root, Vector3(0, (t.floor_cm - t.sill) / 100.0 + 0.92, deep - TowerModels.DRUM))
	_chain(g, 60, LINK)
	_chain(g, 60, LINK)
	if t.bridge:
		g.deck = _node(_deck(), g.root, Vector3(0, 0.02, deep + 0.12))
		_chain(g, 40, LINK)
		_chain(g, 40, LINK)


static func _bar_of(lo: Vector3, hi: Vector3, c: Color) -> MeshBuilder:
	var m := MeshBuilder.new()
	m.box(lo, hi, c, true)
	return m


## Bars of oak with iron at their feet.
static func grate() -> MeshBuilder:
	var m := MeshBuilder.new()
	for i: int in 8:
		var x := lerpf(-1.68, 1.68, i / 7.0)
		m.box(Vector3(x - 0.07, 0.3, -0.06), Vector3(x + 0.07, 3.6, 0.06), TowerModels.WOOD[i % 3].darkened(0.15))
		m.box(Vector3(x - 0.085, 0.24, -0.075), Vector3(x + 0.085, 0.4, 0.075), TowerModels.IRON, true)
		for d: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var side := Vector3(d.y, 0, d.x) * 0.07
			var out := Vector3(d.x, 0, d.y) * 0.07
			m.quad(Vector3(x, 0.24, 0) + out - side, Vector3(x, 0.24, 0) + out + side, Vector3(x, 0.02, 0), Vector3(x, 0.02, 0), Vector3(d.x, -0.3, d.y).normalized(), TowerModels.IRON.lightened(0.05))
	for k: int in 6:
		var y := 0.55 + k * 0.56
		m.box(Vector3(-1.8, y, -0.085), Vector3(1.8, y + 0.13, 0.085), TowerModels.WOOD[(k + 1) % 3].darkened(0.1), true)
		for i: int in 8:
			var x := lerpf(-1.68, 1.68, i / 7.0)
			m.box(Vector3(x - 0.03, y + 0.035, -0.1), Vector3(x + 0.03, y + 0.095, 0.1), TowerModels.IRON, true)
	return m


## One half of the gate, its hinge at the origin; side: on which side of the way it hangs.
static func _leaf(side: int) -> MeshBuilder:
	var m := MeshBuilder.new()
	const N := 6
	var wide := CastleTower.WAY - 0.05
	for k: int in N:
		var a := wide * k / N
		var b := wide * (k + 1) / N - 0.012
		# as high as the arch over its outer edge
		var x := CastleTower.WAY - 0.02 - a
		var high := TowerModels.SPRING - 0.08 + sqrt(maxf(CastleTower.WAY * CastleTower.WAY - x * x, 0.0))
		var lo := minf(-side * a, -side * b)
		m.box(Vector3(lo, 0, -0.07), Vector3(lo + b - a, maxf(high, TowerModels.SPRING - 0.1), 0.07), TowerModels.PLANKS[k % 3], true)
	for y: float in [0.35, 1.45]:
		var x0 := minf(0.0, -side * wide * 0.86)
		m.box(Vector3(x0, y, -0.095), Vector3(x0 + wide * 0.86, y + 0.12, 0.095), TowerModels.IRON, true)
	var ring := -side * (wide - 0.25)
	m.box(Vector3(ring - 0.08, 0.95, -0.11), Vector3(ring + 0.08, 1.13, 0.11), TowerModels.IRON, true)
	# the bar on the inside
	m.box(Vector3(minf(0.0, -side * wide), 0.72, -0.17), Vector3(maxf(0.0, -side * wide), 0.86, -0.07), TowerModels.TIMBER, true)
	return m


static func _deck() -> MeshBuilder:
	var m := MeshBuilder.new()
	var long := float(CastleTower.BRIDGE)
	for k: int in 14:
		var z := long * k / 14.0
		m.box(Vector3(-1.72, 0.0, z), Vector3(1.72, 0.09, z + long / 14.0 - 0.02), TowerModels.WOOD[(k * 5) % 3], true)
	for x: float in [-1.5, 0.0, 1.5]:
		m.box(Vector3(x - 0.1, -0.16, 0.0), Vector3(x + 0.1, 0.0, long - 0.05), TowerModels.TIMBER, true)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 1.66 - 0.06, 0.09, 0.05), Vector3(s * 1.66 + 0.06, 0.17, long - 0.05), TowerModels.TIMBER)
		m.box(Vector3(s * 1.5 - 0.1, 0.02, long - 0.45), Vector3(s * 1.5 + 0.1, 0.2, long - 0.25), TowerModels.IRON)
	for z: float in [0.12, long - 0.16]:
		m.box(Vector3(-1.74, -0.02, z - 0.06), Vector3(1.74, 0.105, z + 0.06), TowerModels.IRON, true)
	return m


## A small oak door in a frame of light stones, ivy over it, a lantern and a mat.
func _make_postern(g: Gate, p: CastleTowers.Postern) -> void:
	var size := _sim.region.size
	g.at = Walk.centre(p.cell, size)
	var ground := INF
	for cell: int in p.cells:
		ground = minf(ground, _sim.region.height_m(cell % size, floori(float(cell) / size))) if ground == INF else maxf(ground, _sim.region.height_m(cell % size, floori(float(cell) / size)))
	var face := g.at + Vector2(p.out) * 0.5
	g.root.basis = Basis(Vector3(p.out.y, 0, -p.out.x), Vector3.UP, Vector3(p.out.x, 0, p.out.y))
	g.root.position = Vector3(face.x, ground, face.y)
	var m := MeshBuilder.new()
	for z: float in [0.0, -float(p.cells.size())]:
		var s := 1.0 if z == 0.0 else -1.0
		for x: float in [-1.0, 1.0]:
			for k: int in 5:
				var w := 0.3 if k % 2 else 0.22
				m.box(Vector3(minf(x * 0.47, x * (0.47 + w)), k * 0.45 - 0.2 * int(k == 0), minf(z - 0.02 * s, z + 0.16 * s)), Vector3(maxf(x * 0.47, x * (0.47 + w)), (k + 1) * 0.45, maxf(z - 0.02 * s, z + 0.16 * s)), WallsView.COPING.darkened(0.03 * (k % 3)))
		for k: int in 7:
			var a := TowerModels._bow(k, 7, 0.5)
			var b := TowerModels._bow(k + 1, 7, 0.5)
			TowerModels._wedge(m, a * Vector2(1, 0.5), b * Vector2(1, 0.5), a * Vector2(1.62, 1.1), b * Vector2(1.62, 1.1), 2.1, z, z + 0.16 * s, WallsView.COPING if k % 2 else WallsView.COPING.darkened(0.07))
		m.box(Vector3(-0.6, -0.25, minf(z, z + 0.55 * s)), Vector3(0.6, 0.05, maxf(z, z + 0.55 * s)), WallsView.COPING.darkened(0.06))
	m.box(Vector3(-0.38, 0.05, 0.1), Vector3(0.38, 0.08, 0.5), Color("#b98a4b"))
	TowerModels.lantern(m, Vector3(1.05, 1.95, 0.0), 1.0)
	for i: int in 46:
		var h := RegionGenerator.hash01(431, p.cell, i)
		var k := RegionGenerator.hash01(432, p.cell, i)
		# thick at the left of the door, thin over it
		var x := -0.85 - 0.75 * h * (1.0 - k * 0.5) if i < 30 else lerpf(-0.9, 0.9, h)
		var y := 3.3 * k if i < 30 else 2.72 + 0.5 * k * (1.2 - absf(x) * 0.6)
		var r := 0.1 + 0.1 * RegionGenerator.hash01(433, p.cell, i)
		m.box(Vector3(x - r, y - r, -0.05), Vector3(x + r, y + r, 0.08 + r * 0.7), IVY[i % 3], true)
	_node(m, g.root)
	var leaf := MeshBuilder.new()
	for k: int in 4:
		leaf.box(Vector3(k * 0.23, 0.0, -0.05), Vector3(k * 0.23 + 0.22, 2.28 if k in [1, 2] else 2.2, 0.05), TowerModels.PLANKS[k % 3], true)
	for y: float in [0.4, 1.6]:
		leaf.box(Vector3(0, y, -0.065), Vector3(0.75, y + 0.09, 0.065), TowerModels.IRON, true)
	leaf.box(Vector3(0.74, 0.98, -0.1), Vector3(0.84, 1.1, 0.1), TowerModels.GOLD, true)
	g.leaves.append(_node(leaf, g.root, Vector3(-0.46, 0.04, 0.03)))
