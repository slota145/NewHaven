class_name CastleTower
extends RefCounted
## One tower of a castle (CastleTowers keeps them): its plan is a convex outline of straight pieces. Inside there is a room
## at the level of the walkways that run into it, with a doorway for each; above it are more storeys and the open top.
## A door at the ground leads in as well. A bastion is solid and ends level with the walkway.

## Parts of gates stand among the shapes: GATE has a way through at the ground, MID is the same between two towers,
## CHAIN is the open water between the towers of a water gate.
enum Shape { ROUND, SQUARE, OCTAGON, HALF, BASTION, GATE, MID, CHAIN }
## What the parts belong to. A postern is no tower (CastleTowers.Postern).
enum Form { TOWER, GATE, TWIN, WATER, POSTERN }
enum Top { BATTLEMENTS, CONE, GALLERY }

## Height of a storey above the walkway (cm), and of the walkway when no wall is near.
const STOREY := 350
const ALONE := 400
const MOST := 3
## Thickness of the walls above the walkway, and room kept from the breastwork on top (m).
const THICK := 0.7
const EDGE := 0.35
## Straight pieces are about this long (m).
const PIECE := 1.05
## A cell belongs to the tower when its middle lies within the outline, or this close to it.
const RIM := 0.2
## In the room: the hatch down to the door at the ground, and the table nobody walks through (x to the left, y to the front).
const HATCH := Vector2(-0.3, -1.95)
const HATCH_HALF := Vector2(-0.9, 0.2)

## Gates (m): half the depth and the width, half the opening, and how far from its middle people walk; height of the arch.
const GATE_DEEP := 3.0
const GATE_WIDE := 3.7
const MID_DEEP := 2.6
const MID_WIDE := 2.6
const WAY := 1.75
const WALKED := 1.2
const ARCH := 3.5
## Sides of the outline of a gate that are its openings.
const MOUTHS: Array[int] = [2, 6]
## Nobody walks nearer to the front in its room: the portcullis and the windlass are there.
const WINDLASS := 0.8
## Length of a drawbridge, half the water a chain closes (m).
const BRIDGE := 5
const STRAIT := 7.0

## One straight piece of the outline, seen from outside from a to b.
class Piece:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var out := Vector2.ZERO
	## Number of the side it belongs to.
	var side := 0

	func mid() -> Vector2:
		return (a + b) * 0.5


var id := 0
## The middle, in half metres.
var at := Vector2i.ZERO
var shape := Shape.ROUND
var storeys := 2
var top := Top.BATTLEMENTS
## Where the front looks, in eighths of a turn from +x towards +z.
var turn := 0
## Half the width of the wall it stands in (half metres).
var deep := 3
## Height of the room, level with the walkways (cm).
var floor_cm := 0
var cells: Array[int] = []
## What stood there before: cell -> [kind, height].
var under: Dictionary[int, Array] = {}
## Numbers of the pieces with a doorway to a walkway, and of the one with the door at the ground (-1 = none).
var doors: Array[int] = []
var gate := -1
var pieces: Array[Piece] = []
var corners: PackedVector2Array = []
var form := Form.TOWER
## Parts of a gate know each other by this number (that of the first one); 0 = a tower by itself.
var group := 0
## The gate has a drawbridge; the player wants it shut.
var bridge := false
var shut := false
## Roads the gate changed: cell -> [kind before, along x].
var laid: Dictionary[int, Array] = {}
## The highest ground in the way through (cm).
var sill := 0


## Works out the outline; after any of the values above changed.
func lay_out() -> void:
	corners = PackedVector2Array()
	for p: Vector2 in _plan():
		corners.append(middle() + p.rotated(turn * PI / 4.0))
	pieces.clear()
	for i: int in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		var along := (to - from).normalized()
		var n := maxi(1, roundi(from.distance_to(to) / PIECE)) | 1  # one of them in the middle
		for k: int in n:
			var piece := Piece.new()
			piece.a = from.lerp(to, float(k) / n)
			piece.b = from.lerp(to, float(k + 1) / n)
			piece.out = Vector2(along.y, -along.x)
			piece.side = i
			pieces.append(piece)


func middle() -> Vector2:
	return Vector2(at) * 0.5


## The corners around the middle, with the front towards +x.
func _plan() -> PackedVector2Array:
	var out := PackedVector2Array()
	var back := -deep * 0.5
	match shape:
		Shape.ROUND:
			for i: int in 16:
				out.append(Vector2.from_angle((i + 0.5) * TAU / 16.0) * 3.6)
		Shape.OCTAGON:
			for i: int in 8:
				out.append(Vector2.from_angle((i + 0.5) * TAU / 8.0) * 3.9)
		Shape.SQUARE:
			for i: int in 4:
				out.append(Vector2.from_angle((i + 0.5) * TAU / 4.0) * 3.3 * sqrt(2.0))
		Shape.HALF:
			# a piece of the side lies right before the walkway
			out.append_array([Vector2(back, -3.6), Vector2(-0.6, -3.6)])
			for i: int in 9:
				out.append(Vector2(0.6, 0) + Vector2.from_angle(-PI / 2.0 + i * PI / 8.0) * 3.6)
			out.append_array([Vector2(-0.6, 3.6), Vector2(back, 3.6)])
		Shape.GATE, Shape.MID:
			var d := GATE_DEEP if shape == Shape.GATE else MID_DEEP
			var w := GATE_WIDE if shape == Shape.GATE else MID_WIDE
			out.append_array([Vector2(-d, -w), Vector2(d, -w), Vector2(d, -WAY), Vector2(d, WAY), Vector2(d, w), Vector2(-d, w), Vector2(-d, WAY), Vector2(-d, -WAY)])
		Shape.CHAIN:
			out.append_array([Vector2(back - 0.3, -STRAIT), Vector2(0.3 - back, -STRAIT), Vector2(0.3 - back, STRAIT), Vector2(back - 0.3, STRAIT)])
		Shape.BASTION:
			out.append_array([Vector2(back, -5.5), Vector2(-back, -5.5), Vector2(5.6, -2.6), Vector2(5.6, 2.6), Vector2(-back, 5.5), Vector2(back, 5.5)])
	return out


