class_name GuestCogLook
extends CogLook
## A cog from far away, in its own colours.

var style: GuestStyle


func _init(of_guest: GuestStyle) -> void:
	super()
	style = of_guest
	more_hands = [Vector3(1.25, DECK, 1.3)]


func paint(y: float, z: float, row: int) -> Color:
	return style.hull_colour(y, z < CASTLE_FROM + 0.9, row)


func fittings(m: MeshBuilder, k: float) -> void:
	super(m, k)
	if k >= 0.85:
		style.on_deck(m, self)


func rig() -> ShipRig:
	return GuestRig.new(style)
