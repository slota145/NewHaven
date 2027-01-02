class_name WorkshopModels
extends RefCounted
## Voxel models of the workshops and stores, after the concepts in assets/concepts/buildings: woodcutter, sawmill,
## mill, bakery, storehouse, cart shed, fisher's hut and net house. Built from the same pieces as HouseModels (walls, windows, roofs), also with
## a simple form for the distance and stages of construction. The ground of the plot is level with the floor here,
## because people work in front of the building. Things around them match the work stations in the definitions.

const IDS: Array[StringName] = [&"woodcutter", &"sawmill", &"mill", &"bakery", &"storehouse", &"cart_shed", &"fisher_hut", &"net_house", &"hunter_lodge", &"gatherer_hut", LeatherModels.TANNERY, LeatherModels.SHOEMAKER, TailorModels.TAILOR, GranaryModels.GRANARY, CoopModels.COOP, DairyModels.DAIRY, ApiaryModels.APIARY, SaltModels.WORKS, PotteryModels.WORKS, TarModels.YARD, WineryModels.WINERY, OilMillModels.MILL_HOUSE, SpiceHouseModels.HOUSE, DyeHouseModels.HOUSE, MineModels.MINE, IronModels.WORKS, ForgeModels.FORGE, BreweryModels.BREWERY, TavernModels.TAVERN, InnModels.INN, BathModels.HOUSE, PowderMillModels.MILL]
const TIMBER := HouseModels.TIMBER
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const PALE := HouseModels.PALE
const LINEN := HouseModels.LINEN
const IRON := HouseModels.IRON
const HOLE := HouseModels.HOLE
const PLANK := Color("#ddb98a", 0.0)
const BARK := Color("#6b4730", 0.0)
const DUST := Color("#e6c98f", 0.0)
const SACKING := Color("#cdb486", 0.0)
const HAY := Color("#dcb64c", 0.0)
const CRUST := Color("#c78040", 0.0)
const STEEL := Color("#a9b0b8", 0.0)
const WATER := Color("#4fb3bf", 0.0)
const FIRE := Color("#e8762c", 0.0)
const SOOT := Color("#3c2620", 0.0)
const GRASS := Color("#7ea83a", 0.75)
const BRICKS: Array[Color] = [Color("#9c4a38", 0.0), Color("#ab5542", 0.0), Color("#8d4031", 0.0), Color("#b8644e", 0.0)]
## Top of the stone base of the walls, and how far roofs reach beyond the walls (m).
const BASE := 0.72
const EAVES := HouseModels.EAVES
## Before the hunters' lodge: the middle of the frame for hides and the floor of the smokehouse, from the middle of the plot.
const HIDE_FRAME := Vector3(-2.75, 1.05, 1.35)
const SMOKEHOUSE := Vector3(2.85, 0.1, 1.1)
## On the tables of the gatherers' hut: the trays for what they brought (drawn by CitizensView).
const TRAYS: Array[Vector3] = [Vector3(-2.85, 0.98, 1.75), Vector3(-2.25, 0.98, 1.75), Vector3(-1.65, 0.98, 1.75), Vector3(1.6, 0.98, 1.05), Vector3(2.2, 0.98, 1.05)]
## The mill, an octagon: half its width at the ground, above the gallery and under the cap; the gallery's height and reach.
const MILL_FOOT := 2.25
const MILL_LOW := 2.0
const MILL_HIGH := 1.55
const GALLERY := 2.55
const GALLERY_OUT := 2.8
## Which side of the opened mill each of its eight walls goes with (BuildingModels.WALL_DIRS); wall i looks 45° * i from +x to +z.
const MILL_SIDES: Array[int] = [0, 0, 2, 2, 1, 1, 3, 3]

static var _kept: Dictionary[String, ArrayMesh] = {}


class Look:
	extends HouseModels.Look
	var awning := Color("#c23b30", 0.0)
	## Upright boards instead of plaster.
	var boards := false
	var paint := WOOD
	## Walls of fieldstone up to the top (a mill).
	var stone := false
	## Rise of the roof per metre.
	var pitch := 1.0


## A wall of an octagonal tower that leans inwards: `low` from the middle at y0, `high` at y1.
class Slant:
	extends HouseModels.Face
	var low: float
	var high: float
	var y0: float
	var y1: float

	func _init(side: int, p_low: float, p_high: float, p_y0: float, p_y1: float) -> void:
		super(Rect2(0, 0, 1, 1), 0)
		var a := side * PI / 4.0
		n = Vector3(cos(a), 0, sin(a))
		u = Vector3.UP.cross(n)
		low = p_low
		high = p_high
		y0 = p_y0
		y1 = p_y1
		half = low * tan(PI / 8.0)

	func away(y: float) -> float:
		return lerpf(low, high, (y - y0) / (y1 - y0))

	func half_at(y: float) -> float:
		return away(y) * tan(PI / 8.0)

	func at(a: float, y: float, d: float) -> Vector3:
		return n * (away(y) + d) + u * a + Vector3(0, y, 0)

	func corner(way: float, y: float, d := 0.0) -> Vector3:
		return n * (away(y) + d) + u * way * (away(y) + d) * tan(PI / 8.0) + Vector3(0, y, 0)


static func is_workshop(def: BuildingDef) -> bool:
	return def.id in IDS


static func looks(def: BuildingDef) -> int:
	return 3 if def.sails or GranaryModels.has(def) else 2


static func look_of(def: BuildingDef, b: Building) -> int:
	return absi(hash(Vector2i(b.id, 7))) % looks(def)


static func look(def: BuildingDef, which: int) -> Look:
	var s := Look.new()
	var red: Array[Color] = [Color("#b8452f", 0.0), Color("#c65539", 0.0), Color("#a83c2a", 0.0), Color("#d0633f", 0.0)]
	var brown: Array[Color] = [Color("#6b4a30", 0.0), Color("#7a5638", 0.0), Color("#5f4029", 0.0), Color("#856040", 0.0)]
	var moss: Array[Color] = [Color("#585034", 0.0), Color("#63503c", 0.0), Color("#4e3c30", 0.0), Color("#5f7030", 0.0), Color("#5a4838", 0.0), Color("#6f8238", 0.0)]
	var straw: Array[Color] = [Color("#d9b25a", 0.0), Color("#e0be6c", 0.0), Color("#cca34b", 0.0), Color("#e6cc7a", 0.0)]
	var blue: Array[Color] = [Color("#4b6484", 0.0), Color("#567192", 0.0), Color("#425974", 0.0), Color("#627e9f", 0.0)]
	var russet: Array[Color] = [Color("#8a4a30", 0.0), Color("#97563a", 0.0), Color("#7c4029", 0.0), Color("#a26244", 0.0)]
	var hay: Array[Color] = [Color("#b8934f", 0.0), Color("#c49f5a", 0.0), Color("#a98443", 0.0), Color("#cdaa68", 0.0)]
	var russet_moss: Array[Color] = [Color("#8a4230", 0.0), Color("#97503a", 0.0), Color("#7c3a29", 0.0), Color("#6f7a34", 0.0), Color("#93492f", 0.0), Color("#a25a40", 0.0)]
	var pine: Array[Color] = [Color("#46503c", 0.0), Color("#505a42", 0.0), Color("#3d4636", 0.0), Color("#5f7038", 0.0), Color("#4a5544", 0.0)]
	s.roof = brown
	if LeatherModels.has(def):
		LeatherModels.look(s, def.id, which)
	elif GranaryModels.has(def):
		GranaryModels.look(s, which)
	elif CoopModels.has(def):
		CoopModels.look(s, which)
	elif DairyModels.has(def):
		DairyModels.look(s, which)
	elif ApiaryModels.has(def):
		ApiaryModels.look(s, which)
	elif SaltModels.has(def):
		SaltModels.look(s, which)
	elif PotteryModels.has(def):
		PotteryModels.look(s, which)
	elif TarModels.has(def):
		TarModels.look(s, which)
	elif WineryModels.has(def):
		WineryModels.look(s, which)
	elif OilMillModels.has(def):
		OilMillModels.look(s, which)
	elif SpiceHouseModels.has(def):
		SpiceHouseModels.look(s, which)
	elif DyeHouseModels.has(def):
		DyeHouseModels.look(s, which)
	elif BathModels.has(def):
		BathModels.look(s, which)
	elif MineModels.has(def):
		MineModels.look(s, which)
	elif IronModels.has(def):
		IronModels.look(s, which)
	elif ForgeModels.has(def):
		ForgeModels.look(s, which)
	elif BreweryModels.has(def):
		BreweryModels.look(s, which)
	elif TavernModels.has(def):
		TavernModels.look(s, which)
	elif InnModels.has(def):
		InnModels.look(s, which)
	match def.id:
		&"woodcutter":
			s.roof = moss if which == 0 else straw
			s.logs = which == 0
			s.boards = which == 1
			s.thatch = which == 1
			s.lean_to = which == 1
			s.plaster = Color("#7a5232", 0.0)
			s.timber = TIMBER
		&"fisher_hut":
			s.boards = true
			s.paint = Color("#5f8aa3", 0.0) if which == 0 else Color("#a8523a", 0.0)
			s.roof = straw if which == 0 else moss
			s.thatch = which == 0
			s.shutter = LINEN
			s.plaster = Color("#51758a", 0.0) if which == 0 else Color("#8a4431", 0.0)
			s.timber = LINEN if which == 0 else PALE
		&"hunter_lodge":
			s.logs = true
			s.roof = russet_moss if which == 0 else pine
			s.plaster = Color("#5f412a", 0.0)
			s.timber = TIMBER
		&"gatherer_hut":
			s.boards = true
			s.paint = Color("#cfae76", 0.0) if which == 0 else Color("#b08d5c", 0.0)
			s.roof = straw if which == 0 else hay
			s.thatch = true
			s.plaster = Color("#c09f68", 0.0) if which == 0 else Color("#a38152", 0.0)
			s.timber = WOOD if which == 0 else Color("#5f8fae", 0.0)
			s.shutter = WOOD if which == 0 else Color("#5f8fae", 0.0)
		&"net_house":
			s.boards = true
			s.paint = Color("#a34a33", 0.0) if which == 0 else Color("#4f7a86", 0.0)
			s.roof = blue if which == 0 else russet
			s.shutter = LINEN
			s.plaster = Color("#8a3f2c", 0.0) if which == 0 else Color("#456c77", 0.0)
			s.timber = LINEN
		&"sawmill":
			s.roof = brown if which == 0 else red
			s.boards = which == 1
			s.pitch = 0.75
		&"cart_shed":
			s.roof = russet if which == 0 else straw
			s.thatch = which == 1
			s.pitch = 0.75
		&"bakery":
			s.roof = red if which == 0 else brown
			s.plaster = Color("#f5dfb3", 0.0) if which == 0 else Color("#dca144", 0.0)
			s.awning = Color("#c23b30", 0.0) if which == 0 else Color("#3a78b5", 0.0)
		&"storehouse":
			s.roof = blue if which == 0 else russet
		&"mill":
			s.roof = [russet, blue, red][which]
			s.plaster = [Color("#f0dcb2", 0.0), Color("#f4f0e6", 0.0), HouseModels.STONES[1]][which]
			s.stone = which == 2
	return s


## The finished building as one mesh, shared by all that look the same (the mill without its sails).
static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %s %d %d %s %.1f" % [def.id, AnnexModels.has(def, b), look_of(def, b), b.base_height - b.ground_low, detail, alpha]
	if b.pier:
		key += " pier %d %s" % [b.over_water, b.stage.is_empty()]
	if not _kept.has(key):
		if _kept.size() >= HouseModels.KEPT:
			_kept.clear()
		var m := MeshBuilder.new()
		var s := look(def, look_of(def, b))
		var plain := not GranaryModels.has(def) and not CoopModels.has(def) and not DairyModels.has(def) and not ApiaryModels.has(def) and not SaltModels.has(def) and not PotteryModels.has(def) and not TarModels.has(def) and not WineryModels.has(def) and not OilMillModels.has(def) and not SpiceHouseModels.has(def) and not DyeHouseModels.has(def) and not MineModels.has(def) and not IronModels.has(def) and not ForgeModels.has(def) and not BreweryModels.has(def) and not TavernModels.has(def) and not InnModels.has(def) and not BathModels.has(def) and not PowderMillModels.has(def)
		if plain:
			_ground(m, def, b, detail)
			if detail:
				_yard(m, def, AnnexModels.has(def, b))
		if def.id == &"bakery":
			_awning(m, s)
		if def.sails:
			for side: int in 8:
				_mill_wall(m, s, side, detail, 1.0)
			_cap(m, s, detail)
		elif CoopModels.has(def):
			CoopModels.finished(m, s, b, detail)
		elif DairyModels.has(def):
			DairyModels.finished(m, s, b, detail)
		elif ApiaryModels.has(def):
			ApiaryModels.finished(m, s, b, detail)
		elif SaltModels.has(def):
			SaltModels.finished(m, s, b, detail)
		elif PotteryModels.has(def):
			PotteryModels.finished(m, s, b, detail)
		elif TarModels.has(def):
			TarModels.finished(m, s, b, detail)
		elif PowderMillModels.has(def):
			PowderMillModels.finished(m, b, detail)
		elif WineryModels.has(def):
			WineryModels.finished(m, s, b, detail)
		elif OilMillModels.has(def):
			OilMillModels.finished(m, s, b, detail)
		elif SpiceHouseModels.has(def):
			SpiceHouseModels.finished(m, s, b, detail)
		elif DyeHouseModels.has(def):
			DyeHouseModels.finished(m, s, b, detail)
		elif BathModels.has(def):
			BathModels.finished(m, s, b, detail)
		elif MineModels.has(def):
			MineModels.finished(m, s, b, detail)
		elif IronModels.has(def):
			IronModels.finished(m, s, b, detail)
		elif ForgeModels.has(def):
			ForgeModels.finished(m, s, b, detail)
		elif BreweryModels.has(def):
			BreweryModels.finished(m, s, b, detail)
		elif TavernModels.has(def):
			TavernModels.finished(m, s, b, detail)
		elif InnModels.has(def):
			InnModels.finished(m, s, b, detail)
		elif not plain:
			GranaryModels.finished(m, s, look_of(def, b), b, detail)
		elif def.open_walls:
			_shed(m, def, detail)
			_stores(m, def, s, detail)
			_roof(m, def, s, detail, 1.0)
		else:
			HouseModels._base(m, s, BuildingModels.covered(def), BASE, detail)
			for wall: int in 4:
				_wall(m, def, s, wall, detail, false, AnnexModels.has(def, b))
			_roof(m, def, s, detail, 1.0)
		if AnnexModels.has(def, b):
			AnnexModels.ground(m, def, b, detail)
			AnnexModels.base(m, def, detail)
			for wall: int in 4:
				AnnexModels.wall(m, def, s, wall, detail, false)
			AnnexModels.roof(m, def, s, detail, 1.0)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		_kept[key] = m.build()
	return _kept[key]


## Forgets the shared meshes.
static func clear() -> void:
	_kept.clear()


