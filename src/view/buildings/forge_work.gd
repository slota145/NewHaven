class_name ForgeWork
extends RefCounted
## What the two at the forge do by the progress of the work. The first one holds iron in the fire, hammers it on the anvil with
## sparks, heats it once more, hammers, quenches it in a barrel in a cloud of steam and admires a perfectly straight nail. The
## second one works the bellows and then files and rivets at the table in the open smithy. When a horse comes to be shod
## (HorseShoes), one of them goes to it: a look at the hoof, a new shoe, small careful taps.
## Places are in the building before turning, as in LeatherWork, which asks this for the forge.

## Poses of citizen.gdshader.
const SHOE := 252
const PUMP := 254
const LAST := 256
const STRIKE := 162
const HOLD := 36
const PROUD := 114
const FILE := 9
## Until when: in the fire, on the anvil, in the fire again, on the anvil, in the water, admired.
const HEATED := 0.1
const HAMMERED := 0.4
const AGAIN := 0.48
const DONE := 0.76
const QUENCHED := 0.85
## The bellows are worked so long, then the table.
const PUMPED := 0.52
const AT_FIRE := Vector3(-2.9, 1.7, 180)
const AT_ANVIL := Vector3(-1.6, 1.2, 0)
const AT_BARREL := Vector3(-0.95, 1.25, 90)
const AT_LEVER := Vector3(-5.72, 1.62, 160)
const AT_TABLE := Vector3(1.7, -3.1, 0)
const PUMPS := 2.6
const STRIKES := 1.25
## Beside the horse: the smith with its foreleg, and the driver at its head.
const AT_HOOF := Vector3(3.62, 2.36, -90)
const AT_HEAD := Vector3(4.25, 0.92, 8)
## Ticks in which the horse is led to its place and away from it.
const LED := 6.0
## The smiths while the governor works here: one watches, one files.
const WATCHES := Vector3(1.05, 0.65, -90)
const MOVED := Vector3(2.3, -3.1, 0)
const TOOLS := &"tools"
const FITTINGS := &"fittings"

## The forge where the governor works right now (SmithWork), how far they are through a pull at the lever, how much breath is in
## the fire, whether the grindstone turns; and the forge with a piece of theirs that is not finished. Only for the eye.
static var lent := 0
static var pull := 1.0
static var blast := 0.0
static var turns := false
static var cold := 0


static func place(turn: int, p: float) -> Vector3:
	if turn:
		return AT_LEVER if p < PUMPED else AT_TABLE
	if p < HEATED or p >= HAMMERED and p < AGAIN:
		return AT_FIRE
	return AT_BARREL if p >= DONE and p < QUENCHED else AT_ANVIL


static func pose(turn: int, p: float, time: float) -> float:
	if turn:
		return PUMP + fposmod(time / PUMPS, 1.0) * 0.998 if p < PUMPED else FILE + fposmod(time * 0.8, 1.0) * 0.998
	if p < HEATED or p >= HAMMERED and p < AGAIN or p >= DONE and p < QUENCHED:
		return HOLD + 0.35 + 0.1 * sin(time * 1.4)
	if p < QUENCHED:
		return STRIKE + fposmod(time / STRIKES, 1.0) * 0.998
	return PROUD + clampf((p - QUENCHED) / (1.0 - QUENCHED), 0.0, 1.0) * 0.998


## What somebody has in the hand by the pose.
static func tool_of(pose_now: float) -> StringName:
	return &"smith_hammer" if pose_now >= STRIKE and pose_now < STRIKE + 2.0 else &"cobbler_hammer" if pose_now >= SHOE and pose_now < PUMP else &""


## Drawn only while the first one is at the anvil, and not at a horse.
static func is_of_the_first(what: StringName) -> bool:
	return what in [&"forge_tongs", &"forge_spark", &"forge_nail", &"forge_steam"]


