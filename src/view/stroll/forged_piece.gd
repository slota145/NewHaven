class_name ForgedPiece
extends RefCounted
## A bar of iron on its way to a hook, a horseshoe, the head of an axe or a sword (Smithing). It is a row of short pieces; each
## kind of work (a part) has a goal for some of them, and every blow brings the one it hits nearer to that: longer, broader,
## thinner, or bent. So it can be seen what each blow did, good or bad.

const COUNT: Array[int] = [12, 12, 10, 14]
const LONG: Array[float] = [0.44, 0.5, 0.34, 0.56]
const THICK: Array[float] = [0.05, 0.055, 0.085, 0.05]
const TITLES: Array[String] = ["Hak okrętowy", "Podkowa", "Siekiera", "Miecz"]
## What has to be done in each part; the last words are never read.
const PARTS: Array[Array] = [
	["Wyciągnij koniec w szpic", "Zagnij hak na rogu kowadła", "Rozklep ucho i przebij dziurę"],
	["Rozklep pręt na płasko", "Zegnij w podkowę", "Wybij dziury na hufnale"],
	["Rozklep ostrze", "Przebij oko na trzonek", "Wyciągnij krawędź na ostro"],
	["Wyciągnij długą klingę", "Rozkuj oba ostrza", "Zwęź trzpień pod rękojeść"]]
## Said when a part is done and the next one begins.
const TOLD: Array[Array] = [
	["", "Szpic jak igła! Teraz go zagnij.", "To już hak. Zostało ucho na linę."],
	["", "Płasko. Teraz zegnij pręt w łuk.", "Podkowa! Jeszcze dziury na hufnale."],
	["", "Ostrze jak wachlarz. Teraz oko na trzonek.", "Jest oko. Na koniec cienka krawędź."],
	["", "Długa jak należy! Teraz oba ostrza.", "Ostrza są. Jeszcze trzpień pod rękojeść."]]
const STEEL := Color("#aeb6bf", 0.0)

var kind := 0
var part := 0
## How far each piece is with each part (1 = just right), blows where none belonged, and how it shines.
var work: Array[Array] = []
var dents: Array[float] = []
var shines: Array[float] = []


func _init(p_kind := 0, ready := false) -> void:
	kind = p_kind
	for p: int in PARTS[kind].size():
		var row: Array[float] = []
		for i: int in COUNT[kind]:
			row.append(1.0 if ready and not goal(p, i).is_empty() else 0.0)
		work.append(row)
	for i: int in COUNT[kind]:
		dents.append(0.0)
		shines.append(1.0 if ready else 0.0)
	if ready:
		part = work.size()


## What a part makes of a piece: [length ×, width, height, bend (radians), a hole there]; empty = it stays as it is.
func goal(p: int, i: int) -> Array:
	match kind * 10 + p:
		0:
			var t := (i - 5) / 6.0
			return [1.35, lerpf(0.05, 0.016, t), lerpf(0.046, 0.016, t), 0.0, false] if i >= 5 else []
		1:
			return [1.0, 0.0, 0.0, 0.56, false] if i >= 6 else []
		2:
			return [1.15, 0.1, 0.026, 0.0, i == 0] if i <= 1 else []
		10:
			return [1.2, 0.082, 0.032, 0.0, false]
		11:
			return [1.0, 0.0, 0.0, 0.385, false] if i >= 1 else []
		12:
			return [1.0, 0.0, 0.0, 0.0, true] if i in [1, 3, 5, 7, 9, 11] else []
		20:
			var t := (i - 5) / 4.0
			return [1.05, lerpf(0.12, 0.27, t), lerpf(0.06, 0.022, t), 0.0, false] if i >= 5 else []
		21:
			return [1.0, 0.115, 0.085, 0.0, true] if i in [1, 2] else []
		22:
			return [1.4, 0.3 if i == 9 else 0.28, 0.008, 0.0, false] if i >= 8 else []
		30:
			return [1.75, 0.062, 0.03, 0.0, false] if i >= 3 else []
		31:
			return [1.0, [0.02, 0.05][13 - i] if i >= 12 else lerpf(0.092, 0.072, (i - 3) / 9.0), 0.015, 0.0, false] if i >= 3 else []
		32:
			return [1.25, 0.026, 0.024, 0.0, false] if i <= 2 else []
	return []


func holes() -> bool:
	return part < work.size() and not range(COUNT[kind]).any(func(i: int) -> bool: return not goal(part, i).is_empty() and not bool(goal(part, i)[4]))


func shaped() -> bool:
	return part >= work.size()


