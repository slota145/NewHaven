class_name Building
extends RefCounted
## One building in the region (or its construction site while not done).

var id: int
var def_id: StringName
## Corner cell with the smallest x and z.
var origin: Vector2i
## Quarter turns, 0..3 (1 and 3 swap width and depth).
var rotation: int
## Built as its mirror image (left and right swapped).
var flip := false
## Something is being added to it, from started_tick to finish_tick; it works and is lived in meanwhile.
var adding := false
## Size on the grid after rotation.
var size: Vector2i
## Floor level in 0.25 m steps (the highest ground under it; the foundation fills down to the lowest).
var base_height: int
var ground_low: int
## A field's own shape: its cells, sorted (empty for buildings, which fill their rectangle).
var cells := PackedInt32Array()
## The cells of a building that does not fill its rectangle (BuildingDef.gaps), sorted; empty = it does.
var shape := PackedInt32Array()
## Where the building itself stands when something was added to it (BuildingDef.body); empty = all of it.
var body := Rect2i()
## What was added to it stands in the water, or has a landing stage there; and the cells of the stage (LandingStage).
var pier := false
var stage := PackedInt32Array()
## The cell before the door where the building has its own place for it. A drawn field's gate: the cell outside it ((-1, -1) = in the middle of the front, as in a building).
var gate := Vector2i(-1, -1)
## A quarry cut into a big rock (RockFace), not lying on flat rock.
var face := false
## It stands on the stones of a quay.
var quay := false
## An iron works that should cast a gun now (Battery).
var casting := false
## A tailor or a forge whose work the castle waits for (GearSystem).
var arming := false
## A shipyard standing at a stone quay, paved on its level (ShoreFace).
var paved := false
## How many height steps the yard of a shipyard, or the ground under a hut with a pier, is above the water.
var over_water := 6
## Cells of its beach that are water (ShoreFace.Site).
var wet: Array[int] = []
## The ship being built in a shipyard (null = none ordered).
var order: ShipOrder
var done := false
var started_tick: int
var finish_tick: int
## Scheduler event that finishes the construction.
var finish_event: int

# production (see ProductionSystem)
## Workers employed now (set by WorkforceSystem).
var workers := 0
## Places the player wants filled (at most the def's workers) and WorkforceSystem.Priority.
var wanted_workers := 0
var priority := 1
## Stopped by the player.
var paused := false
## Goods waiting to be used / to be taken away.
var input: Dictionary[StringName, int] = {}
var output: Dictionary[StringName, int] = {}
## A cycle has started (its inputs are taken) and work done in it: worker-minutes.
var cycle_active := false
var work := 0
## Cell index of the tree being cut (-1 = none).
var target := -1
## When that tree fell (-1 = it still stands). It lies there until it is cut up and carried to the hut.
var felled_tick := -1
## Fields: sheaves of this harvest that are at the gate already.
var gathered := 0
## Fields (Farming): when the sowing was finished (-1 = not sown), how far the crop has grown (0..1, worked out from the
## date), and whether there was a harvest before (stubble lies on the field).
var sown_tick := -1
## Ticks of rain on what grows there (Farming).
var rained := 0
var grown := 0.0
var harvested := false
## How many harvests there have been (olive trees: the older, the more they bear).
var harvests := 0
## Vegetable gardens (Crops): what the player wants there, what is planted now and what grew there before.
var crop: StringName = &""
var planted: StringName = &""
var previous: StringName = &""
## A chicken coop: its birds (Poultry).
var flock: Flock
## A pasture: its sheep (Shepherding).
var herd: FarmHerd
## Fields: the shepherd brought dung, the next harvest is larger.
var manured := false
## Which recipe the cycle going on (or the last one) is of (BuildingDef.recipes).
var recipe := 0
## It is not the first one.
var second: bool:
	get:
		return recipe > 0
## Hundredths of a good the land has added so far (LandGifts).
var spare := 0
## ProductionSystem.Status, for the UI.
var status := 0


func rect() -> Rect2i:
	return Rect2i(origin, size)


## The middle of the building itself (0 of its model).
func middle() -> Vector2:
	var r := body if body.size.x > 0 else rect()
	return Vector2(r.position) + Vector2(r.size) * 0.5


## The cell in front of the door (the model's door faces +z before turning).
@warning_ignore("integer_division")
func door() -> Vector2i:
	if gate.x >= 0:
		return gate
	var mid := origin + size / 2
	match rotation:
		1:
			return Vector2i(origin.x + size.x, mid.y)
		2:
			return Vector2i(mid.x, origin.y - 1)
		3:
			return Vector2i(origin.x - 1, mid.y)
	return Vector2i(mid.x, origin.y + size.y)


## 0..1 construction progress.
func progress(now: int) -> float:
	return 1.0 if done else elapsed(now)


## 0..1 of the time from started_tick to finish_tick.
func elapsed(now: int) -> float:
	return clampf(float(now - started_tick) / maxf(finish_tick - started_tick, 1), 0.0, 1.0)


