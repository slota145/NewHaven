class_name LeatherWork
extends RefCounted
## Who does what at the tannery and at the shoemaker's, by the progress of the work, and where hides, leather and shoes lie
## then. A tanner scrapes a hide on the beam, soaks it in the vat and stretches it on the frame; the other one stirs the
## second vat and folds leather. The shoemaker sits under the lean-to and makes two boots, one after the other; the other
## one cuts leather inside. Places are in the building before turning (the door to +z), as in Bakery.

## The beam's ends (its middle line), the middle of the frame (which stands across x), and where the tanners stand.
const BEAM_HIGH := Vector3(1.2, 0.98, 2.5)
const BEAM_LOW := Vector3(1.2, 0.55, 3.75)
const FRAME := Vector3(3.3, 1.2, 1.6)
const AT_BEAM := Vector3(1.2, 2.1, 0)
const AT_VAT := Vector3(-1.05, 1.86, 0)
const AT_VAT_2 := Vector3(-2.85, 1.86, 0)
const AT_FRAME := Vector3(2.72, 1.6, 90)
const AT_BENCH := Vector3(-1.2, 1.12, 180)
const SCRAPED := 0.42
const SOAKED := 0.72
## The shoemaker's stool, the low table beside it (its height), and the table inside.
const STOOL_AT := Vector3(2.95, 0, -0.5)
const TABLE := 0.72
const CUTTING := Vector3(-1.75, -0.98, 180)
## One boot, 0..1: put together over the wooden foot, sewn, its sole nailed on, looked at from all sides.
const SEW := 0.28
const NAIL := 0.62
const ADMIRE := 0.84
## Poses of citizen.gdshader.
const SCRAPE := 108
const HAMMER := 110
const THREAD := 112
const PROUD := 114
const TRY_ON := 116
const STIR := 118
const WIPE := 86
## On the lap of somebody sitting, from their feet as they would stand.
const LAP := Vector3(0.0, 0.74, 0.34)


static func does(id: StringName) -> bool:
	return id in [LeatherModels.TANNERY, LeatherModels.SHOEMAKER, TailorModels.TAILOR, DairyModels.DAIRY, ApiaryModels.APIARY, SaltModels.WORKS, PotteryModels.WORKS, TarModels.YARD, PowderMillModels.MILL, WineryModels.WINERY, OilMillModels.MILL_HOUSE, SpiceHouseModels.HOUSE, DyeHouseModels.HOUSE, MineModels.MINE, IronModels.WORKS, ForgeModels.FORGE, BreweryModels.BREWERY, TavernModels.TAVERN, InnModels.INN, FishMarketModels.MARKET, HarbourOfficeModels.OFFICE, BathModels.HOUSE, KitchenWork.KITCHEN]


## Where the worker of this turn (0 = the first of those at work) stands: x, z and the direction (degrees).
## second: it works by its second recipe (Building.second); recipe: its number.
static func place(id: StringName, turn: int, p: float, second := false, recipe := 0) -> Vector3:
	if id == KitchenWork.KITCHEN:
		return KitchenWork.place(p)
	if id == BreweryModels.BREWERY:
		return BreweryWork.place(turn, p, second)
	if id == DairyModels.DAIRY:
		return DairyWork.place(p)
	if id == ApiaryModels.APIARY:
		return ApiaryWork.place(p)
	if id == SaltModels.WORKS:
		return SaltWork.place(turn, p, recipe)
	if id == PotteryModels.WORKS:
		return PotteryWork.place(turn, p, recipe)
	if id == TarModels.YARD:
		return TarWork.place(turn, p)
	if id == PowderMillModels.MILL:
		return PowderWork.place(turn, p, recipe == 1)
	if id == WineryModels.WINERY:
		return WineWork.place(turn, p, second)
	if id == OilMillModels.MILL_HOUSE:
		return OilWork.place(turn, p, second)
	if id == SpiceHouseModels.HOUSE:
		return SpiceWork.place(turn, p, second)
	if id == DyeHouseModels.HOUSE:
		return DyeWork.place(turn, p, second)
	if id == MineModels.MINE:
		return MineWork.place(turn, p)
	if id == IronModels.WORKS:
		return IronWork.place(turn, p, recipe == 2)
	if id == ForgeModels.FORGE:
		return ForgeWork.place(turn, p)
	if id == TailorModels.TAILOR:
		return TailorWork.place(turn)
	if id == LeatherModels.SHOEMAKER:
		return Vector3(STOOL_AT.x, STOOL_AT.z, 0) if turn == 0 else CUTTING
	if turn == 0:
		return AT_BEAM if p < SCRAPED else AT_VAT if p < SOAKED else AT_FRAME
	return AT_VAT_2 if p < 0.6 else AT_BENCH


