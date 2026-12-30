class_name NetsView
extends Node3D
## The nets of cutters: a ring of cork floats that grows behind the boat and is wound in, the net full of fish that
## hangs over the hold and is emptied into it, fish jumping, and the catch in the hold. FleetView tells it what to draw.

## From one float to the next (m).
const GAP := 1.05
const CORK := Color("#c8854a", 0.0)
const NET := PortMeshes.NET
## Where the net hangs: over the hold; its rope goes up to the mast.
const OVER_HOLD := Vector3(0, 1.75, -0.85)
const BLOCK := Vector3(0, 6.3, 1.05)

var _parts: Dictionary[StringName, MultiMesh] = {}
var _counts: Dictionary[StringName, int] = {}
var _size := 0.0
var _water := 0.0


func setup(material: Material, size: float, water_y: float) -> void:
	_size = size
	_water = water_y
	for what: StringName in [&"cork", &"rope", &"bag", &"load", &"fish", &"drop", &"folded", &"veil"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(what)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = material
		node.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(size + 200, 60, size + 300))
		add_child(node)
		_parts[what] = mm


static func _mesh(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	match what:
		&"cork":
			m.box(Vector3(-0.13, -0.1, -0.1), Vector3(0.13, 0.1, 0.1), CORK, true)
			m.box(Vector3(-0.05, -0.105, -0.105), Vector3(0.05, 0.105, 0.105), CORK.darkened(0.25), true)
		&"rope":
			# one metre along +z
			m.box(Vector3(-0.022, -0.022, 0), Vector3(0.022, 0.022, 1), PortMeshes.ROPE, true)
		&"veil":
			# the net under the floats, one metre along +z
			for i: int in 4:
				m.box(Vector3(-0.012, -0.5, i * 0.25), Vector3(0.012, 0, i * 0.25 + 0.03), NET, true)
			for i: int in 3:
				m.box(Vector3(-0.012, -0.17 * (i + 1), 0), Vector3(0.012, -0.17 * (i + 1) + 0.03, 1), NET, true)
		&"bag":
			# hangs from the origin; round, of meshes
			for ring: Array in [[-0.35, 0.16], [-0.6, 0.36], [-0.85, 0.46], [-1.1, 0.42], [-1.3, 0.24]]:
				var y: float = ring[0]
				var r: float = ring[1]
				for i: int in 8:
					m.beam(Vector3(cos(i * TAU / 8) * r, y, sin(i * TAU / 8) * r), Vector3(cos((i + 1) * TAU / 8) * r, y, sin((i + 1) * TAU / 8) * r), 0.03, NET)
			for i: int in 8:
				var from := Vector3.ZERO
				for ring: Array in [[-0.35, 0.16], [-0.6, 0.36], [-0.85, 0.46], [-1.1, 0.42], [-1.3, 0.24]]:
					var to := Vector3(cos(i * TAU / 8) * ring[1], ring[0], sin(i * TAU / 8) * ring[1])
					m.beam(from, to, 0.03, NET)
					from = to
			m.box(Vector3(-0.07, -0.1, -0.07), Vector3(0.07, 0.08, 0.07), PortMeshes.IRON, true)
		&"load":
			# the fish in it; its middle is the origin
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i: int in 60:
				var way := Vector3(rng.randfn(), rng.randfn() * 0.85, rng.randfn()).normalized() * Vector3(0.36, 0.42, 0.36)
				_fish(m, way, rng.randf() * PI, rng)
			m.box(Vector3(-0.25, -0.3, -0.25), Vector3(0.25, 0.3, 0.25), PortMeshes.FISH.darkened(0.2), true)
		&"fish":
			return PortMeshes.fish_lying(false)
		&"drop":
			m.box(Vector3.ONE * -0.06, Vector3.ONE * 0.06, Color("#e6f6f4", 0.0), true)
		&"folded":
			for i: int in 4:
				var c := NET if i % 2 else NET.darkened(0.12)
				m.box(Vector3(-0.42 + i * 0.02, i * 0.09, -0.5 + i * 0.03), Vector3(0.42 - i * 0.03, i * 0.09 + 0.08, 0.5 - i * 0.02), c)
			for i: int in 6:
				var at := Vector3([-0.38, 0.36, -0.1, 0.2, 0.0, 0.38][i], 0.36 if i in [2, 3, 4] else 0.2, [-0.3, -0.35, 0.2, -0.1, -0.4, 0.3][i])
				m.box(at - Vector3(0.09, 0.05, 0.07), at + Vector3(0.09, 0.09, 0.07), CORK)
	return m.build()


static func _fish(m: MeshBuilder, at: Vector3, turn: float, rng: RandomNumberGenerator) -> void:
	var c := PortMeshes.FISH.lightened(rng.randf() * 0.35).darkened(rng.randf() * 0.15)
	if rng.randf() < 0.15:
		c = PortMeshes.FISH_RED
	var along := Vector3(cos(turn), rng.randf_range(-0.5, 0.5), sin(turn)).normalized()
	m.beam(at - along * 0.13, at + along * 0.1, 0.08, c)
	m.beam(at + along * 0.1, at + along * 0.17, 0.05, c.darkened(0.2))


## A heap of fish in the hold; `part` 0..1 of what it takes.
static func heap(part: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var r := CutterMesh.HOLD
	var top := lerpf(0.42, CutterMesh.DECK + 0.05, part)
	m.box(Vector3(r.position.x, 0.34, r.position.y), Vector3(r.end.x, top - 0.05, r.end.y), PortMeshes.FISH.darkened(0.25))
	for i: int in 46:
		var x := rng.randf_range(r.position.x + 0.14, r.end.x - 0.14)
		var z := rng.randf_range(r.position.y + 0.14, r.end.y - 0.14)
		var middle := 1.0 - Vector2(x, z - r.get_center().y).length() / 0.75
		_fish(m, Vector3(x, top + 0.16 * maxf(middle, 0.0) * part, z), rng.randf() * PI, rng)
	return m.build()


func begin() -> void:
	_counts.clear()


func end() -> void:
	for what: StringName in _parts:
		_parts[what].visible_instance_count = _counts.get(what, 0)


func _put(what: StringName, at: Transform3D) -> void:
	var mm := _parts[what]
	var n: int = _counts.get(what, 0)
	if mm.instance_count <= n:
		var old := mm.buffer
		mm.instance_count = maxi(48, mm.instance_count * 2)
		if not old.is_empty():
			var buffer := mm.buffer
			for i: int in old.size():
				buffer[i] = old[i]
			mm.buffer = buffer
	mm.set_instance_transform(n, at)
	_counts[what] = n + 1


func _line(what: StringName, a: Vector3, b: Vector3) -> void:
	var way := b - a
	if way.length() < 0.02:
		return
	var up := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	_put(what, Transform3D(Basis.looking_at(-way, up) * Basis.from_scale(Vector3(1, 1, way.length())), a))


## hull: where the boat's deck is now, rocking.
func show_net(boat: Boat, hull: Transform3D, time: float, now: float) -> void:
	var part := SeaWork.stage(boat, time)
	if part.x < 0.0:
		_put(&"folded", hull * Transform3D(Basis.IDENTITY, SeaWork.NET))
		return
	var i := boat.net_at(time)
	var side := float(boat.side)
	var rail := hull * Vector3(side * 1.75, 1.5, 0.2)
	if part.x == 0.0:
		_ring(boat, boat.casts[i * 4], time, rail, now)
		# what is left of it on deck
		if part.y < 0.85:
			_put(&"folded", hull * Transform3D(Basis.from_scale(Vector3(1, maxf(1.0 - part.y, 0.15), 1)), SeaWork.NET))
	elif part.x == 1.0:
		_haul(boat, hull, i, part.y, rail, now)
	else:
		_pour(boat, hull, i, part.y, now)


func _on_water(p: Vector2, now: float, i: int) -> Vector3:
	return Vector3(p.x, _water + 0.07 + Waves.height(p.x, p.y) + 0.025 * sin(now * 1.9 + i * 0.9), p.y)


func _float(at: Vector3, next: Vector3, i: int) -> void:
	var way := next - at
	_put(&"cork", Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at))
	_line(&"rope", at, next)
	_line(&"veil", at, next)


## Floats lie where the boat has been.
func _ring(boat: Boat, from: int, time: float, rail: Vector3, now: float) -> void:
	var points := PackedVector2Array()
	var last := Vector2.INF
	# somewhat inside of its track, so that the hull does not lie on them
	var t := float(from)
	while t < time - 2.5:
		var pose := boat.pose(t)
		var p := Vector2(pose.x, pose.y) + Vector2(cos(pose.z), -sin(pose.z)) * boat.side * 1.9
		if last == Vector2.INF or p.distance_to(last) >= GAP:
			points.append(p)
			last = p
		t += 0.5
	for i: int in points.size():
		var at := _on_water(points[i], now, i)
		_float(at, _on_water(points[i + 1], now, i + 1) if i < points.size() - 1 else rail, i)


## The ring gets smaller and comes to the side of the boat; at the end the net rises out of the water with the fish.
func _haul(boat: Boat, hull: Transform3D, net: int, k: float, rail: Vector3, now: float) -> void:
	var side := float(boat.side)
	var pose := boat.pose(boat.casts[net * 4 + 1])
	var across := Vector2(cos(pose.z), -sin(pose.z)) * side
	var here := Vector2(pose.x, pose.y)
	var small := smoothstep(0.0, 0.74, k)
	var r := lerpf(SeaFishing.RING - 1.9, 0.75, small)
	var middle := here + across * (1.95 + r)
	var close := Vector3(middle.x, _water, middle.y)
	if k < 0.78:
		var n := maxi(ceili(TAU * r / GAP), 6)
		for i: int in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			_float(_on_water(middle + Vector2(sin(a), cos(a)) * r, now, i), _on_water(middle + Vector2(sin(b), cos(b)) * r, now, (i + 1) % n), i)
		_line(&"rope", rail, _on_water(middle - across * r, now, 0))
		_line(&"rope", hull * Vector3(side * 0.3, 1.5, 3.4), rail)
	else:
		_hang(boat, hull, net, close.lerp(hull * Vector3(side * 2.5, 2.9, -0.4), smoothstep(0.78, 1.0, k)), 1.0)
	# the closer, the livelier: fish jump in the ring
	var jumps := roundi(lerpf(0.0, 14.0, smoothstep(0.3, 0.75, k))) if k < 0.86 else 5
	for i: int in jumps:
		var own := absi(hash(Vector2i(i, net)))
		var t := fposmod(now * 1.25 + (own % 97) / 97.0, 1.0)
		var turn := (own >> 8) % 63 / 10.0 + floorf(now * 1.25 + (own % 97) / 97.0) * 2.4
		var spot := close + Vector3(sin(turn), 0, cos(turn)) * minf(r, 2.6) * ((own >> 4) % 10) / 11.0
		if t < 0.55:
			var u := t / 0.55
			var p := spot + Vector3(cos(turn) * (u - 0.5) * 0.7, 2.2 * u * (1.0 - u), -sin(turn) * (u - 0.5) * 0.7)
			_put(&"fish", Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, (u - 0.5) * 2.4), p))
		if t < 0.12 or t > 0.45:
			for d: int in 3:
				var w := fposmod(t - 0.45, 1.0) * 1.4
				if w < 0.6:
					_put(&"drop", Transform3D(Basis.IDENTITY, spot + Vector3(sin(turn + d * 2.1) * w * 0.8, 1.3 * w - 2.6 * w * w, cos(turn + d * 2.1) * w * 0.8)))