## Pieces for looking inside, like BuildingModels.parts().
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var s := look(def, look_of(def, b))
	if GranaryModels.has(def):
		return GranaryModels.parts(s, look_of(def, b), b)
	if CoopModels.has(def):
		return CoopModels.parts(s, b)
	if DairyModels.has(def):
		return DairyModels.parts(s, b)
	if ApiaryModels.has(def):
		return ApiaryModels.parts(s, b)
	if SaltModels.has(def):
		return SaltModels.parts(s, b)
	if PotteryModels.has(def):
		return PotteryModels.parts(s, b)
	if TarModels.has(def):
		return TarModels.parts(s, b)
	if PowderMillModels.has(def):
		return PowderMillModels.parts(b)
	if WineryModels.has(def):
		return WineryModels.parts(s, b)
	if OilMillModels.has(def):
		return OilMillModels.parts(s, b)
	if SpiceHouseModels.has(def):
		return SpiceHouseModels.parts(s, b)
	if DyeHouseModels.has(def):
		return DyeHouseModels.parts(s, b)
	if BathModels.has(def):
		return BathModels.parts(s, b)
	if MineModels.has(def):
		return MineModels.parts(s, b)
	if IronModels.has(def):
		return IronModels.parts(s, b)
	if ForgeModels.has(def):
		return ForgeModels.parts(s, b)
	if BreweryModels.has(def):
		return BreweryModels.parts(s, b)
	if TavernModels.has(def):
		return TavernModels.parts(s, b)
	if InnModels.has(def):
		return InnModels.parts(s, b)
	var annex := AnnexModels.has(def, b)
	var base := MeshBuilder.new()
	_ground(base, def, b, true)
	_yard(base, def, annex)
	var walls: Array[ArrayMesh] = []
	var roof := MeshBuilder.new()
	if def.sails:
		var from := base.colors.size()
		_mill_inside(base)
		_mark(base, from)
		var sides: Array[MeshBuilder] = [MeshBuilder.new(), MeshBuilder.new(), MeshBuilder.new(), MeshBuilder.new()]
		for side: int in 8:
			_mill_wall(sides[MILL_SIDES[side]], s, side, true, 1.0)
		for m: MeshBuilder in sides:
			walls.append(m.build())
		_cap(roof, s, true)
	elif def.open_walls:
		_shed(base, def, true)
		var from := base.colors.size()
		_stores(base, def, s, true)
		_mark(base, from)
		_roof(roof, def, s, true, 1.0)
		if annex:
			AnnexModels.ground(base, def, b, true)
			AnnexModels.base(base, def, true)
			AnnexModels.wall(base, def, s, 3, true, true)
			AnnexModels.roof(roof, def, s, true, 1.0)
	else:
		HouseModels._base(base, s, BuildingModels.covered(def), BASE, true)
		var from := base.colors.size()
		_inside(base, def)
		if annex:
			AnnexModels.inside(base, def, look_of(def, b))
		_mark(base, from)
		if annex:
			AnnexModels.ground(base, def, b, true)
			AnnexModels.base(base, def, true)
			AnnexModels.roof(roof, def, s, true, 1.0)
		for wall: int in 4:
			var m := MeshBuilder.new()
			_wall(m, def, s, wall, true, true, annex)
			if annex:
				AnnexModels.wall(m, def, s, wall, true, true)
			walls.append(m.build())
		_roof(roof, def, s, true, 1.0)
		if def.id == &"bakery":
			# it would hide the bakers
			_awning(roof, s)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## A workshop being built.
static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var s := look(def, look_of(def, b))
	if GranaryModels.has(def):
		GranaryModels.site(m, s, look_of(def, b), b, progress)
		return m.build()
	if CoopModels.has(def):
		CoopModels.site(m, s, b, progress)
		return m.build()
	if DairyModels.has(def):
		DairyModels.site(m, s, b, progress)
		return m.build()
	if ApiaryModels.has(def):
		ApiaryModels.site(m, s, b, progress)
		return m.build()
	if SaltModels.has(def):
		SaltModels.site(m, s, b, progress)
		return m.build()
	if PotteryModels.has(def):
		PotteryModels.site(m, s, b, progress)
		return m.build()
	if TarModels.has(def):
		TarModels.site(m, s, b, progress)
		return m.build()
	if PowderMillModels.has(def):
		PowderMillModels.site(m, b, progress)
		return m.build()
	if WineryModels.has(def):
		WineryModels.site(m, s, b, progress)
		return m.build()
	if OilMillModels.has(def):
		OilMillModels.site(m, s, b, progress)
		return m.build()
	if SpiceHouseModels.has(def):
		SpiceHouseModels.site(m, s, b, progress)
		return m.build()
	if DyeHouseModels.has(def):
		DyeHouseModels.site(m, s, b, progress)
		return m.build()
	if BathModels.has(def):
		BathModels.site(m, s, b, progress)
		return m.build()
	if MineModels.has(def):
		MineModels.site(m, s, b, progress)
		return m.build()
	if IronModels.has(def):
		IronModels.site(m, s, b, progress)
		return m.build()
	if ForgeModels.has(def):
		ForgeModels.site(m, s, b, progress)
		return m.build()
	if BreweryModels.has(def):
		BreweryModels.site(m, s, b, progress)
		return m.build()
	if TavernModels.has(def):
		TavernModels.site(m, s, b, progress)
		return m.build()
	if InnModels.has(def):
		InnModels.site(m, s, b, progress)
		return m.build()
	var r := BuildingModels.covered(def)
	_ground(m, def, b, true)
	if AnnexModels.has(def, b):
		AnnexModels.site(m, def, b, s, progress)
	if progress < 0.15:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, r)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return m.build()
	if def.sails:
		for side: int in 8:
			_mill_wall(m, s, side, true, clampf((progress - 0.1) / 0.65, 0.1, 1.0))
		if progress >= 0.4 and progress < 0.85:
			for side: int in 8:
				var f := Slant.new(side, GALLERY_OUT, GALLERY_OUT, 0.0, 1.0)
				m.beam(f.corner(1.0, BuildingModels.FLOOR_Y), f.corner(1.0, 6.0), 0.09, WOOD)
				m.beam(f.corner(-1.0, 4.4), f.corner(1.0, 4.4), 0.07, LIGHT)
				HouseModels._plate(m, f, -f.half, f.half, 4.0, 4.06, -0.6, 0.02, PALE)
		if progress >= 0.85:
			_cap(m, s, true)
	elif def.open_walls:
		_shed(m, def, true, clampf((progress - 0.1) / 0.45, 0.1, 1.0))
		if progress >= 0.5:
			_trusses(m, def, s, true)
		if progress >= 0.65:
			_roof(m, def, s, true, clampf((progress - 0.55) / 0.45, 0.2, 0.8))
	else:
		HouseModels._base(m, s, r, lerpf(0.35, BASE, clampf((progress - 0.15) / 0.1, 0.0, 1.0)), true)
		if progress >= 0.3:
			HouseModels._frame(m, def, r, progress >= 0.45 and not LeatherModels.has(def))
			if progress >= 0.45 and LeatherModels.has(def):
				LeatherModels.rafters(m, def, _top(def))
		if progress >= 0.58:
			for wall: int in 4:
				if wall == 1 or wall == 3 or progress >= 0.68:
					_wall(m, def, s, wall, true, false, AnnexModels.has(def, b))
			HouseModels._scaffold(m, def, r)
		if progress >= 0.78:
			_roof(m, def, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))
	return m.build()


## The middle of the fireplace or oven on the floor.
static func hearth(def: BuildingDef) -> Vector3:
	if DairyModels.has(def):
		return DairyModels.hearth()
	if BreweryModels.has(def):
		return BreweryModels.hearth()
	if TavernModels.has(def):
		return TavernModels.hearth()
	if InnModels.has(def):
		return InnModels.hearth()
	if LeatherModels.has(def):
		return LeatherModels.hearth(def)
	var r := BuildingModels.covered(def)
	if def.id == &"bakery":
		return Vector3(r.end.x - 1.05, BuildingModels.FLOOR_Y, -1.55)
	return Vector3(r.end.x - 0.55, BuildingModels.FLOOR_Y, r.get_center().y)


static func chimney_top(def: BuildingDef) -> Vector3:
	if DairyModels.has(def):
		return DairyModels.chimney_top()
	if SaltModels.has(def):
		return SaltModels.chimney_top()
	if PotteryModels.has(def):
		return PotteryModels.chimney_top()
	if TarModels.has(def):
		return TarModels.chimney_top()
	if WineryModels.has(def):
		return WineryModels.chimney_top()
	if OilMillModels.has(def):
		return OilMillModels.chimney_top()
	if DyeHouseModels.has(def):
		return DyeHouseModels.chimney_top()
	if BathModels.has(def):
		return BathModels.chimney_top()
	if MineModels.has(def):
		return MineModels.chimney_top()
	if IronModels.has(def):
		return IronModels.chimney_top()
	if ForgeModels.has(def):
		return ForgeModels.chimney_top()
	if BreweryModels.has(def):
		return BreweryModels.chimney_top()
	if TavernModels.has(def):
		return TavernModels.chimney_top()
	if InnModels.has(def):
		return InnModels.chimney_top()
	var at := hearth(def)
	return Vector3(BuildingModels.covered(def).end.x + 0.05 if def.id == &"bakery" else at.x, _ridge(def, 1.0) + 0.75, at.z)


static func sails_place() -> Vector3:
	return Vector3(0.0, 5.75, GALLERY_OUT + 0.28)


## Four lattice arms with canvas, standing crosswise; they turn around z.
static func sails() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.24, -0.24, -0.25), Vector3(0.24, 0.24, 0.16), WOOD, true)
	m.beam(Vector3(0, 0, -1.6), Vector3(0, 0, -0.2), 0.26, TIMBER)
	var length := BuildingModels.SAIL_LENGTH
	for i: int in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var arm := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-arm.y, arm.x, 0)
		m.beam(Vector3.ZERO, arm * length, 0.13, WOOD)
		m.beam(arm * 0.7 + side * 0.36, arm * length + side * 0.36, 0.06, LIGHT)
		for k: int in 9:
			var at := arm * lerpf(0.72, length - 0.03, k / 8.0)
			m.beam(at, at + side * 0.86, 0.05, LIGHT)
		for face: float in [-0.012, 0.012]:
			m.quad(arm * 0.75 + side * 0.4 + Vector3(0, 0, face), arm * (length - 0.05) + side * 0.4 + Vector3(0, 0, face),
				arm * (length - 0.05) + side * 0.84 + Vector3(0, 0, face), arm * 0.75 + side * 0.84 + Vector3(0, 0, face),
				Vector3(0, 0, signf(face)), LINEN)
	return m.build()


# --- ground and roofs --------------------------------------------------------------------------------------

static func _mark(m: MeshBuilder, from: int) -> void:
	for i: int in range(from, m.colors.size()):
		m.colors[i].a = BuildingModels.INSIDE


static func _tint(c: Color, k: float) -> Color:
	return HouseModels._shade(c, k)


## The trodden plot, level with the floor, held by stones on the lower side, with grass at its edges.
static func _ground(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool) -> void:
	var half := Vector2(def.plot()) * 0.5 - Vector2(0.05, 0.05)
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := BuildingModels.FLOOR_Y
	if not detail:
		m.box(Vector3(-half.x, drop, -half.y), Vector3(half.x, y - 0.02, half.y), HouseModels.STONES[0])
	m.quad(Vector3(-half.x, y, -half.y), Vector3(half.x, y, -half.y), Vector3(half.x, y, half.y), Vector3(-half.x, y, half.y),
		Vector3.UP, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(def.plot().x * 10 + def.plot().y, 1)
	for wall: int in 4:
		var f := HouseModels.Face.new(Rect2(-half, half * 2.0), wall)
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 3.0):
			if rng.randf() < 0.6:
				var u := lerpf(-f.half, f.half - 0.3, rng.randf())
				var deep := rng.randf_range(0.12, 0.35)
				HouseModels._plate(m, f, u, u + rng.randf_range(0.15, 0.4), y, y + rng.randf_range(0.03, 0.13), -deep, 0.0, _tint(GRASS, rng.randf_range(0.85, 1.05)))
	# lighter and darker patches of earth
	for i: int in def.plot().x * 3:
		var at := Vector2(rng.randf_range(-half.x + 0.1, half.x - 0.8), rng.randf_range(half.y - maxf(def.yard, 0.6), half.y - 0.5))
		var to := at + Vector2(rng.randf_range(0.2, 0.7), rng.randf_range(0.15, 0.45))
		var c := _tint(HouseModels.EARTH, rng.randf_range(0.86, 1.12))
		var up := y + 0.004 + i * 0.0004
		m.quad(Vector3(at.x, up, at.y), Vector3(to.x, up, at.y), Vector3(to.x, up, to.y), Vector3(at.x, up, to.y), Vector3.UP, c)


static func _top(def: BuildingDef) -> float:
	return BuildingModels.FLOOR_Y + def.wall_height


static func _low(def: BuildingDef, pitch: float) -> float:
	return _top(def) - EAVES * pitch + 0.08


static func _ridge(def: BuildingDef, pitch: float) -> float:
	var r := BuildingModels.covered(def)
	return _low(def, pitch) + ((r.size.y if LeatherModels.has(def) else r.size.x) * 0.5 + EAVES) * pitch


## The roof with its gables and chimney, ridge from front to back. share: how much is covered already.
static func _roof(m: MeshBuilder, def: BuildingDef, s: Look, detail: bool, share: float) -> void:
	if LeatherModels.has(def):
		LeatherModels.roof(m, def, s, detail, share, _low(def, s.pitch), _top(def))
		return
	var r := BuildingModels.covered(def)
	var rng := HouseModels._dice(def.plot().x, 5)
	HouseModels._slopes(m, s, r.size.x * 0.5 + EAVES, _low(def, s.pitch), r.size.y * 0.5 + 0.35, r.get_center().y, s.pitch, detail, share, rng)
	if def.open_walls:
		if share >= 1.0:
			_trusses(m, def, s, detail)
		return
	for wall: int in [2, 3]:
		HouseModels._gable(m, s, HouseModels.Face.new(r, wall), _top(def), detail, wall == 3 or def.id != &"storehouse")
	if def.id == &"gatherer_hut" and detail and share >= 1.0:
		_thatch_top(m, def, s)
	if not def.chimney or share < 0.7:
		return
	var at := chimney_top(def)
	if def.id == &"bakery":
		_brick_chimney(m, r.end.x, at, detail)
	else:
		HouseModels._chimney(m, Vector2(at.x, at.z), _top(def), at.y - 0.25, detail)


## The wide chimney of the oven, outside on the side wall.
static func _brick_chimney(m: MeshBuilder, wall: float, at: Vector3, detail: bool) -> void:
	var rng := HouseModels._dice(3, 8)
	var y0 := BuildingModels.FLOOR_Y
	for part: Array in [[0.8, y0, 2.3], [0.66, 2.3, 2.5], [0.52, 2.5, 2.7], [0.4, 2.7, at.y - 0.2]]:
		var half: float = part[0]
		var low: float = part[1]
		var high: float = part[2]
		var r := Rect2(wall - 0.3, at.z - half, 0.7, half * 2.0)
		m.box(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, high, r.end.y), BRICKS[0])
		if detail:
			for side: int in 4:
				if side != 1 or low > 2.6:
					_bricks(m, HouseModels.Face.new(r, side), low, high, rng)
	m.box(Vector3(wall - 0.38, at.y - 0.2, at.z - 0.48), Vector3(wall + 0.48, at.y, at.z + 0.48), BRICKS[3], true)
	m.quad(Vector3(wall - 0.2, at.y + 0.005, at.z - 0.28), Vector3(wall + 0.3, at.y + 0.005, at.z - 0.28), Vector3(wall + 0.3, at.y + 0.005, at.z + 0.28),
		Vector3(wall - 0.2, at.y + 0.005, at.z + 0.28), Vector3.UP, HOLE)


