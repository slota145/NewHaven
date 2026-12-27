class_name FerryLine
extends RefCounted
## A ship that goes to and fro between two of our settlements (data only). The settlement that owns the ship has the line;
## while the ship lies in the other harbour, that one has a line of its own for it (guest).

## PORT: at a pier (or on the way to it), goods go ashore and on board. LEAVE: to the horizon. OUT, BACK: at sea. THERE: in the
## other harbour. GONE: a guest is out of sight.
enum Stage { PORT, LEAVE, OUT, THERE, BACK, GONE }

var boat_id := 0
## The other settlement.
var site := GameSetup.NOWHERE
var guest := false
var stage := Stage.PORT
## What is loaded here for every voyage, and over there for the way back.
var load: Dictionary[StringName, int] = {}
var back: Dictionary[StringName, int] = {}
## Families that are to move with the next voyage: from here, and from there.
var families := 0
var families_back := 0
## Those who are on their way to the ship, and those at sea (as PopulationSystem.take_family gives them).
var group: Expedition
var aboard: Array = []
## Everything goes ashore first.
var unloading := false
var since := 0
var until := 0
## The ship's number in the other harbour.
var there := 0
## What the owner has heard from over there: a pier is free, and how much of `back` they can spare.
var open := false
var offer := 0
## It is to stop when it is home again.
var ending := false
var trips := 0


func to_dict() -> Dictionary:
	return {"boat": boat_id, "site": site, "guest": guest, "stage": stage, "load": load.duplicate(), "back": back.duplicate(),
		"families": [families, families_back], "group": group.to_dict() if group else {}, "aboard": aboard.duplicate(true), "unloading": unloading,
		"since": since, "until": until, "there": there, "open": open, "offer": offer, "ending": ending, "trips": trips}


static func from_dict(d: Dictionary) -> FerryLine:
	var l := FerryLine.new()
	l.boat_id = int(d["boat"])
	l.site = int(d["site"])
	l.guest = bool(d["guest"])
	l.stage = int(d["stage"]) as Stage
	for good: Variant in d["load"]:
		l.load[StringName(good)] = int(d["load"][good])
	for good: Variant in d["back"]:
		l.back[StringName(good)] = int(d["back"][good])
	l.families = int(d["families"][0])
	l.families_back = int(d["families"][1])
	if not (d["group"] as Dictionary).is_empty():
		l.group = Expedition.from_dict(d["group"])
	l.aboard = (d["aboard"] as Array).duplicate(true)
	l.unloading = bool(d["unloading"])
	l.since = int(d["since"])
	l.until = int(d["until"])
	l.there = int(d["there"])
	l.open = bool(d["open"])
	l.offer = int(d["offer"])
	l.ending = bool(d["ending"])
	l.trips = int(d["trips"])
	return l
