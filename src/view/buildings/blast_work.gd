class_name BlastWork
extends RefCounted
## A blast in the quarry as it is seen, by the ticks since it began (BlackPowder): one lays the keg at the rock and lights
## the fuse, the others are behind the shield long before; the shield is big enough for two, so that one looks out at its
## side. Then a flash, white smoke, stones that fly high and always fall on the floor of the quarry, and one who is black.
## Places are in the building before turning, as in StoneWork.

const KEG := Vector3(0.35, 0, -1.72)
const AT_KEG := Vector3(0.35, -1.05, 180)
const FROM := Vector3(1.75, 0, 3.35)
## Where they crouch: the first is the one who lit the fuse.
const HIDES: Array[Vector3] = [Vector3(1.0, 3.5, 180), Vector3(-0.35, 3.5, 180), Vector3(-1.4, 3.5, 180), Vector3(-2.35, 3.5, 180)]
const SHIELD := Vector3(-1.3, 0, 2.98)
const LIT := 13.0
const GONE := 15.0
const UP := 42.0
## Seconds of a tick at the usual pace, for what flies.
const SECOND := 0.29


## turn: 0 = who lights the fuse, then the others.
static func place(turn: int, t: float) -> Vector3:
	if turn == 0 and t < GONE:
		return AT_KEG
	return HIDES[mini(turn, HIDES.size() - 1)]


static func pose(turn: int, t: float, time: float) -> float:
	if turn == 0 and t < GONE:
		return PowderWork.KNEEL + fmod(time / 1.4, 1.0) * 0.998
	if t < UP:
		return PowderWork.COWER + fmod(time / 3.0, 1.0) * 0.998
	if turn == 0:
		return PowderWork.COUGH + clampf((t - UP) / (BlackPowder.OVER - UP), 0.0, 1.0) * 0.998
	# the others are delighted
	return 200.0 + fmod(time / 1.1 + turn * 0.4, 1.0) * 0.998 if turn == 1 else 70.0 + fmod(time / 0.9, 1.0) * 0.998


## The keg in the arms on the way to the rock.
static func carries(turn: int, t: float) -> StringName:
	return &"powder" if turn == 0 and t < BlackPowder.LAID else &""