static func _bricks(m: MeshBuilder, f: HouseModels.Face, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	var y := y0
	while y < y1 - 0.01:
		var to_y := minf(y + 0.14, y1)
		var u := -f.half
		while u < f.half - 0.01:
			var to := u + rng.randf_range(0.2, 0.5)
			if to > f.half - 0.12:
				to = f.half
			HouseModels._flat(m, f, u, to, y, to_y, 0.012, _tint(BRICKS[rng.randi() % 4], rng.randf_range(0.95, 1.05)))
			u = to
		y = to_y


# --- closed buildings --------------------------------------------------------------------------------------

static func _door_u(def: BuildingDef) -> float:
	if LeatherModels.has(def):
		return LeatherModels.door_u(def)
	return {&"woodcutter": -0.95, &"fisher_hut": -0.85, &"net_house": 0.0, &"bakery": -1.35}.get(def.id, 0.0)


## Windows of a wall as seen from outside: along it, height, width.
static func _panes(def: BuildingDef, wall: int) -> Array[Vector3]:
	if LeatherModels.has(def):
		return LeatherModels.panes(def, wall)
	match def.id:
		&"woodcutter":
			if wall == 2:
				return [Vector3(0.85, 1.35, 0.7)]
			if wall == 1:
				return [Vector3(0.0, 1.35, 0.7)]
		&"fisher_hut":
			if wall == 2:
				return [Vector3(1.05, 1.3, 0.8)]
			if wall == 1:
				return [Vector3(0.0, 1.3, 0.8)]
		&"hunter_lodge":
			if wall == 2:
				return [Vector3(-1.75, 1.35, 0.7), Vector3(1.55, 1.35, 0.7)]
			if wall < 2:
				return [Vector3(-0.9, 1.35, 0.7)] if wall == 0 else [Vector3(0.0, 1.35, 0.7)]
		&"gatherer_hut":
			if wall < 2:
				return [Vector3(-1.0, 1.3, 0.75)] if wall == 0 else [Vector3(1.0, 1.3, 0.75)]
		&"net_house":
			if wall == 2:
				return [Vector3(-2.0, 1.35, 0.8), Vector3(2.0, 1.35, 0.8)]
			if wall < 2:
				return [Vector3(0.0, 1.35, 0.8)]
		&"bakery":
			if wall == 2:
				return [Vector3(1.4, 1.3, 1.2)]
			if wall == 1:
				return [Vector3(-1.0, 1.35, 0.8), Vector3(1.0, 1.35, 0.8)]
			if wall == 0:
				return [Vector3(-1.45, 1.35, 0.7)]
		&"storehouse":
			if wall == 2:
				return [Vector3(-2.1, 1.35, 0.6), Vector3(2.1, 1.35, 0.6)]
			if wall < 2:
				return [Vector3(-2.0, 2.65, 0.6), Vector3(2.0, 2.65, 0.6)]
	return []


static func _wall(m: MeshBuilder, def: BuildingDef, s: Look, wall: int, detail: bool, inside: bool, annex := false) -> void:
	var r := BuildingModels.covered(def)
	var f := HouseModels.Face.new(r, wall)
	var top := _top(def)
	var box := BuildingModels._wall_box(def, wall)
	m.box(Vector3(box.position.x, BuildingModels.FLOOR_Y, box.position.y), Vector3(box.end.x, top, box.end.y), s.plaster)
	if s.logs:
		HouseModels._logs(m, f, top, detail)
	elif s.boards:
		_boards(m, f, BASE, top, detail, s.paint, TIMBER if s.paint == WOOD else s.timber)
	else:
		HouseModels._timber(m, s, f, BASE, top, wall, detail)
		if detail and def.id == &"storehouse":
			HouseModels._plate(m, f, -f.half, f.half, 2.4, 2.56, 0.0, 0.045, s.timber)
	for p: Vector3 in _panes(def, wall):
		HouseModels._window(m, f, p.x, p.y, p.z, 0.85, s, def.id == &"bakery" and wall < 2, detail)
	if wall == 2:
		if def.id == &"storehouse":
			_gate(m, f, s, detail)
		else:
			HouseModels._door(m, f, _door_u(def), s, detail)
	if LeatherModels.has(def):
		LeatherModels.wall(m, def, s, f, wall, detail)
	if def.id == HutModels.HUT and wall == 0 and not annex:
		_wood_store(m, f, s, detail)
	if def.id == &"bakery" and wall == 2 and detail:
		_pretzel_sign(m, f)
	if def.id == &"net_house" and detail:
		_net_house_wall(m, f, wall)
	if def.id == &"gatherer_hut" and wall < 3 and detail:
		_herb_wall(m, f, wall)
	if def.id == &"hunter_lodge" and wall == 2:
		_trophy(m, f)
	if def.id == &"fisher_hut" and detail:
		_fishing_gear(m, f, wall)
	if inside:
		_inner_wall(m, def, s, f.inner(), wall, top)


static func _boards(m: MeshBuilder, f: HouseModels.Face, y0: float, y1: float, detail: bool, paint := WOOD, edge := TIMBER) -> void:
	var n := roundi(f.half * 2.0 / (0.24 if detail else 0.8))
	for i: int in n:
		var u := lerpf(-f.half, f.half, float(i) / n)
		HouseModels._plate(m, f, u + 0.01, lerpf(-f.half, f.half, (i + 1.0) / n) - 0.01, y0, y1, 0.0, 0.05 + 0.015 * (i % 2), _tint(paint, [0.92, 1.06, 0.98, 1.12, 0.88][i % 5]))
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, minf(side * (f.half - 0.16), side * (f.half + 0.07)), maxf(side * (f.half - 0.16), side * (f.half + 0.07)), y0, y1, 0.0, 0.09, edge)
	HouseModels._plate(m, f, -f.half, f.half, y1 - 0.16, y1, 0.0, 0.09, edge)


## Firewood along the side wall of a woodcutters' hut without the lean-to, in one look under a small roof.
static func _wood_store(m: MeshBuilder, f: HouseModels.Face, s: Look, detail: bool) -> void:
	if s.lean_to:
		for i: int in 3:
			HouseModels._plate(m, f, -f.half - 0.1, f.half + 0.1, 2.2 - i * 0.13, 2.34 - i * 0.13, i * 0.13, i * 0.13 + 0.17, s.roof[i])
		for u: float in [-f.half, f.half - 0.1]:
			HouseModels._plate(m, f, u, u + 0.1, BuildingModels.FLOOR_Y, 1.95, 0.32, 0.42, TIMBER)
	if not detail:
		return
	for row: int in 6 if s.lean_to else 3:
		for i: int in 10 - (row % 2 if s.lean_to else row):
			var u := -1.05 + i * 0.21 + (row % 2 if s.lean_to else row) * 0.1
			var y := BuildingModels.FLOOR_Y + row * 0.19
			HouseModels._plate(m, f, u, u + 0.19, y, y + 0.18, 0.1, 0.38, _tint(BARK, 1.0 + 0.1 * (i % 2)))
			HouseModels._flat(m, f, u + 0.03, u + 0.16, y + 0.03, y + 0.15, 0.385, PLANK if (i + row) % 3 else PALE)


## The double door of the storehouse, and over it the hatch of the loft with a beam and a hook.
static func _gate(m: MeshBuilder, f: HouseModels.Face, s: Look, detail: bool) -> void:
	var low := BuildingModels.FLOOR_Y
	HouseModels._plate(m, f, -1.1, 1.1, low, 2.45, 0.0, 0.09, WOOD)
	var y := 3.95
	HouseModels._plate(m, f, -0.45, 0.45, y, y + 1.15, 0.0, 0.06, HOLE)
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, minf(side * 0.5, side * 0.92), maxf(side * 0.5, side * 0.92), y, y + 1.15, 0.0, 0.1, LIGHT)
	m.beam(f.at(0, y + 1.45, -0.3), f.at(0, y + 1.45, 0.72), 0.17, TIMBER)
	if not detail:
		return
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, side * 1.18 - 0.08, side * 1.18 + 0.08, low, 2.45, 0.0, 0.14, s.timber)
		for bar: float in [0.4, 1.75]:
			HouseModels._plate(m, f, minf(side * 0.3, side * 1.08), maxf(side * 0.3, side * 1.08), low + bar, low + bar + 0.08, 0.09, 0.12, IRON)
		HouseModels._plate(m, f, side * 0.12 - 0.03, side * 0.12 + 0.03, 1.15, 1.4, 0.09, 0.15, IRON)
		for i: int in 3:
			var u := side * (0.28 + i * 0.28)
			HouseModels._plate(m, f, u - 0.012, u + 0.012, low, 2.45, 0.09, 0.097, _tint(WOOD, 0.62))
		HouseModels._plate(m, f, side * 0.71 - 0.18, side * 0.71 + 0.18, y + 0.5, y + 0.6, 0.1, 0.13, TIMBER)
	HouseModels._plate(m, f, -0.02, 0.02, low, 2.45, 0.09, 0.1, HOLE)
	HouseModels._plate(m, f, -1.3, 1.3, 2.45, 2.62, 0.0, 0.17, s.timber)
	HouseModels._plate(m, f, -0.55, 0.55, y - 0.12, y, 0.0, 0.2, s.timber)
	HouseModels._plate(m, f, -0.55, 0.55, y + 1.15, y + 1.27, 0.0, 0.14, s.timber)
	# pulley, rope and hook
	HouseModels._plate(m, f, -0.05, 0.05, y + 1.1, y + 1.38, 0.55, 0.69, IRON)
	HouseModels._plate(m, f, -0.02, 0.02, y - 0.45, y + 1.15, 0.6, 0.64, HouseModels.ROPE)
	HouseModels._plate(m, f, -0.05, 0.09, y - 0.62, y - 0.45, 0.59, 0.65, IRON)


## Bunches of herbs drying under the eaves.
static func _herb_wall(m: MeshBuilder, f: HouseModels.Face, wall: int) -> void:
	var places: Array[float] = [0.4, 0.85, 1.3, 1.75]
	if wall == 1:
		places = [-1.75, -1.3, -0.85, -0.4]
	elif wall == 2:
		places = [-2.3, -1.85, -1.4, 1.4, 1.85, 2.3]
	var greens: Array[Color] = [Color("#5f9a45", 0.0), Color("#b9a35c", 0.0), Color("#4f8648", 0.0), Color("#8a6fae", 0.0)]
	HouseModels._plate(m, f, places[0] - 0.2, -1.2 if wall == 2 else places[-1] + 0.2, 2.06, 2.12, 0.06, 0.2, WOOD)
	if wall == 2:
		HouseModels._plate(m, f, 1.2, 2.5, 2.06, 2.12, 0.06, 0.2, WOOD)
	for i: int in places.size():
		var u := places[i]
		HouseModels._plate(m, f, u - 0.02, u + 0.02, 1.94, 2.06, 0.11, 0.15, LINEN)
		HouseModels._plate(m, f, u - 0.05, u + 0.05, 1.78, 1.95, 0.08, 0.18, _tint(greens[i % 4], 0.85))
		HouseModels._plate(m, f, u - 0.13, u + 0.13, 1.45, 1.8, 0.07, 0.24, greens[i % 4])


## Crossed poles that hold the thatch on the ridge, and grass and flowers that have taken root in it.
static func _thatch_top(m: MeshBuilder, def: BuildingDef, s: Look) -> void:
	var r := BuildingModels.covered(def)
	var top := _ridge(def, s.pitch)
	var out := 0.62
	for i: int in 6:
		var z := lerpf(r.position.y - 0.1, r.end.y + 0.1, i / 5.0)
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(side * out, top - out * s.pitch + 0.16, z), Vector3(-side * 0.26, top + 0.26 * s.pitch + 0.16, z), 0.09, WOOD)
	var dice := HouseModels._dice(9, 4)
	for i: int in 7:
		var side := -1.0 if i % 2 else 1.0
		var x := dice.randf_range(0.9, r.size.x * 0.5) * side
		var at := Vector3(x, top - absf(x) * s.pitch + 0.1, dice.randf_range(r.position.y + 0.3, r.end.y - 0.3))
		m.box(at + Vector3(-0.2, -0.05, -0.16), at + Vector3(0.2, 0.09, 0.16), Color("#74a044", 0.75), true)
		for k: int in 3:
			var p := at + Vector3(-0.13 + k * 0.13, 0.1, dice.randf_range(-0.1, 0.1))
			m.box(p - Vector3(0.035, 0.03, 0.035), p + Vector3(0.035, 0.07, 0.035), [LINEN, Color("#e9c93f", 0.0), Color("#e79bb0", 0.0)][k])