static func things(b: Building, p: float, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var hers := b.id == lent
	var busy := hers or b.cycle_active and b.status == ProductionSystem.Status.WORKING
	if not b.cycle_active:
		p = 0.0
	_stock(out, b)
	# the bellows, the lever and the fire breathe together
	var pumps := hers or busy and b.workers > 1 and p < PUMPED
	var t := pull if hers else fposmod(time / PUMPS, 1.0) if pumps else 0.0
	var breath := 1.0 - down(t) if pumps else 0.15
	var w := ForgeModels.BELLOWS
	out.append([&"iron_bellows", Transform3D(Basis(Vector3.BACK, -0.08 - 0.38 * breath), w + Vector3(0.75, 0.05, 0))])
	out.append([&"iron_folds", Transform3D(Basis.from_scale(Vector3(1, 0.25 + 0.75 * breath, 1)), w + Vector3(-0.05, 0.04, 0))])
	var back := w + Vector3(0.75, 0.05, 0) + Vector3(-1.4 * cos(0.08 + 0.38 * breath), 1.4 * sin(0.08 + 0.38 * breath), 0.0)
	var held := lever(t if pumps else 0.0)
	out.append(IronWork._rod(&"iron_rod", Vector3(back.x, back.y + 0.08, back.z), Vector3(back.x, held.y + (held.y - back.y) * 0.1 + 0.1, 0.7)))
	out.append(IronWork._rod(&"iron_rod", Vector3(back.x, held.y + (held.y - back.y) * 0.1 + 0.1, 0.7), held + (held - Vector3(back.x, held.y + 0.1, 0.7)).normalized() * 0.25))
	out.append([&"mill_stone", Transform3D(Basis(Vector3.RIGHT, fposmod(time * 9.0, TAU) if hers and turns else 0.4), ForgeModels.WHEEL)])
	# embers always glow a little
	out.append([&"forge_embers", Transform3D.IDENTITY])
	var h := ForgeModels.HEARTH
	for i: int in 4 if busy else 0:
		var flame := (0.4 + 1.1 * blast if hers else 0.45 + 0.7 * (1.0 - breath)) * (0.85 + 0.25 * sin(time * (5.0 + i) + i * 1.9))
		out.append([&"forge_flame", Transform3D(Basis(Vector3.UP, 0.7 * i).scaled(Vector3(1, flame * (0.75 + 0.35 * (i % 2)), 1)), Vector3(h.get_center().x - 0.3 + i * 0.2, ForgeModels.FIRE_Y + 0.03, h.position.y + 0.5))])
	if not busy or hers:
		return out
	if p < HEATED or p >= HAMMERED and p < AGAIN:
		out.append(IronWork._rod(&"forge_tongs", Vector3(AT_FIRE.x, 0.98, AT_FIRE.y - 0.45), Vector3(h.get_center().x, ForgeModels.FIRE_Y + 0.1, h.position.y + 0.62)))
	elif p < DONE:
		# sparks fly when the hammer comes down
		var s := fposmod(time / STRIKES, 1.0) - 0.78
		if s >= 0.0:
			for i: int in 9:
				var a := i * 2.4 + floorf(time / STRIKES)
				var far := (0.25 + 0.12 * (i % 4)) * s * 9.0
				var at := ForgeModels.ANVIL + Vector3(cos(a) * far, 0.05 + s * (2.6 + 0.5 * (i % 3)) - 14.0 * s * s, sin(a) * far)
				out.append([&"forge_spark", Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - s * 3.6)), at)])
	elif p < QUENCHED:
		var top := ForgeModels.BARREL + Vector3(0, 0.6, 0)
		out.append(IronWork._rod(&"forge_tongs", Vector3(AT_BARREL.x + 0.42, 1.02, AT_BARREL.y), top))
		for i: int in 4:
			var s := fposmod(time * 0.55 + i * 0.25, 1.0)
			out.append([&"forge_steam", Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * (0.5 + 0.9 * s) * (1.0 - smoothstep(0.65, 1.0, s))), top + Vector3(0.12 * sin(i * 2.0 + s * 3.0), 0.2 + 1.3 * s, 0.1 * cos(i * 2.6)))])
	else:
		var q := clampf((p - QUENCHED) / (1.0 - QUENCHED), 0.0, 1.0) * 0.998
		var hand := PersonPose.hand(1, PersonPose.proud(q))
		out.append([&"forge_nail", Transform3D(Basis(Vector3.UP, 0.9 * sin(q * TAU)), Vector3(AT_ANVIL.x, y, AT_ANVIL.y) + hand)])
	return out


