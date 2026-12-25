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
var name := ""
## Stages that are done.
var stage := 0
## When the finished ship goes into the water (-1 = not said yet).
var launch_tick := -1


## Goods for one stage of what stands on the slipway (of a cutter, when nothing does).
static func stage_cost(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	return def.recipe_inputs if b.order == null or b.order.cost.is_empty() else b.order.cost


func ready() -> bool:
	return stage >= STAGES


## 0..STAGES with the part of the stage under way.
static func built(b: Building, def: BuildingDef, alpha := 0.0) -> float:
	return b.order.stage + ProductionSystem.smooth_progress(b, def, alpha) if b.order else 0.0


func to_dict() -> Dictionary:
	return {"name": name, "kind": kind, "cost": cost.duplicate(), "stage": stage, "launch": launch_tick}


static func from_dict(d: Dictionary) -> ShipOrder:
	var o := ShipOrder.new()
	o.name = str(d["name"])
	o.kind = StringName(d.get("kind", "cutter"))
	for good: Variant in d.get("cost", {}):
		o.cost[StringName(good)] = int(d["cost"][good])
	o.stage = int(d["stage"])
	o.launch_tick = int(d.get("launch", -1))
	return o