## Tables with trays, straw beehives, clay jars, baskets and a bed of herbs.
static func _gatherers_yard(m: MeshBuilder, y: float) -> void:
	_bench(m, Vector3(-3.2, y, 1.45), Vector3(-1.3, 0.86, 2.05))
	_bench(m, Vector3(1.25, y, 0.75), Vector3(2.6, 0.86, 1.35))
	for t: Vector3 in TRAYS:
		m.box(t + Vector3(-0.27, -0.12, -0.2), t + Vector3(0.27, -0.09, 0.2), LIGHT)
		for side: float in [-1.0, 1.0]:
			m.box(t + Vector3(-0.27, -0.12, side * 0.19 - 0.02), t + Vector3(0.27, -0.01, side * 0.19 + 0.02), WOOD)
			m.box(t + Vector3(side * 0.26 - 0.02, -0.12, -0.2), t + Vector3(side * 0.26 + 0.02, -0.01, 0.2), WOOD)
	# beehives on a low bench
	m.box(Vector3(2.75, y + 0.28, 1.9), Vector3(3.45, y + 0.35, 3.4), LIGHT, true)
	for z: float in [2.0, 3.2]:
		m.box(Vector3(2.85, y, z), Vector3(3.35, y + 0.28, z + 0.1), WOOD)
	for z: float in [2.25, 3.02]:
		for i: int in 6:
			var half: float = [0.3, 0.32, 0.31, 0.27, 0.2, 0.1][i]
			var c := HAY if i % 2 else _tint(HAY, 0.88)
			m.box(Vector3(3.1 - half, y + 0.35 + i * 0.105, z - half * 0.72), Vector3(3.1 + half, y + 0.455 + i * 0.105, z + half * 0.72), c)
			m.box(Vector3(3.1 - half * 0.72, y + 0.35 + i * 0.105, z - half), Vector3(3.1 + half * 0.72, y + 0.455 + i * 0.105, z + half), c)
		m.box(Vector3(2.77, y + 0.4, z - 0.06), Vector3(2.8, y + 0.5, z + 0.06), HOLE)
	# clay jars
	for jar: Array in [[-3.0, 2.75, 0.2, 0.5], [-2.55, 2.95, 0.16, 0.38], [0.95, 1.0, 0.18, 0.46]]:
		var at := Vector3(jar[0], y, jar[1])
		var k: float = jar[2]
		var h: float = jar[3]
		var clay := Color("#b8623c", 0.0) if k > 0.17 else Color("#9a4c30", 0.0)
		m.box(at + Vector3(-k * 0.7, 0, -k * 0.7), at + Vector3(k * 0.7, h * 0.2, k * 0.7), clay)
		m.box(at + Vector3(-k, h * 0.2, -k * 0.75), at + Vector3(k, h * 0.7, k * 0.75), clay)
		m.box(at + Vector3(-k * 0.75, h * 0.2, -k), at + Vector3(k * 0.75, h * 0.7, k), clay)
		m.box(at + Vector3(-k * 0.55, h * 0.7, -k * 0.55), at + Vector3(k * 0.55, h, k * 0.55), _tint(clay, 1.12))
		m.quad(at + Vector3(-k * 0.4, h + 0.005, -k * 0.4), at + Vector3(k * 0.4, h + 0.005, -k * 0.4), at + Vector3(k * 0.4, h + 0.005, k * 0.4), at + Vector3(-k * 0.4, h + 0.005, k * 0.4), Vector3.UP, HOLE)
	# the bed of herbs behind its little fence
	m.box(Vector3(-3.3, y, 3.35), Vector3(-1.5, y + 0.1, 4.25), Color("#6b4a30", 0.0))
	for i: int in 10:
		var at := Vector3(-3.1 + (i % 5) * 0.36, y + 0.1, 3.58 + float(i % 2) * 0.42)
		m.box(at - Vector3(0.09, 0, 0.09), at + Vector3(0.09, 0.2 + 0.05 * (i % 3), 0.09), Color("#5fa048", 0.75) if i % 2 else Color("#4a8a42", 0.75))
		m.box(at + Vector3(-0.035, 0.25, -0.035), at + Vector3(0.035, 0.36, 0.035), [LINEN, Color("#8e62c4", 0.0), Color("#e9c93f", 0.0)][i % 3])
	for x: float in [-3.36, -2.43, -1.5]:
		for z: float in [3.3, 4.25]:
			m.box(Vector3(x, y, z), Vector3(x + 0.07, y + 0.45, z + 0.07), WOOD)
	for h: float in [0.16, 0.34]:
		for z: float in [3.31, 4.27]:
			m.box(Vector3(-3.36, y + h, z), Vector3(-1.43, y + h + 0.06, z + 0.04), LIGHT)
		for x: float in [-3.34, -1.48]:
			m.box(Vector3(x, y + h, 3.3), Vector3(x + 0.04, y + h + 0.06, 4.3), LIGHT)
	for at: Vector3 in [Vector3(1.6, y, 3.95), Vector3(0.95, y, 1.75)]:
		m.box(at + Vector3(-0.24, 0, -0.18), at + Vector3(0.24, 0.13, 0.18), PALE)
		m.box(at + Vector3(-0.28, 0.13, -0.21), at + Vector3(0.28, 0.24, 0.21), LIGHT, true)
		m.box(at + Vector3(-0.23, 0.2, -0.16), at + Vector3(0.23, 0.245, 0.16), TIMBER)


## White antlers over the door.
static func _trophy(m: MeshBuilder, f: HouseModels.Face) -> void:
	var bone := Color("#e6dcc4", 0.0)
	HouseModels._plate(m, f, -0.11, 0.11, 2.62, 2.98, 0.08, 0.24, bone)
	HouseModels._plate(m, f, -0.07, 0.07, 2.45, 2.64, 0.08, 0.26, _tint(bone, 0.93))
	for s: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, minf(s * 0.03, s * 0.08), maxf(s * 0.03, s * 0.08), 2.78, 2.84, 0.24, 0.25, HOLE)
		var p := Vector2(s * 0.1, 2.95)
		for step: Vector2 in [Vector2(0.24, 0.1), Vector2(0.2, 0.2), Vector2(0.1, 0.24), Vector2(0.06, 0.2)]:
			var q := p + Vector2(step.x * s, step.y)
			m.beam(f.at(p.x, p.y, 0.18), f.at(q.x, q.y, 0.22), 0.075, bone)
			m.beam(f.at(q.x, q.y, 0.22), f.at(q.x - s * 0.1, q.y + 0.2, 0.36), 0.055, bone)
			p = q


static func _pretzel_sign(m: MeshBuilder, f: HouseModels.Face) -> void:
	m.beam(f.at(-0.42, 2.72, 0.0), f.at(-0.42, 2.72, 0.95), 0.07, TIMBER)
	m.beam(f.at(-0.42, 2.35, 0.03), f.at(-0.42, 2.72, 0.4), 0.05, TIMBER)
	for d: float in [0.42, 0.82]:
		m.beam(f.at(-0.42, 2.5, d), f.at(-0.42, 2.72, d), 0.025, IRON)
	# the pretzel hangs across the street: a ring with crossed ends
	var ring: Array[Vector2] = [Vector2(0.42, 2.42), Vector2(0.34, 2.24), Vector2(0.44, 2.05), Vector2(0.62, 1.97), Vector2(0.8, 2.05), Vector2(0.9, 2.24), Vector2(0.82, 2.42), Vector2(0.62, 2.3)]
	for i: int in 8:
		var p := ring[i]
		var q := ring[(i + 1) % 8]
		m.beam(f.at(-0.42, p.y + 0.06, p.x), f.at(-0.42, q.y + 0.06, q.x), 0.085, CRUST)
	m.beam(f.at(-0.42, 2.36, 0.62), f.at(-0.42, 2.1, 0.48), 0.07, CRUST)
	m.beam(f.at(-0.42, 2.36, 0.62), f.at(-0.42, 2.1, 0.76), 0.07, CRUST)


# --- sheds -------------------------------------------------------------------------------------------------

## Posts on stone footings with braces. share: how much of it stands already.
static func _shed(m: MeshBuilder, def: BuildingDef, detail: bool, share := 1.0) -> void:
	var r := BuildingModels.covered(def)
	var top := _top(def)
	var y0 := BuildingModels.FLOOR_Y
	var head := lerpf(y0 + 0.8, top - 0.1, clampf(share / 0.5, 0.0, 1.0))
	var mid := r.get_center().y
	for z: float in [r.position.y, mid, r.end.y]:
		for x: float in [r.position.x, 0.0, r.end.x]:
			if x == 0.0 and z == mid:
				continue
			m.box(Vector3(x - 0.24, y0, z - 0.24), Vector3(x + 0.24, y0 + 0.45, z + 0.24), HouseModels.STONES[1])
			m.box(Vector3(x - 0.15, y0 + 0.45, z - 0.15), Vector3(x + 0.15, head, z + 0.15), WOOD)
			if detail:
				m.box(Vector3(x - 0.2, y0 + 0.45, z - 0.2), Vector3(x + 0.2, y0 + 0.52, z + 0.2), HouseModels.STONES[3])
			if share < 0.6 or not detail:
				continue
			# braces along both directions, only inwards at the ends
			for way: float in [-1.0, 1.0]:
				if absf(x + way) < r.end.x and z != mid:
					m.beam(Vector3(x, top - 0.95, z), Vector3(x + way * 0.75, top - 0.2, z), 0.13, LIGHT)
				if x != 0.0 and z + way > r.position.y and z + way < r.end.y:
					m.beam(Vector3(x, top - 0.95, z), Vector3(x, top - 0.2, z + way * 0.75), 0.13, LIGHT)
	if share >= 0.55:
		for x: float in [r.position.x, r.end.x]:
			m.box(Vector3(x - 0.13, top - 0.24, r.position.y - 0.25), Vector3(x + 0.13, top, r.end.y + 0.25), WOOD, true)


## The timber carrying the roof of a shed; it goes away with the roof when one looks inside.
static func _trusses(m: MeshBuilder, def: BuildingDef, s: Look, detail: bool) -> void:
	var r := BuildingModels.covered(def)
	var top := _top(def)
	var mid := r.get_center().y
	var half := r.size.x * 0.5
	var rise := half * s.pitch
	for z: float in [r.position.y, mid, r.end.y]:
		m.box(Vector3(r.position.x - 0.2, top - 0.24, z - 0.12), Vector3(r.end.x + 0.2, top, z + 0.12), WOOD, true)
		m.beam(Vector3(0, top, z), Vector3(0, top + rise, z), 0.2, WOOD)
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(side * half, top - 0.05, z), Vector3(0, top + rise - 0.05, z), 0.2, WOOD)
			m.beam(Vector3(side * 0.1, top + 0.1, z), Vector3(side * half * 0.5, top + rise * 0.48, z), 0.14, LIGHT)
			if detail:
				m.beam(Vector3(side * half * 0.5, top, z), Vector3(side * half * 0.5, top + rise * 0.48, z), 0.12, LIGHT)