## Iron and wood that wait, and what is finished.
static func _stock(out: Array[Array], b: Building) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in mini(b.input.get(&"iron", 0), 18):
		var at := IronWork.racked(i)
		at.origin += ForgeModels.BARS - IronModels.RACK
		out.append([&"iron_bar", at])
	for i: int in mini(b.input.get(&"wood", 0), 4):
		@warning_ignore("integer_division")
		out.append([&"wood", Transform3D(Basis.IDENTITY, Vector3(-5.35, y + 0.2 + 0.36 * (i / 2), -1.95 + 0.42 * (i % 2)))])
	for i: int in mini(b.output.get(TOOLS, 0), 8):
		out.append([[&"new_axe", &"new_spade", &"new_saw", &"new_hammer"][i % 4], Transform3D(Basis(Vector3.RIGHT, 0.16 if i < 4 else -0.16), ForgeModels.TOOL_RACK + Vector3(-0.38 + 0.25 * (i % 4), y, 0.2 if i < 4 else -0.2))])
	for i: int in mini(ceili(b.output.get(FITTINGS, 0) / 2.0), 6):
		@warning_ignore("integer_division")
		out.append([FITTINGS, Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), ForgeModels.BOXES + Vector3(0, y + 0.17 + 0.36 * (i / 2), -0.36 + 0.7 * (i % 2)))])
	# what lies on the table is of the kind being made
	if b.cycle_active:
		out.append([&"new_axe_head" if b.recipe == 0 else &"new_ring", Transform3D(Basis.IDENTITY, Vector3(1.7, ForgeModels.HIGH, -2.42))])


## 0 = the lever is up, 1 = pressed down.
static func down(t: float) -> float:
	return smoothstep(0.05, 0.4, t) * (1.0 - smoothstep(0.5, 0.95, t))


## Where the hands hold the lever of the bellows, as in the shader (254).
static func lever(t: float) -> Vector3:
	var a := PersonPose.pump(down(t))
	var middle := (PersonPose.hand(0, a) + PersonPose.hand(1, a)) * 0.5
	return Vector3(AT_LEVER.x, BuildingModels.FLOOR_Y, AT_LEVER.y) + middle.rotated(Vector3.UP, deg_to_rad(AT_LEVER.z))


## The best the governor has made of each kind (kind -> marks), on the corner wall behind the barrel, with a stud for its grade.
static func wall(best: Dictionary[int, int]) -> Array[Array]:
	var out: Array[Array] = []
	var wall_at := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(ForgeModels.BAY.position.x + 0.05, 1.5, -0.88))
	if best.is_empty():
		return out
	out.append([&"forged_board", wall_at])
	for kind: int in best:
		var at := Vector3([-0.42, -0.14, 0.2, 0.0][kind], [0.16, 0.16, 0.2, -0.24][kind], 0.05)
		var flat := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, [PI * 0.5, PI * 0.5, 0.0, 0.0][kind])
		out.append([FORGED[kind], wall_at * Transform3D(flat.scaled(Vector3.ONE * [0.62, 0.62, 0.5, 0.95][kind]), at)])
		out.append([[&"forged_iron", &"forged_silver", &"forged_gold"][GovernorForge.grade(best[kind])], wall_at * Transform3D(Basis.IDENTITY, at + Vector3([0.0, 0.0, 0.3, 0.5][kind], [-0.2, -0.2, 0.0, 0.1][kind], 0.0))])
	return out


