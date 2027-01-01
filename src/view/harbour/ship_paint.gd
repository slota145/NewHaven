class_name ShipPaint
extends RefCounted
## Other colours for a finished hull and other cloth for the sails of a ship (ShipDress). The meshes of the ship stay what they
## are; copies of them get new colours. What was taken off for a figurehead or a lantern of its own is left out of the copy.

## The planks, the painted belt, and everything that was golden.
const PAINTS: Dictionary[StringName, Array] = {
	&"brown": [Color("#8a5836"), Color("#6b4128"), Color("#d9a83a")], &"navy": [Color("#2f5194"), Color("#1f3768"), Color("#d9a83a")],
	&"black": [Color("#403e3d"), Color("#2b2928"), Color("#dccfab")], &"green": [Color("#3f7048"), Color("#2c5236"), Color("#dccfab")],
	&"white": [Color("#e7e6e0"), Color("#35579b"), Color("#35579b")], &"teal": [Color("#3d8f8f"), Color("#2a6c70"), Color("#dcb964")],
	&"plum": [Color("#663257"), Color("#4a2340"), Color("#d9a83a")], &"honey": [Color("#d39c37"), Color("#60391f"), Color("#60391f")],
	&"raven": [Color("#453931"), Color("#2b2420"), Color("#ddd1b2")]}
## The colours of the Raven Brotherhood: nobody can order them (ShipDress).
const RAVEN := &"raven"
enum Role { KEEP, PLANK, BELT, TRIM, FIGURE, LAMP }
## Steps in which the paint gets on, from the middle to both ends.
const STEPS := 10

const CREAM := Color("#f1e8d0")
const NAVY := Color("#2c4f97")
const TEAL := Color("#2f8a80")
const MOSS := Color("#2f5a3a")
const GOLD := Color("#dfae3c")

static var _roles: Dictionary[String, PackedByteArray] = {}
static var _hulls: Dictionary[String, ArrayMesh] = {}
static var _cloths: Dictionary[String, ArrayMesh] = {}
static var _pictures: Dictionary[StringName, ImageTexture] = {}


# --- the hull -------------------------------------------------------------------------------------------------

## The finished hull in a dress; while it is being painted: `before` is what it was, done how far they are (0..1).
static func hull(look: ShipLook, kind: StringName, war: bool, dress: Dictionary[StringName, StringName], before: StringName = &"", done := 1.0) -> ArrayMesh:
	var plain := look.war_hull() if war else look.ready_parts()[0]
	var paint: StringName = dress.get(&"paint", &"")
	var step := STEPS if before == paint else floori(clampf(done, 0.0, 1.0) * STEPS)
	var figure := dress.has(&"figure")
	var lamp := dress.has(&"lantern")
	if paint == &"" and (before == &"" or step == STEPS) and not figure and not lamp:
		return plain
	var key := "%s %s %s %s %s %s %s" % [kind, war, paint, before if step < STEPS else &"", step, figure, lamp]
	if _hulls.has(key):
		return _hulls[key]
	var roles := _roles_of(look, kind, war, plain)
	var arrays := plain.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var long := 0.0
	for p: Vector3 in points:
		long = maxf(long, absf(p.z))
	var reach := long * step / STEPS
	for q: int in roles.size():
		var role := roles[q]
		if role == Role.KEEP:
			continue
		if role == Role.FIGURE and figure or role == Role.LAMP and lamp:
			for i: int in 6:
				index[q * 6 + i] = q * 4  # nothing is left of it
			continue
		var middle := (points[q * 4] + points[q * 4 + 2]) * 0.5
		var now: StringName = paint if absf(middle.z) <= reach else before
		if now == &"" or role > Role.TRIM:
			continue
		var to: Color = PAINTS[now][role - 1]
		var from := colors[q * 4]
		var shade := clampf(from.get_luminance() / [0.35, 0.3, 0.66][role - 1], 0.84, 1.14) if role != Role.BELT else 1.0
		for i: int in 4:
			colors[q * 4 + i] = Color(to.r * shade, to.g * shade, to.b * shade, from.a)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if step == STEPS:
		_hulls[key] = out
	return out


## The same for a single cube that flies out of a side: blue was the belt, gold the trim, everything else planks.
static func chip(from: Color, paint: StringName) -> Color:
	if not PAINTS.has(paint):
		return from
	var role := 1 if from.b > from.r * 1.2 else 2 if from.get_luminance() > 0.55 else 0
	var to: Color = PAINTS[paint][role]
	var shade := clampf(from.get_luminance() / 0.35, 0.84, 1.14) if role == 0 else 1.0
	return Color(to.r * shade, to.g * shade, to.b * shade, from.a)