## What stands under the roof of a shed.
static func _stores(m: MeshBuilder, def: BuildingDef, s: Look, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	if def.id == &"sawmill":
		if not detail:
			return
		SawmillModels.machine(m)
		# the workbench
		_bench(m, Vector3(-3.2, y, -2.6), Vector3(-1.0, 1.1, -1.85))
		m.box(Vector3(-2.75, 1.1, -2.35), Vector3(-1.4, 1.18, -2.1), PLANK)
		m.box(Vector3(-1.35, 1.1, -2.5), Vector3(-1.2, 1.22, -2.2), WOOD)
		if s.boards:
			# a wall of boards behind it with the tools
			var back := HouseModels.Face.new(Rect2(-3.45, -4.45, 2.9, 0.12), 2)
			for i: int in 12:
				var u := lerpf(-1.45, 1.21, i / 11.0)
				HouseModels._plate(m, back, u, u + 0.23, y, 2.5 + 0.06 * (i % 3), -0.05, 0.02 + 0.01 * (i % 2), _tint(WOOD, 0.9 + 0.06 * (i % 4)))
			_tools(m, back, 0.0, 1.9)
		for i: int in 3:
			_stump(m, Vector3(-3.0 + i * 0.75, y, -3.7 + 0.15 * (i % 2)), 0.26, 0.45 + 0.1 * (i % 2))
	elif def.id == &"cart_shed":
		var bales: Array[Vector3] = [Vector3(-3.3, 0, -4.35), Vector3(-2.1, 0, -4.35), Vector3(-0.9, 0, -4.35), Vector3(-2.7, 0.62, -4.3), Vector3(-1.5, 0.62, -4.3), Vector3(-3.3, 0, -3.5), Vector3(-2.1, 1.24, -4.25)]
		for p: Vector3 in bales:
			_bale(m, p + Vector3(0, y, 0), detail)
		if not detail:
			return
		# spare wheels, sacks of oats, harness, the trough
		_wheel(m, Vector3(3.3, y + 0.52, -3.6), 0.5)
		_wheel(m, Vector3(3.3, y + 0.52, -2.5), 0.5)
		for i: int in 4:
			@warning_ignore("integer_division")
			_sack(m, Vector3(1.0 + (i % 2) * 0.6, y, -4.1 + (i / 2) * 0.55), 0.25, 0.68)
		_barrel(m, Vector3(2.45, y, -4.05), 0.3, 0.85)
		_trough(m, Vector3(-0.65, y, -2.0), Vector3(0.65, 0.78, -1.4))
		for z: float in [-1.75, -1.45]:
			m.beam(Vector3(-3.38, 2.3, z), Vector3(-3.36, 1.5, z + 0.08), 0.06, IRON)
			m.beam(Vector3(-3.38, 1.5, z + 0.08), Vector3(-3.38, 2.3, z + 0.16), 0.06, WOOD)


# --- things ------------------------------------------------------------------------------------------------

static func _log(m: MeshBuilder, a: Vector3, b: Vector3, radius: float) -> void:
	var ahead := (b - a).normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	for k: int in 2:
		var w := side * radius * (1.0 if k == 0 else 0.68)
		var h := Vector3.UP * radius * (0.68 if k == 0 else 1.0)
		m.quad(a + w + h, b + w + h, b - w + h, a - w + h, Vector3.UP, _tint(BARK, 1.05))
		m.quad(a + w - h, b + w - h, b - w - h, a - w - h, Vector3.DOWN, _tint(BARK, 0.75))
		for way: float in [-1.0, 1.0]:
			m.quad(a + w * way - h, b + w * way - h, b + w * way + h, a + w * way + h, side * way, _tint(BARK, 0.88))
		for end: Vector3 in [a, b]:
			var out := -ahead if end == a else ahead
			m.quad(end + w + h, end + w - h, end - w - h, end - w + h, out, _tint(BARK, 0.8))
			var p := end + out * 0.012
			m.quad(p + w * 0.82 + h * 0.82, p + w * 0.82 - h * 0.82, p - w * 0.82 - h * 0.82, p - w * 0.82 + h * 0.82, out, PLANK)
			p += out * 0.006
			m.quad(p + w * 0.35 + h * 0.35, p + w * 0.35 - h * 0.35, p - w * 0.35 - h * 0.35, p - w * 0.35 + h * 0.35, out, PALE)


static func _stump(m: MeshBuilder, at: Vector3, radius: float, high: float) -> void:
	for k: int in 2:
		var x := radius if k == 0 else radius * 0.68
		var z := radius * 0.68 if k == 0 else radius
		m.box(at - Vector3(x, 0, z), at + Vector3(x, high, z), BARK)
		m.quad(at + Vector3(-x * 0.85, high + 0.01, -z * 0.85), at + Vector3(x * 0.85, high + 0.01, -z * 0.85), at + Vector3(x * 0.85, high + 0.01, z * 0.85), at + Vector3(-x * 0.85, high + 0.01, z * 0.85), Vector3.UP, PLANK)


## Crossed legs that hold a log lying along z (or along x).
static func _trestle(m: MeshBuilder, at: Vector3, half: float, high: float, along_x := false) -> void:
	var w := Vector3(0, 0, half) if along_x else Vector3(half, 0, 0)
	var up := Vector3(0, high, 0)
	m.beam(at - w, at + w * 0.55 + up, 0.1, LIGHT)
	m.beam(at + w, at - w * 0.55 + up, 0.1, LIGHT)


static func _bench(m: MeshBuilder, lo: Vector3, hi: Vector3) -> void:
	m.box(Vector3(lo.x, hi.y - 0.1, lo.z), hi, PALE, true)
	for x: float in [lo.x + 0.08, hi.x - 0.2]:
		for z: float in [lo.z + 0.06, hi.z - 0.18]:
			m.box(Vector3(x, lo.y, z), Vector3(x + 0.12, hi.y - 0.1, z + 0.12), WOOD)
	m.box(Vector3(lo.x + 0.1, lo.y + 0.25, lo.z + 0.1), Vector3(hi.x - 0.1, lo.y + 0.31, hi.z - 0.1), LIGHT, true)


static func _heap(m: MeshBuilder, at: Vector3, radius: float, high: float, c: Color) -> void:
	for i: int in 4:
		var k := radius * (1.0 - i * 0.25)
		m.box(at + Vector3(-k, high * i / 4.0, -k * 0.75), at + Vector3(k, high * (i + 1) / 4.0, k * 0.75), _tint(c, 0.92 + 0.04 * i))
		m.box(at + Vector3(-k * 0.75, high * i / 4.0, -k), at + Vector3(k * 0.75, high * (i + 1) / 4.0, k), _tint(c, 0.94 + 0.04 * i))


static func _barrel(m: MeshBuilder, at: Vector3, radius: float, high: float) -> void:
	for part: Array in [[0.0, 0.2, 0.86, WOOD], [0.2, 0.28, 0.99, IRON], [0.28, 0.72, 1.0, LIGHT], [0.72, 0.8, 0.99, IRON], [0.8, 1.0, 0.86, WOOD]]:
		var k: float = radius * float(part[2])
		for way: int in 2:
			var x := k if way == 0 else k * 0.68
			var z := k * 0.68 if way == 0 else k
			m.box(at + Vector3(-x, high * float(part[0]), -z), at + Vector3(x, high * float(part[1]), z), part[3])


static func _sack(m: MeshBuilder, at: Vector3, radius: float, high: float, c := SACKING) -> void:
	m.box(at + Vector3(-radius, 0, -radius * 0.8), at + Vector3(radius, high * 0.62, radius * 0.8), c)
	m.box(at + Vector3(-radius * 0.78, high * 0.62, -radius * 0.62), at + Vector3(radius * 0.78, high * 0.78, radius * 0.62), _tint(c, 0.96))
	m.box(at + Vector3(-radius * 0.3, high * 0.78, -radius * 0.3), at + Vector3(radius * 0.3, high * 0.84, radius * 0.3), WOOD)
	m.box(at + Vector3(-radius * 0.45, high * 0.84, -radius * 0.4), at + Vector3(radius * 0.45, high, radius * 0.4), _tint(c, 1.05), true)


static func _crate(m: MeshBuilder, at: Vector3, size: float) -> void:
	var h := size * 0.5
	m.box(at + Vector3(-h, 0, -h), at + Vector3(h, size, h), PALE)
	for wall: int in 4:
		var f := HouseModels.Face.new(Rect2(at.x - h, at.z - h, size, size), wall)
		var t := size * 0.13
		for y: float in [at.y, at.y + size - t]:
			HouseModels._plate(m, f, -h, h, y, y + t, 0.0, 0.025, WOOD)
		for u: float in [-h, h - t]:
			HouseModels._plate(m, f, u, u + t, at.y + t, at.y + size - t, 0.0, 0.025, WOOD)


static func _basket(m: MeshBuilder, at: Vector3, radius: float, full: Color) -> void:
	m.box(at + Vector3(-radius * 0.8, 0, -radius * 0.7), at + Vector3(radius * 0.8, 0.12, radius * 0.7), _tint(PALE, 0.9))
	m.box(at + Vector3(-radius, 0.12, -radius * 0.85), at + Vector3(radius, 0.26, radius * 0.85), PALE, true)
	for i: int in 3:
		m.box(at + Vector3(-radius * 0.8 + i * radius * 0.55, 0.24, -radius * 0.6), at + Vector3(-radius * 0.35 + i * radius * 0.55, 0.34 + 0.03 * (i % 2), radius * 0.6), _tint(full, 0.95 + 0.06 * i))


static func _bale(m: MeshBuilder, at: Vector3, detail: bool) -> void:
	m.box(at, at + Vector3(1.12, 0.6, 0.78), HAY)
	if detail:
		for x: float in [0.25, 0.8]:
			m.box(at + Vector3(x, 0.02, -0.012), at + Vector3(x + 0.05, 0.612, 0.792), WOOD)
		for i: int in 5:
			m.box(at + Vector3(0.05 + i * 0.21, 0.1 + 0.09 * (i % 4), 0.7), at + Vector3(0.2 + i * 0.21, 0.15 + 0.09 * (i % 4), 0.8), _tint(HAY, 1.12 if i % 2 else 0.85))


## A wheel standing across x.
static func _wheel(m: MeshBuilder, at: Vector3, radius: float) -> void:
	var last := at + Vector3(0, 0, radius)
	for i: int in range(1, 11):
		var a := i * TAU / 10.0
		var p := at + Vector3(0, sin(a), cos(a)) * radius
		m.beam(last, p, 0.1, WOOD)
		if i % 2:
			m.beam(at, p, 0.06, LIGHT)
		last = p
	m.box(at - Vector3(0.09, 0.09, 0.09), at + Vector3(0.09, 0.09, 0.09), IRON, true)


static func _trough(m: MeshBuilder, lo: Vector3, hi: Vector3) -> void:
	m.box(lo + Vector3(0.06, 0, 0.06), Vector3(hi.x - 0.06, hi.y - 0.08, hi.z - 0.06), WOOD)
	for side: Array in [[lo.x, lo.x + 0.09, lo.z, hi.z], [hi.x - 0.09, hi.x, lo.z, hi.z], [lo.x, hi.x, lo.z, lo.z + 0.09], [lo.x, hi.x, hi.z - 0.09, hi.z]]:
		m.box(Vector3(side[0], lo.y + 0.2, side[2]), Vector3(side[1], hi.y, side[3]), LIGHT, true)
	m.quad(Vector3(lo.x + 0.09, hi.y - 0.07, lo.z + 0.09), Vector3(hi.x - 0.09, hi.y - 0.07, lo.z + 0.09), Vector3(hi.x - 0.09, hi.y - 0.07, hi.z - 0.09), Vector3(lo.x + 0.09, hi.y - 0.07, hi.z - 0.09), Vector3.UP, WATER)


## Saws, an axe and a hammer hanging on a wall.
static func _tools(m: MeshBuilder, f: HouseModels.Face, u: float, y: float) -> void:
	HouseModels._plate(m, f, u - 1.0, u + 1.0, y + 0.12, y + 0.2, 0.0, 0.07, LIGHT)
	HouseModels._plate(m, f, u - 0.9, u - 0.35, y - 0.25, y - 0.1, 0.03, 0.06, STEEL)
	HouseModels._plate(m, f, u - 0.35, u - 0.2, y - 0.28, y - 0.04, 0.02, 0.08, LIGHT)
	for i: int in 2:
		var at := u + 0.05 + i * 0.35
		HouseModels._plate(m, f, at - 0.025, at + 0.025, y - 0.55, y + 0.1, 0.03, 0.08, PALE)
		HouseModels._plate(m, f, at - 0.05, at + 0.16 - i * 0.05, y - 0.08, y + 0.08, 0.02, 0.09, STEEL if i == 0 else IRON)
	for i: int in 3:
		HouseModels._plate(m, f, u + 0.62 + i * 0.12, u + 0.66 + i * 0.12, y - 0.2 - 0.06 * i, y + 0.1, 0.03, 0.06, STEEL if i % 2 else IRON)


static func _loaves(m: MeshBuilder, at: Vector3, count: int, along: float) -> void:
	for i: int in count:
		var x := at.x + along * i / maxf(count, 1.0)
		m.box(Vector3(x, at.y, at.z - 0.1), Vector3(x + along / count * 0.82, at.y + 0.1, at.z + 0.1), _tint(CRUST, 0.94 + 0.08 * (i % 3)), true)
		m.box(Vector3(x + 0.04, at.y + 0.1, at.z - 0.07), Vector3(x + along / count * 0.82 - 0.04, at.y + 0.15, at.z + 0.07), _tint(CRUST, 1.12))


# --- in front of the building ------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, def: BuildingDef, annex := false) -> void:
	if annex and def.id == HutModels.HUT:
		HutModels.yard(m)
		return
	if annex and def.id == FisherModels.HUT:
		FisherModels.yard(m)
		return
	if LeatherModels.has(def):
		LeatherModels.yard(m, def)
	var y := BuildingModels.FLOOR_Y
	match def.id:
		&"woodcutter":
			# the chopping block with a billet and chips around it, a log on a sawhorse, stumps
			_stump(m, Vector3(-1.1, y, 1.3), 0.28, 0.45)
			m.box(Vector3(-1.2, 0.71, 1.2), Vector3(-1.0, 0.98, 1.4), PLANK)
			var rng := HouseModels._dice(5, 21)
			for i: int in 16:
				var at := Vector3(rng.randf_range(-1.9, -0.3), y, rng.randf_range(0.85, 2.2))
				m.box(at, at + Vector3(rng.randf_range(0.05, 0.13), 0.025, rng.randf_range(0.04, 0.09)), PLANK)
			for x: float in [0.75, 1.85]:
				_trestle(m, Vector3(x, y, 0.85), 0.27, 0.62, true)
			_log(m, Vector3(0.5, 0.98, 0.85), Vector3(2.1, 0.98, 0.85), 0.2)
			_stump(m, Vector3(-2.1, y, 2.05), 0.24, 0.35)
			_stump(m, Vector3(-1.4, y, 1.3), 0.25, 0.36)  # the block for splitting (CitizensView)
			_stump(m, Vector3(2.1, y, 1.75), 0.22, 0.4)
			_log(m, Vector3(0.1, y + 0.2, 2.2), Vector3(1.6, y + 0.2, 2.2), 0.2)
			_basket(m, Vector3(-2.05, y, 0.9), 0.22, PLANK)
		&"fisher_hut":
			# nets and fish drying on a rack, a table for gutting, barrels of salted fish, an anchor
			var rack := MeshBuilder.new()
			PortMeshes._nets(rack)
			m.append(rack, Transform3D(Basis(Vector3.UP, PI), Vector3(-1.3, y, 2.65)))
			_bench(m, Vector3(1.05, y, 0.8), Vector3(2.7, 1.0, 1.4))
			for i: int in 4:
				PortMeshes._fish_heap(m, Vector3(1.3 + i * 0.33, 1.0, 1.05 + 0.1 * (i % 2)), 0.12, PortMeshes.FISH if i % 3 else PortMeshes.FISH_RED)
			m.box(Vector3(2.35, 1.0, 1.2), Vector3(2.6, 1.02, 1.25), STEEL)
			_barrel(m, Vector3(2.5, y, 3.55), 0.29, 0.8)
			_barrel(m, Vector3(1.8, y, 3.6), 0.27, 0.75)
			PortMeshes._fish_heap(m, Vector3(2.5, y + 0.8, 3.55), 0.2, PortMeshes.FISH)
			PortMeshes._basket(m, Vector3(1.15, y, 3.45))
			PortMeshes._basket(m, Vector3(0.75, y, 1.05))
			m.beam(Vector3(0.35, y + 0.05, 2.0), Vector3(0.35, y + 0.05, 2.9), 0.08, IRON)
			m.beam(Vector3(0.05, y + 0.05, 2.75), Vector3(0.35, y + 0.05, 2.95), 0.08, IRON)
			m.beam(Vector3(0.65, y + 0.05, 2.75), Vector3(0.35, y + 0.05, 2.95), 0.08, IRON)
			m.beam(Vector3(0.15, y + 0.05, 2.1), Vector3(0.55, y + 0.05, 2.1), 0.07, WOOD)
		&"gatherer_hut":
			_gatherers_yard(m, y)
		&"hunter_lodge":
			_lodge_yard(m, y)
		&"net_house":
			_net_yard(m, y)
		&"sawmill":
			# two trestles for the log that two people saw; sawdust
			for x: float in [-2.75, -0.95]:
				_trestle(m, Vector3(x, y, 2.6), 0.36, 0.68, true)
			_heap(m, Vector3(-1.85, y, 2.6), 0.42, 0.2, DUST)
			# (the logs move: SawWork)
			_stump(m, Vector3(0.6, y, 4.2), 0.3, 0.4)
			_stump(m, Vector3(-3.3, y, 4.3), 0.26, 0.5)
		&"bakery":
			_stall(m)
			_barrel(m, Vector3(-2.35, y, 1.35), 0.3, 0.8)
			_basket(m, Vector3(-2.3, y, 2.1), 0.3, CRUST)
			_basket(m, Vector3(0.05, y, 2.95), 0.28, CRUST)
			_basket(m, Vector3(2.55, y, 3.6), 0.26, HouseModels.PETALS[3])
			# flagstones to the door
			var rng := HouseModels._dice(6, 22)
			for row: int in 7:
				for i: int in 3:
					var at := Vector3(-2.0 + i * 0.46 + rng.randf_range(0.0, 0.06), y, 1.05 + row * 0.41)
					m.box(at, at + Vector3(0.4, 0.02, 0.36), _tint(HouseModels.STONES[rng.randi() % 4], 1.05))
		&"storehouse":
			for p: Vector3 in [Vector3(1.62, 0, 4.25), Vector3(2.1, 0, 4.26), Vector3(2.6, 0, 4.25), Vector3(1.88, 0.42, 4.25)]:
				_crate(m, p + Vector3(0, y, 0), 0.4)
			_barrel(m, Vector3(-1.75, y, 4.26), 0.2, 0.6)
			_sack(m, Vector3(-2.25, y, 4.26), 0.2, 0.55)
		&"cart_shed":
			_trough(m, Vector3(-0.55, y, 3.9), Vector3(0.75, 0.75, 4.45))
			_barrel(m, Vector3(-3.55, y, 4.3), 0.28, 0.8)
			_wheel(m, Vector3(3.75, y + 0.45, 3.2), 0.44)
		&"mill":
			# sacks by the door, a hand cart
			for p: Vector3 in [Vector3(-2.5, 0, 2.45), Vector3(-1.95, 0, 2.6), Vector3(-2.55, 0, 1.95)]:
				_sack(m, p + Vector3(0, y, 0), 0.24, 0.66, LINEN if p.z > 2.5 else SACKING)
			m.box(Vector3(1.75, 0.6, 2.3), Vector3(2.65, 0.68, 2.75), LIGHT, true)
			for z: float in [2.27, 2.72]:
				m.box(Vector3(1.75, 0.68, z), Vector3(2.65, 0.88, z + 0.05), LIGHT)
				m.beam(Vector3(1.85, 0.62, z), Vector3(1.2, 0.4, z), 0.06, WOOD)
			m.box(Vector3(1.9, 0.68, 2.36), Vector3(2.5, 0.92, 2.68), SACKING)
			for z: float in [2.2, 2.85]:
				var wheel := MeshBuilder.new()
				_wheel(wheel, Vector3.ZERO, 0.28)
				m.append(wheel, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.3, y + 0.31, z)))