## How far a piece still has to go in this part: 0 = all of it, 1 = done; below 0 = it is not to be hit.
func share(i: int) -> float:
	if shaped() or goal(part, i).is_empty():
		return -1.0
	return minf(float(work[part][i]) / Smithing.ENOUGH, 1.0)


func part_done() -> bool:
	return not range(COUNT[kind]).any(func(i: int) -> bool: return share(i) >= 0.0 and share(i) < 1.0)


func next() -> void:
	part += 1


## Length, width, height and bend of a piece, and how deep a hole it has.
func size(i: int) -> Array[float]:
	var out: Array[float] = [LONG[kind] / COUNT[kind], THICK[kind], THICK[kind], 0.0, 0.0]
	for p: int in work.size():
		var g := goal(p, i)
		var w: float = work[p][i]
		if g.is_empty() or w <= 0.0:
			continue
		var t := minf(w, 1.0)
		var more := maxf(w - 1.0, 0.0)
		out[0] *= lerpf(1.0, g[0], t) * (1.0 + 0.1 * more)
		if float(g[1]) > 0.0:
			out[1] = lerpf(out[1], g[1], t) * (1.0 + 0.45 * more)
			out[2] = lerpf(out[2], g[2], t) * (1.0 - 0.45 * more)
		out[3] += float(g[3]) * w
		if g[4]:
			out[4] = t
	out[1] *= 1.0 + 0.3 * minf(dents[i], 1.5)
	out[2] *= 1.0 - 0.25 * minf(dents[i], 1.5)
	return out


## Where each piece lies: its middle, x along the iron, scaled to its size. All around the middle of the whole; flat on y = 0.
func places() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var at := Vector3.ZERO
	var way := 0.0
	var box := AABB()
	for i: int in COUNT[kind]:
		var s := size(i)
		way += s[3] * 0.5
		var along := Vector3(cos(way), 0, -sin(way))
		var middle := at + along * s[0] * 0.5
		out.append(Transform3D(Basis(Vector3.UP, way) * Basis.from_scale(Vector3(s[0] * (1.12 if s[3] > 0.05 else 1.0), s[2], s[1])), middle + Vector3(0, s[2] * 0.5, 0)))
		box = AABB(middle, Vector3.ZERO) if i == 0 else box.expand(middle)
		at += along * s[0]
		way += s[3] * 0.5
	var shift := Vector3(box.get_center().x, 0, box.get_center().z)
	for i: int in out.size():
		out[i].origin -= shift
	return out


## The place of a share of its length (0..1).
func at_share(u: float) -> Vector3:
	var all := places()
	var f := clampf(u * all.size() - 0.5, 0.0, all.size() - 1.0)
	var i := mini(floori(f), all.size() - 2)
	return all[i].origin.lerp(all[i + 1].origin, f - i)


func length() -> float:
	var sum := 0.0
	for i: int in COUNT[kind]:
		sum += size(i)[0]
	return sum


func index(u: float) -> int:
	return clampi(floori(u * COUNT[kind]), 0, COUNT[kind] - 1)


## The piece that needs a blow most, from the left.
func neediest() -> float:
	var best := 0
	var least := INF
	for i: int in COUNT[kind]:
		if share(i) >= 0.0 and share(i) < 1.0 and share(i) < least - 0.05:
			least = share(i)
			best = i
	return (best + 0.5) / COUNT[kind]


func hit(u: float, much: float) -> void:
	if shaped():
		return
	var i := index(u)
	var punch := holes()
	for d: int in [0] if punch else [0, -1, 1]:
		var k := i + d
		if k < 0 or k >= COUNT[kind]:
			continue
		var by := much * (1.9 if punch else 1.0 if d == 0 else Smithing.BESIDE)
		if goal(part, k).is_empty():
			if d == 0:
				dents[k] += by * 0.6
			continue
		# the nearer to the goal the less it gives way, and far beyond it not at all
		work[part][k] = minf(float(work[part][k]) + by * clampf(1.4 - float(work[part][k]), 0.1, 1.0), Smithing.MUCH + 0.15)


func grind(u: float, much: float) -> void:
	var f := u * COUNT[kind] - 0.5
	for i: int in COUNT[kind]:
		var near := 1.0 - absf(i - f) / 1.5
		if near > 0.0:
			shines[i] = minf(shines[i] + much * minf(near * 1.6, 1.0), 1.0)


func shine() -> float:
	var sum := 0.0
	for s: float in shines:
		sum += s
	return sum / shines.size()


