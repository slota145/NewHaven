class_name ShipLook
extends RefCounted
## What a kind of ship looks like, whole or half built: the views of the fleet and of the shipyard ask here and need not
## know which ship it is. All ships look towards +z; y = 0 is the waterline.

static var _known: Dictionary[StringName, ShipLook] = {}

## Underside of the keel, on which it stands on the slipway.
var foot := CutterMesh.FOOT
## Where people stand on deck: the helm, and a hand at the ropes.
var helm := CutterMesh.HELM
var bow_hand := CutterMesh.FOREDECK
## The biggest lantern.
var lantern := Vector3(0.55, 2.7, -2.4)
## Ropes to the shore are tied to the rail here.
var rail := 1.7
## Where along the ship they are tied (z).
var tie_ends := Vector2(4.2, -4.6)
## More of its crew on deck, on a big ship.
var more_hands: Array[Vector3] = []
## Where a lookout with a spyglass stands, and where the anchor capstan is on deck (INF = none).
var nest := Vector3.INF
var capstan := Vector3.INF
## The scaffold beside it in the big yard: boards from x to x, and their ends (z of the yard).
var boards_at := Vector2(3.35, 4.75)
var board_ends := Vector2(-10.5, 7.0)
## Between these the hull is propped up in the big yard (z of the ship).
var keel_from := -5.6
var keel_to := 7.0
## Where its bow and stern are when it stands in the yard: how much nearer to the water than a brig (ShipDef.seaward).
var seaward := 0.0
## How long its wake is compared with the brig's.
var wake := 0.5
## Up to where the hull is tarred (m): below its painted belt.
var tar_top := 0.68
## How much higher its mast is than a cutter's (m), for the gulls.
var tall := 0.0
## Where a sun of amber sits on the bow, and its size (SeaTrade; only merchant ships get one).
var sun := Vector3(0, 2.1, 6.0)
var sun_size := 0.7
## Room for the name on the bow (m).
var name_width := 1.75
var _meshes: Dictionary[StringName, ArrayMesh] = {}


static func of(kind: StringName) -> ShipLook:
	if not _known.has(kind):
		var guest := GuestStyle.of(kind)
		if guest:
			_known[kind] = GuestCaravelLook.new(guest) if guest.three_masts else GuestCogLook.new(guest)
			return _known[kind]
		_known[kind] = CogLook.new() if kind == &"cog" else CaravelLook.new() if kind == &"caravel" else BrigLook.new() if kind == &"brig" else GalleonLook.new() if kind == &"galleon" else ShipLook.new()
	return _known[kind]


## The hull as far as it is built: 0 = nothing, 7 = ready (ShipOrder.STAGES).
func hull(built: float) -> ArrayMesh:
	return CutterMesh.hull(built)


## The mast and the ropes, k: 0..1 how much of it stands.
func rigging(k: float) -> ArrayMesh:
	return CutterMesh.rigging(k)


func rig() -> ShipRig:
	return CutterRig.new()


## Half of the hull's width at a place (0 = outside of the hull).
func side(y: float, z: float) -> float:
	return CutterMesh.side(y, z)


func boards() -> ArrayMesh:
	return CutterMesh.boards()


## Where the name is written on one side of the bow (1 or -1), in the ship's space.
func name_board(s: int) -> Transform3D:
	return CutterMesh.name_board(s)


func foam() -> ArrayMesh:
	return CutterMesh.foam()


## The goods on board, piece by piece: a load of a porter each.
func cargo(pieces: Array[StringName]) -> ArrayMesh:
	return CogLook.stowed(pieces)


## Lines of pennants from bow to stern for the launch: ropes and cloth (none for small ships).
func dressing() -> Array[ArrayMesh]:
	return []


## Parts of the finished ship, made once for all ships of the kind.
func ready_parts() -> Array[ArrayMesh]:
	if _meshes.is_empty():
		_meshes = {&"hull": hull(7.0), &"rigging": rigging(1.0), &"boards": boards(), &"foam": foam()}
	return [_meshes[&"hull"], _meshes[&"rigging"], _meshes[&"boards"]]


## Half the width and length of a hull at the water, from the foam around it.
static func half_of(foam_mesh: ArrayMesh) -> Vector2:
	var box := foam_mesh.get_aabb().size
	return Vector2(box.x * 0.5 - 0.3, box.z * 0.5)


func foam_part() -> ArrayMesh:
	ready_parts()
	return _meshes[&"foam"]