## The frame for hides, a bench for making arrows, the smokehouse, the target and a rack with bows. The hides and the
## meat are drawn by CitizensView, when there are any.
static func _lodge_yard(m: MeshBuilder, y: float) -> void:
	var at := HIDE_FRAME
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(at.x + s * 0.74 - 0.05, y, at.z - 0.05), Vector3(at.x + s * 0.74 + 0.05, 2.05, at.z + 0.05), WOOD)
		m.beam(Vector3(at.x + s * 0.74, y, at.z - 0.35), Vector3(at.x + s * 0.74, 0.9, at.z), 0.06, WOOD)
	for h: float in [0.28, 1.86]:
		m.box(Vector3(at.x - 0.84, h, at.z - 0.04), Vector3(at.x + 0.84, h + 0.08, at.z + 0.04), LIGHT, true)
	# shafts and feathers on a low bench
	m.box(Vector3(-3.1, y + 0.24, 1.58), Vector3(-2.4, y + 0.3, 1.86), LIGHT, true)
	for x: float in [-3.04, -2.52]:
		m.box(Vector3(x, y, 1.62), Vector3(x + 0.07, y + 0.24, 1.82), WOOD)
	for i: int in 5:
		m.box(Vector3(-3.0, y + 0.3, 1.61 + i * 0.045), Vector3(-2.45, y + 0.32, 1.63 + i * 0.045), PALE)
		m.box(Vector3(-3.0, y + 0.3, 1.6 + i * 0.045), Vector3(-2.88, y + 0.335, 1.64 + i * 0.045), LINEN)
	# the smokehouse, open to the front
	var h := SMOKEHOUSE
	m.box(h + Vector3(-0.55, -0.02, -0.5), h + Vector3(0.55, 0.1, 0.5), HouseModels.STONES[1])
	for part: Array in [[-0.5, -0.44, -0.45, 0.42], [0.44, 0.5, -0.45, 0.42], [-0.5, 0.5, -0.45, -0.39]]:
		m.box(h + Vector3(part[0], 0.1, part[2]), h + Vector3(part[1], 1.5, part[3]), WOOD)
	m.box(h + Vector3(-0.44, 0.1, -0.39), h + Vector3(0.44, 0.14, 0.42), HOLE)
	m.box(h + Vector3(-0.46, 1.46, 0.05), h + Vector3(0.46, 1.52, 0.12), LIGHT, true)
	m.box(h + Vector3(-0.46, 1.46, -0.24), h + Vector3(0.46, 1.52, -0.17), LIGHT, true)
	for i: int in 4:
		var half := 0.68 - i * 0.18
		m.box(h + Vector3(-half, 1.5 + i * 0.14, -0.58), h + Vector3(half, 1.66 + i * 0.14, 0.58), _tint(TIMBER, 1.0 + 0.12 * (i % 2)), true)
	for i: int in 3:
		m.box(h + Vector3(-0.3 + i * 0.2, 0.14, -0.2), h + Vector3(-0.16 + i * 0.2, 0.26, 0.3), BARK if i % 2 else PALE)
	# the target looks to the left, at whoever shoots
	var t := Vector3(3.2, 1.12, 3.0)
	var rings: Array[Color] = [HAY, Color("#c98a3c", 0.0), HAY, Color("#b4472c", 0.0)]
	for i: int in 4:
		var r := 0.48 - i * 0.12
		var d := t.x - 0.02 * i
		m.box(Vector3(d - 0.05, t.y - r, t.z - r * 0.62), Vector3(3.3, t.y + r, t.z + r * 0.62), rings[i], true)
		m.box(Vector3(d - 0.05, t.y - r * 0.62, t.z - r), Vector3(3.3, t.y + r * 0.62, t.z + r), rings[i], true)
	for z: float in [-0.35, 0.35]:
		m.beam(Vector3(3.1, y, t.z + z), Vector3(3.34, 1.6, t.z + z * 0.3), 0.07, WOOD)
	m.beam(Vector3(3.75, y, t.z), Vector3(3.34, 1.6, t.z), 0.07, WOOD)
	# spare bows by the wall
	for x: float in [-1.35, -0.75]:
		m.box(Vector3(x - 0.04, y, 0.78), Vector3(x + 0.04, 1.35, 0.86), WOOD)
	m.box(Vector3(-1.45, 1.27, 0.78), Vector3(-0.65, 1.35, 0.86), LIGHT, true)
	for x: float in [-1.18, -0.92]:
		var before := Vector3(x, 0.3, 0.9)
		for i: int in 6:
			var k := (i + 1) / 6.0
			var next := Vector3(x + 0.14 * sin(k * PI), 0.3 + k * 1.2, 0.9)
			m.beam(before, next, 0.035, CRUST)
			before = next
	_stump(m, Vector3(1.75, y, 1.3), 0.25, 0.4)
	_barrel(m, Vector3(1.6, y, 4.0), 0.27, 0.75)


## Floats, a net and a lifebelt of cork on the walls of the fisher's hut, a wooden fish over the door.
static func _fishing_gear(m: MeshBuilder, f: HouseModels.Face, wall: int) -> void:
	if wall == 2:
		for part: Array in [[-1.15, -0.65, 2.5, 2.7], [-1.05, -0.75, 2.44, 2.76], [-0.62, -0.54, 2.44, 2.76], [-0.68, -0.6, 2.5, 2.7]]:
			HouseModels._plate(m, f, part[0], part[1], part[2], part[3], 0.08, 0.16, Color("#e8c25a", 0.0))
		HouseModels._plate(m, f, -1.05, -1.0, 2.6, 2.65, 0.16, 0.18, IRON)
	elif wall == 0:
		for i: int in 9:
			var u := -1.2 + i * 0.16
			HouseModels._plate(m, f, u, u + 0.025, 1.0 + 0.12 * sin(i * 1.1), 2.35, 0.1, 0.125, PortMeshes.NET)
		for i: int in 8:
			HouseModels._plate(m, f, -1.2, 0.12, 1.15 + i * 0.16, 1.175 + i * 0.16, 0.1, 0.125, PortMeshes.NET)
		HouseModels._plate(m, f, -1.35, 0.25, 2.34, 2.42, 0.05, 0.15, WOOD)
	elif wall == 1:
		for i: int in 4:
			var c: Color = [PortMeshes.RED, LINEN, PortMeshes.BLUE, Color("#e8c25a", 0.0)][i]
			var u := 0.75 + (i % 2) * 0.32
			@warning_ignore("integer_division")
			var y := 1.95 - (i / 2) * 0.45
			HouseModels._plate(m, f, u - 0.01, u + 0.01, y, y + 0.35, 0.09, 0.11, HouseModels.ROPE)
			HouseModels._plate(m, f, u - 0.11, u + 0.11, y - 0.24, y, 0.08, 0.28, c)
			HouseModels._plate(m, f, u - 0.115, u + 0.115, y - 0.15, y - 0.09, 0.075, 0.285, LINEN if i % 2 == 0 else PortMeshes.RED)


## Crates before the net house, and how many fish are to be seen in each.
const NET_CRATES: Array[Vector3] = [Vector3(3.3, BuildingModels.FLOOR_Y, 1.3), Vector3(3.3, BuildingModels.FLOOR_Y, 2.05), Vector3(2.3, BuildingModels.FLOOR_Y, 1.3)]
const IN_CRATE := 10


