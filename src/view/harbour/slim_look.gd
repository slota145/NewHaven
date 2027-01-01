class_name SlimLook
extends HullLook
## The long, low warships of the big yard, three masts and no castles: the frigate and the corvette
## (assets/concepts/ships/frigate_v01.jpg, corvette_v01.jpg) say how long, how high and how many of everything.

const BLUE: Array[Color] = [Color("#27427c", 0.0), Color("#233b70", 0.0), Color("#2b4886", 0.0)]
const TRIM := Color("#d9a83a", 0.0)
const TRIM_DARK := Color("#b98a2e", 0.0)
const TRIM_LIGHT := Color("#efc65a", 0.0)

## Half of its width, the deck and the slightly higher one behind stern_from, and the rail above them.
var beam := 3.4
var main_deck := 2.25
var stern_deck := 2.85
var stern_from := -6.4
var rail_high := 0.9
## How much the rail rises to the stern and to the bow.
var rises := Vector2(0.6, 0.6)
var bow_low := 8.2
var stern_low := -11.8
var planks: Array[Color] = HULL
## Rows of blue planks under the rail.
var blue_rows := 5
## Fore, main and mizzen mast: place along the ship, top, height of the crow's nest.
var masts: Array[Vector3] = []
var sprit := Vector3.ZERO
var sprit_foot := Vector3.ZERO
## Windows at the stern, how high over the main deck their middle is, and lanterns (x) over them.
var windows := 5
var sill := 0.62
## The planks around them.
var panel: Array[Color] = BLUE
var lights: Array[float] = []
## [mast, height of the yard, half of it, half of the sail's foot, height of the sail, sun (below 0: a cheese)] and perhaps a picture, as in GalleonRig._sail; the lower ones first.
var squares: Array[Array] = []
## The gaff sail: height of its boom; throat, peak, clew as in GaffSail.
var boom := 4.7
var gaff: Array = [3.4, Vector2(4.6, -3.6), Vector2(0.5, -5.2)]
## The mizzen carries a slanting sail instead: where its yard crosses the mast, and its shape as in CaravelRig.SAILS.
var lateen: Array = []
## Sails before the foremast as in CutterMesh.
var heads: Array[Array] = []


## Everything that follows from the lines above.
func _derive() -> void:
	name_width = 2.6
	helm = Vector3(0, stern_deck, _wheel_z() - 0.75)
	nest = Vector3(0.5, masts[1].z + 0.06, masts[1].x)
	rail = main_deck + rail_high
	streamer = Vector3(0, masts[2].y - 0.1, masts[2].x)
	mast_breaks = Vector3(masts[1].z + 2.0, masts[1].x - 2.0, masts[1].x + 2.4)
	mast_ropes = Vector2(-15.0, masts[0].x - 0.9)
	loose_ropes = Vector2.ZERO
	lantern = Vector3(0, _crest() + 0.9, stern_end - 0.1)
	lamps.clear()
	for x: float in lights:
		lamps.append(Vector3(x, _crest() + 0.05, stern_end - 0.12))


# --- lines ----------------------------------------------------------------------------------------------------

func bow_at(y: float) -> float:
	return lerpf(bow_low, bow_end, pow(clampf((y - keel) / (highest - keel - 0.3), 0.0, 1.0), 0.6))


func stern_at(y: float) -> float:
	return lerpf(stern_low, stern_low - 0.5, clampf((y - keel) / -keel, 0.0, 1.0)) if y < 0.2 else lerpf(stern_low - 0.5, stern_end, clampf((y - 0.2) / (main_deck + 0.3), 0.0, 1.0))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	if z > bow or z < stern_at(y):
		return 0.0
	var w := beam
	if z > 0.0:
		w *= pow(1.0 - pow(z / bow, 2.3), 0.64)
	elif z < -2.5:
		var t := (-2.5 - z) / (-2.5 - stern_end)
		w *= 1.0 - pow(t, 1.8) * (lerpf(0.36, 0.26, clampf(y / 2.0, 0.0, 1.0)) if y > 0.0 else lerpf(0.36, 0.95, clampf(-y / 1.6, 0.0, 1.0)))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(y / (keel - 0.12), 2.3), 0.0))
	else:
		w *= 1.0 - 0.03 * maxf(y - 1.6, 0.0)
	return maxf(w, V)


