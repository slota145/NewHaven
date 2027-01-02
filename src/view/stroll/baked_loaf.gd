class_name BakedLoaf
extends RefCounted
## What lies on the baker's table (Baking): a round loaf with cuts in it, or a rope of dough laid just as the finger went, and what
## is strewn on it. All of it is the player's own, so it is saved with all of that (to_dict) and looks the same on the stall.
## Places are in metres on the table: x to the right, y away from the one who looks at it.

const LOAF := 0
const BRAID := 1
const PRETZEL := 2
const OWN := 3
const TITLES: Array[String] = ["Bochen", "Chałka", "Precel", "Własny wypiek"]
## The round loaf, and the thickness of a rope (from the middle).
const ROUND := 0.175
const HIGH := 0.105
const THICK := 0.025
## Points of a rope lie so far from each other, and there is so much dough.
const STEP := 0.01
const DOUGH := 2.4
const MOST := 14
## Dots of the cuts, across and along.
const DOTS := 48
const STREWN := 220
const EDGE := Vector2(0.27, 0.19)

var kind := OWN
## Ropes, or cuts of the knife.
var strokes: Array[PackedVector2Array] = []
var heights: Array[PackedFloat32Array] = []
## Which goal each of them is (-1 = none).
var meant: Array[int] = []
## Where something is strewn, and what (0 poppy, 1 seeds, 2 flour).
var strewn: Array[Vector3] = []
## How brown each side is: 0 = raw, 1 = golden, 2 = coal.
var brown := Vector2.ZERO


func _init(p_kind := OWN, ready := false) -> void:
	kind = p_kind
	if ready:
		for g: PackedVector2Array in goals(kind):
			begin_stroke()
			for p: Vector2 in g:
				extend(p)
			end_stroke()
		brown = Vector2.ONE