## The net on its rope, with the fish in it.
func _hang(boat: Boat, hull: Transform3D, net: int, at: Vector3, full: float) -> void:
	_line(&"rope", at, hull * BLOCK)
	_line(&"rope", hull * BLOCK, hull * Vector3(0.0, 1.4, 3.4))
	var big := 0.75 + 0.28 * clampf(boat_part(boat, net), 0.3, 1.0)
	_put(&"bag", Transform3D(Basis.from_scale(Vector3(lerpf(0.35, big, full), 1.0, lerpf(0.35, big, full))), at))
	if full > 0.04:
		var fish := big * pow(full, 0.4)
		_put(&"load", Transform3D(Basis.from_scale(Vector3(fish, fish * lerpf(0.5, 1.0, full), fish)), at - Vector3(0, 0.88 + 0.3 * (1.0 - full), 0)))


static func boat_part(boat: Boat, net: int) -> float:
	return minf(boat.crew.size() * SeaFishing.EACH + absi(hash(Vector3i(boat.id, boat.casts[net * 4], 5))) % 4 - 1, 18.0) / 18.0


## Swings over the hold and lets the fish out.
func _pour(boat: Boat, hull: Transform3D, net: int, k: float, now: float) -> void:
	var side := float(boat.side)
	var swing := smoothstep(0.0, 0.3, k)
	var full := 1.0 - smoothstep(0.36, 0.8, k)
	var away := smoothstep(0.84, 1.0, k)
	var at := (hull * Vector3(side * 2.5, 2.9, -0.4)).lerp(hull * (OVER_HOLD + Vector3(0, 1.25, 0)), swing)
	at = at.lerp(hull * (SeaWork.NET + Vector3(0, 1.2, 0)), away)
	at += hull.basis.x * sin(now * 2.2) * 0.07 * swing
	_hang(boat, hull, net, at, full)
	if k > 0.34 and k < 0.84:
		for i: int in 16:
			var own := absi(hash(Vector2i(i, net + 9)))
			var t := fposmod(now * 1.7 + i / 16.0, 1.0)
			var from := at - Vector3(0, 1.25, 0)
			var p := from + Vector3(((own & 31) / 31.0 - 0.5) * 0.7 * t, -1.1 * t * t, ((own >> 5 & 31) / 31.0 - 0.5) * 0.7 * t)
			_put(&"fish", Transform3D(Basis(Vector3.UP, own % 63 / 10.0) * Basis(Vector3.BACK, 1.2 - t * 1.2), p))
	if k < 0.5:
		for i: int in 8:
			# water runs out of it
			var t := fposmod(now * 1.5 + i * 0.13, 1.0)
			_put(&"drop", Transform3D(Basis.from_scale(Vector3.ONE * 0.6), at + Vector3(sin(i * 2.4) * 0.25, -1.3 - 1.6 * t * t, cos(i * 2.4) * 0.25)))