## Where the fish lie that wait at the net house: one drawn for two in store.
static func fish_in_crates(count: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in mini(ceili(count * 0.5), IN_CRATE * NET_CRATES.size()):
		@warning_ignore("integer_division")
		var k := i / IN_CRATE
		var n := i % IN_CRATE
		@warning_ignore("integer_division")
		var at := NET_CRATES[k] + Vector3((n % 2) * 0.36 - 0.18, 0.1 + 0.07 * (n / 5) + 0.02 * (n % 2), (n % 5) * 0.11 - 0.22)
		out.append(Transform3D(Basis(Vector3.UP, ((n * 5) % 7 - 3) * 0.12 + (PI if n % 3 == 0 else 0.0)), at))
	return out


## In front of the net house: a long net drying on poles, a table where nets are mended, crates of fish, floats.
static func _net_yard(m: MeshBuilder, y: float) -> void:
	# the big net, over two poles and sagging between them
	for x: float in [-3.4, -1.6, 0.2]:
		m.box(Vector3(x - 0.07, y, 1.13), Vector3(x + 0.07, 2.5, 1.27), TIMBER)
	m.beam(Vector3(-3.55, 2.4, 1.2), Vector3(0.35, 2.4, 1.2), 0.1, WOOD)
	for i: int in 25:
		var x := -3.3 + i * 0.14
		var low := 0.75 + 0.22 * sin(i * 0.75)
		m.box(Vector3(x, low, 1.27), Vector3(x + 0.022, 2.42, 1.29), PortMeshes.NET, true)
	for i: int in 11:
		var h := 2.3 - i * 0.14
		m.box(Vector3(-3.3, h, 1.265), Vector3(0.08, h + 0.022, 1.285), PortMeshes.NET, true)
	for i: int in 9:
		m.box(Vector3(-3.3 + i * 0.4, 0.62 + 0.2 * sin(i * 2.1), 1.2), Vector3(-3.12 + i * 0.4, 0.78 + 0.2 * sin(i * 2.1), 1.36), NetsView.CORK, true)
	# a second one spread on the ground, with its floats
	for i: int in 10:
		m.box(Vector3(-3.4 + i * 0.27, y + 0.01, 2.9), Vector3(-3.37 + i * 0.27, y + 0.03, 4.5), PortMeshes.NET)
	for i: int in 7:
		m.box(Vector3(-3.45, y + 0.01, 2.95 + i * 0.25), Vector3(-0.9, y + 0.03, 2.98 + i * 0.25), PortMeshes.NET)
	for i: int in 8:
		var a := i / 8.0 * TAU
		var at := Vector3(-2.17 + 1.28 * signf(cos(a)) * minf(absf(cos(a)) * 1.4, 1.0), y, 3.72 + 0.8 * signf(sin(a)) * minf(absf(sin(a)) * 1.4, 1.0))
		m.box(at - Vector3(0.09, 0, 0.09), at + Vector3(0.09, 0.15, 0.09), NetsView.CORK)
	# the table for mending, with a net over it
	_bench(m, Vector3(1.0, y, 3.8), Vector3(3.3, 1.0, 4.45))
	m.box(Vector3(1.2, 1.0, 3.78), Vector3(2.7, 1.07, 4.47), PortMeshes.NET)
	m.box(Vector3(1.25, 0.62, 3.76), Vector3(2.4, 1.05, 3.79), _tint(PortMeshes.NET, 0.9))
	for i: int in 4:
		m.box(Vector3(1.3 + i * 0.35, 1.07, 4.2), Vector3(1.46 + i * 0.35, 1.18, 4.34), NetsView.CORK)
	# crates and baskets for the catch
	for at: Vector3 in NET_CRATES:
		# open boxes; the fish in them are drawn as they come (CitizensView)
		m.box(at - Vector3(0.42, 0, 0.32), at + Vector3(0.42, 0.08, 0.32), LIGHT)
		for s: int in [-1, 1]:
			m.box(at + Vector3(-0.42, 0.08, s * 0.29 - 0.03), at + Vector3(0.42, 0.34, s * 0.29 + 0.03), LIGHT)
			m.box(at + Vector3(s * 0.39 - 0.03, 0.08, -0.26), at + Vector3(s * 0.39 + 0.03, 0.34, 0.26), LIGHT)
	_barrel(m, Vector3(-3.5, y, 2.2), 0.28, 0.8)


## Oars, a lifebelt and floats on its walls, an anchor over the door.
static func _net_house_wall(m: MeshBuilder, f: HouseModels.Face, wall: int) -> void:
	if wall == 2:
		HouseModels._plate(m, f, -0.045, 0.045, 2.35, 2.72, 0.09, 0.15, IRON)
		HouseModels._plate(m, f, -0.15, 0.15, 2.62, 2.67, 0.09, 0.15, IRON)
		HouseModels._plate(m, f, -0.22, 0.22, 2.33, 2.4, 0.09, 0.15, IRON)
		for s: int in [-1, 1]:
			HouseModels._plate(m, f, s * 0.21 - 0.03, s * 0.21 + 0.03, 2.38, 2.48, 0.09, 0.15, IRON)
			# strings of floats beside the door
			for i: int in 5:
				HouseModels._plate(m, f, s * 0.95 - 0.08, s * 0.95 + 0.08, 1.0 + i * 0.26, 1.16 + i * 0.26, 0.08, 0.24, [NetsView.CORK, LINEN, PortMeshes.RED][i % 3])
			HouseModels._plate(m, f, s * 0.95 - 0.012, s * 0.95 + 0.012, 1.0, 2.35, 0.14, 0.17, HouseModels.ROPE)
	elif wall < 2:
		for i: int in 2:
			var y := 2.3 + i * 0.17
			HouseModels._plate(m, f, -1.6, 0.9, y, y + 0.07, 0.09, 0.15, PALE)
			HouseModels._plate(m, f, 0.9, 1.6, y - 0.05, y + 0.12, 0.1, 0.14, PortMeshes.BLUE if i else LINEN)
		for part: Array in [[-1.3, -0.8, 1.3, 1.44], [-1.3, -0.8, 1.68, 1.82], [-1.38, -1.24, 1.38, 1.74], [-0.86, -0.72, 1.38, 1.74]]:
			HouseModels._plate(m, f, part[0], part[1], part[2], part[3], 0.08, 0.17, LINEN if part[1] - part[0] > 0.2 else PortMeshes.RED)


## The baker's stall: a counter with loaves; the striped awning over it is separate.
static func _stall(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	m.box(Vector3(0.45, 1.0, 2.5), Vector3(2.65, 1.1, 3.2), PALE, true)
	m.box(Vector3(0.52, y, 2.62), Vector3(2.58, 1.0, 3.1), WOOD)
	for i: int in 7:
		m.box(Vector3(0.52 + i * 0.3, y, 3.1), Vector3(0.78 + i * 0.3, 0.98, 3.13), _tint(LIGHT, 0.94 + 0.07 * (i % 2)))
	for x: float in [0.42, 2.58]:
		m.box(Vector3(x, y, 3.12), Vector3(x + 0.1, 2.3, 3.22), TIMBER)
	_loaves(m, Vector3(0.6, 1.1, 2.7), 4, 1.9)
	_loaves(m, Vector3(0.7, 1.1, 2.98), 5, 1.7)


static func _awning(m: MeshBuilder, s: Look) -> void:
	var stripes := 8
	for i: int in stripes:
		var x0 := lerpf(0.3, 2.8, float(i) / stripes)
		var x1 := lerpf(0.3, 2.8, (i + 1.0) / stripes)
		var c := s.awning if i % 2 == 0 else LINEN
		var n := Vector3(0, 0.97, 0.24)
		m.quad(Vector3(x0, 2.9, 1.02), Vector3(x1, 2.9, 1.02), Vector3(x1, 2.3, 3.4), Vector3(x0, 2.3, 3.4), n, c)
		m.quad(Vector3(x0, 2.87, 1.02), Vector3(x1, 2.87, 1.02), Vector3(x1, 2.27, 3.4), Vector3(x0, 2.27, 3.4), -n, _tint(c, 0.75))
		for way: float in [1.0, -1.0]:
			m.quad(Vector3(x0, 2.3, 3.4), Vector3(x1, 2.3, 3.4), Vector3(x1, 2.06 if i % 2 else 2.1, 3.4), Vector3(x0, 2.06 if i % 2 else 2.1, 3.4), Vector3(0, 0, way), _tint(c, 0.9))


# --- the mill ----------------------------------------------------------------------------------------------

## One of the eight walls with its piece of the gallery. share: how much of it stands already, from the ground up.
static func _mill_wall(m: MeshBuilder, s: Look, side: int, detail: bool, share: float) -> void:
	var y0 := BuildingModels.FLOOR_Y
	var top := 5.65
	var f := Slant.new(side, MILL_FOOT, MILL_LOW + 0.1, y0, GALLERY)
	var rng := HouseModels._dice(20 + side, 4)
	var stone_top := minf(GALLERY, lerpf(y0 + 0.3, GALLERY, share / 0.4))
	_tower_stones(m, f, y0, stone_top, detail, rng)
	if side == 2:
		HouseModels._door(m, f, 0.0, s, detail)
	elif side % 2 == 0 and share >= 0.4:
		_tower_window(m, f, 1.3, s, detail)
	if share < 0.4:
		return
	# the gallery
	var out := Slant.new(side, GALLERY_OUT, GALLERY_OUT, 0.0, 1.0)
	var inner := Slant.new(side, MILL_LOW, MILL_LOW, 0.0, 1.0)
	for y: float in [GALLERY, GALLERY - 0.14]:
		m.quad(inner.corner(-1.0, y), inner.corner(1.0, y), out.corner(1.0, y), out.corner(-1.0, y), Vector3.UP if y == GALLERY else Vector3.DOWN, LIGHT if y == GALLERY else _tint(WOOD, 0.8))
	m.quad(out.corner(-1.0, GALLERY - 0.14), out.corner(1.0, GALLERY - 0.14), out.corner(1.0, GALLERY), out.corner(-1.0, GALLERY), out.n, WOOD)
	m.beam(out.corner(-1.0, GALLERY + 0.72, -0.06), out.corner(1.0, GALLERY + 0.72, -0.06), 0.09, WOOD)
	if detail:
		m.beam(out.corner(-1.0, GALLERY + 0.38, -0.06), out.corner(1.0, GALLERY + 0.38, -0.06), 0.06, LIGHT)
		for i: int in 3:
			var u := lerpf(-out.half, out.half, i / 3.0) * 0.97
			m.beam(out.at(u, GALLERY, -0.06), out.at(u, GALLERY + 0.72, -0.06), 0.1 if i == 0 else 0.07, WOOD)
		m.beam(f.corner(-1.0, GALLERY - 0.85), out.corner(-1.0, GALLERY - 0.14, -0.12), 0.12, WOOD)
		m.beam(f.at(0, GALLERY - 0.85, 0), out.at(0, GALLERY - 0.14, -0.12), 0.1, WOOD)
	# the upper part
	var up := Slant.new(side, MILL_LOW, MILL_HIGH, GALLERY, top)
	if share < 0.7:
		m.beam(up.corner(-1.0, GALLERY), up.corner(-1.0, top), 0.18, TIMBER)
		m.beam(up.corner(-1.0, top), up.corner(1.0, top), 0.15, TIMBER)
		m.beam(up.corner(-1.0, GALLERY + 0.1), up.corner(1.0, top - 0.1), 0.11, LIGHT)
		return
	if s.stone:
		_tower_stones(m, up, GALLERY, top, detail, rng)
	else:
		m.quad(up.corner(-1.0, GALLERY), up.corner(1.0, GALLERY), up.corner(1.0, top), up.corner(-1.0, top), up.n, _tint(s.plaster, 0.9))
	m.quad(up.corner(-1.0, GALLERY, -0.15), up.corner(1.0, GALLERY, -0.15), up.corner(1.0, top, -0.15), up.corner(-1.0, top, -0.15), -up.n, _tint(s.plaster, 0.8))
	m.beam(up.corner(-1.0, GALLERY), up.corner(-1.0, top), 0.17, TIMBER)
	if detail:
		m.beam(up.corner(-1.0, GALLERY, -0.2), up.corner(-1.0, top, -0.2), 0.13, TIMBER)
		for y: float in [GALLERY, 4.05]:
			m.beam(up.corner(-1.0, y, -0.2), up.corner(1.0, y, -0.2), 0.13, TIMBER)
	for y: float in [GALLERY + 0.08, 4.05, top - 0.08]:
		m.beam(up.corner(-1.0, y), up.corner(1.0, y), 0.14, TIMBER)
	if side % 2 == 1:
		if detail and not s.stone:
			m.beam(up.corner(-0.95, GALLERY + 0.1), up.corner(0.95, 4.0), 0.1, TIMBER)
			m.beam(up.corner(0.95, GALLERY + 0.1), up.corner(-0.95, 4.0), 0.1, TIMBER)
	else:
		_tower_window(m, up, 2.95, s, detail)
		if side != 2:
			_tower_window(m, up, 4.4, s, detail)


static func _tower_stones(m: MeshBuilder, f: Slant, y0: float, y1: float, detail: bool, rng: RandomNumberGenerator) -> void:
	m.quad(f.corner(-1.0, y0, -0.18), f.corner(1.0, y0, -0.18), f.corner(1.0, y1, -0.18), f.corner(-1.0, y1, -0.18), -f.n, HouseModels.STONES[1])
	if not detail:
		m.quad(f.corner(-1.0, y0), f.corner(1.0, y0), f.corner(1.0, y1), f.corner(-1.0, y1), f.n, _tint(HouseModels.STONES[1], 0.88))
		return
	var y := y0
	while y < y1 - 0.01:
		var to := minf(y + 0.23, y1)
		HouseModels._stones(m, f, f.half_at(y), y, to, 0.0, 0.3, rng)
		y = to


static func _tower_window(m: MeshBuilder, f: Slant, y: float, s: Look, detail: bool) -> void:
	HouseModels._flat(m, f, -0.26, 0.26, y, y + 0.68, 0.03, HouseModels.PANE)
	if not detail:
		return
	for u: float in [-0.31, 0.31]:
		HouseModels._plate(m, f, u - 0.05, u + 0.05, y - 0.05, y + 0.73, 0.0, 0.09, s.timber)
	for at: float in [y - 0.08, y + 0.68]:
		HouseModels._plate(m, f, -0.4, 0.4, at, at + 0.09, 0.0, 0.11, s.timber)
	HouseModels._plate(m, f, -0.025, 0.025, y, y + 0.68, 0.0, 0.06, s.timber)
	HouseModels._plate(m, f, -0.26, 0.26, y + 0.31, y + 0.36, 0.0, 0.055, s.timber)


## The stepped cap with its weather vane, and the housing of the sails' shaft.
static func _cap(m: MeshBuilder, s: Look, detail: bool) -> void:
	var low := 5.5
	var rows := 11 if detail else 5
	var step := 2.1 / rows
	var rng := HouseModels._dice(30, 6)
	for i: int in rows:
		var away := lerpf(2.0, 0.14, float(i) / rows)
		var next := lerpf(2.0, 0.14, (i + 1.0) / rows) - 0.12
		var y := low + i * step
		for side: int in 8:
			var f := Slant.new(side, away, away, 0.0, 1.0)
			var back := Slant.new(side, maxf(next, 0.0), maxf(next, 0.0), 0.0, 1.0)
			var tiles := maxi(1, roundi(f.half * 2.0 / 0.5)) if detail else 1
			for k: int in tiles:
				var a := lerpf(-1.0, 1.0, float(k) / tiles)
				var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
				var c := _tint(s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2], 1.0)
				m.quad(f.corner(a, y), f.corner(b, y), f.corner(b, y + step), f.corner(a, y + step), f.n, _tint(c, 0.86))
				m.quad(back.corner(a, y + step), back.corner(b, y + step), f.corner(b, y + step), f.corner(a, y + step), Vector3.UP, c)
			if i == 0:
				m.quad(Vector3(0, y, 0), f.corner(-1.0, y), f.corner(1.0, y), Vector3(0, y, 0), Vector3.DOWN, _tint(s.roof[2], 0.6))
	var peak := low + 2.1
	m.box(Vector3(-0.17, peak - 0.1, -0.17), Vector3(0.17, peak + 0.08, 0.17), s.roof[2])
	# the housing of the shaft towards the sails
	m.box(Vector3(-0.42, low - 0.1, 0.8), Vector3(0.42, low + 0.62, 2.1), WOOD, true)
	for i: int in 3:
		var w := 0.6 - i * 0.18
		m.box(Vector3(-w, low + 0.62 + i * 0.14, 0.6), Vector3(w, low + 0.76 + i * 0.14, 2.25), s.roof[i], true)
	m.beam(Vector3(0, peak, 0), Vector3(0, peak + 1.0, 0), 0.06, IRON)
	if detail:
		m.box(Vector3(-0.35, peak + 0.42, -0.02), Vector3(0.35, peak + 0.47, 0.02), IRON, true)
		m.box(Vector3(0.03, peak + 0.7, -0.015), Vector3(0.5, peak + 0.96, 0.015), Color("#a63a2c", 0.0), true)
		m.box(Vector3(-0.3, peak + 0.8, -0.015), Vector3(-0.03, peak + 0.86, 0.015), IRON, true)


static func _mill_inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	# the round floor, and the lowest stones of the walls that stay
	for side: int in 8:
		var f := Slant.new(side, MILL_FOOT - 0.05, MILL_FOOT - 0.05, 0.0, 1.0)
		m.quad(Vector3(0, y + 0.02, 0), f.corner(-1.0, y + 0.02), f.corner(1.0, y + 0.02), Vector3(0, y + 0.02, 0), Vector3.UP, _tint(LIGHT, 0.92 + 0.06 * (side % 2)))
		if side != 2:
			HouseModels._plate(m, f, -f.half, f.half, y, y + 0.32, -0.16, 0.04, HouseModels.STONES[side % 4])
	# the millstones in their tub, with the hopper over them
	for k: int in 2:
		var x := 0.95 if k == 0 else 0.66
		var z := 0.66 if k == 0 else 0.95
		m.box(Vector3(-x, y, -0.45 - z), Vector3(x, 0.72, -0.45 + z), WOOD)
		m.box(Vector3(-x * 1.02, 0.5, -0.45 - z * 1.02), Vector3(x * 1.02, 0.58, -0.45 + z * 1.02), IRON, true)
		m.box(Vector3(-x * 0.88, 0.72, -0.45 - z * 0.88), Vector3(x * 0.88, 0.9, -0.45 + z * 0.88), HouseModels.STONES[0])
		m.box(Vector3(-x * 0.78, 0.93, -0.45 - z * 0.78), Vector3(x * 0.78, 1.13, -0.45 + z * 0.78), HouseModels.STONES[3])
	m.box(Vector3(-0.2, 1.3, -0.65), Vector3(0.2, 1.5, -0.25), WOOD, true)
	m.box(Vector3(-0.36, 1.5, -0.81), Vector3(0.36, 1.8, -0.09), LIGHT, true)
	m.box(Vector3(-0.3, 1.78, -0.75), Vector3(0.3, 1.83, -0.15), HAY)
	for x: float in [-0.75, 0.75]:
		m.beam(Vector3(x, 0.7, -0.45), Vector3(x * 0.45, 1.6, -0.45), 0.08, WOOD)
	# the shaft with its cogwheel behind the stones
	m.beam(Vector3(0, y, -1.62), Vector3(0, 3.4, -1.62), 0.2, TIMBER)
	var cog := MeshBuilder.new()
	_wheel(cog, Vector3.ZERO, 0.62)
	for i: int in 10:
		var a := (i + 0.5) * TAU / 10.0
		cog.beam(Vector3(0, sin(a), cos(a)) * 0.6, Vector3(0, sin(a), cos(a)) * 0.76, 0.1, PALE)
	m.append(cog, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.4, -1.62)))
	# sacks of grain, barrels for the flour
	for p: Vector3 in [Vector3(-1.75, 0, 0.55), Vector3(-1.75, 0, 0.0), Vector3(-1.7, 0, -0.55), Vector3(-1.3, 0, 1.15), Vector3(-1.35, 0, -1.2)]:
		_sack(m, p + Vector3(0, y, 0), 0.24, 0.68, LINEN if p.z > 0.2 else SACKING)
	_barrel(m, Vector3(1.75, y, -0.45), 0.29, 0.8)
	_barrel(m, Vector3(1.75, y, 0.25), 0.29, 0.8)
	_basket(m, Vector3(1.4, y, 1.1), 0.28, LINEN)
	# a ladder to the gallery
	for x: float in [1.2, 1.6]:
		m.beam(Vector3(x, y, -0.95), Vector3(x, GALLERY + 0.1, -1.55), 0.07, LIGHT)
	for i: int in 8:
		var t := (i + 0.7) / 8.5
		m.beam(Vector3(1.2, lerpf(y, GALLERY, t), lerpf(-0.95, -1.55, t)), Vector3(1.6, lerpf(y, GALLERY, t), lerpf(-0.95, -1.55, t)), 0.05, PALE)


# --- inside ------------------------------------------------------------------------------------------------

static func _inner_wall(m: MeshBuilder, def: BuildingDef, s: Look, f: HouseModels.Face, wall: int, top: float) -> void:
	var from := m.colors.size()
	for u: float in [-f.half + 0.08, 0.0, f.half - 0.08]:
		HouseModels._plate(m, f, u - 0.08, u + 0.08, BASE, top, 0.0, 0.04, s.timber)
	HouseModels._plate(m, f, -f.half, f.half, top - 0.15, top, 0.0, 0.06, s.timber)
	for p: Vector3 in _panes(def, wall):
		HouseModels._plate(m, f, p.x - p.z * 0.5 - 0.07, p.x + p.z * 0.5 + 0.07, p.y - 0.07, p.y + 0.92, 0.0, 0.05, s.timber)
		HouseModels._flat(m, f, p.x - p.z * 0.5, p.x - 0.03, p.y, p.y + 0.85, 0.06, Color("#a9c3d1", 0.0))
		HouseModels._flat(m, f, p.x + 0.03, p.x + p.z * 0.5, p.y, p.y + 0.85, 0.06, Color("#a9c3d1", 0.0))
	if wall == 2:
		var w := 1.1 if def.id == &"storehouse" else 0.45
		HouseModels._plate(m, f, _door_u(def) - w, _door_u(def) + w, BuildingModels.FLOOR_Y, 2.3, 0.0, 0.06, WOOD)
	if wall == 3 and def.id == &"woodcutter":
		_tools(m, f, -0.75, 2.0)
	if wall == 3 and def.id == &"bakery":
		# u runs the other way on the back wall: shelves with bread over the kneading table
		for y: float in [1.45, 1.95, 2.45]:
			HouseModels._plate(m, f, -0.2, 2.2, y, y + 0.06, 0.0, 0.32, LIGHT)
			for i: int in 6:
				HouseModels._plate(m, f, -0.1 + i * 0.38, 0.2 + i * 0.38, y + 0.06, y + 0.2 + 0.03 * (i % 2), 0.05, 0.27, _tint(CRUST, 0.94 + 0.07 * (i % 3)))
	_mark(m, from)


