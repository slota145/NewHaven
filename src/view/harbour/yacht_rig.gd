class_name YachtRig
extends ShipRig
## One gaff sail with the golden crowned ship on it, two triangular ones, all with a deep blue edge, and a pennant that is
## longer than anybody needs.

const JIB: Array[Vector3] = [Vector3(0, 2.2, 6.3), Vector3(0, 5.5, -4.4), Vector3(0, -0.15, -2.8)]
const STAYSAIL: Array[Vector3] = [Vector3(0, 1.95, 4.75), Vector3(0, 4.5, -3.3), Vector3(0, 0.15, -2.75)]
const THROAT := 3.3
const PEAK := Vector2(5.0, -3.0)
const CLEW := Vector2(0.35, -4.6)
const BELLY := 0.4
const EDGE := Color("#2c4f97", 1.0)
## Size of the squares the golden ship is made of (m).
const STITCH := 0.118

static var _made: Array[ArrayMesh] = []

var _main := GaffSail.new()
var _jib: MeshInstance3D
var _staysail: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _made.is_empty():
		var four: Array[Vector3] = [Vector3(0, THROAT, 0), Vector3(0, PEAK.x, PEAK.y), Vector3(0, CLEW.x, CLEW.y), Vector3.ZERO]
		_made = [sheet(_head(JIB), 0.32, false), sheet(_head(STAYSAIL), 0.3, false), sheet(four, BELLY, true), SchoonerRig.streamer(40)]
	var sails := cloth(water_y, &"swell", 0.05)
	add_child(_main)
	_main.setup(THROAT, PEAK, CLEW, 0.0, wood, sails)
	_main.position = Vector3(0, YachtLook.BOOM, YachtLook.MAST_Z - 0.15)
	_main.sew(_made[2])
	_jib = SchoonerRig._part(self, _made[0], sails)
	_staysail = SchoonerRig._part(self, _made[1], sails)
	_jib.position = JIB[0]
	_staysail.position = STAYSAIL[0]
	pennant = SchoonerRig._part(self, _made[3], cloth(water_y, &"wave", 0.12))
	pennant.position = Vector3(0, YachtLook.MAST_TOP - 0.45, YachtLook.MAST_Z - 0.1)
	pennant_size = 1.1


func pose(k: float, out: float) -> void:
	_main.pose(k, out)
	_staysail.basis = CutterRig._between(CutterMesh.furled_head(STAYSAIL), smoothstep(0.3, 0.8, k))
	_jib.basis = CutterRig._between(CutterMesh.furled_head(JIB), smoothstep(0.5, 1.0, k))


static func _head(c: Array[Vector3]) -> Array[Vector3]:
	return [Vector3.ZERO, c[1], c[2], c[2] * 0.06]


## Cloth between four corners as in ShipMesh._sheet, its back edge blue; with a ship on both sides of it.
static func sheet(corners: Array[Vector3], belly: float, ship: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	const N := 12
	var at := func(u: float, v: float) -> Vector3:
		return corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v) + Vector3(belly * sin(PI * u) * sin(PI * v), 0, 0)
	var steps: Array[float] = []
	for c: int in N:
		steps.append(c / float(N) * 0.94)
	steps.append_array([0.94, 1.0] as Array[float])
	for r: int in N:
		for c: int in steps.size() - 1:
			var a: Vector3 = at.call(steps[c], r / float(N))
			var b: Vector3 = at.call(steps[c + 1], r / float(N))
			var d: Vector3 = at.call(steps[c + 1], (r + 1) / float(N))
			var e: Vector3 = at.call(steps[c], (r + 1) / float(N))
			var normal := (d - a).cross(e - b).normalized()
			if normal != Vector3.ZERO:
				m.quad(a, b, d, e, normal, EDGE if c == steps.size() - 2 else ShipMesh.CLOTH[c % 3])
	if not ship:
		return m.build()
	# where on the sail a place (z, y) is, found step by step
	var where := func(p: Vector2) -> Vector3:
		var u := 0.5
		var v := 0.5
		for i: int in 8:
			var here: Vector3 = at.call(u, v)
			var du: Vector3 = (at.call(u + 0.01, v) - here) * 100.0
			var dv: Vector3 = (at.call(u, v + 0.01) - here) * 100.0
			var miss := p - Vector2(here.z, here.y)
			var det := du.z * dv.y - du.y * dv.z
			u += (miss.x * dv.y - miss.y * dv.z) / det
			v += (miss.y * du.z - miss.x * du.y) / det
		return at.call(u, v)
	var rows := ShipPaint.SHIP
	var middle := (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
	var corner := Vector2(middle.z + rows[0].length() * STITCH * 0.5, middle.y + rows.size() * STITCH * 0.5)
	for r: int in rows.size():
		for c: int in rows[r].length():
			var what := rows[r][c]
			if what == ".":
				continue
			var p: Array[Vector3] = []
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				p.append(where.call(corner - Vector2(c + o.x, r + o.y) * STITCH))
			for s: int in [-1, 1]:
				var off := Vector3(0.035 * s, 0, 0)
				m.quad(p[0] + off, p[1] + off, p[2] + off, p[3] + off, Vector3(s, 0, 0), ShipMesh.SHIP_GOLD if what == "d" else ShipMesh.SHIP_LIGHT if what == "c" else ShipMesh.FLAG_GOLD)
	return m.build()
