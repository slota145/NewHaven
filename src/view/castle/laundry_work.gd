class_name LaundryWork
extends RefCounted
## What hangs between the towers (CastleLaundry) and how it gets there: a rope over two pulleys, things on it that swing in the
## wind (and are stiff as boards in winter), and the movements of whoever pegs them. GarrisonView draws it.

const REACHES := 66.0
const PULLS := 148.0
const BENDS := 21.0
## Within one thing: from the basket, pegged, and then the rope is pulled on.
const PEGGED := 0.3
const PULLED := 0.5
## Garments, how long each is (m).
const LONG: Dictionary[StringName, float] = {&"wash_coat": 0.72, &"wash_shirt": 0.72, &"wash_johns": 0.98, &"wash_royal": 1.04, &"wash_socks": 0.5, &"wash_sheet": 1.12, &"wash_night": 1.0}
const ORDER: Array[StringName] = [&"wash_sheet", &"wash_coat", &"wash_johns", &"wash_socks", &"wash_shirt", &"wash_coat", &"wash_night", &"wash_socks", &"wash_coat", &"wash_johns"]
const DYED: Color = CastleHouseModels.BLUE
const LINEN := Color("#efe9dc", 0.0)
const PEG := HouseModels.WOOD_LIGHT


## The thing with that number on a rope. The king's are always on the first one.
static func what(key: int, k: int, first: bool) -> StringName:
	if first and k == 2:
		return &"wash_royal"
	return ORDER[posmod(k + key * 3, ORDER.size())]


## How far the rope has been pulled, in things, when the work has come so far (things); it goes by pulls.
static func pulled(s: float, n: int) -> float:
	if s >= n:
		return s
	return floorf(s) + smoothstep(PULLED, 1.0, s - floorf(s))


## The pose of whoever stands there. s as in pulled(); back: they take it in.
static func pose(s: float, n: int, back: bool) -> float:
	var u := s - floorf(s)
	if s >= n:
		return PULLS + fposmod((s - n) / 0.35, 1.0) * 0.998
	if u >= PULLED:
		var v := (u - PULLED) / (1.0 - PULLED)
		return PULLS + (1.0 - v if back else v) * 0.998
	if u < PEGGED:
		return BENDS + u / PEGGED * 0.998
	return REACHES + (u - PEGGED) / (PULLED - PEGGED) * 0.998


## Metres from the edge of the tower where the battlements are: there it is hung up shorter.
static func lifted(d: float, far: float) -> float:
	return 1.0 - smoothstep(1.25, 1.75, minf(d, far - d))


## How deep a rope hangs at a part of its way.
static func sag(u: float, long: float, load: float) -> float:
	return 4.0 * u * (1.0 - u) * long * (0.012 + 0.03 * load)


## Draws one rope with everything on it. share: as it is at this moment.
static func draw(v: GarrisonView, l: CastleLaundry.Line, share: float, seconds: float, first: bool, frozen: bool, alone: bool) -> void:
	var way := l.to - l.from
	var long := way.length()
	var flat := Vector3(way.x, 0, way.z).normalized()
	var side := Vector3(flat.z, 0, -flat.x)
	var along := Basis(Vector3.UP, atan2(flat.x, flat.z))
	var s := share * l.all()
	var on := pulled(s, l.n)
	var load := share * clampf(l.n / 14.0, 0.3, 1.0)
	for end: int in 2:
		var at := l.from if end == 0 else l.to
		v._put(&"wash_post", Transform3D(along if end == 0 else along * Basis(Vector3.UP, PI), at - Vector3(0, CastleLaundry.HIGH, 0)))
		v._put(&"wash_wheel", Transform3D(along * Basis(Vector3.RIGHT, on * CastleLaundry.SPACE / 0.11), at + Vector3(0, 0.11, 0)))
	var n := maxi(ceili(long / 1.6), 4)
	for over: int in 2:
		for i: int in n:
			var ends: Array[Vector3] = []
			for k: int in 2:
				var u := float(i + k) / n
				ends.append(l.from + way * u + Vector3(0, 0.22 if over else 0.0, 0) - Vector3(0, sag(u, long, 0.0 if over else load), 0))
			var d := ends[1] - ends[0]
			v._put(&"wash_rope", Transform3D(Basis(side, d, side.cross(d).normalized()), ends[0]))
	var wind := 0.05 if frozen else 1.0
	for k: int in l.n:
		var d := CastleLaundry.FIRST + (on - k) * CastleLaundry.SPACE
		if s < k + PEGGED or d > long - 0.3:
			continue
		if on <= k:
			d = CastleLaundry.FIRST
		var name := what(l.key, k, first)
		var u := d / long
		var at := l.from + way * u - Vector3(0, sag(u, long, load), 0)
		var up := lifted(d, long)
		var swing := (0.16 * sin(seconds * 1.5 + k * 0.8 + l.key) + 0.07 * sin(seconds * 2.9 + k * 1.7) + 0.1) * wind * (1.0 - up)
		var size := lerpf(1.0, minf(1.0, 0.6 / LONG[name]), up)
		v._put(name, Transform3D(along * Basis(Vector3.BACK, swing) * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1, size, 1)), at))
	if alone and share >= 1.0 and l.n > 4 and not frozen:
		# a gull has found something that suits it
		var u := clampf((CastleLaundry.FIRST + (on - floorf(l.n * 0.5) + 0.5) * CastleLaundry.SPACE) / long, 0.25, 0.75)
		var at := l.from + way * u + Vector3(0, 0.235 - sag(u, long, 0.0), 0)
		var turn := along * Basis(Vector3.UP, PI * 0.5 + 0.35 * sin(seconds * 0.4)) * Basis(Vector3.RIGHT, 0.05 * sin(seconds * 1.5))
		v._put(&"gull", Transform3D(turn, at))


