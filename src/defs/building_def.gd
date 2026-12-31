class_name BuildingDef
extends Resource
## A kind of building: size on the 1 m grid, cost, build time and (for now) the look of its placeholder model.
## Instances in res://data/buildings/*.tres; the simulation refers to them by id.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Group in the build menu: housing, production, storage, ...
@export var category: StringName
## Size in metres (cells) before rotation: x = width, y = depth.
@export var footprint := Vector2i(4, 4)
## Parts of that rectangle where the building does not stand (before turning; the door side is at the greatest y): others
## may use them. So a building can have the shape of an L or a T.
@export var gaps: Array[Rect2i] = []
## The cell before the door, counted in the footprint like gaps ((-1, -1) = before the middle of the front).
@export var door := Vector2i(-1, -1)
## The part of the footprint where the building itself stands, when something was added to it; its middle is
## the 0 of the model. Empty = the whole footprint.
@export var body := Rect2i()
## What was added (accusative, for "Dobuduj …"), and what it costs and takes to add it to a building without it.
@export var annex: String
@export var annex_cost: Dictionary[StringName, int] = {}
@export var annex_time: int = 0
## Cells beside the footprint for a low landing stage at the water (empty = never), and the way of people to
## it from the door, cell by cell. What was added may then stand in the water as well.
@export var landing := Rect2i()
@export var landing_way: Array[Vector2i] = []
## Goods taken from the settlement stock when the building is placed.
@export var build_cost: Dictionary[StringName, int] = {}
## Game minutes (ticks) the construction takes.
@export var build_time: int = 240
## Ground it may stand on (TerrainDef ids); empty = any buildable ground.
@export var allowed_terrain: Array[StringName] = []
## The only kind of land (GameSetup.LANDS) where it can stand, because its treasure is there; empty = everywhere.
@export var land: StringName = &""
## Only where this grows well (&"" = everywhere), whatever the kind of land.
@export var fertile: StringName = &""
## Cells of the footprint that must be bare rock (for a quarry; it may then stand on rock).
@export var rock_cells: int = 0
## Levelling a slope (in 0.25 m steps): the building may dig into the ground by up to max_cut (the ground
## under it is lowered) and stand on a stone foundation up to max_fill high on the lower side.
## Together they are the largest height difference inside the footprint.
@export var max_cut: int = 2
@export var max_fill: int = 6

## Dwellings (flats) in the building and how many people each holds (decision D6), e.g. [4] for a small house,
## [6, 6] for a town house with two flats. Empty = nobody lives there.
@export var dwellings: Array[int] = []

## Walls of bricks: it is as warm inside as behind glass (rules in the simulation).
@export var bricks := false

@export_group("Production")
## Work places (0 = nobody works there).
@export var workers: int = 0
## What its workers are called.
@export var job_male: String = "robotnik"
@export var job_female: String = "robotnica"
## One production cycle: takes recipe_inputs from the building's input buffer, works recipe_time minutes
## at full staff (fewer workers = slower; only in working hours) and puts recipe_outputs to its output buffer.
@export var recipe_inputs: Dictionary[StringName, int] = {}
@export var recipe_outputs: Dictionary[StringName, int] = {}
@export var recipe_time: int = 0
## Another recipe with the same time (empty = none): it takes turns with the first one whenever there is what it needs.
@export var second_inputs: Dictionary[StringName, int] = {}
@export var second_outputs: Dictionary[StringName, int] = {}
## And one more, usually with something rare.
@export var third_inputs: Dictionary[StringName, int] = {}
@export var third_outputs: Dictionary[StringName, int] = {}
@export var fourth_inputs: Dictionary[StringName, int] = {}
@export var fourth_outputs: Dictionary[StringName, int] = {}
## What each cycle takes from the land: &"tree" = cuts the nearest tree within work_radius; &"fish" = its people fish
## at the water within work_radius; &"game" = its people hunt; &"forage" = they gather what ripens;
## &"hens" = they keep hens; &"sheep" = they keep sheep on a pasture; &"pigs" = pigs in a pen; &"cows" = cows on a pasture; &"horses" = horses with a stable;
## &"bees" = bees, which bring nothing in winter; &"salt" = sea water: the sea has to be within work_radius of its plot.
@export var harvest: StringName = &""
## Metres from the building's centre.
@export var work_radius: int = 0
## How many cycles of goods the input and output buffers hold.
@export var buffer_cycles: int = 2


