class_name MineWork
extends RefCounted
## What the two miners do by the progress of the work. The first one hews ore from the vein, goes into the mountain and brings
## a full cart out on the rails, always on its inner side: pushes it out and pulls it back. The second one winds a bucket up
## the shaft, and now and then asks the shaft something and listens to what it says. Places are in the building before
## turning, as in LeatherWork, which asks this for the mine.

## Poses of citizen.gdshader.
const PICK := 34
const PUSH := 164
const TIP := 64
const CRANK := 228
const CALL := 214
const LISTEN := 240
## Until when: hewing, on the way in, inside, on the way out, tipping, on the way back.
const HEWN := 0.32
const INSIDE := 0.45
const OUT := 0.66
const TIPPED := 0.78
const BACK := 0.97
const AT_VEIN := Vector3(1.15, -0.5, 180)
const DEEP := -2.65
const END := 1.35
## The cart stands so far before whoever pushes it.
const AHEAD := 1.0
const AT_WINCH := Vector3(MineModels.SHAFT.x + 1.45, MineModels.SHAFT.z, -90)
const AT_SHAFT := Vector3(MineModels.SHAFT.x - 0.1, MineModels.SHAFT.z + 1.15, 180)
## From when the second one talks to the shaft; of that, this much is asking.
const ECHO := 0.8
const ASKING := 0.4
const ORE := &"ore"
const LUMPS := 26


## Where the first one walks on the rails (z).
static func on_rails(p: float) -> float:
	if p < INSIDE:
		return DEEP
	if p < OUT:
		return lerpf(DEEP, END, (p - INSIDE) / (OUT - INSIDE))
	return END if p < TIPPED else lerpf(END, DEEP, clampf((p - TIPPED) / (BACK - TIPPED), 0.0, 1.0))


static func place(turn: int, p: float) -> Vector3:
	if turn:
		return AT_WINCH if p < ECHO else AT_SHAFT
	if p < HEWN:
		return AT_VEIN
	return Vector3(MineModels.MOUTH, on_rails(p), 0.0)


static func pose(turn: int, p: float, time: float) -> float:
	if turn:
		if p < ECHO:
			return CRANK + SaltWork.turned(time) * 0.998
		return CALL + fmod(time / 2.0, 1.0) * 0.998 if (p - ECHO) / (1.0 - ECHO) < ASKING else LISTEN + fmod(time / 7.0, 1.0) * 0.998
	if p < HEWN:
		return PICK + fmod(time / 1.5, 1.0) * 0.998
	if p < INSIDE:
		return 0.0
	if p >= OUT and p < TIPPED:
		return TIP + fmod(time / 1.7, 1.0) * 0.998
	return PUSH + fposmod(on_rails(p) / 1.3, 1.0) * 0.998


static func things(b: Building, p: float, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var busy := b.cycle_active and b.status == ProductionSystem.Status.WORKING
	var lies := clampi(b.output.get(ORE, 0), 0, LUMPS)
	if not b.cycle_active:
		p = 0.0
	# the cart: tipped to the left at the end of the rails
	var full := p >= INSIDE and p < OUT + 0.04
	var over := smoothstep(OUT + 0.01, OUT + 0.04, p) * (1.0 - smoothstep(TIPPED - 0.03, TIPPED - 0.005, p))
	var cart := Transform3D(Basis(Vector3.BACK, over * 0.85), Vector3(MineModels.MOUTH - over * 0.12, y + 0.11 + over * 0.12, on_rails(p) + AHEAD))
	if p < HEWN * 0.98 and p >= 0.0 and not full:
		cart.origin.z = DEEP + AHEAD
	out.append([&"mine_cart", cart])
	if full:
		out.append([&"mine_load", cart])
	if over > 0.5:
		for i: int in 5:
			var t := fposmod(time * 1.4 + i * 0.2, 1.0)
			out.append([&"ore_lump", Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(MineModels.MOUTH - 0.65 - 0.9 * t, y + 0.75 - 0.6 * t * t, on_rails(p) + AHEAD - 0.3 + 0.15 * i))])
	for i: int in lies:
		out.append([&"ore_lump", heaped(i)])
	# the winch: the drum turns with the crank, the bucket comes up full and goes down empty
	var winds := busy and b.workers > 1 and p < ECHO
	out.append([&"mine_drum", Transform3D(Basis(Vector3.RIGHT, (SaltWork.turned(time) if winds else 0.1) * TAU), MineModels.SHAFT)])
	var way := fposmod(p / ECHO * 3.0, 1.0) if p < ECHO else 1.0
	var high := 1.0 - absf(way * 2.0 - 1.0)
	var bucket := Vector3(MineModels.SHAFT.x, lerpf(y - 0.3, y + 0.3, high), MineModels.SHAFT.z)
	out.append([&"mine_rope", Transform3D(Basis.from_scale(Vector3(1, MineModels.SHAFT.y - bucket.y - 0.25, 1)), bucket + Vector3(0, 0.25, 0))])
	if high > 0.3:
		out.append([&"mine_bucket" if way < 0.5 else &"mine_bucket_empty", Transform3D(Basis.IDENTITY, bucket)])
	return out


