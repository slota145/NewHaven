class_name ShipOrder
extends RefCounted
## A ship being built in a shipyard: the name the player gave it and how far the work is.

## Keel, half of the ribs, all ribs, lower planks, all planks, deck and tar, mast and sails.
const STAGES := 7
const STAGE_TEXT: Array[String] = ["stępka", "pierwsze wręgi", "wręgi i listwy", "dolne poszycie", "całe poszycie", "pokład i smołowanie", "maszt i żagle"]
const LONGEST_NAME := 20

## What is built (ShipDef), and the goods for each stage.
var kind: StringName = &"cutter"
var cost: Dictionary[StringName, int] = {}
## What the last stage takes besides that (the gun of a gunboat).
var last_cost: Dictionary[StringName, int] = {}
var name := ""
## Stages that are done.
var stage := 0
## When the finished ship goes into the water (-1 = not said yet).
var launch_tick := -1
## Not a new ship but one of ours that gets guns, or loses them (Gunnery): its number, what it was like when it came, whether
## it is still on its way here, and whether the player has called it off.
var ship := 0
var boat: Dictionary = {}
var arm := false
var waits := false
var called_off := false


## Goods for one stage of what stands on the slipway (of a cutter, when nothing does).
static func stage_cost(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	if b.order == null or b.order.cost.is_empty():
		return def.recipe_inputs
	if b.order.last_cost.is_empty() or b.order.stage < b.order.stages() - 1:
		return b.order.cost
	return b.order.cost.merged(b.order.last_cost)


func ready() -> bool:
	return stage >= stages() or called_off


func refits() -> bool:
	return ship != 0


func stages() -> int:
	return STAGES if ship == 0 else Gunnery.STAGES if arm else Gunnery.UNARMED_STAGES


func stage_text() -> String:
	return STAGE_TEXT[mini(stage, STAGES - 1)] if ship == 0 else (Gunnery.STAGE_TEXT if arm else Gunnery.UNARMED_TEXT)[mini(stage, stages() - 1)]


## 0..stages() with the part of the stage under way.
static func built(b: Building, def: BuildingDef, alpha := 0.0) -> float:
	return b.order.stage + ProductionSystem.smooth_progress(b, def, alpha) if b.order else 0.0


func to_dict() -> Dictionary:
	var d := {"name": name, "kind": kind, "cost": cost.duplicate(), "stage": stage, "launch": launch_tick}
	if not last_cost.is_empty():
		d["last"] = last_cost.duplicate()
	if ship:
		d["refit"] = {"ship": ship, "boat": boat.duplicate(true), "arm": arm, "waits": waits, "off": called_off}
	return d


static func from_dict(d: Dictionary) -> ShipOrder:
	var o := ShipOrder.new()
	o.name = str(d["name"])
	o.kind = StringName(d.get("kind", "cutter"))
	for good: Variant in d.get("cost", {}):
		o.cost[StringName(good)] = int(d["cost"][good])
	for good: Variant in d.get("last", {}):
		o.last_cost[StringName(good)] = int(d["last"][good])
	o.stage = int(d["stage"])
	o.launch_tick = int(d.get("launch", -1))
	var r: Dictionary = d.get("refit", {})
	o.ship = int(r.get("ship", 0))
	o.boat = r.get("boat", {})
	o.arm = bool(r.get("arm", false))
	o.waits = bool(r.get("waits", false))
	o.called_off = bool(r.get("off", false))
	return o
