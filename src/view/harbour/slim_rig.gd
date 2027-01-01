class_name SlimRig
extends ShipRig
## The sails of a frigate, a corvette or a fluyt (SlimLook says which): square ones on three masts, a gaff sail or a slanting one behind, others before the
## foremast; the flag on the main mast and a pennant with the sun on the foremast.

static var _made: Dictionary[String, Array] = {}

var _look: SlimLook
var _squares: Array[MeshInstance3D] = []
var _rolls: Array[MeshInstance3D] = []
var _heads: Array[MeshInstance3D] = []
var _gaff: GaffSail
var _pivot: Node3D
var _lateen: MeshInstance3D
var _lateen_roll: MeshInstance3D


func _init(look: SlimLook = null) -> void:
	_look = look


func setup(wood: Material, water_y: float) -> void:
	var key := (_look.get_script() as Script).resource_path
	if not _made.has(key):
		_made[key] = _meshes()
	var meshes: Array = _made[key]
	var canvas := cloth(water_y, &"swell", 0.07)
	var n := _look.squares.size()
	for i: int in n:
		var mast: Vector3 = _look.squares[i][0]
		var at := Vector3(0, _look.squares[i][1], mast.x + 0.4)
		GalleonRig._part(self, meshes[i * 3], wood, at)
		_squares.append(GalleonRig._part(self, meshes[i * 3 + 1], canvas, at))
		_rolls.append(GalleonRig._part(self, meshes[i * 3 + 2], wood, at))
	for h: Array in _look.heads:
		_heads.append(GalleonRig._part(self, meshes[n * 3 + _heads.size()], canvas, h[0]))
	var rest := n * 3 + _heads.size()
	if _look.lateen.is_empty():
		_gaff = GaffSail.new()
		add_child(_gaff)
		_gaff.setup(_look.gaff[0], _look.gaff[1], _look.gaff[2], 0.0, wood, canvas)
		_gaff.position = Vector3(0, _look.boom, _look.masts[2].x - 0.24)
	else:
		_pivot = Node3D.new()
		_pivot.position = _look.lateen[0]
		add_child(_pivot)
		GalleonRig._part(_pivot, meshes[rest + 3], wood)
		_lateen = GalleonRig._part(_pivot, meshes[rest + 4], canvas)
		_lateen_roll = GalleonRig._part(_pivot, meshes[rest + 5], wood)
	var waving := cloth(water_y, &"wave", 0.09)
	var main := _look.masts[1]
	var fore := _look.masts[0]
	GalleonRig._part(self, meshes[rest], waving, Vector3(0, main.y + 1.6, main.x)).scale = Vector3.ONE * _look.beam / 3.4
	pennant = GalleonRig._part(self, meshes[rest + 1], waving, Vector3(0, fore.y + 0.9, fore.x))
	pennant_size = 1.6 * _look.beam / 3.4
	GalleonRig._part(self, meshes[rest + 2], wood)


func _meshes() -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	for s: Array in _look.squares:
		var picture: Array[String] = []
		if s.size() > 6:
			picture.assign(s[6])
		out.append_array([GalleonRig._yard(s[2]), GalleonRig._sail(s[2] - 0.22, s[3], s[4], s[5], picture), GalleonRig._roll(s[2] - 0.22)])
	for h: Array in _look.heads:
		out.append(CutterMesh.headsail(_corners(h)))
	out.append_array([ShipMesh.flag(), SchoonerRig.streamer(36)])
	var poles := MeshBuilder.new()
	for i: int in 2:
		var mast := _look.masts[i]
		poles.beam(Vector3(0, mast.y, mast.x), Vector3(0, mast.y + [1.05, 1.75][i], mast.x), 0.1, ShipMesh.MAST)
	out.append(poles.build())
	if not _look.lateen.is_empty():
		out.append_array([CaravelRig._yard(_look.lateen), CaravelRig._sail(_look.lateen, false), CaravelRig._rolled(_look.lateen)])
	return out


static func _corners(head: Array) -> Array[Vector3]:
	return [head[0], head[1], head[2]]


func pose(k: float, out: float) -> void:
	for i: int in _squares.size():
		# one after another, the lower ones first
		var open := smoothstep(0.0, 1.0, clampf(k * 1.9 - i * 0.9 / _squares.size(), 0.0, 1.0))
		_squares[i].visible = open > 0.02
		_squares[i].scale = Vector3(lerpf(0.95, 1.0, open), maxf(open, 0.02), lerpf(0.4, 1.0, open))
		_rolls[i].visible = open < 0.6
		_rolls[i].scale = Vector3(1.0, 1.0 - open * 0.9, 1.0 - open * 0.7)
	for i: int in _heads.size():
		_heads[i].basis = CutterRig._between(CutterMesh.furled_head(_corners(_look.heads[i])), smoothstep(0.3 + i * 0.1, 0.8 + i * 0.1, k))
	if _gaff:
		_gaff.pose(k, out * 0.8)
		return
	GalleonRig.slant(_pivot, _lateen, _look.lateen, k, out)
	_lateen_roll.visible = k < 0.6