func deck(z: float) -> float:
	return stern_deck if z < stern_from else main_deck


func top(z: float) -> float:
	var up := rises.y * pow(clampf((z - 2.0) / (bow_end - 3.0), 0.0, 1.0), 1.5)
	if z < stern_from:
		up = stern_deck - main_deck + rises.x * pow(clampf((stern_from - z) / (stern_from - stern_end), 0.0, 1.0), 1.2)
	return main_deck + rail_high + ceilf(up / V - 0.3) * V


func paint(y: float, z: float, row: int) -> Color:
	# rows of planks below the rail: gold, blue, gold, wood
	var down := floori((top(z) - y) / V)
	if down == 0 or down == blue_rows + 1:
		return TRIM
	return BLUE[row % 3] if down <= blue_rows else planks[row % 3]


# --- on board -------------------------------------------------------------------------------------------------

func _wheel_z() -> float:
	return stern_from - 1.6


## The highest place of the board at the stern.
func _crest() -> float:
	return top(stern_end + 0.1) + 0.45


func fittings(m: MeshBuilder, k: float) -> void:
	_hatch(m, main_deck, main_deck - 1.0)
	_step(m)
	if k < 0.7:
		return
	_stern(m)
	_sides(m)
	if k < 0.85:
		return
	_things(m)
	_beak(m)
	_figurehead(m)


## Two stairs up to the stern deck and a railing between them.
func _step(m: MeshBuilder) -> void:
	var z := stern_from
	var w := half_width(stern_deck, z) - V
	if stern_deck - main_deck < 0.05:
		return
	m.box(Vector3(-w, main_deck, z - 0.08), Vector3(w, stern_deck + 0.02, z + 0.08), planks[1])
	m.box(Vector3(-w, stern_deck - 0.1, z - 0.12), Vector3(w, stern_deck + 0.05, z + 0.12), TRIM, true)
	for s: int in [-1, 1]:
		for i: int in 2:
			m.box(Vector3(s * (w - 0.6) - 0.45, main_deck, z + 0.08), Vector3(s * (w - 0.6) + 0.45, main_deck + (stern_deck - main_deck) * (2 - i) / 3.0, z + 0.36 + i * 0.28), ShipMesh.DECK_COLORS[i])
	var half := w - 1.2
	for i: int in 7:
		var x := lerpf(-half, half, i / 6.0)
		m.box(Vector3(x - 0.05, stern_deck, z - 0.05), Vector3(x + 0.05, stern_deck + 0.8, z + 0.05), planks[2])
	m.box(Vector3(-half - 0.08, stern_deck + 0.78, z - 0.08), Vector3(half + 0.08, stern_deck + 0.9, z + 0.08), RAIL, true)


