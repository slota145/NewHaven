class_name Hunt
extends RefCounted
## One hunt of a lodge, from leaving the door to the game hanging at the lodge (data only; run by Hunting).

## TRACK: on the way to the herd. STALK: sneaking nearer. AIM: kneeling with the bow. SHOT: the arrow has flown (hit or
## not). FETCH: walking to the game. TIE: getting it ready. CARRY: home with it.
enum Stage { TRACK, STALK, AIM, SHOT, FETCH, TIE, CARRY, HOME }

var lodge := 0
var party: Array[int] = []
var prey := 0
var kind := Animal.Kind.DEER
var female := false
var stage := Stage.TRACK
## When the stage began and when it ends (for those that last a fixed time).
var since := 0
var until := 0
var tries := 0
var hit := false
## Where the arrow flew to (hundredths of a metre).
var mark := Vector2i.ZERO


## Too heavy for one.
static func big(what: Animal.Kind) -> bool:
	return what <= Animal.Kind.BOAR


func to_list() -> Array:
	return [lodge, party.duplicate(), prey, kind, int(female), stage, since, until, tries, int(hit), mark.x, mark.y]


static func from_list(l: Array) -> Hunt:
	var h := Hunt.new()
	h.lodge = int(l[0])
	for id: Variant in l[1]:
		h.party.append(int(id))
	h.prey = int(l[2])
	h.kind = int(l[3]) as Animal.Kind
	h.female = int(l[4]) != 0
	h.stage = int(l[5]) as Stage
	h.since = int(l[6])
	h.until = int(l[7])
	h.tries = int(l[8])
	h.hit = int(l[9]) != 0
	h.mark = Vector2i(int(l[10]), int(l[11]))
	return h