## Goods can be taken here and fetched from here; its workers are porters.
@export var store := false
## A store only for food, and for grain and flour (a granary).
@export var food_only := false
## Its workers are dockers: they serve the ships first and take two loads at once for them.
@export var docks := false
## It may stand on a quay as well as on the ground.
@export var on_quay := false
## A crane: stands only at the edge of a quay, its front to the water, and lifts goods into ships.
@export var crane := false
## A tavern: sailors and settlers sit there, what is brought to it is served, and it is open until late.
@export var tavern := false
## A tavern for the settlers themselves, in the middle of the settlement: draughts, skittles, dances, and children come too.
@export var inn := false
## A fish market: people of the settlement fetch fish there for supper.
@export var market := false
## A bathhouse: it stands over the hot spring (its cells in the footprint: a square) and people sit in the water.
@export var bath := false
## A watch house: its guards work in shifts, also at night, and walk around (the night watch in the simulation).
@export var watch := false
## A battery: stands like a crane at the edge of a quay, and its crew salutes ships with the guns that were brought to it.
@export var battery := false
@export var pool := Rect2i()
## The royal page that allows it (empty = none is needed).
@export var privilege: StringName = &""
## What it gladly uses, but works as well without: how much of it is kept ready there.
@export var extra_inputs: Dictionary[StringName, int] = {}
## Goods that are only made for its own use and never leave it, or come there without a store.
@export var inner_goods: Array[String] = []
## The harbour master's office with the board of ships.
@export var office := false
## Its workers drive carts (one each), which go only on roads.
@export var carts := false


## Has work places (for production or porters).
func employs() -> bool:
	return workers > 0


## Has work of its own (others who are employed carry goods): also a shipyard, whose ships are no goods, and the
## harbour master's office, which makes nothing at all but knows everything, and the bathhouse.
func works() -> bool:
	return produces() or slip or office or bath or watch or battery


## Its front must be the edge of a quay, with a way behind its back.
func at_edge() -> bool:
	return crane or battery


func produces() -> bool:
	return workers > 0 and recipe_time > 0 and not recipe_outputs.is_empty()


@export_group("Placeholder look")
@export var wall_color := Color(0.94, 0.89, 0.78)
@export var roof_color := Color(0.71, 0.26, 0.18)
@export var wall_height: float = 3.0
@export var chimney := false
## Metres of the depth in front of the walls left open as a yard with work stations.
@export var yard: float = 0.0
## Metres of the width left open at the right side of the walls (a lean-to with a workbench).
@export var side: float = 0.0
## A roof on posts without walls: work inside is always visible.
@export var open_walls := false
## A field: no walls and no inside, but a crop that grows with the progress of the work.
@export var field := false
## A field for vegetables: the player chooses the plants, and there are two harvests a year.
@export var garden := false
## Planted once and harvested every year: apple trees (they need until the autumn of the next year), hops on poles,
## grapes, which also grow where it is too steep for others, and olives, which give more with every year.
@export var orchard := false
@export var hops := false
@export var vines := false
@export var olive_trees := false
## Beds of spices around a little pond, which are picked twice a year: at the end of spring and at the end of summer.
@export var spice_beds := false
## Rows of woad, whose leaves are picked twice a year: in the middle of summer and in the middle of autumn.
@export var woad_rows := false
## Drawn like a field, but with a fence around grass, for animals.
@export var pasture := false
## The least land that can be drawn (m²).
@export var least_cells: int = 20
## An open quarry: ledges cut into the rock, no walls and no inside.
@export var pit := false
## Makes something nobody needs for living: it gets only what is left of food and grain when there is enough for days.
@export var luxury := false
## A windmill's sails above the door, turning while it works.
@export var sails := false
## A shipyard at the shore with a slipway into the water; each of its work cycles is one stage of a ship.
@export var slip := false
## Where the workers stand (x, z from the middle; the door side is +z) and the direction they look in, in
## degrees (0 = towards the door side); and what each does there: saw, saw_other, split, bench, stand,
## mine or hoe (walks around the field).
@export var work_spots: Array[Vector3] = []
@export var work_poses: Array[String] = []


## A field or a garden: something is sown there and harvested.
func sown() -> bool:
	return field and not pasture


## What is planted there stays for good.
func perennial() -> bool:
	return orchard or hops or vines or olive_trees or spice_beds or woad_rows


## Its recipes: [what it takes, what it gives].
func recipes() -> Array[Array]:
	var out: Array[Array] = [[recipe_inputs, recipe_outputs]]
	if not second_outputs.is_empty():
		out.append([second_inputs, second_outputs])
	if not third_outputs.is_empty():
		out.append([third_inputs, third_outputs])
	if not fourth_outputs.is_empty():
		out.append([fourth_inputs, fourth_outputs])
	return out


## Size of the building itself, without what was added.
func plot() -> Vector2i:
	return body.size if body.size.x > 0 else footprint


## Whether its mirror image is another shape (then the player may choose).
func flips() -> bool:
	for gap: Rect2i in gaps:
		if Rect2i(footprint.x - gap.end.x, gap.position.y, gap.size.x, gap.size.y) not in gaps:
			return true
	return false


## The worker's station is in the open (yard or shed), so it can be seen without looking inside.
func spot_in_open(index: int) -> bool:
	if side > 0.0 and work_spots[index].x > plot().x * 0.5 - side - 0.45:
		return true
	return open_walls or field or pit or slip or crane or docks or (yard > 0.0 and work_spots[index].y > plot().y * 0.5 - yard - 0.45)