func _stern(m: MeshBuilder) -> void:
	var z := stern_end - 0.04
	var high := top(stern_end + 0.1)
	var mid := main_deck + sill
	var half := half_width(mid, stern_end + 0.1)
	# a row of windows between two golden mouldings
	m.box(Vector3(-half - 0.05, mid - 0.6, z - 0.14), Vector3(half + 0.05, mid - 0.45, z + 0.1), TRIM, true)
	m.box(Vector3(-half, mid - 0.45, z - 0.05), Vector3(half, mid + 0.45, z + 0.05), panel[1])
	m.box(Vector3(-half - 0.05, mid + 0.42, z - 0.14), Vector3(half + 0.05, mid + 0.57, z + 0.1), TRIM, true)
	for i: int in windows:
		GalleonLook._window(m, Vector3(lerpf(-half, half, (i + 0.5) / windows), mid, z - 0.04), Vector3.FORWARD, minf(half * 2.0 / windows - 0.12, 0.72), 0.78)
	# the board over them, rounded at its top
	var steps := 3
	for i: int in steps:
		var y0 := mid + 0.57 if i == 0 else high + (i - 1) * 0.22
		var y1 := high + i * 0.22
		var w := half - 0.06 - [0.0, 0.35, 0.95][i] as float
		m.box(Vector3(-w, y0, z - 0.05), Vector3(w, y1, z + 0.12), panel[i])
		m.box(Vector3(-w - 0.06, y1 - 0.08, z - 0.1), Vector3(w + 0.06, y1 + 0.05, z + 0.16), TRIM, true)
	var c := Vector3(0, (mid + 0.62 + maxf(high, mid + 1.0)) * 0.5 + 0.1, z - 0.07)
	m.box(c - Vector3(0.2, 0.2, 0.05), c + Vector3(0.2, 0.2, 0.05), TRIM_LIGHT, true)
	for i: int in 8:
		var a := i * PI / 4.0
		var p := c + Vector3(cos(a), sin(a), 0) * 0.36
		m.box(p - Vector3(0.06, 0.06, 0.04), p + Vector3(0.06, 0.06, 0.04), TRIM, true)
	for x: float in lights:
		GalleonLook._great_lantern(m, Vector3(x, _crest() - 0.02, z - 0.08), 0.85)
	# the rudder with its irons
	m.box(Vector3(-0.12, foot + 0.05, stern_low - 1.25), Vector3(0.12, 0.5, stern_low - 0.1), planks[1], true)
	m.box(Vector3(-0.1, 0.4, stern_end - 0.12), Vector3(0.1, mid - 0.75, stern_low - 0.6), planks[1], true)
	for y: float in [keel + 0.6, keel + 1.6, 0.35, mid - 1.3]:
		m.box(Vector3(-0.15, y, stern_low - 1.1), Vector3(0.15, y + 0.11, stern_low), IRON, true)