## The pose; `time` in seconds (stands still while the game is paused).
static func pose(id: StringName, turn: int, p: float, time: float, second := false, recipe := 0) -> float:
	if id == KitchenWork.KITCHEN:
		return KitchenWork.pose(p, time)
	if id == BreweryModels.BREWERY:
		return BreweryWork.pose(turn, p, time, second)
	if id == DairyModels.DAIRY:
		return DairyWork.pose(p, time)
	if id == ApiaryModels.APIARY:
		return ApiaryWork.pose(p, time)
	if id == SaltModels.WORKS:
		return SaltWork.pose(turn, p, time, recipe)
	if id == PotteryModels.WORKS:
		return PotteryWork.pose(turn, p, time, recipe)
	if id == TarModels.YARD:
		return TarWork.pose(turn, p, time)
	if id == PowderMillModels.MILL:
		return PowderWork.pose(turn, p, time, recipe == 1)
	if id == WineryModels.WINERY:
		return WineWork.pose(turn, p, time, second)
	if id == OilMillModels.MILL_HOUSE:
		return OilWork.pose(turn, p, time, second)
	if id == SpiceHouseModels.HOUSE:
		return SpiceWork.pose(turn, p, time, second)
	if id == DyeHouseModels.HOUSE:
		return DyeWork.pose(turn, p, time, second)
	if id == MineModels.MINE:
		return MineWork.pose(turn, p, time)
	if id == IronModels.WORKS:
		return IronWork.pose(turn, p, time, recipe == 2)
	if id == ForgeModels.FORGE:
		return ForgeWork.pose(turn, p, time)
	if id == TailorModels.TAILOR:
		return TailorWork.pose(turn, p, time)
	if id == LeatherModels.SHOEMAKER:
		if turn:
			return 9.0 + fmod(time / 1.3, 1.0)
		var q := fmod(p * 2.0, 1.0)
		if q >= ADMIRE:
			return PROUD + (q - ADMIRE) / (1.0 - ADMIRE) * 0.998
		if q >= SEW and q < NAIL:
			return THREAD + fmod(time / 1.7, 1.0) * 0.998
		return HAMMER + fmod(time / 0.85, 1.0) * 0.998
	if turn:
		return STIR + fmod(time / 2.6, 1.0) if p < 0.6 else 9.0 + fmod(time / 1.4, 1.0)
	if p < SCRAPED:
		var t := fmod(time, 13.0)
		return WIPE + (t - 10.6) / 2.4 * 0.998 if t > 10.6 else SCRAPE + fmod(t / 1.325, 1.0) * 0.998
	return STIR + fmod(time / 2.3, 1.0) if p < SOAKED else 64.0 + fmod(time / 1.6, 1.0)


static func sits(pose_now: float) -> bool:
	return pose_now >= HAMMER and pose_now < TRY_ON or pose_now >= PotteryWork.THROW and pose_now < PotteryWork.PUZZLED or pose_now >= SpiceWork.GRIND and pose_now < SpiceWork.WEIGH or TailorWork.crossed(pose_now)


## How much higher than the floor somebody's hips are when they sit so, with their legs as they are.
static func seat(pose_now: float) -> float:
	return TailorWork.SEAT + TailorWork.LEGS if TailorWork.crossed(pose_now) else LeatherModels.STOOL


## What a tanner has in the arms on the way from one place to the next.
static func carries(id: StringName, turn: int, p: float, recipe := 0) -> StringName:
	if id == KitchenWork.KITCHEN:
		return KitchenWork.carries(p)
	if id == BreweryModels.BREWERY:
		return BreweryWork.carries(turn, p, recipe)
	if id == DairyModels.DAIRY:
		return DairyWork.carries(p)
	if id == ApiaryModels.APIARY:
		return ApiaryWork.carries(p)
	if id == SaltModels.WORKS:
		return SaltWork.carries(turn, p, recipe)
	if id == PotteryModels.WORKS:
		return PotteryWork.carries(turn, p, recipe)
	if id == TarModels.YARD:
		return TarWork.carries(turn, p)
	if id == PowderMillModels.MILL:
		return PowderWork.carries(turn, p, recipe == 1)
	if id == WineryModels.WINERY:
		return WineWork.carries(turn, p, recipe)
	if id == OilMillModels.MILL_HOUSE:
		return OilWork.carries(turn, p, recipe == 1)
	if id == SpiceHouseModels.HOUSE:
		return SpiceWork.carries(turn, p, recipe == 1)
	if id == DyeHouseModels.HOUSE:
		return DyeWork.carries(turn, p, recipe == 1)
	if id in [MineModels.MINE, IronModels.WORKS, ForgeModels.FORGE]:
		return &""
	return &"" if id != LeatherModels.TANNERY or turn else &"hide" if p < SCRAPED else &"wet_hide"