static func garment(m: MeshBuilder, name: StringName) -> void:
	# seen from the front: x to the side, hangs down from y = 0
	match name:
		&"wash_post":
			# a pole behind the battlements with an arm for the pulley
			m.box(Vector3(-0.06, 0, -0.06), Vector3(0.06, 2.5, 0.06), Color("#6b4526", 0.0))
			m.box(Vector3(-0.16, 0, -0.16), Vector3(0.16, 0.14, 0.16), Color("#8d8a82", 0.0))
			m.box(Vector3(-0.08, 2.5, -0.08), Vector3(0.08, 2.57, 0.08), CastleHouseModels.GOLD)
			m.beam(Vector3(0, 1.45, -0.05), Vector3(0, 2.36, -0.42), 0.06, HouseModels.WOOD)
			for x: float in [-0.09, 0.06]:
				m.box(Vector3(x, 2.02, -0.04), Vector3(x + 0.03, 2.34, 0.14), HouseModels.IRON)
		&"wash_wheel":
			for i: int in 2:
				var b := Basis(Vector3.RIGHT, i * PI * 0.25)
				for face: int in 4:
					var q := b * Basis(Vector3.RIGHT, face * PI * 0.5)
					m.quad(q * Vector3(-0.05, 0.11, -0.055), q * Vector3(0.05, 0.11, -0.055), q * Vector3(0.05, 0.11, 0.055), q * Vector3(-0.05, 0.11, 0.055), q * Vector3.UP, HouseModels.WOOD_LIGHT)
			m.box(Vector3(-0.055, -0.1, -0.1), Vector3(0.055, 0.1, 0.1), HouseModels.WOOD_LIGHT)
			m.box(Vector3(-0.065, -0.1, -0.025), Vector3(0.065, 0.1, 0.025), HouseModels.WOOD)
		&"wash_rope":
			m.box(Vector3(-0.016, 0, -0.016), Vector3(0.016, 1.0, 0.016), HouseModels.ROPE)
		&"wash_coat":
			# the blue of the castle, with a golden sun and hem
			_pegs(m, 0.2)
			m.box(Vector3(-0.22, -0.68, -0.03), Vector3(0.22, 0, 0.03), YardParts.tint(DYED, 1.15))
			for s: int in [-1, 1]:
				m.box(Vector3(minf(s * 0.22, s * 0.33), -0.42, -0.026), Vector3(maxf(s * 0.22, s * 0.33), 0, 0.026), DYED)
			m.box(Vector3(-0.225, -0.72, -0.035), Vector3(0.225, -0.66, 0.035), CastleHouseModels.GOLD)
			m.box(Vector3(-0.07, -0.33, -0.036), Vector3(0.07, -0.19, 0.036), CastleHouseModels.GOLD)
		&"wash_shirt":
			_pegs(m, 0.2)
			m.box(Vector3(-0.23, -0.72, -0.028), Vector3(0.23, 0, 0.028), LINEN)
			for s: int in [-1, 1]:
				m.box(Vector3(minf(s * 0.23, s * 0.33), -0.55, -0.025), Vector3(maxf(s * 0.23, s * 0.33), 0, 0.025), YardParts.tint(LINEN, 0.95))
			m.box(Vector3(-0.03, -0.24, -0.033), Vector3(0.03, 0.005, 0.033), YardParts.tint(LINEN, 0.8))
		&"wash_johns", &"wash_royal":
			# long ones, with a flap at the back
			var royal := name == &"wash_royal"
			var c := LINEN if royal else Color("#d9c9a3", 0.0)
			var low := -1.04 if royal else -0.98
			_pegs(m, 0.16)
			for s: int in [-1, 1]:
				m.box(Vector3(minf(s * 0.03, s * 0.22), low, -0.03), Vector3(maxf(s * 0.03, s * 0.22), -0.34, 0.03), c)
				m.box(Vector3(minf(s * 0.025, s * 0.225), low, -0.035), Vector3(maxf(s * 0.025, s * 0.225), low + 0.07, 0.035), CastleHouseModels.GOLD if royal else YardParts.tint(c, 0.8))
			m.box(Vector3(-0.22, -0.36, -0.032), Vector3(0.22, 0, 0.032), c)
			m.box(Vector3(-0.225, -0.07, -0.036), Vector3(0.225, 0.0, 0.036), DYED if royal else YardParts.tint(c, 0.8))
			if royal:
				# small golden crowns all over
				for p: Vector2 in [Vector2(-0.13, -0.22), Vector2(0.12, -0.25), Vector2(-0.125, -0.52), Vector2(0.125, -0.6), Vector2(-0.125, -0.8), Vector2(0.125, -0.87)]:
					m.box(Vector3(p.x - 0.045, p.y - 0.03, -0.04), Vector3(p.x + 0.045, p.y, 0.04), CastleHouseModels.GOLD)
					for i: int in 3:
						m.box(Vector3(p.x - 0.045 + i * 0.033, p.y, -0.04), Vector3(p.x - 0.021 + i * 0.033, p.y + 0.03, 0.04), CastleHouseModels.GOLD)
			else:
				m.box(Vector3(-0.11, -0.3, 0.03), Vector3(0.11, -0.12, 0.042), YardParts.tint(c, 0.88))
		&"wash_socks":
			# a pair that is none
			for s: int in 2:
				var x := -0.17 if s == 0 else 0.13
				var c: Color = CastleHouseModels.RED if s == 0 else Color("#5f8f5a", 0.0)
				for i: int in 5:
					m.box(Vector3(x - 0.06, -0.08 * (i + 1), -0.028), Vector3(x + 0.06, -0.08 * i, 0.028), c if i % 2 == 0 else LINEN)
				m.box(Vector3(x - 0.06, -0.49, -0.028), Vector3(x + 0.15, -0.4, 0.028), c)
				m.box(Vector3(x - 0.018, -0.05, -0.045), Vector3(x + 0.018, 0.05, 0.045), PEG)
		&"wash_sheet":
			_pegs(m, 0.3)
			for i: int in 3:
				m.box(Vector3(-0.35, -0.38 * (i + 1) + 0.02, -0.022 - 0.006 * (i % 2)), Vector3(0.35, -0.38 * i, 0.022 + 0.006 * (i % 2)), YardParts.tint(LINEN, 1.0 - 0.03 * (i % 2)))
			m.box(Vector3(-0.355, -1.06, -0.032), Vector3(0.355, -1.0, 0.032), DYED)
		&"wash_night":
			# a nightshirt with a patch
			_pegs(m, 0.2)
			m.box(Vector3(-0.23, -0.5, -0.028), Vector3(0.23, 0, 0.028), Color("#a9bcc9", 0.0))
			m.box(Vector3(-0.27, -1.0, -0.03), Vector3(0.27, -0.5, 0.03), Color("#9fb3c1", 0.0))
			for s: int in [-1, 1]:
				m.box(Vector3(minf(s * 0.23, s * 0.34), -0.5, -0.025), Vector3(maxf(s * 0.23, s * 0.34), 0, 0.025), Color("#a9bcc9", 0.0))
			m.box(Vector3(0.05, -0.82, -0.036), Vector3(0.19, -0.67, 0.036), CastleHouseModels.RED)


static func _pegs(m: MeshBuilder, x: float) -> void:
	for s: int in [-1, 1]:
		m.box(Vector3(s * x - 0.018, -0.05, -0.045), Vector3(s * x + 0.018, 0.05, 0.045), PEG)