## What every face of the hull is, by its place and its colour. All faces are quads (MeshBuilder).
static func _roles_of(look: ShipLook, kind: StringName, war: bool, plain: ArrayMesh) -> PackedByteArray:
	var key := "%s %s" % [kind, war]
	if _roles.has(key):
		return _roles[key]
	var arrays := plain.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out := PackedByteArray()
	@warning_ignore("integer_division")
	out.resize(points.size() / 4)
	for q: int in out.size():
		var a := points[q * 4]
		var b := points[q * 4 + 2]
		var middle := (a + b) * 0.5
		if look.figure_box.has_volume() and look.figure_box.has_point(middle):
			out[q] = Role.FIGURE
			continue
		if look.lamp_boxes.any(func(box: AABB) -> bool: return box.has_point(middle)):
			out[q] = Role.LAMP
			continue
		var c := colors[q * 4]
		if c.a > 0.1:
			continue
		if c.r > 0.5 and c.b < 0.4 * c.r and c.g > 0.66 * c.r:
			out[q] = Role.TRIM
			continue
		var n := normals[q * 4]
		if maxf(a.y, b.y) < 0.12 or absf(n.y) > 0.5 and (n.y < 0.0 or middle.y > look.leans) or n.x * middle.x < -0.01 or c.r > 0.72:
			continue
		var there := look.side(middle.y, middle.z)
		var behind := n.z < -0.5 and look.side(middle.y, middle.z - 0.5) <= 0.0
		if not behind and absf(middle.x) < there - 0.32:
			continue
		out[q] = Role.BELT if c.b > c.r * 0.98 or c.g > c.r * 1.02 or war and c.r < 0.3 else Role.PLANK if c.r > 0.38 else Role.KEEP
	_roles[key] = out
	return out


# --- the sails ------------------------------------------------------------------------------------------------

## Sails of a pattern, or as they were made ("" ), blue: of blue cloth from the dye house (SeaTrade.dye).
static func sails(rig: ShipRig, option: StringName, blue: bool) -> void:
	var parts: Array[MeshInstance3D] = []
	var most := 0.0
	# on a ship with big square sails these bear the emblem, however big the ones at its bow are
	var square := 0.0
	var wide := 0.0
	for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or part == rig.pennant:
			continue
		if not part.has_meta(&"plain"):
			part.set_meta(&"plain", part.mesh)
		parts.append(part)
		var m := part.material_override as ShaderMaterial
		if _swells(m):
			var box := (part.get_meta(&"plain") as Mesh).get_aabb().size
			most = maxf(most, maxf(box.x, box.z) * box.y)
			if box.x > box.z:
				square = maxf(square, box.x * box.y)
			wide = maxf(wide, maxf(box.x, box.z))
	var tiles := option in [&"blue_stripes", &"teal_stripes", &"chess", &"patches", RAVEN]
	var emblem := option in [&"sun", &"ship", &"anchor"]
	for part: MeshInstance3D in parts:
		var base: ArrayMesh = part.get_meta(&"plain")
		if option == &"":
			part.mesh = ShipRig.in_blue(base) if blue else base
		else:
			var box := base.get_aabb().size
			var bears := emblem and (box.x * box.y > square * 0.6 and box.x > box.z if square > 12.0 else maxf(box.x, box.z) * box.y > most * 0.6)
			part.mesh = _cloth(base, option, blue and emblem, bears)
		var m := part.material_override as ShaderMaterial
		if _swells(m):
			m.set_shader_parameter("dressed", 1.0 if tiles else 2.0 if emblem else 0.0)
			m.set_shader_parameter("tile", clampf(wide / 3.2, 1.3, 2.6) * (2.2 if option in [&"patches", RAVEN] else 0.62 if option == &"chess" else 1.0))
			if tiles or emblem:
				m.set_shader_parameter("dress", picture(&"anchor_light" if option == &"anchor" and blue else option))


static func _swells(m: ShaderMaterial) -> bool:
	return m != null and m.get_shader_parameter("swell") != null and float(m.get_shader_parameter("swell")) > 0.0