# --- a horse ----------------------------------------------------------------------------------------------------

## The visit by its share: how far the forefoot is lifted (0..1).
static func lifted(q: float) -> float:
	return smoothstep(0.12, 0.18, q) * (1.0 - smoothstep(0.88, 0.94, q))


## The head (x: turned to the side of the smith, y: up or down) by the share of the work: it looks at the smith, dozes, and if
## there is a hat on the post, it takes it.
static func head(q: float, hat: bool, time: float) -> Vector2:
	var look := smoothstep(0.2, 0.25, q) * (1.0 - smoothstep(0.36, 0.42, q))
	var out := Vector2(0.75 * look, 0.25 - 0.3 * look + 0.05 * sin(time * 1.1))
	if hat:
		var reach := smoothstep(0.5, 0.56, q) * (1.0 - smoothstep(0.62, 0.68, q))
		var chews := smoothstep(0.64, 0.68, q) * (1.0 - smoothstep(0.86, 0.9, q))
		out = out.lerp(Vector2(0.0, 0.0), reach) + Vector2(0.5 * chews * sin(q * 14.0), 0.09 * chews * sin(time * 9.0))
	return out


## 0 = the hat hangs on the post, 1 = in the mouth, 2 = gone.
static func hat_state(q: float, hat: bool) -> int:
	return 0 if not hat or q < 0.58 else 1 if q < 0.82 else 2


const FORGED: Array[StringName] = [&"forged_hook", &"forged_shoe", &"forged_axe", &"forged_sword"]


# --- the things -------------------------------------------------------------------------------------------------