## Hides, leather and shoes in the yard: [name of CitizenMeshes.load_of, place]. walking: the first worker is on the way
## with what is being worked on.
static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	if b.def_id in [TavernModels.TAVERN, InnModels.INN, FishMarketModels.MARKET, HarbourOfficeModels.OFFICE, BathModels.HOUSE, WatchHouseModels.HOUSE, BatteryModels.BATTERY]:
		return []
	if b.def_id == KitchenWork.KITCHEN:
		return KitchenWork.things(b, p, walking, time)
	if b.def_id == DairyModels.DAIRY:
		return DairyWork.things(b, p, walking, time)
	if b.def_id == ApiaryModels.APIARY:
		return ApiaryWork.things(b, p, walking, time)
	if b.def_id == SaltModels.WORKS:
		return SaltWork.things(b, p, walking, time)
	if b.def_id == PotteryModels.WORKS:
		return PotteryWork.things(b, p, walking, time)
	if b.def_id == TarModels.YARD:
		return TarWork.things(b, p, walking, time)
	if b.def_id == PowderMillModels.MILL:
		return PowderWork.things(b, p, walking, time)
	if b.def_id == WineryModels.WINERY:
		return WineWork.things(b, p, walking, time)
	if b.def_id == OilMillModels.MILL_HOUSE:
		return OilWork.things(b, p, walking, time)
	if b.def_id == SpiceHouseModels.HOUSE:
		return SpiceWork.things(b, p, walking, time)
	if b.def_id == DyeHouseModels.HOUSE:
		return DyeWork.things(b, p, walking, time)
	if b.def_id == MineModels.MINE:
		return MineWork.things(b, p, time)
	if b.def_id == IronModels.WORKS:
		return IronWork.things(b, p, time)
	if b.def_id == ForgeModels.FORGE:
		return ForgeWork.things(b, p, time)
	if b.def_id == BreweryModels.BREWERY:
		return BreweryWork.things(b, p, walking, time)
	if b.def_id == TailorModels.TAILOR:
		return TailorWork.things(b, p)
	var out: Array[Array] = []
	if b.def_id == LeatherModels.SHOEMAKER:
		for i: int in mini(b.output.get(ShoeSystem.SHOES, 0), 8):
			# four pairs on the counter, more before them
			@warning_ignore("integer_division")
			out.append([&"boots", Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), Vector3(-2.88 + (i % 4) * 0.42, LeatherModels.COUNTER, 1.11 + (i / 4) * 0.25))])
		for i: int in mini(b.input.get(&"leather", 0), 6):
			out.append([&"leather_sheet", Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.06 * (i % 3 - 1)), Vector3(-1.5, 0.98 + i * 0.045, -1.7))])
		if b.cycle_active and p >= 0.5:
			out.append([&"boot", Transform3D(Basis(Vector3.UP, 0.3), Vector3(2.16, TABLE, -0.3))])
		return out
	var middle := BuildingModels.FLOOR_Y
	for i: int in mini(b.input.get(Hunting.HIDE, 0), 6):
		out.append([&"hanging_hide", Transform3D(Basis(Vector3.UP, 0.1 * sin(time * 0.7 + i * 1.9)), Vector3(-2.95 + i * 0.62, 2.0, 0.45))])
	for i: int in mini(b.output.get(&"leather", 0), 12):
		@warning_ignore("integer_division")
		out.append([&"leather_sheet", Transform3D(Basis(Vector3.UP, 0.05 * (i * 7 % 5 - 2)), Vector3(-2.7 + (i / 4) * 0.72, 0.72 + (i % 4) * 0.05, 0.35))])
	if not b.cycle_active or walking:
		return out
	if p < SCRAPED:
		var way := (BEAM_LOW - BEAM_HIGH).normalized()
		out.append([&"beam_hide", Transform3D(Basis(Vector3.RIGHT, way.cross(Vector3.LEFT).normalized(), way), BEAM_HIGH.lerp(BEAM_LOW, 0.48))])
	elif p < SOAKED:
		var v := LeatherModels.VATS[1]
		out.append([&"soaking_hide", Transform3D(Basis(Vector3.UP, time * 0.35), v + Vector3(0.08 * sin(time * 0.8), middle + LeatherModels.VAT_HIGH - 0.12 + 0.015 * sin(time * 2.1), 0.08 * cos(time * 0.8)))])
	else:
		out.append([&"stretched_hide", Transform3D(Basis(Vector3.UP, -PI * 0.5), FRAME)])
	return out


## The boot in the shoemaker's hands and the thread, from where they sit.
static func in_hands(p: float, pose_now: float, blue := false) -> Array[Array]:
	if TailorWork.crossed(pose_now):
		return TailorWork.in_hands(pose_now, blue)
	var out: Array[Array] = []
	var kind := floori(pose_now)
	if kind == PROUD:
		var hand := PersonPose.hand(1, PersonPose.proud(pose_now - PROUD))
		out.append([&"boot", Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.9 * sin((pose_now - PROUD) * TAU)), hand + Vector3(0, 0.05, 0))])
		return out
	var nailed := fmod(p * 2.0, 1.0) >= NAIL
	# upside down while the sole is nailed on
	var turn := Basis(Vector3.UP, 0.35) if not nailed else Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, PI)
	out.append([&"boot_raw" if not nailed else &"boot", Transform3D(turn, LAP + (Vector3(0, 0.24, 0.02) if nailed else Vector3.ZERO))])
	if kind == THREAD:
		for side: int in 2:
			var hand := PersonPose.hand(side, PersonPose.thread(pose_now - THREAD))
			var from := LAP + Vector3(0.04 * (side * 2 - 1), 0.14, 0.05)
			var way := hand - from
			out.append([&"thread", Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, way.length())), from)])
	return out