## The cloth without what was sewn onto it before, and with places on it for a picture (UV: over the whole emblem, UV2: in m).
static func _cloth(base: ArrayMesh, option: StringName, blue: bool, bears: bool) -> ArrayMesh:
	var key := "%d %s %s %s" % [base.get_instance_id(), option, blue, bears]
	if _cloths.has(key):
		return _cloths[key]
	var arrays := base.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
	var stripes: Array[Color] = [BrigLook.SAIL_GREEN, Color(CogLook.GREEN[0].lightened(0.12)), Color(CogLook.GREEN[1].lightened(0.12)), CaravelLook.BRASS]
	var is_cloth := false
	var middle := Vector3.ZERO
	for i: int in colors.size():
		var c := colors[i]
		var k := -1
		for s: int in 3:
			if ShipRig._near(c, ShipMesh.CLOTH[s]):
				k = s
			elif option == RAVEN and ShipRig._near(c, Color(ShipMesh.CLOTH[s].r * 0.88, ShipMesh.CLOTH[s].g * 0.88, ShipMesh.CLOTH[s].b * 0.88)):
				k = s  # the sides of a box
		if k < 0 and c.a > 0.9 and stripes.any(func(s: Color) -> bool: return ShipRig._near(c, s)):
			k = 0
		if k >= 0:
			is_cloth = true
			var to := ShipRig.DYED[0 if k != 2 else 2] if blue else ShipMesh.CLOTH[k]
			if option == RAVEN and c.a < 0.5:
				to = [MOSS, Color("#4f7f58"), MOSS.darkened(0.12)][k]
			elif c.a < 0.5 and k == 1:  # tied up under the yard: something of the pattern can be seen
				to = {&"blue_stripes": NAVY, &"teal_stripes": TEAL, &"chess": GOLD, &"patches": NAVY}.get(option, to)
			colors[i] = Color(to, c.a)
		elif c.a > 0.9 and ShipMesh.SEWN.any(func(s: Color) -> bool: return ShipRig._near(c, s)):
			colors[i] = Color(0, 0, 0, -1)  # a sun of its own
		middle += points[i]
	if not is_cloth:
		_cloths[key] = base
		return base
	middle /= points.size()
	for t: int in range(0, index.size(), 3):
		if colors[index[t]].a < 0.0:
			index[t + 1] = index[t]
			index[t + 2] = index[t]
	var box := base.get_aabb().size
	var across := box.x > box.z
	var size := minf(maxf(box.x, box.z), box.y) * 0.78
	var uv := PackedVector2Array()
	var metres := PackedVector2Array()
	for p: Vector3 in points:
		var at := Vector2(p.x if across else p.z, p.y)
		var c := Vector2(0.0 if across else middle.z, middle.y)
		uv.append(Vector2((at.x - c.x) / size + 0.5, 0.5 - (at.y - c.y) / size) if bears else Vector2(-1, -1))
		metres.append(at)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = metres
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cloths[key] = out
	return out


const ANCHOR: Array[String] = [
	".......##.......",
	"......#..#......",
	"......#..#......",
	".......##.......",
	"....########....",
	"....########....",
	".......##.......",
	".......##.......",
	".......##.......",
	"#......##......#",
	"##.....##.....##",
	"###....##....###",
	".##....##....##.",
	".###...##...###.",
	"..############..",
	"....########....",
	"......####......"]
## g: gold, c: cream, d: the shade between.
const SHIP: Array[String] = [
	".........g.g.g........",
	".........ggggg........",
	"..........ggg.........",
	"...........d..........",
	"........ccccccd.......",
	".......ccccccccd......",
	"...cc..ccccccccd.gg...",
	"..cccd.ccccccccd.gcg..",
	"..cccd.ccccccccd.gccg.",
	"..cccd..ccccccd..gcccg",
	"...dd......d.....gggg.",
	"gg....g....d....g..ggg",
	"gggg.gggggggggggggggg.",
	".gggggdggdggdggdggggg.",
	"..ggggggggggggggggg...",
	"..gggggggggggggggg....",
	"...gggggggggggggg.....",
	"......................",
	".gg..ggg..ggg..ggg....",
	"...gg...gg...gg...gg.."]


