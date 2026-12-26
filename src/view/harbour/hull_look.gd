class_name HullLook
extends ShipLook
## A ship drawn from its lines: a kind of ship says how wide the hull is at a place, how high its rail and its decks are,
## and what is on them; keel, ribs, battens, planks and decks follow from that, stage by stage (ShipOrder.STAGE_TEXT).

const V := 0.15
const HULL: Array[Color] = CutterMesh.HULL
const FRESH: Array[Color] = CutterMesh.FRESH
const TAR: Array[Color] = CutterMesh.TAR
const FRAME := CutterMesh.FRAME
const FRAME_DARK := CutterMesh.FRAME_DARK
const RAIL := CutterMesh.RAIL
const DARK := CutterMesh.DARK
const ROPE := CutterMesh.ROPE
const MAST := ShipMesh.MAST
const GOLD := ShipMesh.GOLD
const IRON := ShipMesh.IRON
const LIGHT := ShipMesh.LIGHT

## Lowest row of planks, ends of the hull (z), and the ends of the keel.
var keel := -1.2
var stern_end := -5.9
var bow_end := 6.0
var keel_ends := Vector2(-4.9, 4.0)
## Highest place of the hull.
var highest := 3.0
var ribs := 18
## The hold: open through the deck.
var hatch := Rect2()


# --- the lines, for a kind of ship to say ---------------------------------------------------------------------

func bow_at(_y: float) -> float:
	return bow_end


func stern_at(_y: float) -> float:
	return stern_end


## Top of the rail.
func top(_z: float) -> float:
	return 1.8


## Height of the deck.
func deck(_z: float) -> float:
	return 1.2


## Colour of a row of planks once it is painted.
func paint(_y: float, _z: float, row: int) -> Color:
	return HULL[row % 3]


## Everything else on board; k: 0..1 how much of it.
func fittings(_m: MeshBuilder, _k: float) -> void:
	pass


# --- built from them ------------------------------------------------------------------------------------------

func half_width(y: float, z: float) -> float:
	var w := side(y, z)
	return maxf(roundf(w / V) * V, V) if w > 0.0 else 0.0


static func part(built: float, stage: int) -> float:
	return clampf(built - stage, 0.0, 1.0)