## The golden lines of a kind.
static func goals(p_kind: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match p_kind:
		LOAF:
			for one: Array in [[-0.045, 0.0], [0.045, 0.0], [-0.045, 1.0], [0.045, 1.0]]:
				var line := PackedVector2Array()
				for i: int in 21:
					var t := lerpf(-0.115, 0.115, i / 20.0)
					line.append(Vector2(one[0], t) if one[1] == 0.0 else Vector2(t, one[0]))
				out.append(line)
		BRAID:
			for s: int in 3:
				var line := PackedVector2Array()
				for i: int in 61:
					var x := lerpf(-0.235, 0.235, i / 60.0)
					# the ends come together
					line.append(Vector2(x, 0.058 * sin(_braid(x, s)) * sqrt(clampf(1.0 - pow(absf(x) / 0.245, 6.0), 0.0, 1.0))))
				out.append(line)
		PRETZEL:
			var c: Array[Vector2] = [Vector2(0.105, -0.13), Vector2(0.05, -0.055), Vector2(0.0, 0.0), Vector2(-0.05, 0.085), Vector2(-0.12, 0.135), Vector2(-0.195, 0.09), Vector2(-0.205, -0.02), Vector2(-0.135, -0.12), Vector2(0.0, -0.155)]
			for i: int in range(c.size() - 2, -1, -1):
				c.append(Vector2(-c[i].x, c[i].y))
			var line := PackedVector2Array()
			for i: int in c.size() - 1:
				for k: int in 7:
					line.append(c[i].cubic_interpolate(c[i + 1], c[maxi(i - 1, 0)], c[mini(i + 2, c.size() - 1)], k / 7.0))
			line.append(c[-1])
			out.append(line)
	return out


static func _braid(x: float, s: int) -> float:
	return x * 24.0 + s * TAU / 3.0


static func length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in range(1, line.size()):
		sum += line[i].distance_to(line[i - 1])
	return sum


## How much dough is laid already (m).
func laid() -> float:
	var sum := 0.0
	for s: PackedVector2Array in strokes:
		sum += length(s)
	return sum


# --- hands ------------------------------------------------------------------------------------------------------

func begin_stroke() -> void:
	strokes.append(PackedVector2Array())
	heights.append(PackedFloat32Array())
	meant.append(-1)


## On to there, in even steps.
func extend(to: Vector2) -> void:
	to = to.clamp(-EDGE, EDGE)
	if kind == LOAF:
		to = to.limit_length(ROUND * 0.86)
	var line := strokes[-1]
	if line.is_empty():
		line.append(to)
	while line[-1].distance_to(to) >= STEP:
		if kind != LOAF and laid() >= DOUGH:
			break
		line.append(line[-1].move_toward(to, STEP))
		strokes[-1] = line
	strokes[-1] = line
	while heights[-1].size() < line.size():
		heights[-1].append(_lies(strokes.size() - 1, heights[-1].size()))


## Returns whether it stays: a scrap does not, nor does one that leads nowhere near a golden line.
func end_stroke() -> bool:
	var line := strokes[-1]
	if kind == OWN:
		if length(line) >= 0.025:
			return true
		drop()
		return false
	var all := goals(kind)
	var best := -1
	var least := 0.06
	for i: int in all.size():
		if i in meant:
			continue
		var d := apart(all[i], line)
		if d < least:
			least = d
			best = i
	if best < 0 or length(line) < length(all[best]) * 0.6:
		drop()
		return false
	meant[-1] = best
	return true


func drop() -> void:
	if strokes.is_empty():
		return
	strokes.pop_back()
	heights.pop_back()
	meant.pop_back()


## How far a goal is from what was laid, from each of its points to the nearest one (m).
static func apart(goal: PackedVector2Array, line: PackedVector2Array) -> float:
	if line.is_empty():
		return INF
	var sum := 0.0
	for g: Vector2 in goal:
		var d := INF
		for p: Vector2 in line:
			d = minf(d, g.distance_squared_to(p))
		sum += sqrt(d)
	return sum / goal.size()


func complete() -> bool:
	return laid() > 0.15 if kind == OWN else strokes.size() >= goals(kind).size()


## 1 = just as it should be; something of one's own only needs some dough.
func likeness() -> float:
	if kind == OWN:
		return clampf(laid() / 0.6, 0.0, 1.0)
	var all := goals(kind)
	var sum := 0.0
	for i: int in strokes.size():
		if meant[i] >= 0:
			sum += clampf(1.0 - maxf(apart(all[meant[i]], strokes[i]) - 0.005, 0.0) / 0.035, 0.0, 1.0)
	return sum / all.size()


## Strewn there, if there is anything to lie on.
func strew(at: Vector2, what: int) -> bool:
	if strewn.size() >= STREWN or surface(at) <= 0.0:
		return false
	strewn.append(Vector3(at.x, at.y, what))
	return true


# --- its height -------------------------------------------------------------------------------------------------

## The middle of a rope at a point of it: over whatever lies there already.
func _lies(stroke: int, point: int) -> float:
	var p := strokes[stroke][point]
	if kind == BRAID:
		# over and under the two others in turn, wherever it was laid
		return THICK + 0.014 * (1.0 + cos(2.0 * _braid(p.x, stroke % 3) + 0.6))
	var y := THICK
	for s: int in stroke + 1:
		var end := strokes[s].size() if s < stroke else point - 9
		for i: int in end:
			var d := strokes[s][i].distance_to(p)
			if d < THICK * 1.9:
				y = maxf(y, heights[s][i] + THICK * 1.35 * sqrt(1.0 - pow(d / (THICK * 1.9), 2.0)))
	return minf(y, THICK * 4.0)


## The top at that place (0 = the table).
func surface(at: Vector2) -> float:
	if kind == LOAF:
		var t := at.length() / ROUND
		return dome(t) * HIGH if t < 0.97 else 0.0
	var y := 0.0
	for s: int in strokes.size():
		for i: int in strokes[s].size():
			var d := strokes[s][i].distance_to(at)
			if d < THICK * 0.92:
				y = maxf(y, heights[s][i] + sqrt(THICK * THICK - d * d))
	return y


static func dome(t: float) -> float:
	return sqrt(maxf(1.0 - pow(t, 2.6), 0.0))


## The cuts as dots.
func cuts() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(DOTS * DOTS)
	if kind == LOAF:
		for line: PackedVector2Array in strokes:
			for i: int in line.size():
				for k: int in 2:
					var p := line[i].lerp(line[maxi(i - 1, 0)], k * 0.5) / (2.0 * ROUND) + Vector2(0.5, 0.5)
					out[clampi(floori(p.y * DOTS), 0, DOTS - 1) * DOTS + clampi(floori(p.x * DOTS), 0, DOTS - 1)] = 255
	return out


# --- saved ------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var lines: Array = []
	for s: PackedVector2Array in strokes:
		var mm: Array = []
		for p: Vector2 in s:
			mm.append(roundi(p.x * 1000.0))
			mm.append(roundi(p.y * 1000.0))
		lines.append(mm)
	var bits: Array = []
	for s: Vector3 in strewn:
		bits.append_array([roundi(s.x * 1000.0), roundi(s.y * 1000.0), roundi(s.z)])
	return {"kind": kind, "lines": lines, "bits": bits, "brown": [roundi(brown.x * 100.0), roundi(brown.y * 100.0)]}


static func from_dict(d: Dictionary) -> BakedLoaf:
	var out := BakedLoaf.new(clampi(int(d.get("kind", OWN)), 0, OWN))
	for mm: Array in (d.get("lines", []) as Array).slice(0, MOST):
		out.begin_stroke()
		for i: int in range(0, mini(mm.size(), 1000) - 1, 2):
			out.strokes[-1].append(Vector2(float(mm[i]), float(mm[i + 1])) / 1000.0)
			out.heights[-1].append(out._lies(out.strokes.size() - 1, out.heights[-1].size()))
		out.meant[-1] = out.strokes.size() - 1
	var bits: Array = d.get("bits", [])
	for i: int in range(0, mini(bits.size(), STREWN * 3) - 2, 3):
		out.strewn.append(Vector3(float(bits[i]) / 1000.0, float(bits[i + 1]) / 1000.0, clampi(int(bits[i + 2]), 0, 2)))
	var b: Array = d.get("brown", [100, 100])
	if b.size() == 2:
		out.brown = Vector2(float(b[0]), float(b[1])) / 100.0
	return out