static func thing(m: MeshBuilder, what: StringName) -> void:
	const HANDLE := WorkshopModels.PALE
	const STEEL := WorkshopModels.STEEL
	match what:
		TOOLS:
			# an axe, a spade and a saw tied together
			for i: int in 3:
				var one := MeshBuilder.new()
				thing(one, [&"new_axe", &"new_spade", &"new_hammer"][i])
				m.append(one, Transform3D(Basis(Vector3.BACK, PI * 0.5 + 0.12 * (i - 1)).scaled(Vector3.ONE * 0.8), Vector3(0.42, -0.03 + 0.08 * (i % 2), -0.13 + 0.13 * i)))
			m.box(Vector3(-0.05, -0.12, -0.24), Vector3(0.03, 0.13, 0.24), HouseModels.ROPE, true)
		&"tools_big":
			for i: int in 4:
				var one := MeshBuilder.new()
				thing(one, [&"new_axe", &"new_spade", &"new_hammer", &"new_saw"][i])
				m.append(one, Transform3D(Basis(Vector3.BACK, [0.75, -0.75, 0.25, -0.2][i] as float).scaled(Vector3.ONE * (1.5 if i < 2 else 1.1)), Vector3([0.62, -0.62, 0.1, -0.05][i] as float, 0, [0.0, 0.1, 0.22, -0.16][i] as float)))
		FITTINGS:
			# a box with nails, a ring on a plate and a hoop
			m.box(Vector3(-0.27, -0.16, -0.19), Vector3(0.27, 0.1, 0.19), WorkshopModels.LIGHT, true)
			for z: float in [-0.19, 0.17]:
				m.box(Vector3(-0.3, -0.12, z - 0.02), Vector3(0.3, -0.04, z + 0.04), WorkshopModels.WOOD, true)
			m.level(Vector2(-0.24, -0.16), Vector2(0.24, 0.16), 0.105, HouseModels.HOLE)
			for i: int in 9:
				var at := Vector3(-0.2 + 0.05 * i, 0.12, -0.1 + 0.055 * ((i * 4) % 5))
				m.beam(at, at + Vector3(0.1 * cos(i * 2.0), 0.05, 0.1 * sin(i * 2.0)), 0.025, WorkshopModels._tint(STEEL, 0.75 + 0.1 * (i % 3)))
			var ring := MeshBuilder.new()
			_hoop(ring, 0.16, 0.05, IronModels.BAR)
			m.append(ring, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.08, 0.22, 0.04)))
		&"fittings_big":
			var box := MeshBuilder.new()
			thing(box, FITTINGS)
			m.append(box, Transform3D(Basis.from_scale(Vector3.ONE * 1.9), Vector3(0.12, 0.3, 0)))
			var hoop := MeshBuilder.new()
			_hoop(hoop, 0.52, 0.09, WorkshopModels._tint(IronModels.BAR, 0.8))
			m.append(hoop, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.5, 0.55, 0.32)))
		&"new_axe":
			m.box(Vector3(-0.02, 0, -0.025), Vector3(0.02, 0.98, 0.025), HANDLE, true)
			m.box(Vector3(-0.035, 0.78, -0.05), Vector3(0.035, 0.95, 0.07), HouseModels.IRON, true)
			m.box(Vector3(-0.025, 0.72, 0.07), Vector3(0.025, 0.98, 0.21), STEEL, true)
		&"new_spade":
			m.box(Vector3(-0.02, 0.3, -0.02), Vector3(0.02, 1.0, 0.02), HANDLE, true)
			m.box(Vector3(-0.08, 0.97, -0.025), Vector3(0.08, 1.02, 0.025), WorkshopModels.LIGHT, true)
			m.box(Vector3(-0.11, 0.06, -0.015), Vector3(0.11, 0.34, 0.015), STEEL, true)
			m.box(Vector3(-0.07, 0.0, -0.015), Vector3(0.07, 0.06, 0.015), STEEL, true)
		&"new_saw":
			m.box(Vector3(-0.06, 0.12, -0.01), Vector3(0.06, 0.78, 0.01), STEEL, true)
			m.box(Vector3(-0.035, 0.0, -0.012), Vector3(0.05, 0.14, 0.012), STEEL, true)
			m.box(Vector3(-0.09, 0.78, -0.025), Vector3(0.08, 0.95, 0.025), WorkshopModels.LIGHT, true)
		&"new_hammer":
			m.box(Vector3(-0.02, 0, -0.02), Vector3(0.02, 0.72, 0.02), HANDLE, true)
			m.box(Vector3(-0.05, 0.62, -0.13), Vector3(0.05, 0.74, 0.13), HouseModels.IRON, true)
		&"new_axe_head":
			m.box(Vector3(-0.14, 0, -0.05), Vector3(0.0, 0.07, 0.06), HouseModels.IRON)
			m.box(Vector3(0.0, 0, -0.1), Vector3(0.14, 0.05, 0.11), STEEL)
			m.box(Vector3(-0.55, 0, -0.1), Vector3(-0.35, 0.12, 0.08), HouseModels.IRON)
		&"new_ring":
			m.box(Vector3(-0.22, 0, -0.05), Vector3(0.22, 0.03, 0.05), WorkshopModels._tint(STEEL, 0.7))
			var flat := MeshBuilder.new()
			_hoop(flat, 0.11, 0.035, IronModels.BAR)
			m.append(flat, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0.08)))
		&"forged_hook", &"forged_shoe", &"forged_axe", &"forged_sword":
			m.append(ForgedPiece.finished(FORGED.find(what)), Transform3D.IDENTITY)
		&"forged_board":
			for i: int in 4:
				m.box(Vector3(-0.66, -0.42 + 0.21 * i, -0.02), Vector3(0.66, -0.22 + 0.21 * i, 0.02), WorkshopModels._tint(WorkshopModels.WOOD, 0.9 + 0.08 * (i % 2)), true)
			for x: float in [-0.56, 0.5]:
				m.box(Vector3(x, -0.44, 0.0), Vector3(x + 0.06, 0.44, 0.032), WorkshopModels.LIGHT, true)
		&"forged_iron", &"forged_silver", &"forged_gold":
			m.box(Vector3.ONE * -0.028, Vector3.ONE * 0.028, {&"forged_iron": IronModels.BAR, &"forged_silver": Color("#dfe6ee", 0.0), &"forged_gold": Color("#f2c342", 0.0)}[what], true)
		&"horseshoe":
			ForgeModels.horseshoe(m, 0.075, WorkshopModels._tint(STEEL, 0.85))
		&"forge_embers":
			var h := ForgeModels.HEARTH
			var f := ForgeModels.FIRE_Y + 0.03
			for i: int in 14:
				var at := Vector3(h.position.x + 0.4 + 0.085 * ((i * 5) % 11), f, h.position.y + 0.38 + 0.085 * ((i * 3) % 6))
				m.box(at - Vector3(0.05, 0.01, 0.05), at + Vector3(0.05, 0.05 + 0.02 * (i % 3), 0.05), [IronModels.EMBER, IronModels.HOT, IronModels.BLACK][i % 3])
		&"forge_flame":
			m.box(Vector3(-0.1, 0, -0.09), Vector3(0.1, 0.14, 0.09), IronModels.HOT)
			m.box(Vector3(-0.07, 0.14, -0.06), Vector3(0.065, 0.28, 0.06), IronModels.EMBER)
			m.box(Vector3(-0.035, 0.28, -0.035), Vector3(0.04, 0.42, 0.03), Color("#c9401c", HouseModels.GLOWS))
			m.box(Vector3(-0.05, 0.0, 0.085), Vector3(0.05, 0.1, 0.1), IronModels.HOTTER)
		&"forge_tongs":
			m.box(Vector3(-0.035, -0.02, -0.1), Vector3(-0.01, 0.02, 0.8), HouseModels.IRON, true)
			m.box(Vector3(0.01, -0.02, -0.1), Vector3(0.035, 0.02, 0.8), HouseModels.IRON, true)
			m.box(Vector3(-0.04, -0.04, 0.74), Vector3(0.04, 0.04, 1.0), IronModels.HOT, true)
		&"forge_spark":
			m.box(Vector3(-0.025, -0.025, -0.025), Vector3(0.025, 0.025, 0.025), Color("#ffd673", HouseModels.GLOWS), true)
		&"forge_steam":
			for i: int in 3:
				var at := Vector3(0.12 * (i - 1), 0.06 * (i % 2), 0.07 * (1 - i))
				m.box(at - Vector3.ONE * 0.14, at + Vector3.ONE * 0.14, Color("#e9edef", 0.0), true)
		&"forge_nail":
			m.box(Vector3(-0.012, -0.02, -0.012), Vector3(0.012, 0.2, 0.012), STEEL, true)
			m.box(Vector3(-0.04, 0.2, -0.04), Vector3(0.04, 0.225, 0.04), WorkshopModels._tint(STEEL, 1.15), true)
		&"straw_hat":
			CoopWork._round(m, Vector3(0, 0, 0), 0.25, 0.035, WorkshopModels.HAY)
			CoopWork._round(m, Vector3(0, 0.035, 0), 0.14, 0.12, WorkshopModels._tint(WorkshopModels.HAY, 1.08))
			CoopWork._round(m, Vector3(0, 0.035, 0), 0.146, 0.035, Color("#a8452f", 0.0))


static func _hoop(m: MeshBuilder, r: float, wide: float, c: Color) -> void:
	const N := 10
	for i: int in N:
		var a := i * TAU / N
		var b := (i + 1) * TAU / N
		m.beam(Vector3(cos(a), sin(a), 0) * r, Vector3(cos(b), sin(b), 0) * r, wide, c)