## 1 = as if a master had made it.
func evenness() -> float:
	var off := 0.0
	var n := 0
	for p: int in work.size():
		for i: int in COUNT[kind]:
			if not goal(p, i).is_empty():
				off += maxf(absf(float(work[p][i]) - 1.0) - 0.1, 0.0)
				n += 1
	var wrong := 0.0
	for d: float in dents:
		wrong += minf(d, 1.0)
	return clampf(1.0 - 2.2 * off / n - 1.6 * wrong / COUNT[kind], 0.0, 1.0)


# --- how it looks -----------------------------------------------------------------------------------------------

## For hot_iron.gdshader: red = cooler than the rest (the end in the tongs), green = how it shines, blue = a hole.
func mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_into(m, func(i: int) -> Color: return Color(clampf(1.0 - i / 2.5, 0.0, 1.0), shines[i], 0.0, 1.0), Color(0, 0, 1, 1))
	return m.build()


func _into(m: MeshBuilder, colour: Callable, hole: Color) -> void:
	var all := places()
	for i: int in all.size():
		var t := all[i]
		var s := t.basis.get_scale()
		var one := MeshBuilder.new()
		one.box(-s * 0.5, s * 0.5, colour.call(i), true, 1.0)
		var deep := size(i)[4]
		if deep > 0.1:
			var wide := minf(s.x * 0.24, s.z * 0.2) * (1.5 if kind == 2 else 1.0) * deep
			one.box(Vector3(-wide, -s.y * 0.5 - 0.0015, -wide), Vector3(wide, s.y * 0.5 + 0.0015, wide), hole, true, 1.0)
		m.append(one, Transform3D(t.basis.orthonormalized(), t.origin))


## What is put on at the end (a helve, a guard with its grip, a rope), in the same space.
func extras(m: MeshBuilder) -> void:
	var all := places()
	match kind:
		0:
			# a rope through the eye
			var at := all[0].origin
			m.beam(at + Vector3(0, -0.05, 0), at + Vector3(0, 0.07, 0), 0.028, HouseModels.ROPE)
			m.beam(at + Vector3(0, 0.065, 0), at + Vector3(-0.13, 0.06, 0.02), 0.028, HouseModels.ROPE)
			m.beam(at + Vector3(0, -0.045, 0), at + Vector3(-0.13, 0.03, 0.02), 0.028, HouseModels.ROPE)
			m.beam(at + Vector3(-0.12, 0.045, 0.02), at + Vector3(-0.3, 0.03, 0.05), 0.04, HouseModels.ROPE)
		2:
			var at := (all[1].origin + all[2].origin) * 0.5
			m.box(at + Vector3(-0.026, -0.035, -0.12), at + Vector3(0.026, 0.035, 0.72), WorkshopModels.PALE, true)
			m.box(at + Vector3(-0.034, -0.045, 0.66), at + Vector3(0.034, 0.045, 0.74), WorkshopModels.LIGHT, true)
			m.box(at + Vector3(-0.03, -0.04, 0.3), at + Vector3(0.03, 0.04, 0.5), Color("#284a86", 0.0), true)
		3:
			var gold := Color("#e2b23c", 0.0)
			var from := all[0].origin.x - 0.03
			var to := all[2].origin.x + 0.02
			var y := all[2].origin.y
			m.box(Vector3(to, y - 0.026, -0.12), Vector3(to + 0.035, y + 0.026, 0.12), gold, true)
			for z: float in [-0.135, 0.105]:
				m.box(Vector3(to - 0.008, y - 0.032, z), Vector3(to + 0.043, y + 0.032, z + 0.03), gold, true)
			m.box(Vector3(from - 0.04, y - 0.022, -0.024), Vector3(to, y + 0.022, 0.024), Color("#284a86", 0.0), true)
			for i: int in 3:
				var x := lerpf(from - 0.02, to - 0.03, i / 2.0)
				m.box(Vector3(x, y - 0.025, -0.027), Vector3(x + 0.01, y + 0.025, 0.027), gold, true)
			m.box(Vector3(from - 0.085, y - 0.032, -0.034), Vector3(from - 0.035, y + 0.032, 0.034), gold, true)


## Made by a master and finished, for a wall, the hands and the icons (plain colours of the wood material).
static func finished(p_kind: int) -> MeshBuilder:
	var piece := ForgedPiece.new(p_kind, true)
	var m := MeshBuilder.new()
	piece._into(m, func(i: int) -> Color: return WorkshopModels._tint(STEEL, 0.95 + 0.1 * (i % 2)), HouseModels.HOLE)
	piece.extras(m)
	return m
