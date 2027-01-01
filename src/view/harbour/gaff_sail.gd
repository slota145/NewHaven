class_name GaffSail
extends Node3D
## A fore-and-aft sail between a boom and a gaff, behind a mast that may lean back: the sails of a schooner and of a gunboat.
## Its origin is where the boom meets the mast, its +y goes up along the mast.

static var _meshes: Dictionary[Vector4, Array] = {}

var _boom := Node3D.new()
var _gaff := MeshInstance3D.new()
var _sail := MeshInstance3D.new()
var _roll := MeshInstance3D.new()
var _throat := Vector3.ZERO
var _peak := Vector3.ZERO
var _clew := Vector3.ZERO
var _furled := Basis.IDENTITY


## throat: height of the upper front corner; peak and clew: y and z of the upper and the lower back corner; rake: how far
## the mast leans back (radians).
func setup(throat: float, peak: Vector2, clew: Vector2, rake: float, wood: Material, cloth: Material) -> void:
	_throat = Vector3(0, throat, 0)
	_peak = Vector3(0, peak.x, peak.y)
	_clew = Vector3(0, clew.x, clew.y)
	rotation.x = -rake
	_furled = Basis(Vector3(0.8, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0.93 * clew.x / clew.y, 1))
	var key := Vector4(throat, peak.x + peak.y * 0.01, clew.x, clew.y)
	if not _meshes.has(key):
		_meshes[key] = [_spar(Vector3(0, -0.14, 0.08), _clew + Vector3(0, -0.12, -0.35), 0.16), _spar(Vector3(0, 0, 0.1), Vector3(0, 0, -_throat.distance_to(_peak) - 0.25), 0.14),
			ShipMesh._sheet([_throat, _peak, _clew, Vector3.ZERO], 0.4), _rolled(_clew)]
	add_child(_boom)
	var beam := MeshInstance3D.new()
	var parts: Array[MeshInstance3D] = [beam, _gaff, _sail, _roll]
	for i: int in 4:
		parts[i].mesh = _meshes[key][i]
		parts[i].material_override = cloth if i == 2 else wood
		_boom.add_child(parts[i])


## Another cloth between the same corners.
func sew(mesh: ArrayMesh) -> void:
	_sail.mesh = mesh


## k: 0 = furled, 1 = set; out: how far the boom is swung out (radians).
func pose(k: float, out: float) -> void:
	_boom.rotation.y = out
	_sail.basis = CutterRig._between(_furled, smoothstep(0.0, 0.75, k))
	_sail.visible = k > 0.02
	var rolled := 1.0 - smoothstep(0.02, 0.4, k)
	_roll.visible = rolled > 0.01
	_roll.scale = Vector3(maxf(rolled, 0.01), maxf(rolled, 0.01), 1.0)
	var from := _sail.transform * _throat
	var to := _sail.transform * _peak
	_gaff.transform = Transform3D(Basis.looking_at(to - from), from + Vector3(0, 0.24, 0) * (1.0 - smoothstep(0.0, 0.75, k)))


static func _spar(from: Vector3, to: Vector3, thick: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(from, to, thick, ShipMesh.YARD)
	return m.build()


## Taken in: soft bags along the boom, tied with ropes.
static func _rolled(clew: Vector3) -> ArrayMesh:
	var m := MeshBuilder.new()
	var n := maxi(roundi(absf(clew.z) / 0.5), 3)
	for i: int in n:
		var a := clew * ((i + 0.3) / n)
		var b := clew * ((i + 1.2) / n) if i < n - 1 else clew
		var r := lerpf(0.2, 0.12, i / float(n))
		var c := Color(ShipMesh.CLOTH[i % 3], 0.0)
		m.box(Vector3(-r, minf(a.y, b.y) - 0.02, b.z), Vector3(r, maxf(a.y, b.y) + r * 1.5, a.z), c)
		m.box(Vector3(-r * 0.7, maxf(a.y, b.y) + r * 1.5, b.z + 0.03 * (i % 2)), Vector3(r * 0.75, maxf(a.y, b.y) + r * 1.95, a.z - 0.02), c.darkened(0.06))
		if i % 2:
			m.box(Vector3(-r - 0.03, minf(a.y, b.y) - 0.16, a.z - 0.05), Vector3(r + 0.03, maxf(a.y, b.y) + r * 1.95 + 0.02, a.z + 0.03), ShipMesh.ROPE)
	return m.build()