## Where the lumps on the heap lie: a broad ring first, then up.
static func heaped(i: int) -> Transform3D:
	var layer := 0 if i < 13 else 1 if i < 21 else 2
	var k := i - [0, 13, 21][layer] as int
	var n: int = [13, 8, 5][layer]
	var r: float = [0.68, 0.42, 0.16][layer] * (0.55 if k % 3 == 2 else 1.0)
	var a := k * TAU / n + layer * 0.4
	return Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * (1.25 + 0.2 * (i % 3))), MineModels.HEAP + Vector3(cos(a) * r, BuildingModels.FLOOR_Y + 0.1 + 0.2 * layer, sin(a) * r))


# --- the things -------------------------------------------------------------------------------------------------

static func lump(m: MeshBuilder, at: Vector3, r: float, k := 0) -> void:
	m.box(at + Vector3(-r, -r * 0.7, -r * 0.8), at + Vector3(r, r * 0.7, r * 0.8), WorkshopModels._tint(MineModels.DARK, 1.0 + 0.12 * (k % 3)), true)
	m.box(at + Vector3(-r * 0.6, -r * 0.4, -r * 0.9), at + Vector3(r * 0.2, r * 0.3, r * 0.9), MineModels.ORE[k % 3], true)
	m.box(at + Vector3(-r * 0.1, r * 0.3, -r * 0.5), at + Vector3(r * 0.7, r * 0.8, r * 0.35), MineModels.ORE[(k + 1) % 3], true)


static func bucket(m: MeshBuilder, full: bool) -> void:
	CoopWork._round(m, Vector3.ZERO, 0.17, 0.26, WorkshopModels.LIGHT)
	CoopWork._round(m, Vector3(0, 0.06, 0), 0.18, 0.04, HouseModels.IRON)
	CoopWork._round(m, Vector3(0, 0.261, 0), 0.14, 0.004, HouseModels.HOLE)
	for i: int in 3 if full else 0:
		lump(m, Vector3(cos(i * 2.1) * 0.07, 0.28, sin(i * 2.1) * 0.07), 0.09, i)


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"ore":
			for i: int in 6:
				lump(m, Vector3(cos(i * 1.05) * 0.14, 0.03 + 0.03 * (i % 2), sin(i * 1.05) * 0.1), 0.09, i)
			lump(m, Vector3(0, 0.12, 0), 0.1, 1)
		&"ore_big":
			for i: int in 9:
				lump(m, Vector3(cos(i * 0.7) * 0.55, 0.22, sin(i * 0.7) * 0.42), 0.24, i)
			for i: int in 5:
				lump(m, Vector3(cos(i * 1.26 + 0.3) * 0.28, 0.52, sin(i * 1.26 + 0.3) * 0.22), 0.23, i + 1)
			lump(m, Vector3(0.02, 0.8, 0), 0.24, 2)
		&"ore_lump":
			lump(m, Vector3.ZERO, 0.13, 0)
		&"mine_cart":
			for s: float in [-1.0, 1.0]:
				for z: float in [-0.32, 0.32]:
					m.box(Vector3(s * MineModels.GAUGE - 0.03, 0.0, z - 0.14), Vector3(s * MineModels.GAUGE + 0.03, 0.28, z + 0.14), HouseModels.IRON, true)
				m.box(Vector3(minf(s * 0.38, s * 0.46), 0.3, -0.55), Vector3(maxf(s * 0.38, s * 0.46), 0.85, 0.55), WorkshopModels.LIGHT, true)
				m.box(Vector3(-0.4, 0.3, minf(s * 0.47, s * 0.55)), Vector3(0.4, 0.88, maxf(s * 0.47, s * 0.55)), WorkshopModels.WOOD, true)
				m.box(Vector3(minf(s * 0.38, s * 0.48), 0.5, -0.57), Vector3(maxf(s * 0.38, s * 0.48), 0.57, 0.57), HouseModels.IRON, true)
			m.box(Vector3(-0.4, 0.22, -0.56), Vector3(0.4, 0.34, 0.56), WorkshopModels.TIMBER, true)
			m.box(Vector3(-0.3, 0.86, -0.66), Vector3(0.3, 0.93, -0.58), HouseModels.IRON, true)
		&"mine_load":
			m.box(Vector3(-0.38, 0.6, -0.47), Vector3(0.38, 0.78, 0.47), MineModels.DARK)
			for i: int in 8:
				lump(m, Vector3(-0.2 + 0.2 * (i % 3), 0.84 + 0.05 * (i % 2), -0.33 + 0.1 * i), 0.14, i)
		&"mine_drum":
			m.beam(Vector3(-0.8, 0, 0), Vector3(0.85, 0, 0), 0.09, HouseModels.IRON)
			for i: int in 2:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.55, -0.13, -0.13), Vector3(0.55, 0.13, 0.13), WorkshopModels._tint(WorkshopModels.LIGHT, 0.95 + 0.08 * i), true)
				m.append(one, Transform3D(Basis(Vector3.RIGHT, i * PI / 4.0), Vector3.ZERO))
			for i: int in 5:
				m.box(Vector3(-0.2 + 0.08 * i, -0.175, -0.175), Vector3(-0.14 + 0.08 * i, 0.175, 0.175), HouseModels.ROPE, true)
			m.beam(Vector3(0.85, 0, 0), Vector3(0.85, 0.3, 0), 0.07, HouseModels.IRON)
			m.beam(Vector3(0.82, 0.3, 0), Vector3(1.12, 0.3, 0), 0.06, WorkshopModels.PALE)
		&"mine_rope":
			m.box(Vector3(-0.02, 0, -0.02), Vector3(0.02, 1, 0.02), HouseModels.ROPE)
		&"mine_bucket", &"mine_bucket_empty":
			bucket(m, what == &"mine_bucket")
