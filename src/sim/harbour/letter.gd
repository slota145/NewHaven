class_name Letter
extends RefCounted
## One letter on the board (data only, see Letters).

enum State { SEALED, OPEN, ACCEPTED }

var id := 0
var def_id: StringName
var state := State.SEALED
var wants: Dictionary[StringName, int] = {}
var reward: Dictionary[StringName, int] = {}
var families := 0
## What a ship has taken so far.
var sent: Dictionary[StringName, int] = {}


func missing(good: StringName) -> int:
	return wants.get(good, 0) - sent.get(good, 0)


func complete() -> bool:
	for good: StringName in wants:
		if missing(good) > 0:
			return false
	return true


func to_dict() -> Dictionary:
	return {"id": id, "def": def_id, "state": state, "wants": wants.duplicate(), "reward": reward.duplicate(),
		"families": families, "sent": sent.duplicate()}


static func from_dict(d: Dictionary) -> Letter:
	var l := Letter.new()
	l.id = int(d["id"])
	l.def_id = StringName(d["def"])
	l.state = int(d["state"]) as State
	l.families = int(d["families"])
	for part: Array in [[l.wants, d["wants"]], [l.reward, d["reward"]], [l.sent, d["sent"]]]:
		var to: Dictionary[StringName, int] = part[0]
		for good: Variant in part[1]:
			to[StringName(good)] = int(part[1][good])
	return l