func to_dict() -> Dictionary:
	var d := {"id": id, "def": def_id, "x": origin.x, "z": origin.y, "rot": rotation, "w": size.x, "d": size.y,
		"base": base_height, "low": ground_low, "done": done, "start": started_tick, "finish": finish_tick,
		"event": finish_event, "workers": workers, "wanted": wanted_workers, "prio": priority,
		"paused": paused, "input": input, "output": output,
		"cycle": cycle_active, "work": work, "target": target, "status": status}
	if flip:
		d["flip"] = true
	if adding:
		d["adding"] = true
	if felled_tick >= 0:
		d["felled"] = felled_tick
	if gathered:
		d["gathered"] = gathered
	if sown_tick >= 0:
		d["sown"] = sown_tick
	if rained:
		d["rained"] = rained
	if harvests:
		d["harvests"] = harvests
	if harvested:
		d["stubble"] = true
	if crop != &"":
		d["crop"] = [crop, planted, previous]
	if flock:
		d["flock"] = flock.to_dict()
	if herd:
		d["herd"] = herd.to_dict()
	if manured:
		d["manured"] = true
	if recipe:
		d["recipe"] = recipe
	if spare:
		d["spare"] = spare
	if face:
		d["face"] = true
	if not wet.is_empty():
		d["wet"] = wet.duplicate()
	if over_water != 6:
		d["over"] = over_water
	if paved:
		d["paved"] = true
	if quay:
		d["quay"] = true
	if casting:
		d["casting"] = true
	if pier:
		d["pier"] = true
	if not stage.is_empty():
		d["stage"] = Array(stage)
	if order:
		d["order"] = order.to_dict()
	if not cells.is_empty():
		d["cells"] = Array(cells)
	if not shape.is_empty():
		d["shape"] = Array(shape)
	if body.size.x > 0:
		d["body"] = [body.position.x, body.position.y, body.size.x, body.size.y]
	if gate.x >= 0:
		d["gate"] = [gate.x, gate.y]
	return d


static func from_dict(d: Dictionary) -> Building:
	var b := Building.new()
	b.id = int(d["id"])
	b.def_id = StringName(d["def"])
	b.origin = Vector2i(int(d["x"]), int(d["z"]))
	b.rotation = int(d["rot"])
	b.size = Vector2i(int(d["w"]), int(d["d"]))
	b.base_height = int(d["base"])
	b.ground_low = int(d["low"])
	for cell: Variant in d.get("cells", []):
		b.cells.append(int(cell))
	for cell: Variant in d.get("shape", []):
		b.shape.append(int(cell))
	var own: Array = d.get("body", [0, 0, 0, 0])
	b.body = Rect2i(int(own[0]), int(own[1]), int(own[2]), int(own[3]))
	var way_in: Array = d.get("gate", [-1, -1])
	b.gate = Vector2i(int(way_in[0]), int(way_in[1]))
	b.flip = bool(d.get("flip", false))
	b.adding = bool(d.get("adding", false))
	b.face = bool(d.get("face", false))
	b.paved = bool(d.get("paved", false))
	b.quay = bool(d.get("quay", false))
	b.casting = bool(d.get("casting", false))
	b.pier = bool(d.get("pier", false))
	for cell: Variant in d.get("stage", []):
		b.stage.append(int(cell))
	for bits: Variant in d.get("wet", []):
		b.wet.append(int(bits))
	b.over_water = int(d.get("over", 6))
	if d.has("order"):
		b.order = ShipOrder.from_dict(d["order"])
	b.done = bool(d["done"])
	b.started_tick = int(d["start"])
	b.finish_tick = int(d["finish"])
	b.finish_event = int(d["event"])
	b.workers = int(d.get("workers", 0))
	b.wanted_workers = int(d.get("wanted", b.workers))
	b.priority = int(d.get("prio", 1))
	b.paused = bool(d.get("paused", false))
	for good: Variant in (d.get("input", {}) as Dictionary):
		b.input[StringName(good)] = int(d["input"][good])
	for good: Variant in (d.get("output", {}) as Dictionary):
		b.output[StringName(good)] = int(d["output"][good])
	b.cycle_active = bool(d.get("cycle", false))
	b.work = int(d.get("work", 0))
	b.target = int(d.get("target", -1))
	b.felled_tick = int(d.get("felled", -1))
	b.gathered = int(d.get("gathered", 0))
	b.sown_tick = int(d.get("sown", -1))
	b.rained = int(d.get("rained", 0))
	b.harvested = bool(d.get("stubble", false))
	b.harvests = int(d.get("harvests", 0))
	b.status = int(d.get("status", 0))
	var crops: Array = d.get("crop", ["", "", ""])
	b.crop = StringName(crops[0])
	b.planted = StringName(crops[1])
	b.previous = StringName(crops[2])
	if d.has("flock"):
		b.flock = Flock.from_dict(d["flock"])
	if d.has("herd"):
		b.herd = FarmHerd.from_dict(d["herd"])
	b.manured = bool(d.get("manured", false))
	b.spare = int(d.get("spare", 0))
	b.recipe = int(d.get("recipe", 1 if d.get("second", false) else 0))
	return b