## Along the sides: the windows of the cabin, boards for the shrouds, steps, the anchor.
func _sides(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		var y := main_deck + sill
		for i: int in 2:
			var z := stern_end + 0.75 + i * 0.85
			GalleonLook._window(m, Vector3(s * (half_width(y, z) + 0.03), y, z), Vector3(s, 0, 0), 0.62, 0.72)
		for i: int in 3:
			var mast := masts[i]
			var rope := _shroud_z(i)
			for z: float in rope:
				var w := half_width(top(z) - 0.3, z)
				m.box(Vector3(s * (w + 0.1) - 0.16, _tied(z) - 0.12, z - 0.2), Vector3(s * (w + 0.1) + 0.16, _tied(z), z + 0.2), FRAME_DARK, true)
			if i == 1:
				for n: int in floori(main_deck / 0.36):
					var up := 0.3 + n * 0.36
					var w := half_width(up, mast.x + 1.6)
					m.box(Vector3(s * w - 0.07, up, mast.x + 1.3), Vector3(s * w + 0.07, up + 0.08, mast.x + 1.9), RAIL, true)
		var z := bow_end - 2.3
		var w := half_width(main_deck - 0.2, z) + 0.13
		var low := main_deck - 1.6
		m.box(Vector3(s * w - 0.06, low, z - 0.07), Vector3(s * w + 0.06, low + 1.75, z + 0.07), IRON, true)
		m.box(Vector3(s * w - 0.06, low - 0.05, z - 0.55), Vector3(s * w + 0.06, low + 0.12, z + 0.55), IRON, true)
		for e: float in [-0.61, 0.47]:
			m.box(Vector3(s * w - 0.06, low + 0.08, z + e), Vector3(s * w + 0.06, low + 0.38, z + e + 0.14), IRON, true)
		m.box(Vector3(s * w - 0.07, low + 1.4, z - 0.4), Vector3(s * w + 0.07, low + 1.54, z + 0.4), RAIL, true)


## The wheel, gratings, barrels, coils of rope and the ship's bell.
func _things(m: MeshBuilder) -> void:
	_wheel(m)
	_gear(m)


func _wheel(m: MeshBuilder) -> void:
	var at := Vector3(0, stern_deck + 0.95, _wheel_z())
	m.box(Vector3(-0.14, stern_deck, at.z - 0.3), Vector3(0.14, at.y, at.z - 0.05), RAIL)
	for i: int in 8:
		var a := i * PI / 4.0
		var d := Vector3(cos(a), sin(a), 0)
		var e := Vector3(cos(a + PI / 4.0), sin(a + PI / 4.0), 0)
		m.beam(at, at + d * 0.68, 0.07, RAIL)
		m.beam(at + d * 0.47, at + e * 0.47, 0.1, planks[2])
	m.box(at - Vector3(0.09, 0.09, 0.11), at + Vector3(0.09, 0.09, 0.1), TRIM, true)


func _gear(m: MeshBuilder) -> void:
	for z: float in _gratings():
		m.box(Vector3(-0.75, main_deck, z - 0.55), Vector3(0.75, main_deck + 0.16, z + 0.55), RAIL)
		m.box(Vector3(-0.62, main_deck + 0.16, z - 0.42), Vector3(0.62, main_deck + 0.17, z + 0.42), DARK)
		for i: int in 5:
			m.box(Vector3(-0.58 + i * 0.27, main_deck + 0.16, z - 0.42), Vector3(-0.48 + i * 0.27, main_deck + 0.21, z + 0.42), planks[2])
		for i: int in 3:
			m.box(Vector3(-0.62, main_deck + 0.16, z - 0.36 + i * 0.3), Vector3(0.62, main_deck + 0.22, z - 0.27 + i * 0.3), planks[0])
	var w := half_width(main_deck, stern_from + 1.6) - 0.6
	for p: Vector3 in [Vector3(-w, main_deck, stern_from + 1.5), Vector3(-w + 0.6, main_deck, stern_from + 1.35)]:
		_barrel(m, p, 0.26, 0.72)
	for s: int in [-1, 1]:
		m.box(Vector3(s * (w - 0.1) - 0.28, main_deck, masts[0].x - 1.5), Vector3(s * (w - 0.1) + 0.28, main_deck + 0.15, masts[0].x - 0.94), ROPE)
		m.box(Vector3(s * 0.38 - 0.06, main_deck, masts[0].x + 1.2), Vector3(s * 0.38 + 0.06, main_deck + 1.2, masts[0].x + 1.32), RAIL)
	var b := Vector3(0, main_deck, masts[0].x + 1.26)
	m.box(b + Vector3(-0.5, 1.15, -0.09), b + Vector3(0.5, 1.27, 0.09), RAIL, true)
	m.box(b + Vector3(-0.15, 0.78, -0.15), b + Vector3(0.15, 1.1, 0.15), TRIM_LIGHT, true)
	m.box(b + Vector3(-0.2, 0.72, -0.2), b + Vector3(0.2, 0.82, 0.2), TRIM, true)
	_carriages(m)


## Guns on their carriages: from above one sees what kind of ship this is.
func _carriages(m: MeshBuilder) -> void:
	for port: Vector3 in gun_ports():
		for s: int in [-1, 1]:
			var x := s * (half_width(main_deck + 0.1, port.z) - 0.75)
			m.box(Vector3(x - 0.42, main_deck, port.z - 0.2), Vector3(x + 0.42, main_deck + 0.2, port.z + 0.2), RAIL.darkened(0.15), true)


func _gratings() -> Array[float]:
	return [stern_from + 1.8]


## Golden rails that carry the figurehead.
func _beak(m: MeshBuilder) -> void:
	var y := top(bow_end - 0.3)
	var z0 := bow_end - 1.2
	var tip := figure
	m.beam(Vector3(0, y - 1.75, bow_at(y - 1.75) - 0.1), Vector3(0, tip.y - 0.1, tip.z + 0.2), 0.3, planks[1])
	for s: int in [-1, 1]:
		for r: int in 2:
			var from := Vector3(s * half_width(y - 0.4, z0), y - 0.2 - r * 0.62, z0)
			var last := from
			for i: int in range(1, 8):
				var t := i / 7.0
				var p := Vector3(s * lerpf(absf(from.x), 0.14, pow(t, 0.8)), lerpf(from.y, tip.y - 0.05 + 0.2 * (1 - r), t) - 0.3 * sin(PI * t), lerpf(z0, tip.z + 0.25, t))
				m.beam(last, p, 0.12, TRIM if r else TRIM_LIGHT)
				if r == 0 and i % 2 == 0:
					m.beam(p, p - Vector3(0, 0.42, 0), 0.07, TRIM_DARK)
				last = p


func _figurehead(_m: MeshBuilder) -> void:
	pass


# --- masts ----------------------------------------------------------------------------------------------------

func _shroud_z(i: int) -> Array[float]:
	var out: Array[float] = []
	for n: int in 3 if i == 2 else 4:
		out.append(masts[i].x - (1.1 if i == 2 else 1.75) + n * 0.5)
	return out


## The boards on which the shrouds end.
func _tied(z: float) -> float:
	return top(z) - 0.38


func _mast_top(m: MeshBuilder, i: int) -> void:
	GalleonLook._nest(m, Vector3(0, masts[i].z, masts[i].x), ([0.72, 0.85, 0.55][i] as float) * beam / 3.4)


func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	for n: int in 3:
		# the main mast first
		var i: int = [1, 0, 2][n]
		var mast := masts[i]
		var grown := clampf((k - n * 0.18) * 2.4, 0.0, 1.0)
		if grown <= 0.0:
			continue
		var from := deck(mast.x)
		var high := lerpf(from + 1.5, mast.y, grown)
		var thick: float = [0.21, 0.23, 0.17][i] * beam / 3.4
		m.box(Vector3(-thick, from, mast.x - thick), Vector3(thick, minf(high, mast.z + 0.9), mast.x + thick), MAST)
		m.box(Vector3(-thick - 0.14, from, mast.x - thick - 0.14), Vector3(thick + 0.14, from + 0.15, mast.x + thick + 0.14), FRAME_DARK)
		if high > mast.z:
			m.box(Vector3(-thick * 0.68, mast.z, mast.x - thick * 0.68), Vector3(thick * 0.68, high, mast.x + thick * 0.68), MAST)
		for y: float in [from + 1.5, from + 3.3, mast.z - 0.9]:
			if y < high:
				m.box(Vector3(-thick - 0.05, y, mast.x - thick - 0.05), Vector3(thick + 0.05, y + 0.13, mast.x + thick + 0.05), IRON, true)
		if grown >= 1.0:
			m.box(Vector3(-0.17, mast.y, mast.x - 0.17), Vector3(0.17, mast.y + 0.18, mast.x + 0.17), TRIM, true)
		if k > 0.5:
			_mast_top(m, i)
		if k > 0.7:
			_shrouds(m, i)
	if k >= 0.4:
		m.beam(sprit_foot, sprit, 0.3, MAST)
		var band := sprit_foot.lerp(sprit, 0.4)
		m.box(band - Vector3(0.2, 0.22, 0.12), band + Vector3(0.2, 0.22, 0.12), ROPE, true)
	if k >= 0.85:
		for h: Array in heads:
			var low: Vector3 = h[0]
			var reach: Vector3 = h[1]
			m.beam(Vector3(0, low.y, low.z), Vector3(0, low.y + reach.y * 1.04, low.z + reach.z * 1.04), 0.06, ROPE)
		for stay: Array in [[Vector3(0, masts[0].z - 0.2, masts[0].x), Vector3(0, masts[1].y - 1.2, masts[1].x)], [Vector3(0, deck(masts[0].x) + 0.4, masts[0].x - 0.6), Vector3(0, masts[1].z - 0.4, masts[1].x)],
				[Vector3(0, stern_deck + 0.9, stern_from), Vector3(0, masts[2].z - 0.3, masts[2].x)], [Vector3(0, masts[1].z - 0.4, masts[1].x), Vector3(0, masts[2].y - 0.6, masts[2].x)],
				[sprit - Vector3(0, 0.1, 0.3), figure + Vector3(0, -0.3, -0.4)]]:
			m.beam(stay[0], stay[1], 0.06, ROPE)
		for s: int in [-1, 1]:
			m.beam(Vector3(s * (half_width(main_deck, stern_end + 1.0) - 0.1), top(stern_end + 1.0), stern_end + 1.0), Vector3(0, masts[1].y - 1.4, masts[1].x), 0.05, ROPE)
			m.beam(sprit.lerp(sprit_foot, 0.12), Vector3(s * half_width(main_deck + 0.4, bow_end - 2.0), main_deck + 0.7, bow_end - 2.0), 0.05, ROPE)
	return m.build()


func _shrouds(m: MeshBuilder, i: int) -> void:
	var mast := masts[i]
	for s: int in [-1, 1]:
		var feet: Array[Vector3] = []
		var to := Vector3(s * 0.38 * beam / 3.4, mast.z - 0.1, mast.x - 0.05)
		for z: float in _shroud_z(i):
			var p := Vector3(s * (half_width(top(z) - 0.3, z) + 0.2), _tied(z), z)
			feet.append(p)
			m.beam(p, to, 0.055, ROPE)
			m.box(p - Vector3(0.06, 0, 0.06), p + Vector3(0.06, 0.22, 0.06), FRAME_DARK, true)
		var rows := roundi((to.y - feet[0].y) / 0.6)
		for r: int in rows:
			var t := 0.07 + r * (0.86 / rows)
			m.beam(feet[0].lerp(to, t), feet[-1].lerp(to, t), 0.035, ROPE)
		m.beam(Vector3(s * 0.55, mast.z + 0.1, mast.x), Vector3(s * 0.1, mast.y - 1.3, mast.x), 0.045, ROPE)


func rig() -> ShipRig:
	return SlimRig.new(self)


func name_board(s: int) -> Transform3D:
	return _board_at(s, main_deck + rail_high - 0.45, bow_end - 5.4, bow_end - 2.75)


func cargo(pieces: Array[StringName]) -> ArrayMesh:
	var piles: Array[Vector3] = []
	var low := main_deck - 1.0
	for x: float in [-0.5, 0.5]:
		for z: float in [hatch.position.y + 0.6, hatch.end.y - 0.6]:
			piles.append(Vector3(x, low, z))
	var w := beam - 1.35
	for z: float in [hatch.position.y - 0.4, hatch.position.y + 0.7, hatch.position.y + 1.8]:
		piles.append(Vector3(-w, main_deck, z))
		piles.append(Vector3(w, main_deck, z))
	return BrigLook.stacked(pieces, piles, Vector3(0, main_deck + 0.5, hatch.get_center().y))


func dressing() -> Array[ArrayMesh]:
	var ropes := MeshBuilder.new()
	var cloth := MeshBuilder.new()
	var posts: Array[Vector3] = [sprit, Vector3(0, masts[0].y - 0.2, masts[0].x), Vector3(0, masts[1].y - 0.2, masts[1].x), Vector3(0, masts[2].y - 0.1, masts[2].x), Vector3(0, _crest(), stern_end)]
	ShipyardModels.pennants(ropes, cloth, posts)
	return [ropes.build(), cloth.build()]