static func _inside(m: MeshBuilder, def: BuildingDef) -> void:
	var r := BuildingModels.covered(def)
	var y := BuildingModels.FLOOR_Y
	var edge := Vector2(BuildingModels.WALL, BuildingModels.WALL)
	var a := r.position + edge
	var b := r.end - edge
	HouseModels._planks(m, a, b, y + 0.02)
	if LeatherModels.has(def):
		LeatherModels.inside(m, def, a, b)
	match def.id:
		&"woodcutter":
			HouseModels._hearth(m, hearth(def), b.x)
			_bench(m, Vector3(a.x + 0.05, y, a.y + 1.05), Vector3(a.x + 0.6, 1.0, b.y - 0.1))
			m.box(Vector3(a.x + 0.15, 1.0, a.y + 1.2), Vector3(a.x + 0.35, 1.12, a.y + 1.55), IRON)
			# a bed for a nap, a chest at its foot
			m.box(Vector3(a.x + 0.05, y, a.y + 0.05), Vector3(a.x + 1.85, 0.6, a.y + 0.85), LIGHT)
			m.box(Vector3(a.x + 0.1, 0.6, a.y + 0.1), Vector3(a.x + 0.45, 0.72, a.y + 0.8), LINEN)
			m.box(Vector3(a.x + 0.5, 0.55, a.y + 0.03), Vector3(a.x + 1.87, 0.72, a.y + 0.87), HouseModels.QUILT[3])
			m.box(Vector3(a.x + 2.05, y, a.y + 0.06), Vector3(a.x + 2.75, 0.68, a.y + 0.56), WOOD)
			m.box(Vector3(a.x + 2.02, 0.68, a.y + 0.04), Vector3(a.x + 2.78, 0.82, a.y + 0.6), LIGHT, true)
			for i: int in 4:
				@warning_ignore("integer_division")
				var at := Vector3(b.x - 0.5, y + (i / 2) * 0.16, b.y - 0.5 + (i % 2) * 0.2)
				m.box(at, at + Vector3(0.45, 0.15, 0.17), BARK if i % 2 else PALE)
		&"fisher_hut":
			HouseModels._hearth(m, hearth(def), b.x)
			# a bed, a chest, a table with a lamp, rods and barrels
			m.box(Vector3(a.x + 0.05, y, a.y + 0.05), Vector3(a.x + 1.85, 0.6, a.y + 0.85), LIGHT)
			m.box(Vector3(a.x + 0.1, 0.6, a.y + 0.1), Vector3(a.x + 0.45, 0.72, a.y + 0.8), LINEN)
			m.box(Vector3(a.x + 0.5, 0.55, a.y + 0.03), Vector3(a.x + 1.87, 0.72, a.y + 0.87), HouseModels.QUILT[1])
			m.box(Vector3(a.x + 2.05, y, a.y + 0.06), Vector3(a.x + 2.75, 0.68, a.y + 0.56), WOOD)
			m.box(Vector3(a.x + 2.02, 0.68, a.y + 0.04), Vector3(a.x + 2.78, 0.82, a.y + 0.6), LIGHT, true)
			_bench(m, Vector3(-0.5, y, -1.75), Vector3(0.7, 1.0, -1.05))
			PortMeshes._fish_heap(m, Vector3(0.0, 1.0, -1.4), 0.16, PortMeshes.FISH)
			for i: int in 3:
				m.beam(Vector3(a.x + 0.25 + i * 0.18, y, a.y + 1.6), Vector3(a.x + 0.05, 2.5, a.y + 1.45 + i * 0.15), 0.04, PALE)
			_barrel(m, Vector3(a.x + 0.35, y, b.y - 0.4), 0.28, 0.8)
			_barrel(m, Vector3(b.x - 0.4, y, b.y - 0.4), 0.27, 0.75)
			PortMeshes._coil(m, Vector3(b.x - 1.1, y, b.y - 0.45), 0.25)
		&"gatherer_hut":
			HouseModels._hearth(m, hearth(def), b.x)
			# shelves with jars, a table, a bed, bunches of herbs spread on the floor
			for h: float in [0.6, 1.1, 1.6]:
				m.box(Vector3(a.x + 0.05, h, a.y + 0.05), Vector3(a.x + 1.7, h + 0.06, a.y + 0.4), LIGHT, true)
				for i: int in 4:
					var x := a.x + 0.25 + i * 0.4
					m.box(Vector3(x - 0.1, h + 0.06, a.y + 0.12), Vector3(x + 0.1, h + 0.26, a.y + 0.32), [Color("#b8623c", 0.0), Color("#4b62a8", 0.0), Color("#5f9a45", 0.0), LINEN][(i + roundi(h * 2.0)) % 4])
			for x: float in [a.x + 0.05, a.x + 1.62]:
				m.box(Vector3(x, y, a.y + 0.05), Vector3(x + 0.08, 1.95, a.y + 0.4), WOOD)
			_bench(m, Vector3(-1.0, y, -1.75), Vector3(0.6, 0.92, -1.05))
			m.box(Vector3(a.x + 0.08, y + 0.05, b.y - 1.1), Vector3(a.x + 1.9, y + 0.32, b.y - 0.2), LIGHT, true)
			m.box(Vector3(a.x + 0.5, y + 0.3, b.y - 1.12), Vector3(a.x + 1.92, y + 0.42, b.y - 0.18), Color("#6b9a52", 0.0))
			m.box(Vector3(a.x + 0.1, y + 0.3, b.y - 1.05), Vector3(a.x + 0.45, y + 0.44, b.y - 0.25), LINEN)
			for i: int in 6:
				m.box(Vector3(0.0 + i * 0.18, y + 0.02, -0.6), Vector3(0.1 + i * 0.18, y + 0.06, 0.0), Color("#8fae58", 0.0) if i % 2 else HAY)
		&"hunter_lodge":
			HouseModels._hearth(m, hearth(def), b.x)
			# a bunk bed, a table with benches, furs on the floor, barrels
			for h: float in [0.35, 1.45]:
				m.box(Vector3(a.x + 0.05, h, a.y + 0.05), Vector3(a.x + 1.95, h + 0.22, a.y + 0.9), LIGHT, true)
				m.box(Vector3(a.x + 0.1, h + 0.22, a.y + 0.1), Vector3(a.x + 0.45, h + 0.34, a.y + 0.85), LINEN)
				m.box(Vector3(a.x + 0.5, h + 0.2, a.y + 0.03), Vector3(a.x + 1.97, h + 0.33, a.y + 0.92), Color("#5c7a45", 0.0) if h < 1.0 else Color("#8a5c36", 0.0))
			for p: Vector2 in [Vector2(0.05, 0.05), Vector2(1.87, 0.05), Vector2(0.05, 0.82), Vector2(1.87, 0.82)]:
				m.box(Vector3(a.x + p.x, y, a.y + p.y), Vector3(a.x + p.x + 0.09, 2.0, a.y + p.y + 0.09), WOOD)
			_bench(m, Vector3(-1.2, y, -1.7), Vector3(0.5, 0.95, -0.95))
			for z: float in [-2.15, -0.75]:
				_bench(m, Vector3(-1.1, y, z), Vector3(0.4, 0.55, z + 0.28))
			m.box(Vector3(-2.7, y + 0.02, -1.6), Vector3(-1.7, y + 0.06, -0.6), Color("#a8683c", 0.0))
			_barrel(m, Vector3(a.x + 0.4, y, b.y - 0.45), 0.28, 0.8)
			_barrel(m, Vector3(a.x + 1.05, y, b.y - 0.45), 0.27, 0.75)
		&"net_house":
			HouseModels._hearth(m, hearth(def), b.x)
			# rolled nets on shelves, a table, oilskins on hooks, barrels of salt
			for h: float in [0.7, 1.35, 2.0]:
				m.box(Vector3(a.x + 0.05, h, a.y + 0.05), Vector3(a.x + 0.7, h + 0.06, b.y - 0.9), LIGHT, true)
				for i: int in 4:
					m.box(Vector3(a.x + 0.1, h + 0.06, a.y + 0.15 + i * 0.75), Vector3(a.x + 0.62, h + 0.36, a.y + 0.7 + i * 0.75), _tint(PortMeshes.NET, 0.9 + 0.08 * (i % 3)))
			_bench(m, Vector3(-0.8, y, -2.4), Vector3(0.9, 1.0, -1.6))
			m.box(Vector3(-0.6, 1.0, -2.3), Vector3(0.3, 1.1, -1.7), PortMeshes.NET)
			for i: int in 4:
				m.box(Vector3(-0.6 + i * 0.5, 1.15, a.y + 0.04), Vector3(-0.25 + i * 0.5, 2.05, a.y + 0.18), Color("#e0b43c", 0.0))
			_barrel(m, Vector3(b.x - 0.4, y, b.y - 0.4), 0.28, 0.8)
			_barrel(m, Vector3(b.x - 1.05, y, b.y - 0.4), 0.27, 0.75)
			PortMeshes._coil(m, Vector3(b.x - 0.5, y, a.y + 0.5), 0.3)
		&"bakery":
			_oven(m, hearth(def), b.x)
			# the kneading table with dough and flour
			# (the dough, the loaves and the shovel move: CitizensView)
			_bench(m, Vector3(-2.15, y, -1.9), Vector3(-0.68, 1.05, -1.15))
			m.box(Vector3(-1.75, 1.05, -1.62), Vector3(-0.85, 1.056, -1.22), LINEN)
			for i: int in 3:
				_sack(m, Vector3(-2.05 + i * 0.55, y, -3.05), 0.24, 0.66, LINEN)
			_barrel(m, Vector3(0.0, y, -3.0), 0.29, 0.8)
			_sack(m, Vector3(b.x - 0.3, y, 0.35), 0.24, 0.68, LINEN)
			_sack(m, Vector3(b.x - 0.85, y, 0.4), 0.24, 0.62, SACKING)
			_basket(m, Vector3(-0.3, y, 0.35), 0.28, CRUST)
		&"storehouse":
			for side: float in [-1.0, 1.0]:
				_shelf(m, side, b.x, -1.0, 3.6)
				_shelf(m, side, b.x, -3.8, -1.3)
			for p: Vector3 in [Vector3(-0.6, 0, -3.4), Vector3(0.15, 0, -3.45), Vector3(-0.25, 0.7, -3.4)]:
				_crate(m, p + Vector3(0, y, 0), 0.68)
			_barrel(m, Vector3(0.95, y, -3.3), 0.32, 0.9)
			_barrel(m, Vector3(0.95, y, -2.55), 0.32, 0.9)
			_basket(m, Vector3(-0.5, y, -2.4), 0.3, HouseModels.PETALS[3])
			_crate(m, Vector3(0.0, y, -1.2), 0.6)


## A shelf along the side wall with planks, sacks and crates on it.
static func _shelf(m: MeshBuilder, side: float, wall: float, z0: float, z1: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var x0 := minf(side * wall, side * (wall - 0.95))
	var x1 := maxf(side * wall, side * (wall - 0.95))
	for z: float in [z0, z1 - 0.1]:
		for x: float in [x0, x1 - 0.1]:
			m.box(Vector3(x, y, z), Vector3(x + 0.1, 2.75, z + 0.1), WOOD)
	for level: int in 3:
		var h := y + 0.15 + level * 0.95
		m.box(Vector3(x0, h - 0.07, z0), Vector3(x1, h, z1), LIGHT, true)
		var n := floori((z1 - z0 - 0.2) / 0.78)
		for i: int in n:
			var z := z0 + 0.15 + (i + 0.5) * (z1 - z0 - 0.3) / n
			var at := Vector3((x0 + x1) * 0.5, h, z)
			match (level * 2 + i + (0 if side > 0.0 else 1) + roundi(z0)) % 4:
				0, -2:
					_crate(m, at, 0.6)
				1, -3:
					_sack(m, at, 0.27, 0.62)
				2, -1:
					for k: int in 4:
						m.box(at + Vector3(-0.4, k * 0.1, -0.33), at + Vector3(0.4, k * 0.1 + 0.08, 0.33 - 0.05 * (k % 2)), _tint(PLANK, 1.0 - 0.07 * (k % 2)), true)
				_:
					_barrel(m, at, 0.29, 0.68)


## The domed brick oven; its mouth looks into the room (-x).
static func _oven(m: MeshBuilder, at: Vector3, wall: float) -> void:
	var y := BuildingModels.FLOOR_Y
	# how deep it is, and half as wide
	var deep := at.x + 0.06
	const HALF := 0.34
	for i: int in 9:
		var k := 0.86 if i < 3 else 0.86 * sqrt(1.0 - pow((i - 2.0) / 7.2, 2.0))
		for way: int in 2:
			var x := k if way == 0 else k * 0.7
			var z := k * 0.7 if way == 0 else k
			var lo := Vector3(at.x - x, y + i * 0.24, at.z - z)
			var hi := Vector3(minf(at.x + x, wall), y + (i + 1) * 0.24, at.z + z)
			var brick := _tint(BRICKS[(i + way) % 4], 1.0)
			if i in [3, 4]:
				# around the hole
				m.box(lo, Vector3(hi.x, hi.y, at.z - HALF), brick)
				m.box(Vector3(lo.x, lo.y, at.z + HALF), hi, brick)
				m.box(Vector3(deep, lo.y, at.z - HALF), Vector3(hi.x, hi.y, at.z + HALF), brick)
			else:
				m.box(lo, hi, brick)
	m.box(Vector3(at.x - 0.3, y + 2.0, at.z - 0.3), Vector3(wall, 3.3, at.z + 0.3), BRICKS[1])
	# the mouth: an arch of stone, embers, loaves
	var front := at.x - 0.87
	m.box(Vector3(front - 0.2, 0.86, at.z - 0.55), Vector3(front + 0.1, 0.98, at.z + 0.55), HouseModels.STONES[3], true)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(front - 0.06, 0.98, at.z + side * 0.42 - 0.09), Vector3(front + 0.1, 1.45, at.z + side * 0.42 + 0.09), HouseModels.STONES[1])
	m.box(Vector3(front - 0.06, 1.45, at.z - 0.42), Vector3(front + 0.1, 1.6, at.z + 0.42), HouseModels.STONES[3], true)
	# inside: soot, a floor of stone, and the fire at the back
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(front + 0.02, 0.97, at.z + side * (HALF - 0.01) - 0.012), Vector3(deep, 1.45, at.z + side * (HALF - 0.01) + 0.012), SOOT)
	m.box(Vector3(front + 0.02, 0.9, at.z - HALF), Vector3(deep, 0.985, at.z + HALF), Color("#6b4a3c", 0.0))
	m.box(Vector3(front + 0.06, 1.44, at.z - HALF), Vector3(deep, 1.47, at.z + HALF), SOOT, true)
	m.box(Vector3(deep - 0.02, 0.97, at.z - HALF), Vector3(deep, 1.45, at.z + HALF), SOOT)
	for i: int in 5:
		var z := at.z - HALF + 0.03 + i * 0.125
		m.box(Vector3(deep - 0.22 + 0.03 * (i % 2), 0.98, z), Vector3(deep - 0.03, 1.07 + 0.05 * ((i * 2) % 3), z + 0.12), Color(FIRE, HouseModels.GLOWS))
		m.box(Vector3(deep - 0.15, 1.0, z + 0.03), Vector3(deep - 0.05, 1.15 + 0.06 * ((i * 2) % 3), z + 0.09), Color("#ffd05a", HouseModels.GLOWS))
	m.box(Vector3(front - 0.18, 0.98, at.z - 0.46), Vector3(front - 0.03, 1.08, at.z - 0.24), CRUST)
	m.box(Vector3(front - 0.01, 0.35, at.z - 0.3), Vector3(front + 0.03, 0.72, at.z + 0.3), HOLE)