## [name of CitizenMeshes.load_of, place]. kegs: how many wait; t < 0: nobody blasts.
static func things(kegs: int, t: float, walking: bool, id: int) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	if kegs > 0 or t >= 0.0:
		out.append([&"blast_shield", Transform3D(Basis.IDENTITY, SHIELD + Vector3(0, y, 0))])
	for i: int in mini(kegs, 2):
		out.append([&"powder_barrel", Transform3D(Basis(Vector3.UP, i * 0.9), FROM + Vector3(0.48 * i, y, 0.05 * i))])
	if t < 0.0:
		return out
	var bang := float(BlackPowder.BANG)
	if t < bang:
		if not (walking and t < BlackPowder.LAID):
			out.append([&"powder_barrel", Transform3D(Basis.IDENTITY, KEG + Vector3(0, y, 0))])
		if t >= LIT - 2.0:
			var burnt := clampf((t - LIT) / (bang - LIT), 0.0, 1.0)
			var n := 14
			for i: int in n:
				var u := i / float(n)
				if u >= burnt:
					out.append([&"fuse", Transform3D(Basis(Vector3.UP, 0.9 * cos(u * 9.0)), fuse(u + 0.5 / n) + Vector3(0, y, 0))])
			if t >= LIT:
				var at := fuse(burnt) + Vector3(0, y + 0.05, 0)
				for i: int in 5:
					var a := t * 3.1 + i * 2.4
					var far := 0.05 + 0.09 * fposmod(t * 1.7 + i * 0.21, 1.0)
					out.append([&"forge_spark", Transform3D(Basis(Vector3.UP, a), at + Vector3(cos(a) * far, far * 0.9, sin(a) * far))])
				out.append([&"smoke_dark", Transform3D(Basis(Vector3.UP, t), at + Vector3(0.03, 0.1 + 0.1 * fposmod(t, 1.0), 0))])
		return out
	var s := (t - bang) * SECOND
	var over := (BlackPowder.OVER - BlackPowder.BANG) * SECOND
	var from := KEG + Vector3(0, y + 0.3, 0)
	if s < 0.22:
		out.append([&"flash", Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * (0.5 + 9.0 * s)), from + Vector3(0, 0.3, 0.2))])
	# the cloud: quickly out, slowly up, and away
	for i: int in 40:
		var a := RegionGenerator.hash01(61, i, id) * TAU
		var r := sqrt(RegionGenerator.hash01(62, i, id))
		var late := 0.12 * RegionGenerator.hash01(63, i, id)
		var u := maxf(s - late, 0.0)
		var out_of := 1.0 - exp(-u * 3.2)
		var life := lerpf(0.55, 1.0, RegionGenerator.hash01(64, i, id)) * over
		var fades := 1.0 - smoothstep(0.35, 1.0, u / life)
		if u <= 0.0 or fades <= 0.02:
			continue
		var at := from + Vector3(cos(a) * r * 2.5 * out_of, (0.2 + 2.3 * RegionGenerator.hash01(65, i, id) * (1.0 - 0.5 * r)) * out_of + u * 0.42, sin(a) * r * 1.7 * out_of + 0.5 * out_of)
		at.x += u * 0.18
		out.append([&"smoke_white", Transform3D(Basis(Vector3.UP, a * 3.0 + u * 0.3).scaled(Vector3.ONE * (0.5 + 1.7 * out_of) * fades), at)])
	# stones: up and down again, and still for a while
	for i: int in 26:
		var land := Vector2(lerpf(-3.0, 1.9, RegionGenerator.hash01(66, i, id)), lerpf(-1.3, 2.2, RegionGenerator.hash01(67, i, id)))
		var flight := lerpf(0.7, 1.7, RegionGenerator.hash01(68, i, id))
		var u := clampf(s / flight, 0.0, 1.0)
		var high := 1.23 * flight * flight * 4.0 * u * (1.0 - u)
		var size := lerpf(0.5, 1.7, RegionGenerator.hash01(69, i, id)) * (1.0 - smoothstep(over * 0.8, over, s))
		if size <= 0.02:
			continue
		var spin := Basis(Vector3(1, 0.6, 0.3).normalized(), minf(s, flight) * (4.0 + i % 5))
		out.append([&"blast_stone", Transform3D(spin.scaled(Vector3.ONE * size), Vector3(lerpf(from.x, land.x, u), lerpf(from.y, y + 0.05, u) + high, lerpf(from.z, land.y, u)))])
	return out


## The fuse in a snake from the shield to the keg, on the floor.
static func fuse(u: float) -> Vector3:
	return Vector3(lerpf(0.55, KEG.x + 0.1, u) + 0.22 * sin(u * 9.0) * (1.0 - u * u), 0.02, lerpf(1.1, KEG.z + 0.2, u))


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"blast_shield":
			# boards on two posts with props towards those behind it
			for i: int in 5:
				m.box(Vector3(-1.5, 0.06 + i * 0.22, -0.05), Vector3(1.42 + 0.06 * (i % 2), 0.265 + i * 0.22, 0.03), WorkshopModels._tint(WorkshopModels.LIGHT, 0.86 + 0.06 * (i * 2 % 3)), true)
			for x: float in [-1.42, 0.0, 1.36]:
				m.box(Vector3(x - 0.07, 0, 0.02), Vector3(x + 0.07, 1.24, 0.14), WorkshopModels.WOOD)
			for x: float in [-1.42, 1.36]:
				m.beam(Vector3(x, 0.02, 0.62), Vector3(x, 0.85, 0.1), 0.09, WorkshopModels.WOOD)
		&"blast_stone":
			m.box(Vector3(-0.1, -0.08, -0.09), Vector3(0.1, 0.08, 0.09), QuarryModels._tint(QuarryModels.STONE, 1.06), true)
			m.box(Vector3(-0.06, -0.11, -0.05), Vector3(0.12, 0.06, 0.06), QuarryModels._tint(QuarryModels.STONE, 1.2), true)
		&"flash":
			for a: float in [0.0, 0.8, 1.6]:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.5, -0.32, -0.32), Vector3(0.5, 0.32, 0.32), Color("#fff0b8", HouseModels.GLOWS), true)
				m.append(one, Transform3D(Basis(Vector3(0.3, 1, 0.5).normalized(), a), Vector3.ZERO))
		&"fuse":
			m.box(Vector3(-0.015, 0, -0.12), Vector3(0.015, 0.025, 0.12), Color("#4a3a2a", 0.0))