## How far inside the outline a place is (m); negative = outside.
func depth(p: Vector2) -> float:
	var least := INF
	for i: int in corners.size():
		var a := corners[i]
		var along := (corners[(i + 1) % corners.size()] - a).normalized()
		least = minf(least, -(p - a).dot(Vector2(along.y, -along.x)))
	return least


## A place in the tower: x to its left, y towards its front.
func place(p: Vector2) -> Vector2:
	var f := front()
	return middle() + f * p.y + Vector2(f.y, -f.x) * p.x


## The same the other way round: x to the left, y towards the front.
func local(p: Vector2) -> Vector2:
	var f := front()
	return Vector2((p - middle()).dot(Vector2(f.y, -f.x)), (p - middle()).dot(f))


func is_gate() -> bool:
	return shape in [Shape.GATE, Shape.MID]


## In the way through a gate, so far from its middle line.
func in_way(p: Vector2, side := WAY - 0.1) -> bool:
	return is_gate() and absf(local(p).x) < side and absf(local(p).y) < deep_m() + 0.3


func deep_m() -> float:
	return GATE_DEEP if shape == Shape.GATE else MID_DEEP


## The trapdoor on top of a tower with battlements, in its own directions.
func trapdoor() -> Vector2:
	return Vector2(-1.75, 1.4 if shape != Shape.HALF else 1.6)


func hatch() -> Vector2:
	if shape == Shape.GATE:
		return Vector2(2.35 * (signf(local(pieces[gate].mid()).x) if gate >= 0 else 1.0), -1.65)
	return HATCH_HALF if shape == Shape.HALF else HATCH


func front() -> Vector2:
	return Vector2.from_angle(turn * PI / 4.0)


## The open back of a half tower.
func is_back(piece: Piece) -> bool:
	return shape == Shape.HALF and piece.out.dot(front()) < -0.9


func solid() -> bool:
	return shape in [Shape.BASTION, Shape.CHAIN]


## Height of the top one stands on (cm).
func top_cm() -> int:
	return floor_cm + (0 if solid() else storeys * STOREY)


## Somebody at the level of the walkway can be there: in the room, or in a doorway.
func open_at(p: Vector2) -> bool:
	var d := depth(p)
	if solid() or d < 0.0:
		return true
	if d > THICK and is_gate():
		return local(p).y < WINDLASS
	if d > THICK:
		return p.distance_to(place(Vector2(0, 1.7 if shape != Shape.HALF else 2.5))) > 0.75
	for i: int in pieces.size():
		var piece := pieces[i]
		if (i in doors or is_back(piece)) and absf((p - piece.mid()).dot((piece.b - piece.a).normalized())) < piece.a.distance_to(piece.b) * 0.5 + 0.1 \
				and (p - piece.mid()).dot(piece.out) > -THICK - 0.1:
			return true
	return false


## Before the door at the ground.
func step_of_gate() -> Vector2:
	return pieces[gate].mid() + pieces[gate].out * 0.95 if gate >= 0 else Vector2.INF


## Goods it takes to build over ground that lies so high (cm).
func cost(ground: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if shape == Shape.CHAIN:
		out[&"stone"] = 4
		out[&"wood"] = 8
		return out
	var height := (top_cm() - ground) / 100.0
	out[&"stone"] = ceili(cells.size() * height / (12.0 if solid() else 16.0))
	out[&"wood"] = 6 if solid() else 6 * storeys + 4
	if not solid() and top != Top.BATTLEMENTS:
		out[&"planks"] = 16 if top == Top.CONE else 24
	if is_gate():
		out[&"planks"] = out.get(&"planks", 0) + 10 + (14 if bridge else 0)
	return out


func to_array() -> Array:
	var before: Array = []
	for cell: int in under:
		before.append_array([cell, under[cell][0], under[cell][1]])
	var roads: Array = []
	for cell: int in laid:
		roads.append_array([cell, laid[cell][0], laid[cell][1]])
	return [id, at.x, at.y, shape, storeys, top, turn, deep, floor_cm, before, form, group, int(bridge), int(shut), roads]


static func from_array(a: Array) -> CastleTower:
	var t := CastleTower.new()
	t.id = int(a[0])
	t.at = Vector2i(int(a[1]), int(a[2]))
	t.shape = int(a[3]) as Shape
	t.storeys = int(a[4])
	t.top = int(a[5]) as Top
	t.turn = int(a[6])
	t.deep = int(a[7])
	t.floor_cm = int(a[8])
	var before: Array = a[9]
	for i: int in range(0, before.size() - 2, 3):
		t.under[int(before[i])] = [int(before[i + 1]), int(before[i + 2])]
	if a.size() > 14:  # older settlements have no gates
		t.form = int(a[10]) as Form
		t.group = int(a[11])
		t.bridge = int(a[12]) == 1
		t.shut = int(a[13]) == 1
		var roads: Array = a[14]
		for i: int in range(0, roads.size() - 2, 3):
			t.laid[int(roads[i])] = [int(roads[i + 1]), int(roads[i + 2])]
	return t
