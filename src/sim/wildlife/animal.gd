class_name Animal
extends RefCounted
## One wild animal (data only; drawn by the view). It goes in straight lines from one place to the next.

enum Kind { DEER, BOAR, HARE, PHEASANT }
## GRAZE: eats or looks around. REST: lies. WALK, FLEE: on the way. DEAD: shot, waits for the hunters.
enum Act { GRAZE, REST, WALK, FLEE, DEAD }

var id := 0
var kind := Kind.DEER
var female := false
var born := 0
var herd := 0
var act := Act.GRAZE
## Where it is, or on the way: from where to where (cells), and when.
var from := Vector2i.ZERO
var to := Vector2i.ZERO
var depart := 0
var until := 0


## Position in metres at the time (ticks).
func at(time: float) -> Vector2:
	var k := 1.0
	if act == Act.WALK or act == Act.FLEE:
		k = clampf((time - depart) / maxf(until - depart, 1.0), 0.0, 1.0)
	return Vector2(from).lerp(Vector2(to), k) + Vector2(0.5, 0.5)


func moving() -> bool:
	return act == Act.WALK or act == Act.FLEE


func to_list() -> Array:
	return [id, kind, int(female), born, herd, act, from.x, from.y, to.x, to.y, depart, until]


static func from_list(l: Array) -> Animal:
	var a := Animal.new()
	a.id = int(l[0])
	a.kind = int(l[1]) as Kind
	a.female = int(l[2]) != 0
	a.born = int(l[3])
	a.herd = int(l[4])
	a.act = int(l[5]) as Act
	a.from = Vector2i(int(l[6]), int(l[7]))
	a.to = Vector2i(int(l[8]), int(l[9]))
	a.depart = int(l[10])
	a.until = int(l[11])
	return a
