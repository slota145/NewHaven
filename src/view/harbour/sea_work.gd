class_name SeaWork
extends RefCounted
## What the crew of a cutter does at every moment of a trip: where on the deck, looking where, in which pose. It follows
## from the boat's plan (Boat.casts) alone, so everything looks the same after loading a game.

const DECK := CutterMesh.DECK
## Where the folded net lies on deck, and the winch with the two who turn it.
const NET := Vector3(-0.95, DECK, 0.35)
const WINCH := Vector3(0, DECK, 2.68)


class Job:
	extends RefCounted
	var at := Vector3.ZERO
	## Degrees; 0 = towards the bow.
	var look := 0.0
	var does := &"stand"


static func _job(at: Vector3, look: float, does: StringName) -> Job:
	var j := Job.new()
	j.at = at
	j.look = look
	j.does = does
	return j


## How far the boat is with its net: [part, 0..1 of it]; part 0 laying it out, 1 winding it in, 2 emptying it, -1 none.
static func stage(boat: Boat, time: float) -> Vector2:
	var i := boat.net_at(time)
	if i < 0:
		return Vector2(-1, 0)
	for k: int in 3:
		var from := boat.casts[i * 4 + k]
		var to := boat.casts[i * 4 + k + 1]
		if time < to:
			return Vector2(k, (time - from) / maxf(to - from, 1.0))
	return Vector2(-1, 0)


## rank: 0 = at the tiller; the others work with the net.
static func job(rank: int, crew: int, boat: Boat, time: float) -> Job:
	var s := float(boat.side)
	var part := stage(boat, time)
	if rank == 0 and (crew > 2 or part.x < 1.0):
		return _job(CutterMesh.HELM, 0.0, &"steer")
	var n := rank if crew > 2 else rank + 1
	match int(part.x):
		0:
			# the first throws the net over the side, the second hands it on, the others see to the floats
			match n:
				1:
					return _job(Vector3(s * 1.05, DECK, -0.1), s * 90.0, &"throw")
				2:
					return _job(Vector3(s * 1.05, DECK, 1.0), s * 90.0, &"throw")
			return _job(Vector3(-s * 1.0, DECK, 0.55), s * 90.0, &"hand")
		1:
			match n:
				1:
					return _job(WINCH + Vector3(-0.52, 0, 0), 0.0, &"winch")
				2:
					return _job(WINCH + Vector3(0.52, 0, 0), 0.0, &"winch")
			return _job(Vector3(s * 1.05, DECK, 0.4), s * 90.0, &"pull")
		2:
			match n:
				1:
					return _job(Vector3(-1.02, DECK, -0.6), 90.0, &"empty")
				2:
					return _job(WINCH + Vector3(0.52, 0, 0), 0.0, &"winch" if part.y < 0.3 else &"stand")
			return _job(Vector3(1.02, DECK, -0.9), -90.0, &"empty")
	if boat.phase == Boat.Phase.MOORED:
		return _job([Vector3(-0.8, DECK, 2.3), Vector3(0.95, DECK, 0.9), Vector3(0.7, DECK, 2.4)][(n - 1) % 3], [40.0, 100.0, -30.0][(n - 1) % 3], &"stand")
	var sails := boat.sails(time)
	if sails > 0.02 and sails < 0.98 and n <= 2:
		return _job(Vector3(-0.45 if n == 1 else 0.5, DECK, 1.95), 180.0, &"rope")
	# on the way: one looks out ahead, one mends the net, one leans at the side
	match n:
		1:
			return _job(CutterMesh.FOREDECK, 12.0, &"stand")
		2:
			return _job(NET + Vector3(0.15, 0, 0.6), 180.0, &"mend")
	return _job(Vector3(1.1, DECK, 0.5), 80.0, &"stand")


## Pose for citizen.gdshader.
static func pose(what: StringName, now: float, who: int) -> float:
	var t := now + who * 0.37
	match what:
		&"steer":
			return 9.0 + fmod(t * 0.2, 1.0)
		&"throw":
			return 26.0 + fmod(t * 0.55, 1.0)
		&"hand", &"pull":
			return 21.0 + fmod(t * 0.5, 1.0) if what == &"hand" else 9.0 + fmod(t * 0.8, 1.0)
		&"winch":
			return 48.0 + fmod(now * 0.6, 1.0)
		&"empty":
			return 26.0 + fmod(t * 0.8, 1.0)
		&"mend", &"rope":
			return 9.0 + fmod(t * 0.8, 1.0)
	return 0.0