func hull(built: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_spine(m, part(built, 0), built > 5.3)
	if built > 1.0 and built < 6.0:
		_ribs(m, part(built, 1), part(built, 2))
	if built > 2.4 and built < 5.0:
		_battens(m, part(built, 2))
	if built > 3.0:
		_shell(m, part(built, 3) * 0.5 + part(built, 4) * 0.5, part(built, 5))
	if built > 2.6 and built < 6.0:
		_beams(m)
	if built > 5.0:
		_decks(m, part(built, 5))
	if built > 5.55:
		fittings(m, part(built, 5))
	return m.build()


## The keel, then the curved posts of the bow and the stern.
func _spine(m: MeshBuilder, k: float, tarred: bool) -> void:
	var long := clampf(k * 2.0, 0.15, 1.0)
	m.box(Vector3(-0.13, foot, keel_ends.x), Vector3(0.13, keel + 0.12, lerpf(keel_ends.x, keel_ends.y, long)), TAR[0] if tarred else FRAME_DARK, true)
	for end: int in 2:
		if k < (0.6 if end else 0.8):
			continue
		var tall := top(bow_end - 0.1 if end else stern_end + 0.1) + 0.2
		var last := Vector3(0, keel - 0.05, keel_ends.y - 0.1 if end else keel_ends.x + 0.1)
		for i: int in range(1, 11):
			var y := lerpf(keel, tall, i / 10.0)
			var p := Vector3(0, y, bow_at(y) + 0.05 if end else stern_at(y) - 0.02)
			m.beam(last, p, 0.24, FRAME)
			last = p


func rib_places() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i: int in ribs:
		out.append(lerpf(stern_end + 0.8, bow_end - 1.2, i / (ribs - 1.0)))
	return out


## Every second rib in the first stage, from the stern to the bow, the others in the next.
func _ribs(m: MeshBuilder, first: float, second: float) -> void:
	var places := rib_places()
	for i: int in places.size():
		var k := first if i % 2 == 0 else second * 1.7
		if (i + 1) / float(places.size()) > k + 0.02:
			continue
		var z := places[i]
		for s: int in [-1, 1]:
			var last := Vector3(0, keel + 0.06, z)
			for j: int in 10:
				var y := keel + 0.03 + pow(j / 9.0, 1.35) * (top(z) - keel + 0.12)
				var p := Vector3(s * maxf(side(minf(y, top(z) - 0.05), z) - 0.13, 0.05), y, z)
				if p.distance_to(last) > 0.12:
					m.beam(last, p, 0.13, FRAME if i % 2 == 0 else FRAME.lightened(0.05))
					last = p


## Long thin laths along the ribs.
func _battens(m: MeshBuilder, k: float) -> void:
	const ROWS := 5
	for r: int in ROWS:
		if 0.4 + r * 0.12 > k:
			continue
		for s: int in [-1, 1]:
			var last := Vector3.INF
			for i: int in 25:
				var z := lerpf(stern_end + 0.4, bow_end - 0.2, i / 24.0)
				var y := lerpf(keel + 0.35, top(z) - 0.15, r / (ROWS - 1.0))
				var w := side(y, z)
				if w <= 0.0:
					continue
				var p := Vector3(s * w, y, z)
				# the rail makes a step at a raised deck, a lath does not
				if last != Vector3.INF and absf(p.y - last.y) < 0.4:
					m.beam(last, p, 0.07, FRESH[r % 3])
				last = p


## Beams across, on which the decks will lie.
func _beams(m: MeshBuilder) -> void:
	for z: float in rib_places():
		var y := deck(z)
		var w := side(y - 0.1, z) - 0.1
		if w > 0.2 and not (z > hatch.position.y - 0.1 and z < hatch.end.y + 0.1):
			m.box(Vector3(-w, y - 0.17, z - 0.06), Vector3(w, y - 0.03, z + 0.06), FRAME, true)


## The planking: share = how much of its height is on, painted = how far tar and paint have come up.
func _shell(m: MeshBuilder, share: float, painted: float) -> void:
	var from := floori(stern_end / V) - 1
	var to := ceili(bow_end / V) + 1
	var rows := ceili((highest - keel) / V)
	var laid := ceili(share * rows)
	var below := PackedFloat32Array()
	below.resize(to - from + 1)
	for r: int in rows + 1:
		var y := keel + r * V
		var here := PackedFloat32Array()
		for i: int in range(from, to + 1):
			var z := (i + 0.5) * V
			here.append(half_width(y + V * 0.5, z) if y + 0.01 < top(z) and r < laid else 0.0)
		var start := 0
		for k: int in here.size():
			var w := here[k]
			var z := (from + k) * V
			var middle := z + V * 0.5
			var over := y + 0.01 > deck(middle)
			var color := _color(y, middle, r, painted)
			var next := here[k + 1] if k + 1 < here.size() else 0.0
			# sides, in runs of the same width, deck and colour
			if next != w or k + 1 == here.size() or deck(middle + V) != deck(middle) or _color(y, middle + V, r, painted) != color:
				if w > 0.0:
					var z0 := (from + start) * V
					var z1 := z + V
					for s: int in [-1, 1]:
						m.quad(Vector3(s * w, y, z0), Vector3(s * w, y, z1), Vector3(s * w, y + V, z1), Vector3(s * w, y + V, z0), Vector3(s, 0, 0), color)
						if over and painted > 0.0:  # the inner side of the rail
							m.quad(Vector3(s * (w - V), y, z0), Vector3(s * (w - V), y, z1), Vector3(s * (w - V), y + V, z1), Vector3(s * (w - V), y + V, z0), Vector3(-s, 0, 0), RAIL)
				start = k + 1
			if next != w:
				var wide := maxf(w, next)
				var narrow := minf(w, next)
				# the rail goes round the deck; only the ends of the ship are closed
				var ends := side(y, middle + V if next == 0.0 else middle) <= 0.0
				if over and narrow > 0.0:
					if painted > 0.0:  # the corner of its inner side
						for s: int in [-1, 1]:
							m.quad(Vector3(s * (narrow - V), y, z + V), Vector3(s * (wide - V), y, z + V), Vector3(s * (wide - V), y + V, z + V), Vector3(s * (narrow - V), y + V, z + V),
								Vector3(0, 0, -1 if w > next else 1), RAIL)
				elif over and not ends:
					narrow = wide - V
				elif over and painted > 0.0:
					var inner := z + V + (V if next > w else -V)
					for s: int in [-1, 1]:
						m.quad(Vector3(0, y, inner), Vector3(s * wide, y, inner), Vector3(s * wide, y + V, inner), Vector3(0, y + V, inner), Vector3(0, 0, 1 if next > w else -1), RAIL)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z + V), Vector3(s * wide, y, z + V), Vector3(s * wide, y + V, z + V), Vector3(s * narrow, y + V, z + V),
						Vector3(0, 0, 1 if w > next else -1), color if w > next else _color(y, middle + V, r, painted))
			# ledges between the rows
			var under := below[k]
			if under != w:
				var wide := maxf(w, under)
				var narrow := maxf(minf(w, under), wide - V if under > w and w == 0.0 else 0.0)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z), Vector3(s * wide, y, z), Vector3(s * wide, y, z + V), Vector3(s * narrow, y, z + V),
						Vector3.UP if under > w else Vector3.DOWN, (RAIL if painted > 0.6 else FRESH[1]) if over and w == 0.0 else color)
		below = here


func _color(y: float, z: float, row: int, painted: float) -> Color:
	# the colour comes up from the keel
	if painted < 1.0 and (y - keel) / (highest - keel) > painted * 1.05 - 0.02:
		return FRESH[row % 3]
	return TAR[row % 3] if y < 0.05 else paint(y, z, row)


