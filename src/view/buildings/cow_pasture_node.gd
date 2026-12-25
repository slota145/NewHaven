class_name CowPastureNode
extends PastureNode
## A cow pasture: fence, gate, rack and stack of a pasture, with a boarded barn. The keeper milks each cow where she stands:
## CowsView says in every frame where that is (`cow`), and which way there is room for a stubborn one to be led (`lead`).

## The parts of the joke with the rope, 0..1: pulls; gives up; fetches some hay, and there she comes.
const GIVES_UP := 0.5
const LURES := 0.62
## From the middle of a cow to somebody pulling at her rope, and how far the hay leads her (m).
const ROPE_LONG := 2.35
const LURED := 3.4
## From her middle to the stool, and how far behind her middle the udder is.
const STOOL := 0.78
const UDDER := 0.3

## The cow somebody is busy with: x, z and the direction she looks to. x = INF when there is none.
var cow := Vector3.INF
## On which side of her there is room: 1 left, -1 right.
var flank := 1.0
var lead := 0.0


func _build_shed(m: MeshBuilder, progress: float) -> void:
	CowModels.barn(m, 0.6, progress)


## Milk cans in a row under the low roof.
func bale(i: int) -> Transform3D:
	if has_shed:
		return shed * Transform3D(Basis(Vector3.UP, 0.4 * i), Vector3(-2.15 + i * 0.29, 0.05, 2.13))
	return Transform3D(Basis(Vector3.UP, 0.4 * i), rack.origin + Vector3(-0.8 + 0.3 * i, 0, 1.0))


func shepherd(h: FarmHerd, time: float) -> Job:
	if h.chore != FarmHerd.Chore.MILK and h.chore != FarmHerd.Chore.TUG:
		return super(h, time)
	var u := clampf((time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0), 0.0, 1.0)
	var j := Job.new()
	j.step = u
	j.does = &"stand"
	if cow.x == INF:
		_face(j, shearing + Vector2(0, -0.7), shearing + Vector2(0, 1))
		return j
	var at := Vector2(cow.x, cow.y)
	var ahead := Vector2(sin(cow.z), cos(cow.z))
	if h.chore == FarmHerd.Chore.MILK:
		var side := Vector2(ahead.y, -ahead.x) * flank
		var under := at - ahead * UDDER
		_face(j, under + side * STOOL, under)
		j.does = &"milk" if u > 0.12 and u < 0.96 else &"stand"
		return j
	if u < LURES:
		_face(j, at + ahead * minf(ROPE_LONG, lead), at)
		j.does = &"tug" if u > 0.08 and u < GIVES_UP else &"think" if u >= GIVES_UP else &"stand"
		return j
	j.step = lured(u)
	_face(j, at + ahead * (minf(ROPE_LONG, lead) + j.step), at + ahead * 50.0)
	j.does = &"lure" if u < 0.97 else &"stand"
	return j


## How far the hay has gone at this part of the chore.
func lured(u: float) -> float:
	return clampf((u - LURES) / (0.97 - LURES), 0.0, 1.0) * clampf(lead - ROPE_LONG, 0.0, LURED)
