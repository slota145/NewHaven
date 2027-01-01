class_name ShipLook
extends RefCounted
## What a kind of ship looks like, whole or half built: the views of the fleet and of the shipyard ask here and need not
## know which ship it is. All ships look towards +z; y = 0 is the waterline.

## A brig of the Raven Brotherhood (Boat.corsair).
const RAVEN := &"raven_brig"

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
## Where a governor who steers sits in their own armchair (INF = they stand at the helm like everybody), and where they
## stand with a rod, looking over the side (INF = nobody fishes there).
var armchair := Vector3.INF
var angler := Vector3.INF
## Where somebody stands who pulls crates out of the water with a hook, and where these are put down.
var hooker := Vector3.INF
var crates: Array[Vector3] = []
## The top of the cook's chimney (INF = none).
var chimney := Vector3.INF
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
## Below this its sides lean inwards, so that the upper edges of planks are seen and painted as well.
var leans := 0.0
## Where its main mast breaks in a battle: how high, and from where to where along the ship.
var mast_breaks := Vector3(7.0, 0.4, 2.0)
## From where to where above that height ropes hang on it, which come down too.
var mast_ropes := Vector2(-12.0, 3.6)
var loose_ropes := Vector2(-9.0, -4.45)
## How long its wake is compared with the brig's.
var wake := 0.5
## Up to where the hull is tarred (m): below its painted belt.
var tar_top := 0.68
## Benches for rowing (x, y, z of the seats; none for ships without oars).
var rowers: Array[Vector3] = []
## How much higher its mast is than a cutter's (m), for the gulls.
var tall := 0.0
## Where a sun of amber sits on the bow, and its size (SeaTrade; only merchant ships get one).
var sun := Vector3(0, 2.1, 6.0)
var sun_size := 0.7
## Room for the name on the bow (m).
var name_width := 1.75
## From where the governor looks over the rail when the guns aim to +x: between two masts, over the water.
var gun_eye := Vector3(0.5, 5.8, 1.2)
## Where the long pennant of a warship flies.
var streamer := Vector3.ZERO
## For the ship workshop (ShipPaint): where a figurehead stands and how big it is, what is taken off for it; the same for
## the lanterns; and the carved board at the stern: height of its lower edge, z, width.
var figure := Vector3(0, 1.0, 5.85)
var figure_size := 0.7
var figure_box := AABB()
var lamps: Array[Vector3] = [Vector3(0.55, 2.12, -2.4)]
var lamp_size := 0.75
var lamp_boxes: Array[AABB] = [AABB(Vector3(0.4, 2.13, -2.55), Vector3(0.3, 0.35, 0.3))]
var board := Vector3(1.62, -5.5, 1.7)
var _meshes: Dictionary[StringName, ArrayMesh] = {}


static func look_of(boat: Boat) -> ShipLook:
	return of(RAVEN if boat.corsair and boat.kind in [&"brig", &"raven"] else boat.kind)


static func of(kind: StringName) -> ShipLook:
	if not _known.has(kind):
		var guest := GuestStyle.of(kind)
		if guest:
			_known[kind] = GuestCaravelLook.new(guest) if guest.three_masts else GuestCogLook.new(guest)
			return _known[kind]
		_known[kind] = CogLook.new() if kind == &"cog" else CaravelLook.new() if kind == &"caravel" else SchoonerLook.new() if kind == &"schooner" else GunboatLook.new() if kind == &"gunboat" else BrigLook.new() if kind == &"brig" else RavenLook.new() if kind == RAVEN else GalleonLook.new() if kind == &"galleon" else FrigateLook.new() if kind == &"frigate" else CorvetteLook.new() if kind == &"corvette" else FluytLook.new() if kind == &"fluyt" else CarrackLook.new() if kind == &"carrack" else LinerLook.new() if kind == &"liner" else PrizeLook.new() if kind == &"raven" else YachtLook.new() if kind == &"yacht" else ShipLook.new()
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


## An awning that is put up over the deck at a pier (null = none).
func awning() -> ArrayMesh:
	return null


## Parts of the finished ship, made once for all ships of the kind.
func ready_parts() -> Array[ArrayMesh]:
	if not _meshes.has(&"hull"):
		_meshes.merge({&"hull": hull(7.0), &"rigging": rigging(1.0), &"boards": boards(), &"foam": foam()} as Dictionary[StringName, ArrayMesh])
	return [_meshes[&"hull"], _meshes[&"rigging"], _meshes[&"boards"]]


## Half the width and length of a hull at the water, from the foam around it.
static func half_of(foam_mesh: ArrayMesh) -> Vector2:
	var box := foam_mesh.get_aabb().size
	return Vector2(box.x * 0.5 - 0.3, box.z * 0.5)


## Middles of the gun ports of its +x side, from the stern to the bow (none for ships that never get guns), and of those
## that are only painted on.
func gun_ports() -> Array[Vector3]:
	return []


## Its guns: in ports on both sides, or something else.
func guns() -> ShipGuns:
	return ShipGuns.new()


func painted_ports() -> Array[Vector3]:
	return []


func _repainted() -> ArrayMesh:
	return hull(7.0)


## The finished hull of a warship.
func war_hull() -> ArrayMesh:
	if not _meshes.has(&"war"):
		_meshes[&"war"] = _repainted()
	return _meshes[&"war"]


func _ports(y: float, places: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for z: float in places:
		var x := 0.0
		for dz: float in [-0.38, 0.0, 0.38]:
			for dy: float in [-0.38, 0.0, 0.38]:
				x = maxf(x, side(y + dy, z + dz))
		out.append(Vector3(x, y, z))
	return out


func foam_part() -> ArrayMesh:
	ready_parts()
	return _meshes[&"foam"]