func _decks(m: MeshBuilder, k: float) -> void:
	var far := lerpf(stern_end, bow_end, clampf(k * 2.2, 0.0, 1.0))
	for i: int in range(floori(stern_end / V), ceili(bow_end / V)):
		var z := (i + 0.5) * V
		if z > far:
			break
		var y := deck(z)
		var w := half_width(y + 0.05, z) - V
		if w <= 0.0:
			continue
		var x := -w
		while x < w - 0.01:
			var to := minf((floorf(x / 0.3 + 0.001) + 1.0) * 0.3, w)
			var c := ShipMesh.DECK_COLORS[absi(hash(Vector2i(roundi(floorf(x / 0.3 + 0.001)), floori((i + 200) / 14.0)))) % 3]
			if not hatch.has_point(Vector2((x + to) * 0.5, z)):
				m.quad(Vector3(x, y, i * V), Vector3(to, y, i * V), Vector3(to, y, (i + 1) * V), Vector3(x, y, (i + 1) * V), Vector3.UP, c)
			x = to


## The open hold: its frame, dark sides and the floor well above the water.
func _hatch(m: MeshBuilder, y: float, floor_y: float) -> void:
	var lo := Vector3(hatch.position.x, 0, hatch.position.y)
	var hi := Vector3(hatch.end.x, 0, hatch.end.y)
	m.box(Vector3(lo.x, floor_y - 0.06, lo.z), Vector3(hi.x, floor_y, hi.z), RAIL.darkened(0.2))
	for s: int in [-1, 1]:
		var x := lo.x if s < 0 else hi.x
		m.quad(Vector3(x, floor_y, lo.z), Vector3(x, floor_y, hi.z), Vector3(x, y, hi.z), Vector3(x, y, lo.z), Vector3(-s, 0, 0), RAIL.darkened(0.3))
		var z := lo.z if s < 0 else hi.z
		m.quad(Vector3(lo.x, floor_y, z), Vector3(hi.x, floor_y, z), Vector3(hi.x, y, z), Vector3(lo.x, y, z), Vector3(0, 0, -s), RAIL.darkened(0.4))
		m.box(Vector3(minf(x, x + s * 0.15), y - 0.02, lo.z - 0.15), Vector3(maxf(x, x + s * 0.15), y + 0.2, hi.z + 0.15), RAIL)
		m.box(Vector3(lo.x, y - 0.02, minf(z, z + s * 0.15)), Vector3(hi.x, y + 0.2, maxf(z, z + s * 0.15)), RAIL)


static func _barrel(m: MeshBuilder, at: Vector3, size := 0.24, tall := 0.62) -> void:
	m.box(at - Vector3(size, 0, size), at + Vector3(size, tall, size), HULL[2])
	for y: float in [0.1, tall - 0.18]:
		m.box(at + Vector3(-size - 0.03, y, -size - 0.03), at + Vector3(size + 0.03, y + 0.08, size + 0.03), IRON, true)


static func _lamp(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.12, 0, -0.12), at + Vector3(0.12, 0.05, 0.12), DARK, true)
	m.box(at + Vector3(-0.09, 0.05, -0.09), at + Vector3(0.09, 0.28, 0.09), LIGHT)
	m.box(at + Vector3(-0.13, 0.28, -0.13), at + Vector3(0.13, 0.35, 0.13), DARK, true)


## Foam along the waterline, lying on the water.
func foam() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in range(floori(stern_end / V), ceili(bow_end / V)):
		var z := i * V
		var w := half_width(0.05, z + V * 0.5)
		if w <= 0.0:
			continue
		var wide := 0.12 + 0.16 * RegionGenerator.hash01(911, i, 1)
		for s: int in [-1, 1]:
			m.quad(Vector3(s * (w - V), 0, z), Vector3(s * (w + wide), 0, z), Vector3(s * (w + wide), 0, z + V), Vector3(s * (w - V), 0, z + V), Vector3.UP, Color(0.93, 0.98, 0.97, 0.75))
	return m.build()


## A board for the name on the planks between two places of the bow.
func _board_at(s: int, y: float, from: float, to: float) -> Transform3D:
	var a := Vector3(s * (side(y, from) + 0.16), y + 0.05, from)
	var b := Vector3(s * (side(y, to) + 0.16), y + 0.12, to)
	var ahead := (b - a).normalized()
	# the text runs towards the stern on its right side, towards the bow on its left
	var right := -ahead if s > 0 else ahead
	return Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)).orthonormalized(), (a + b) * 0.5)


func boards() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		var plank := MeshBuilder.new()
		var half := name_width * 0.5 + 0.08
		plank.box(Vector3(-half, -0.17, -0.12), Vector3(half, 0.17, 0.0), FRAME_DARK, true)
		m.append(plank, name_board(s))
	return m.build()
