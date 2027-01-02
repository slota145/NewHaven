class_name ThrownPot
extends RefCounted
## A pot as it stands on the wheel (Throwing): how wide it is at each height, how high it is, and what is painted on it, dot by
## dot. Everything about it is the player's own, so it is saved with all of that (to_dict) and looks the same on the bench.

## Rings from the foot to the rim, and the dots of the painting: around, and from the foot to the rim.
const RINGS := 25
const AROUND := 48
const UP := 24
const THIN := 0.028
const WIDE := 0.2
const LOW := 0.05
const TALL := 0.44
const BOWL := 0
const JUG := 1
const VASE := 2
const OWN := 3
const TITLES: Array[String] = ["Miska", "Dzban", "Wazon", "Własny pomysł"]
## Goals: how high, and how wide at equal steps from the foot to the rim (m).
const HIGH: Array[float] = [0.15, 0.31, 0.36, 0.0]
const GOALS: Array[Array] = [
	[0.065, 0.088, 0.117, 0.14, 0.157, 0.168, 0.175],
	[0.07, 0.1, 0.122, 0.124, 0.1, 0.062, 0.056, 0.07],
	[0.058, 0.052, 0.072, 0.1, 0.108, 0.088, 0.055, 0.04, 0.043, 0.075]]
## The paints: 1 = white, 2 = blue, 3 = green, 4 = yellow; 0 = none.
const PAINTS: Array[Color] = [Color("#c0633f"), Color("#f4ead2"), Color("#234f9c"), Color("#3f7f4c"), Color("#e0a63a")]
## Stamps, from the top down; seen from outside the dots run from the right to the left.
const GULL: Array[String] = ["##.....##", ".###.###.", "...###...", "....#...."]
const SHIP: Array[String] = ["....#....", "...##.#..", "..###.##.", ".####.##.", "....#.#..", "#########", ".#######."]

var kind := OWN
var high := 0.11
var radii: Array[float] = []
var paint := PackedByteArray()


func _init(p_kind := OWN, ready := false) -> void:
	kind = p_kind
	paint.resize(AROUND * UP)
	lump()
	if ready and kind != OWN:
		high = HIGH[kind]
		for i: int in RINGS:
			radii[i] = goal(kind, i / (RINGS - 1.0))


## A lump of clay.
func lump() -> void:
	high = 0.11
	radii.clear()
	for i: int in RINGS:
		var t := i / (RINGS - 1.0)
		radii.append(0.105 * sqrt(maxf(1.0 - 0.72 * t * t, 0.0)))


## How wide that kind is at a share of its height.
static func goal(p_kind: int, t: float) -> float:
	var all: Array = GOALS[p_kind]
	var f := clampf(t, 0.0, 1.0) * (all.size() - 1)
	var i := mini(floori(f), all.size() - 2)
	# round, not with corners
	return cubic_interpolate(all[i], all[i + 1], all[maxi(i - 1, 0)], all[mini(i + 2, all.size() - 1)], f - i)


func radius(t: float) -> float:
	var f := clampf(t, 0.0, 1.0) * (RINGS - 1)
	var i := mini(floori(f), RINGS - 2)
	return lerpf(radii[i], radii[i + 1], f - i)


## How thick the wall is: the more there is of it the thinner.
func wall() -> float:
	var sum := 0.0
	for r: float in radii:
		sum += r
	return clampf(0.00031 / maxf(sum / RINGS * high, 0.001), 0.006, 0.05)


## 1 = just as it should be; something of one's own only has to be smooth and bigger than a lump.
func likeness() -> float:
	if kind == OWN:
		var bumps := 0.0
		for i: int in range(1, RINGS - 1):
			bumps += absf(radii[i + 1] - 2.0 * radii[i] + radii[i - 1])
		var grown := smoothstep(0.06, 0.16, high + absf(radii[RINGS - 1] - 0.055))
		return clampf(1.0 - maxf(bumps - 0.07, 0.0) * 5.0, 0.0, 1.0) * lerpf(0.5, 1.0, grown)
	var off := 0.0
	for i: int in RINGS:
		off += absf(radii[i] - goal(kind, i / (RINGS - 1.0)))
	return clampf(1.0 - maxf(off / RINGS - 0.004, 0.0) / 0.055 - maxf(absf(high - HIGH[kind]) - 0.012, 0.0) / 0.22, 0.0, 1.0)


# --- hands ------------------------------------------------------------------------------------------------------

## The wall at that share of the height gives way to a hand there; much: m at most.
func press(t: float, to: float, much: float) -> void:
	to = clampf(to, THIN, WIDE)
	for i: int in RINGS:
		var d := (i / (RINGS - 1.0) - t) / 0.13
		var near := exp(-d * d)
		if near > 0.02:
			radii[i] += clampf(to - radii[i], -much, much) * near
	_smooth()


## The rim is drawn to a place.
func draw_rim(y: float, to: float, much: float) -> void:
	high = clampf(high + clampf(y - high, -much, much), LOW, TALL)
	press(1.0, to, much * 0.8)


## Clay has no steps.
func _smooth() -> void:
	const STEEP := 0.022
	for i: int in range(1, RINGS):
		radii[i] = clampf(radii[i], radii[i - 1] - STEEP, radii[i - 1] + STEEP)
	var before := radii.duplicate()
	for i: int in range(1, RINGS - 1):
		radii[i] = lerpf(before[i], (before[i - 1] + before[i + 1]) * 0.5, 0.12)


## It sinks into itself.
func slump() -> void:
	high = maxf(high * 0.68, LOW + 0.02)
	var sum := 0.0
	for r: float in radii:
		sum += r
	for i: int in RINGS:
		radii[i] = clampf(lerpf(radii[i], sum / RINGS, 0.45) * (1.22 - 0.25 * i / RINGS), THIN, WIDE)
	_smooth()


# --- paint ------------------------------------------------------------------------------------------------------

func dot(x: int, y: int, colour: int) -> void:
	if y >= 0 and y < UP:
		paint[y * AROUND + posmod(x, AROUND)] = colour


func stamp(x: int, y: int, what: Array[String], colour: int) -> void:
	for row: int in what.size():
		for i: int in what[row].length():
			if what[row][i] == "#":
				@warning_ignore("integer_division")
				dot(x + what[row].length() / 2 - i, y + what.size() / 2 - row, colour)


func wash() -> void:
	paint.fill(0)


func painted() -> int:
	return paint.size() - paint.count(0)


# --- saved ------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var mm: Array = []
	for r: float in radii:
		mm.append(roundi(r * 1000.0))
	var dots := ""
	for d: int in paint:
		dots += str(d)
	return {"kind": kind, "high": roundi(high * 1000.0), "wide": mm, "dots": dots if painted() else ""}


static func from_dict(d: Dictionary) -> ThrownPot:
	var pot := ThrownPot.new(clampi(int(d.get("kind", OWN)), 0, OWN))
	pot.high = clampf(float(d.get("high", 110)) / 1000.0, LOW, TALL)
	var mm: Array = d.get("wide", [])
	if mm.size() == RINGS:
		for i: int in RINGS:
			pot.radii[i] = clampf(float(mm[i]) / 1000.0, 0.01, WIDE)
	var dots := String(d.get("dots", ""))
	if dots.length() == pot.paint.size():
		for i: int in dots.length():
			pot.paint[i] = clampi(dots.unicode_at(i) - 48, 0, PAINTS.size() - 1)
	return pot
