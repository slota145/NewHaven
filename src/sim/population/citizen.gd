class_name Citizen
extends RefCounted
## One person of the settlement (data only; the walking figure comes in M7).

enum Stage { CHILD, ADULT, ELDER }

var id: int
var given_name: String
var family_name: String
## Family name before marriage ("" = unchanged).
var maiden_name := ""
var female: bool
var birth_tick: int
var stage: Stage = Stage.CHILD
var mother_id := 0
var father_id := 0
var partner_id := 0
## The household this person lives in (parents' until they form a couple).
var household_id := 0
## Workplace building (from M6; 0 = none).
var workplace_id := 0
## Look of the figure (clothes, hair), picked once.
var appearance_seed := 0


func full_name() -> String:
	return "%s %s" % [given_name, family_name]


func age_days(now: int) -> float:
	return float(now - birth_tick) / GameCalendar.MINUTES_PER_DAY


func to_dict() -> Dictionary:
	return {"id": id, "n": given_name, "f": family_name, "m": maiden_name, "fem": female, "born": birth_tick,
		"st": stage, "mo": mother_id, "fa": father_id, "pa": partner_id, "hh": household_id, "wp": workplace_id,
		"look": appearance_seed}


static func from_dict(d: Dictionary) -> Citizen:
	var c := Citizen.new()
	c.id = int(d["id"])
	c.given_name = String(d["n"])
	c.family_name = String(d["f"])
	c.maiden_name = String(d.get("m", ""))
	c.female = bool(d["fem"])
	c.birth_tick = int(d["born"])
	c.stage = int(d["st"]) as Stage
	c.mother_id = int(d.get("mo", 0))
	c.father_id = int(d.get("fa", 0))
	c.partner_id = int(d.get("pa", 0))
	c.household_id = int(d.get("hh", 0))
	c.workplace_id = int(d.get("wp", 0))
	c.appearance_seed = int(d.get("look", 0))
	return c