## What is drawn on the cloth: stripes and such repeat, an emblem is there once.
static func picture(what: StringName) -> ImageTexture:
	if _pictures.has(what):
		return _pictures[what]
	const BIG := 6
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	match what:
		&"blue_stripes", &"teal_stripes":
			img.fill(CREAM)
			img.fill_rect(Rect2i(0, 0, 16, 32), NAVY if what == &"blue_stripes" else TEAL)
		&"chess":
			img.fill(CREAM)
			img.fill_rect(Rect2i(0, 0, 16, 16), GOLD)
			img.fill_rect(Rect2i(16, 16, 16, 16), GOLD)
		&"patches":
			for p: Array in [[1, 2, 7, 7, NAVY], [12, 6, 6, 7, GOLD], [22, 1, 7, 6, Color("#a9623d")], [5, 16, 6, 6, Color("#3f7a4a")], [17, 17, 7, 6, TEAL], [25, 12, 6, 7, NAVY.lightened(0.15)], [10, 25, 7, 6, Color("#a9623d")], [24, 24, 6, 6, Color("#3f7a4a")]]:
				var at := Rect2i(p[0], p[1], p[2], p[3])
				img.fill_rect(at, p[4])
				# big stitches
				for i: int in range(0, maxi(at.size.x, at.size.y), 2):
					for spot: Vector2i in [Vector2i(at.position.x + i, at.position.y), Vector2i(at.position.x + i, at.end.y - 1), Vector2i(at.position.x, at.position.y + i), Vector2i(at.end.x - 1, at.position.y + i)]:
						if at.has_point(spot):
							img.set_pixelv(spot, (p[4] as Color).darkened(0.4))
		RAVEN:
			img.fill(MOSS)
			for y: int in 8:
				for x: int in 8:
					var n := RegionGenerator.hash01(77, x, y)
					img.fill_rect(Rect2i(x * 4, y * 4, 4, 4), [Color("#6f9c6c"), Color("#86a878"), Color("#4f7f58")][(x + y) % 3] if n < 0.12 else MOSS.lightened(0.05) if n < 0.5 else MOSS)
		&"sun":
			for y: int in size:
				for x: int in size:
					var p := Vector2(x - 15.5, y - 15.5)
					var r := p.length()
					var ray := absf(wrapf(p.angle(), -PI / 12.0, PI / 12.0)) * r
					if r < 7.6 or r > 8.8 and r < 15.5 and ray < (15.8 - r) * 0.34:
						img.set_pixel(x, y, GOLD.lightened(0.18) if r < 5.5 else GOLD)
		&"ship", &"anchor", &"anchor_light":
			var rows := SHIP if what == &"ship" else ANCHOR
			var from := Vector2i(floori((size - rows[0].length()) * 0.5), floori((size - rows.size()) * 0.5))
			for y: int in rows.size():
				for x: int in rows[y].length():
					var letter := rows[y][x]
					if letter != ".":
						img.set_pixel(from.x + x, from.y + y, {"g": GOLD, "c": Color("#fbf5e4"), "d": GOLD.darkened(0.25)}.get(letter, CREAM if what == &"anchor_light" else NAVY))
			if what != &"ship":  # the anchor is a small drawing
				img = img.get_region(Rect2i(5, 5, 22, 22))
	# where nothing is drawn the colour next to it stays, so that no dark edge appears between them
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a < 0.5:
				img.set_pixel(x, y, Color(NAVY if what == &"anchor" else GOLD if what != &"patches" else CREAM, 0.0))
	img.resize(img.get_width() * BIG, img.get_height() * BIG, Image.INTERPOLATE_NEAREST)
	img.generate_mipmaps()
	_pictures[what] = ImageTexture.create_from_image(img)
	return _pictures[what]


# --- everything together --------------------------------------------------------------------------------------

## The things of a dress that stand on the hull: figurehead, lanterns, carved board. The caller takes them away again.
static func things(look: ShipLook, dress: Dictionary[StringName, StringName], wood: Material) -> Node3D:
	var out := Node3D.new()
	var put := func(mesh: ArrayMesh, at: Vector3, size: float) -> void:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = wood
		node.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
		out.add_child(node)
	if dress.has(&"figure"):
		put.call(Finery.mesh(&"figure", dress[&"figure"]), look.figure, look.figure_size)
	if dress.has(&"lantern"):
		for at: Vector3 in look.lamps:
			put.call(Finery.mesh(&"lantern", dress[&"lantern"]), at, look.lamp_size)
	if dress.has(&"carving"):
		put.call(Finery.mesh(&"carving", dress[&"carving"]), Vector3(0, look.board.x, look.board.y), look.board.z)
	return out


## The pennant at the mast of a rig, or the one it always had.
static func pennant(rig: ShipRig, option: StringName) -> void:
	var node := rig.pennant
	if node == null:
		return
	if not node.has_meta(&"plain"):
		node.set_meta(&"plain", node.mesh)
	var old: Mesh = node.get_meta(&"plain")
	node.mesh = old if option == &"" else Finery.mesh(&"pennant", option)
	# some fly forward, some back
	node.basis = Basis.from_scale(Vector3.ONE * (1.0 if option == &"" else rig.pennant_size))
	if option != &"" and old and old.get_aabb().get_center().z < 0.0:
		node.basis = Basis(Vector3.UP, PI) * node.basis
