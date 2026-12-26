class_name GuestCaravelLook
extends CaravelLook
## A caravel from far away, in its own colours; with a hold for its goods instead of the post.

var style: GuestStyle


func _init(of_guest: GuestStyle) -> void:
	super()
	style = of_guest
	hatch = Rect2(-0.85, -1.5, 1.7, 2.1)
	more_hands = [Vector3(1.15, DECK, 1.3)]


func paint(y: float, z: float, row: int) -> Color:
	return style.hull_colour(y, z < CASTLE_FROM + 0.9, row)


func fittings(m: MeshBuilder, k: float) -> void:
	_hatch(m, DECK, HOLD_FLOOR)
	_front(m)
	_stern_rail(m)
	_cabin(m)
	_rudder(m)
	if k >= 0.85:
		_anchors(m)
		style.on_deck(m, self)


func rig() -> ShipRig:
	return GuestRig.new(style)
