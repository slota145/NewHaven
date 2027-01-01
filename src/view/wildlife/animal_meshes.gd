class_name AnimalMeshes
extends RefCounted
## Animals after assets/concepts/nature/wildlife_v01.jpg, made of boxes measured in cubes of 5 cm, looking towards +z.
## The hens of the coop, the sheep, the pigs and the cows after livestock_v01.jpg. COLOR.a tells animal.gdshader the bone; the joints of each model are in material().

enum Model { STAG, DOE, FAWN, BOAR, SOW, PIGLET, HARE, COCK, HEN, FOX, SQUIRREL, HEDGEHOG, OWL, DRAKE, DUCK, HEN_WHITE, HEN_RUST, HEN_SPECKLED, ROOSTER, CHICK, SHEEP, SHEEP_SHORN, RAM, RAM_SHORN, LAMB, PIG, PIG_MUDDY, HOG, HOG_MUDDY, PINK_PIGLET, PINK_PIGLET_MUDDY, COW, COW_BLACK, BULL, CALF, CALF_BLACK, BEAR, BEAR_POT, BEAR_SITS, HORSE_BROWN, HORSE_DARK, HORSE_LIGHT, HORSE_GREY, FOAL_BROWN, FOAL_DARK, FOAL_LIGHT, FOAL_GREY, DUCKLING }
enum Bone { BODY, NECK, HEAD, FORE_L, FORE_R, HIND_L, HIND_R, TAIL, WING, WING_TIP }

const CUBE := 0.05
const SHADER := preload("res://assets/shaders/animal.gdshader")
const DEER := Color("#b5683a")
const DEER_DARK := Color("#8f4e2c")
const CREAM := Color("#e6cba4")
const FLECK := Color("#efdcb8")
const HOOF := Color("#3a2a24")
const ANTLER := Color("#8f7550")
const EYE := Color("#1b1512")

static var _kept: Dictionary[Model, ArrayMesh] = {}
static var _materials: Dictionary[Model, ShaderMaterial] = {}

var _m := MeshBuilder.new()


static func mesh(model: Model) -> ArrayMesh:
	if not _kept.has(model):
		var a := AnimalMeshes.new()
		a._make(model)
		_kept[model] = a._m.build()
	return _kept[model]


static func material(model: Model) -> ShaderMaterial:
	if _materials.has(model):
		return _materials[model]
	var s := ShaderMaterial.new()
	s.shader = SHADER
	# fore, hind (height, z, knee), neck, head (height, z), turns when grazing, sitting up, half width, leap
	var j: Array = []
	match model:
		Model.STAG, Model.DOE:
			j = [Vector3(14, 7, 7), Vector3(15, -8.3, 8), Vector2(18.5, 8), Vector2(28.5, 12.5), Vector2(2.5, -1.15), 0.0, 3.4, 0.3]
		Model.FAWN:
			j = [Vector3(10, 4.4, 5), Vector3(10.6, -5.2, 5.6), Vector2(12.6, 5), Vector2(18, 7.4), Vector2(2.5, -1.1), 0.0, 2.2, 0.25]
		Model.BOAR, Model.SOW:
			j = [Vector3(7.5, 5.5, 3.6), Vector3(8, -6.5, 4), Vector2(12, 7), Vector2(11.5, 10), Vector2(0.5, 0.12), 0.0, 4.0, 0.12]
		Model.PIG, Model.PIG_MUDDY, Model.HOG, Model.HOG_MUDDY:
			j = [Vector3(6, 5.4, 2.8), Vector3(6.4, -6.2, 3.2), Vector2(10.6, 6.6), Vector2(10.4, 8.6), Vector2(0.55, 0.05), 0.0, 4.4, 0.12]
		Model.PIGLET, Model.PINK_PIGLET, Model.PINK_PIGLET_MUDDY:
			j = [Vector3(3.8, 2.8, 1.8), Vector3(4, -3.4, 2), Vector2(5.6, 3.6), Vector2(5.4, 5), Vector2(0.55, 0.1), 0.0, 2.0, 0.08]
		Model.COW, Model.COW_BLACK, Model.BULL:
			j = [Vector3(12, 8.4, 5.4), Vector3(12.4, -10.6, 5.8), Vector2(18, 10), Vector2(22.6, 16.2), Vector2(1.18, 0.05), 0.0, 5.0, 0.2]
		Model.CALF, Model.CALF_BLACK:
			j = [Vector3(8.4, 4.6, 4), Vector3(8.6, -5.6, 4.2), Vector2(12.2, 5.4), Vector2(15.2, 8.6), Vector2(1.3, -0.35), 0.0, 2.9, 0.35]
		Model.HORSE_BROWN, Model.HORSE_DARK, Model.HORSE_LIGHT, Model.HORSE_GREY:
			j = [Vector3(16.4, 10.4, 8.6), Vector3(17, -10.6, 9.2), Vector2(24.4, 11.6), Vector2(35, 17.4), Vector2(2.32, -1.3), 0.0, 5.4, 0.34]
		Model.FOAL_BROWN, Model.FOAL_DARK, Model.FOAL_LIGHT, Model.FOAL_GREY:
			j = [Vector3(12, 5.6, 6.4), Vector3(12.4, -6.2, 6.8), Vector2(16.6, 6.2), Vector2(23.4, 9.4), Vector2(2.3, -1.2), 0.0, 3.0, 0.42]
		Model.BEAR, Model.BEAR_POT:
			j = [Vector3(9.6, 7.4, 4.6), Vector3(9.8, -8.4, 4.8), Vector2(14.6, 9.4), Vector2(15.6, 12.6), Vector2(0.7, -0.1), 0.0, 5.4, 0.2]
		Model.BEAR_SITS:
			# its arms hold a pot, the head goes down into it
			j = [Vector3(15.0, 2.0, -9), Vector3(3.0, 0, -9), Vector2(17.6, 0.4), Vector2(18.6, 1.2), Vector2(0.62, 0.12), 0.0, 5.4, 0.0]
		Model.HARE:
			j = [Vector3(2.8, 2.6, 1.2), Vector3(3.2, -2.6, 1.0), Vector2(4.6, 3), Vector2(5.4, 4), Vector2(0.55, 0.1), 0.75, 1.6, 0.2]
		Model.FOX:
			j = [Vector3(6.4, 4.4, 3), Vector3(6.6, -5, 3.4), Vector2(9, 5), Vector2(10.5, 7), Vector2(1.1, -0.3), 0.0, 1.9, 0.16]
		Model.SQUIRREL:
			j = [Vector3(2.4, 1.2, 1.2), Vector3(1.6, -1, 0.8), Vector2(4, 1.0), Vector2(4.8, 1.4), Vector2(0.5, 0.0), 0.5, 1.1, 0.14]
		Model.HEDGEHOG:
			j = [Vector3(1.2, 1.4, 0.6), Vector3(1.2, -1.4, 0.6), Vector2(2, 2.2), Vector2(2, 2.6), Vector2(0.3, 0.0), 0.0, 1.8, 0.0]
		Model.SHEEP, Model.SHEEP_SHORN, Model.RAM, Model.RAM_SHORN:
			j = [Vector3(7, 5, 3), Vector3(7, -6.4, 3.2), Vector2(12.4, 6.4), Vector2(14.4, 9.6), Vector2(1.25, -0.45), 0.0, 4.2, 0.2]
		Model.LAMB:
			j = [Vector3(4.8, 3, 2.2), Vector3(4.8, -3.6, 2.3), Vector2(8, 3.6), Vector2(9.6, 5.6), Vector2(1.3, -0.5), 0.0, 2.3, 0.3]
		_:
			# birds: the legs are the hind ones
			j = [Vector3(4, 1, 2), Vector3(4, 0, 2), Vector2(7, 2.4), Vector2(10, 3.2), Vector2(1.9, -0.9), 0.0, 1.9, 0.0]
			if model == Model.OWL:
				j[2] = Vector2(6, 0.5)
				j[3] = Vector2(7.5, 0.5)
				j[4] = Vector2(0.25, 0.0)
			elif model in [Model.DRAKE, Model.DUCK]:
				j[4] = Vector2(1.5, -0.7)
			elif model in [Model.HEN_WHITE, Model.HEN_RUST, Model.HEN_SPECKLED, Model.ROOSTER]:
				j[1] = Vector3(3.6, 0, 1.8)
				j[2] = Vector2(6.2, 1.8)
				j[3] = Vector2(9.4, 2.6)
				j[6] = 2.3
			elif model in [Model.CHICK, Model.DUCKLING]:
				j = [Vector3(1.3, 0, 0.6), Vector3(1.3, 0, 0.6), Vector2(2.4, 0.6), Vector2(3.2, 0.9), Vector2(1.6, -0.7), 0.0, 1.1, 0.0]
	s.set_shader_parameter("fore", (j[0] as Vector3) * CUBE)
	s.set_shader_parameter("hind", (j[1] as Vector3) * CUBE)
	s.set_shader_parameter("neck", (j[2] as Vector2) * CUBE)
	s.set_shader_parameter("skull", (j[3] as Vector2) * CUBE)
	s.set_shader_parameter("grazes", j[4])
	s.set_shader_parameter("sits", j[5])
	s.set_shader_parameter("side_width", float(j[6]) * CUBE)
	s.set_shader_parameter("leap", j[7])
	s.set_shader_parameter("chews", 1.0 if model >= Model.COW and model < Model.BEAR else 0.0)
	_materials[model] = s
	return s


func _make(model: Model) -> void:
	match model:
		Model.STAG:
			_deer(true)
		Model.DOE:
			_deer(false)
		Model.FAWN:
			_fawn()
		Model.BOAR:
			_boar(Color("#4a413b"), Color("#2e2826"), true)
		Model.SOW:
			_boar(Color("#6b5644"), Color("#4a3a30"), false)
		Model.PIGLET:
			_piglet()
		Model.HARE:
			_hare()
		Model.COCK:
			_pheasant(true)
		Model.HEN:
			_pheasant(false)
		Model.FOX:
			_fox()
		Model.SQUIRREL:
			_squirrel()
		Model.HEDGEHOG:
			_hedgehog()
		Model.OWL:
			_owl()
		Model.DUCKLING:
			_duckling()
		Model.DRAKE:
			_duck(true)
		Model.DUCK:
			_duck(false)
		Model.HEN_WHITE:
			_fowl(Color("#f1ece0"), Color("#d8d0c0"), false)
		Model.HEN_RUST:
			_fowl(Color("#b35425"), Color("#8c3f1c"), false)
		Model.HEN_SPECKLED:
			_fowl(Color("#b9b1a6"), Color("#5f574f"), false)
		Model.ROOSTER:
			_fowl(Color("#b0501f"), Color("#7c3417"), true)
		Model.CHICK:
			_chick()
		Model.SHEEP:
			_sheep(false, true)
		Model.SHEEP_SHORN:
			_sheep(false, false)
		Model.RAM:
			_sheep(true, true)
		Model.RAM_SHORN:
			_sheep(true, false)
		Model.LAMB:
			_lamb()
		Model.PIG, Model.PIG_MUDDY:
			_pig(false, model == Model.PIG_MUDDY)
		Model.HOG, Model.HOG_MUDDY:
			_pig(true, model == Model.HOG_MUDDY)
		Model.PINK_PIGLET, Model.PINK_PIGLET_MUDDY:
			_pink_piglet(model == Model.PINK_PIGLET_MUDDY)
		Model.COW:
			_cow(COW_RED, COW_WHITE, false)
		Model.COW_BLACK:
			_cow(COW_DARK, COW_WHITE, false)
		Model.BULL:
			_cow(Color("#8a3f22"), Color("#7a361d"), true)
		Model.CALF:
			_calf(Color("#c4794a"))
		Model.CALF_BLACK:
			_calf(Color("#3a3230"))
		Model.HORSE_BROWN, Model.HORSE_DARK, Model.HORSE_LIGHT, Model.HORSE_GREY:
			_horse(model - Model.HORSE_BROWN)
		Model.FOAL_BROWN, Model.FOAL_DARK, Model.FOAL_LIGHT, Model.FOAL_GREY:
			_foal(model - Model.FOAL_BROWN)
		Model.BEAR, Model.BEAR_POT:
			_bear(model == Model.BEAR_POT)
		Model.BEAR_SITS:
			_bear_sits()


# --- pieces ------------------------------------------------------------------------------------------------

func _b(bone: Bone, c: Color, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	_m.box(Vector3(x0, y0, z0) * CUBE, Vector3(x1, y1, z1) * CUBE, Color(c, bone / 16.0), true, 0.9)


## The same on both sides (x0 and x1 from the middle).
func _pair(bone: Bone, c: Color, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	_b(bone, c, x0, y0, z0, x1, y1, z1)
	_b(bone, c, -x1, y0, z0, -x0, y1, z1)


## Legs: part by part the forelegs or the hind ones.
func _legs(front: bool, c: Color, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	_b(Bone.FORE_R if front else Bone.HIND_R, c, x0, y0, z0, x1, y1, z1)
	_b(Bone.FORE_L if front else Bone.HIND_L, c, -x1, y0, z0, -x0, y1, z1)


static func _dark(c: Color, k := 0.82) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


# --- deer --------------------------------------------------------------------------------------------------

func _deer(stag: bool) -> void:
	var w := 3.4 if stag else 3.0
	var c := DEER if stag else Color("#c07a4a")
	_b(Bone.BODY, c, -w, 13.6, -10, w, 21.2, -3.6)
	_b(Bone.BODY, c, -w + 0.3, 13.8, -3.6, w - 0.3, 20.9, 2.6)
	_b(Bone.BODY, c, -w, 12.4, 2.6, w, 21.4, 9)
	_b(Bone.BODY, c, -w + 0.5, 13.2, -11.2, w - 0.5, 20.6, -10)
	_b(Bone.BODY, c, -w + 0.5, 13.0, 9, w - 0.5, 20.2, 10.4)
	_b(Bone.BODY, _dark(c, 0.92), -w + 1, 21.2, -9.4, w - 1, 22, 8.4)
	_b(Bone.BODY, CREAM, -w + 0.7, 13.0, -8, w - 0.7, 13.8, 2.6)
	_b(Bone.BODY, CREAM, -w + 0.7, 11.7, 2.6, w - 0.7, 12.5, 8.4)
	_b(Bone.BODY, CREAM, -2, 14, -11.5, 2, 19.4, -11.2)
	_b(Bone.TAIL, _dark(c), -0.8, 16.4, -12.5, 0.8, 20, -11.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 22:
		var z := rng.randf_range(-9.5, 7.5)
		var y := rng.randf_range(17.5, 20.6)
		_pair(Bone.BODY, c.lerp(FLECK, 0.45), w, y, z, w + 0.06, y + 0.5, z + 0.6)
	# neck
	for i: int in 5:
		var y := 17.5 + i * 2.2
		var z := 6.4 + i * 1.15
		var half := (2.5 if stag else 2.0) - i * 0.12
		_b(Bone.NECK, c, -half, y, z, half, y + 2.6, z + 4.6 - i * 0.2)
		_b(Bone.NECK, CREAM, -half + 0.8, y, z + 4.5 - i * 0.2, half - 0.8, y + 2.2, z + 4.9 - i * 0.2)
	# head
	_b(Bone.HEAD, c, -2, 27.6, 11, 2, 31.6, 15.6)
	_b(Bone.HEAD, c, -1.4, 27.8, 15.6, 1.4, 30.2, 18.8)
	_b(Bone.HEAD, CREAM, -1.3, 27.2, 13, 1.3, 27.9, 18.6)
	_b(Bone.HEAD, HOOF, -1.0, 28.8, 18.8, 1.0, 30.3, 19.4)
	_pair(Bone.HEAD, EYE, 2, 29.7, 13.8, 2.12, 30.7, 14.8)
	_pair(Bone.HEAD, CREAM, 2, 30.7, 13.8, 2.08, 31.0, 14.8)
	for i: int in 3:
		_pair(Bone.HEAD, c if i < 2 else _dark(c), 1.8 + i * 1.1, 30.4 + i * 0.6, 11.3, 3.0 + i * 1.1, 32 + i * 0.6 - (0.6 if i == 2 else 0.0), 12.4)
	if stag:
		_antlers()
	for front: bool in [true, false]:
		var z := 7.0 if front else -8.3
		if front:
			_legs(true, c, 1.0, 7, z - 1.5, w - 0.1, 14.5, z + 1.6)
		else:
			_legs(false, c, 0.9, 11, z - 2.4, w + 0.1, 17.5, z + 2.4)
			_legs(false, c, 1.0, 8, z - 1.7, w - 0.3, 11, z + 1.4)
		_legs(front, _dark(c, 0.92), 1.3, 1.2, z - 1.0, 2.9, 7 if front else 8, z + 0.9)
		_legs(front, HOOF, 1.2, 0, z - 1.0, 3.0, 1.2, z + 1.3)


func _antlers() -> void:
	# the beam goes out, up and a little back; tines forwards and up
	var p := Vector3(1.0, 31.4, 12.6)
	var steps: Array[Vector3] = [Vector3(0.9, 1.3, -0.5), Vector3(1.2, 1.2, -0.6), Vector3(1.2, 1.3, -0.4), Vector3(0.9, 1.5, -0.1), Vector3(0.5, 1.6, 0.2),
		Vector3(0.2, 1.6, 0.4), Vector3(-0.1, 1.5, 0.5)]
	for i: int in steps.size():
		_pair(Bone.HEAD, ANTLER, p.x, p.y, p.z - 0.65, p.x + 1.3, p.y + 1.9, p.z + 0.65)
		if i in [1, 3, 5]:
			for k: int in 3:
				var q := p + Vector3(0.15 * k, 0.5 + k * 0.75, 0.6 + k * 0.8)
				_pair(Bone.HEAD, ANTLER.lightened(0.12 * k), q.x + 0.1, q.y, q.z - 0.5, q.x + 1.1, q.y + 1.1, q.z + 0.6)
		p += steps[i]
	for d: Vector3 in [Vector3(0.9, 0.2, -0.9), Vector3(-0.8, 0.4, 0.7)]:
		for k: int in 2:
			var q := p + d * (k + 0.6)
			_pair(Bone.HEAD, ANTLER.lightened(0.2), q.x + 0.1, q.y + k * 0.7 - 0.6, q.z - 0.5, q.x + 1.1, q.y + k * 0.7 + 0.8, q.z + 0.5)


func _fawn() -> void:
	var c := Color("#c4814f")
	_b(Bone.BODY, c, -2.2, 9, -6.4, 2.2, 14.2, 5.6)
	_b(Bone.BODY, c, -1.8, 9.4, -7.2, 1.8, 13.8, -6.4)
	_b(Bone.BODY, _dark(c, 0.92), -1.5, 14.2, -6, 1.5, 14.8, 5)
	_b(Bone.BODY, CREAM, -1.6, 8.4, -5, 1.6, 9, 4.4)
	_b(Bone.BODY, CREAM, -1.4, 9.8, -7.4, 1.4, 13, -7.2)
	_b(Bone.TAIL, _dark(c), -0.6, 11, -8.1, 0.6, 13.4, -7.4)
	for row: int in 3:
		for i: int in 7:
			var z := -5.6 + i * 1.5 + (row % 2) * 0.7
			_pair(Bone.BODY, FLECK, 2.2, 10.8 + row * 1.2, z, 2.26, 11.3 + row * 1.2, z + 0.5)
			if row == 0:
				_pair(Bone.BODY, FLECK, 0.7, 14.8, z, 1.2, 14.84, z + 0.5)
	for i: int in 3:
		_b(Bone.NECK, c, -1.4, 11.8 + i * 2, 4 + i * 0.9, 1.4, 14.2 + i * 2, 7 + i * 0.8)
	_b(Bone.HEAD, c, -1.6, 17.2, 6, 1.6, 20.4, 9.4)
	_b(Bone.HEAD, c, -1.1, 17.2, 9.4, 1.1, 19, 11.4)
	_b(Bone.HEAD, HOOF, -0.7, 18.2, 11.4, 0.7, 19.1, 11.8)
	_pair(Bone.HEAD, EYE, 1.6, 18.7, 7.8, 1.72, 19.7, 8.8)
	for i: int in 3:
		_pair(Bone.HEAD, c if i < 2 else _dark(c), 1.4 + i * 0.9, 19.6 + i * 0.6, 6.3, 2.4 + i * 0.9, 21.2 + i * 0.5, 7.2)
	for front: bool in [true, false]:
		var z := 4.4 if front else -5.2
		_legs(front, c, 0.6, 5.2, z - 1.2, 2.2, 10.6, z + 1.2)
		_legs(front, _dark(c, 0.94), 0.8, 0.9, z - 0.7, 1.9, 5.3, z + 0.7)
		_legs(front, HOOF, 0.7, 0, z - 0.7, 2.0, 0.9, z + 0.9)


# --- boars ------------------------------------------------------------------------------------------------

func _boar(c: Color, dark: Color, male: bool) -> void:
	_b(Bone.BODY, c, -4, 6, -9.4, 4, 14.6, 2)
	_b(Bone.BODY, c, -3.4, 6.6, -10.4, 3.4, 13.6, -9.4)
	_b(Bone.BODY, c, -4.2, 6, 2, 4.2, 15.6, 7.6)
	_b(Bone.BODY, _dark(c, 0.85), -3.2, 5.2, -8, 3.2, 6, 6.4)
	# bristles along the back
	for i: int in 9:
		var z := -8.6 + i * 1.75
		_b(Bone.BODY, dark, -1.6 + 0.2 * (i % 2), 14.4 + (0.9 if i > 5 else 0.0), z, 1.6 - 0.2 * (i % 2), 15.6 + minf(i, 6) * 0.22, z + 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in 16:
		var z := rng.randf_range(-9, 1)
		var y := rng.randf_range(9, 13.6)
		_pair(Bone.BODY, c.lightened(0.14), 4, y, z, 4.06, y + 0.35, z + 1.1)
	_b(Bone.TAIL, dark, -0.4, 8.6, -11.2, 0.4, 13, -10.4)
	_b(Bone.TAIL, dark, -0.7, 7.4, -11.4, 0.7, 8.8, -10.3)
	# a long wedge of a head
	_b(Bone.NECK, c, -3.6, 6.4, 7, 3.6, 14.4, 9.6)
	_b(Bone.HEAD, c, -3, 6.4, 9.4, 3, 13, 12.4)
	_b(Bone.HEAD, c, -2.2, 6.2, 12.4, 2.2, 10.8, 15)
	_b(Bone.HEAD, _dark(c, 0.9), -1.6, 6.2, 15, 1.6, 9.4, 17.4)
	_b(Bone.HEAD, Color("#6e5750"), -1.5, 6.4, 17.4, 1.5, 9.3, 17.9)
	_pair(Bone.HEAD, EYE, 0.3, 7.4, 17.9, 0.9, 8.2, 17.96)
	_pair(Bone.HEAD, EYE, 3, 10.4, 11, 3.08, 11.2, 11.8)
	_pair(Bone.HEAD, dark, 1.6, 12.8, 9.2, 3.4, 15.8, 10.4)
	if male:
		_pair(Bone.HEAD, Color("#f1ead8"), 1.6, 7.2, 15.2, 2.4, 9.6, 16)
	for front: bool in [true, false]:
		var z := 5.5 if front else -6.5
		_legs(front, c, 1.2, 3.8, z - 1.9, 3.9, 9, z + 1.9)
		_legs(front, dark, 1.5, 0.9, z - 1.2, 3.4, 4, z + 1.1)
		_legs(front, _dark(dark, 0.7), 1.4, 0, z - 1.2, 3.5, 0.9, z + 1.5)


func _piglet() -> void:
	var c := Color("#c79a5e")
	var stripe := Color("#7a5230")
	_b(Bone.BODY, c, -2, 3, -4.8, 2, 7, 4)
	_b(Bone.BODY, c, -1.6, 3.4, -5.4, 1.6, 6.6, -4.8)
	for x: float in [0.0, 1.3]:
		_pair(Bone.BODY, stripe, x, 7, -4.6, x + 0.5, 7.08, 3.8)
	for y: float in [4.2, 5.7]:
		_pair(Bone.BODY, stripe, 2, y, -4.6, 2.07, y + 0.55, 3.8)
	_b(Bone.TAIL, stripe, -0.25, 4.8, -6.4, 0.25, 6.2, -5.4)
	_b(Bone.HEAD, c, -1.6, 3.4, 3.8, 1.6, 6.8, 6.2)
	_b(Bone.HEAD, c, -1, 3.4, 6.2, 1, 5.4, 7.8)
	_b(Bone.HEAD, Color("#8a5f4c"), -0.8, 3.6, 7.8, 0.8, 5.2, 8.1)
	_pair(Bone.HEAD, EYE, 1.6, 5.4, 5, 1.68, 6, 5.6)
	_pair(Bone.HEAD, stripe, 0.8, 6.6, 4, 1.8, 8, 4.7)
	for front: bool in [true, false]:
		var z := 2.8 if front else -3.4
		_legs(front, c, 0.6, 1.8, z - 0.9, 1.9, 4, z + 0.9)
		_legs(front, _dark(c, 0.8), 0.7, 0, z - 0.6, 1.7, 1.9, z + 0.7)


# --- sheep ------------------------------------------------------------------------------------------------

const WOOL := Color("#dccba2")
const WOOL_DARK := Color("#c4b184")
const SHORN := Color("#e2a08f")
const FACE := Color("#4d3b36")


func _sheep(ram: bool, woolly: bool) -> void:
	if woolly:
		# a cloud: boxes that cut each other's corners, with curls all over
		_b(Bone.BODY, WOOL, -4.2, 5.8, -9.6, 4.2, 14.4, 7.2)
		_b(Bone.BODY, WOOL, -4.9, 7.2, -8.6, 4.9, 13.2, 6.2)
		_b(Bone.BODY, WOOL, -3.4, 13.4, -8.4, 3.4, 15.6, 6.0)
		_b(Bone.BODY, WOOL, -3.4, 7.0, -10.7, 3.4, 13.6, 8.2)
		_b(Bone.BODY, WOOL_DARK, -3.6, 5.0, -8.4, 3.6, 5.9, 6.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for i: int in 26:
			var z := rng.randf_range(-8.6, 5.2)
			var y := rng.randf_range(6.6, 12.4)
			var c := [WOOL_DARK, WOOL.lightened(0.35), WOOL.lightened(0.2)][i % 3] as Color
			_pair(Bone.BODY, c, 4.9, y, z, 5.15, y + 1.0, z + 1.3)
			if i < 14:
				var x := rng.randf_range(-3.2, 2.0)
				_b(Bone.BODY, c, x, 15.6, z, x + 1.3, 15.85, z + 1.3)
		_b(Bone.TAIL, WOOL_DARK, -1.0, 8.4, -11.8, 1.0, 12.4, -10.6)
		_b(Bone.NECK, WOOL, -2.9, 10.6, 6.0, 2.9, 16.2, 10.0)
		_b(Bone.NECK, WOOL_DARK, -2.3, 9.6, 6.4, 2.3, 10.8, 9.0)
		_b(Bone.HEAD, WOOL, -2.1, 16.6, 8.6, 2.1, 18.7, 11.4)
		_b(Bone.HEAD, WOOL.lightened(0.3), -1.4, 18.6, 9.0, 1.4, 19.2, 10.8)
	else:
		_b(Bone.BODY, SHORN, -3.0, 6.6, -8.8, 3.0, 13.0, 6.6)
		_b(Bone.BODY, SHORN, -3.4, 7.6, -8.0, 3.4, 12.2, 5.8)
		_b(Bone.BODY, SHORN, -2.4, 7.4, -9.5, 2.4, 12.4, 7.4)
		_b(Bone.BODY, _dark(SHORN, 0.9), -2.4, 5.9, -7.4, 2.4, 6.7, 5.4)
		_b(Bone.BODY, _dark(SHORN, 0.94), -0.7, 13.0, -8.0, 0.7, 13.35, 6.0)
		# stripes the shears left
		for i: int in 5:
			_pair(Bone.BODY, _dark(SHORN, 0.92), 3.4, 8.0, -7.0 + i * 2.6, 3.46, 11.8, -6.2 + i * 2.6)
		_b(Bone.TAIL, SHORN, -0.6, 8.6, -10.6, 0.6, 12.0, -9.4)
		_b(Bone.NECK, SHORN, -1.8, 10.2, 5.6, 1.8, 15.0, 9.6)
		_b(Bone.HEAD, SHORN, -1.7, 16.6, 8.8, 1.7, 17.6, 11.0)
	_b(Bone.HEAD, FACE, -1.9, 13.2, 8.8, 1.9, 17.0, 12.0)
	_b(Bone.HEAD, FACE, -1.4, 12.8, 12.0, 1.4, 15.8, 14.4)
	_b(Bone.HEAD, _dark(FACE, 0.72), -0.9, 13.9, 14.4, 0.9, 15.0, 14.6)
	_b(Bone.HEAD, Color("#8a6d62"), -0.8, 12.9, 14.4, 0.8, 13.3, 14.56)
	_pair(Bone.HEAD, Color("#e9d9a0"), 1.9, 15.2, 10.5, 2.0, 16.2, 11.6)
	_pair(Bone.HEAD, EYE, 2.0, 15.3, 10.8, 2.06, 16.0, 11.4)
	_pair(Bone.HEAD, FACE, 1.9, 15.6, 9.2, 4.3, 16.6, 10.3)
	_pair(Bone.HEAD, Color("#b98476"), 2.4, 15.5, 9.5, 3.9, 15.62, 10.1)
	if ram:
		# horns that curl around the ears
		var horn := Color("#a88a5e")
		var last := Vector2.ZERO
		for i: int in 9:
			var a := 1.9 + i * 0.62
			var r := 2.5 - i * 0.13
			var p := Vector2(15.6 + r * sin(a), 8.4 + r * cos(a))
			var thick := 0.95 - i * 0.055
			_pair(Bone.HEAD, horn if i % 2 else _dark(horn, 0.86), 1.9 + i * 0.16, p.x - thick, p.y - thick, 3.5 + i * 0.16, p.x + thick, p.y + thick)
			last = p
	for front: bool in [true, false]:
		var z := 5.0 if front else -6.4
		_legs(front, WOOL_DARK if woolly else SHORN, 1.0, 4.6, z - 1.4, 3.2, 8.0, z + 1.4)
		_legs(front, FACE, 1.2, 0.9, z - 0.9, 2.8, 4.8, z + 0.9)
		_legs(front, HOOF, 1.1, 0, z - 0.9, 2.9, 0.9, z + 1.2)


func _lamb() -> void:
	var c := Color("#efe6d0")
	_b(Bone.BODY, c, -2.2, 4.0, -5.2, 2.2, 8.6, 4.0)
	_b(Bone.BODY, c, -2.6, 4.8, -4.6, 2.6, 8.0, 3.4)
	_b(Bone.BODY, c, -1.7, 4.6, -5.8, 1.7, 9.1, 4.6)
	for i: int in 4:
		_pair(Bone.BODY, WOOL, 2.6, 5.2 + (i % 2) * 1.2, -4.0 + i * 1.9, 2.72, 6.0 + (i % 2) * 1.2, -3.0 + i * 1.9)
	_b(Bone.TAIL, c, -0.6, 4.6, -7.0, 0.6, 7.6, -5.8)
	_b(Bone.NECK, c, -1.6, 6.8, 3.2, 1.6, 10.6, 5.8)
	_b(Bone.HEAD, c, -1.6, 10.8, 4.8, 1.6, 12.6, 7.0)
	_b(Bone.HEAD, FACE, -1.5, 8.8, 5.0, 1.5, 11.4, 7.6)
	_b(Bone.HEAD, FACE, -1.0, 8.6, 7.6, 1.0, 10.4, 9.0)
	_b(Bone.HEAD, _dark(FACE, 0.7), -0.6, 9.3, 9.0, 0.6, 10.0, 9.14)
	_pair(Bone.HEAD, Color("#e9d9a0"), 1.5, 10.0, 6.5, 1.58, 10.9, 7.3)
	_pair(Bone.HEAD, EYE, 1.58, 10.1, 6.7, 1.64, 10.8, 7.2)
	_pair(Bone.HEAD, FACE, 1.5, 10.2, 5.2, 3.4, 11.1, 6.1)
	for front: bool in [true, false]:
		var z := 3.0 if front else -3.6
		_legs(front, c, 0.6, 3.2, z - 0.9, 2.1, 5.4, z + 0.9)
		_legs(front, FACE, 0.8, 0.7, z - 0.6, 1.9, 3.4, z + 0.6)
		_legs(front, HOOF, 0.7, 0, z - 0.6, 2.0, 0.7, z + 0.8)


# --- pigs -------------------------------------------------------------------------------------------------

const PINK := Color("#e58f85")
const SNOUT := Color("#cc6a68")
const MUD := Color("#5d432d")


## A barrel on short legs with a curled tail; the boar has spots, bristles and small tusks. Mud: up to the ears.
func _pig(boar: bool, muddy: bool) -> void:
	var c := PINK if not boar else Color("#cf897f")
	var spot := Color("#5b4b47")
	_b(Bone.BODY, c, -3.8, 4.6, -9.0, 3.8, 14.0, 6.6)
	_b(Bone.BODY, c, -4.7, 5.6, -8.2, 4.7, 12.8, 5.8)
	_b(Bone.BODY, c, -3.2, 5.6, -9.9, 3.2, 13.0, 7.4)
	_b(Bone.BODY, _light(c), -2.6, 13.8, -7.6, 2.6, 14.6, 5.4)
	_b(Bone.BODY, _dark(c, 0.9), -3.0, 4.1, -7.0, 3.0, 4.8, 5.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	if boar:
		for r: Array in [[-6.8, 8.4, 3.2, 3.6], [-1.4, 7.0, 3.6, 3.0], [2.6, 9.4, 2.6, 2.8]]:
			_pair(Bone.BODY, spot, 4.7, r[1], r[0], 4.78, float(r[1]) + float(r[3]), float(r[0]) + float(r[2]))
			_pair(Bone.BODY, spot, 4.7, float(r[1]) + 0.8, float(r[0]) - 0.7, 4.77, float(r[1]) + float(r[3]) - 0.8, float(r[0]) + float(r[2]) + 0.7)
		_b(Bone.BODY, spot, -2.7, 14.55, -5.6, 1.2, 14.68, -2.0)
		for i: int in 7:
			_b(Bone.BODY, spot, -0.7, 14.5, -5.6 + i * 1.7, 0.7, 15.4 + 0.5 * (i % 2), -4.6 + i * 1.7)
	else:
		for i: int in 8:
			var z := rng.randf_range(-7.5, 4.0)
			var y := rng.randf_range(8.0, 11.8)
			_pair(Bone.BODY, _light(c), 4.7, y, z, 4.76, y + 0.7, z + 1.3)
	if muddy:
		_b(Bone.BODY, MUD, -4.85, 4.9, -8.35, 4.85, 8.2, 5.95)
		_b(Bone.BODY, MUD, -3.9, 4.0, -9.1, 3.9, 6.4, 6.7)
		_b(Bone.BODY, MUD, -3.0, 14.4, -5.8, 2.2, 14.8, 2.2)
		for i: int in 9:
			var z := -7.8 + i * 1.5
			_pair(Bone.BODY, MUD if i % 3 else _light(MUD), 4.72, 7.8, z, 4.88, 8.8 + (i * 5 % 4) * 0.9, z + 1.5)
	# the tail: once around
	for r: Array in [[-0.3, 10.6, -10.6, 0.4, 11.3, -9.8], [0.2, 11.0, -11.2, 1.0, 11.7, -10.4], [-0.2, 11.7, -11.4, 0.8, 12.4, -10.7], [-0.8, 11.0, -11.5, -0.1, 12.2, -10.8]]:
		_b(Bone.TAIL, _dark(c, 0.88), r[0], r[1], r[2], r[3], r[4], r[5])
	_b(Bone.NECK, c, -3.4, 6.2, 6.0, 3.4, 13.2, 8.6)
	_b(Bone.HEAD, c, -3.0, 6.4, 8.0, 3.0, 13.4, 11.8)
	_b(Bone.HEAD, c, -3.3, 6.8, 8.6, 3.3, 10.4, 11.4)
	_b(Bone.HEAD, c, -1.9, 6.6, 11.8, 1.9, 10.4, 13.6)
	_b(Bone.HEAD, SNOUT, -1.7, 6.8, 13.6, 1.7, 10.0, 14.4)
	_pair(Bone.HEAD, _dark(SNOUT, 0.55), 0.35, 7.7, 14.4, 1.05, 9.1, 14.48)
	_b(Bone.HEAD, _dark(c, 0.7), -1.4, 6.45, 11.8, 1.4, 6.7, 13.4)
	_pair(Bone.HEAD, EYE, 1.9, 10.5, 11.8, 2.6, 11.3, 11.88)
	# ears that hang over the eyes
	var ear := spot if boar else _dark(c, 0.9)
	_pair(Bone.HEAD, ear, 1.3, 12.8, 9.4, 3.8, 14.6, 10.6)
	_pair(Bone.HEAD, ear, 1.8, 11.9, 10.6, 3.9, 14.0, 12.2)
	if boar:
		_b(Bone.HEAD, spot, -3.05, 11.0, 8.4, 0.2, 13.5, 11.0)
		_pair(Bone.HEAD, Color("#f1ead8"), 1.7, 7.4, 12.4, 2.3, 9.0, 13.0)
	if muddy:
		_b(Bone.HEAD, MUD, -3.4, 6.3, 8.4, 3.4, 8.4, 11.9)
		_b(Bone.HEAD, MUD, -1.0, 9.8, 13.0, 1.6, 10.5, 14.45)
	for front: bool in [true, false]:
		var z := 5.4 if front else -6.2
		_legs(front, MUD if muddy else c, 1.2, 2.8, z - 1.6, 3.9, 7.0, z + 1.6)
		_legs(front, _dark(MUD if muddy else c, 0.92), 1.5, 0.9, z - 1.1, 3.4, 3.0, z + 1.1)
		_legs(front, Color("#7b5750"), 1.4, 0, z - 1.1, 3.5, 0.9, z + 1.4)


func _pink_piglet(muddy: bool) -> void:
	var c := Color("#eda096")
	_b(Bone.BODY, c, -1.9, 2.9, -4.8, 1.9, 6.8, 3.8)
	_b(Bone.BODY, c, -2.2, 3.4, -4.2, 2.2, 6.3, 3.2)
	_b(Bone.BODY, c, -1.5, 3.3, -5.3, 1.5, 6.3, 4.1)
	if muddy:
		_b(Bone.BODY, MUD, -2.3, 2.7, -4.3, 2.3, 4.4, 3.3)
		_pair(Bone.BODY, MUD, 2.2, 4.3, -2.6, 2.32, 5.4, 0.4)
		_b(Bone.BODY, MUD, -1.0, 6.7, -2.6, 1.3, 6.95, 0.8)
	_b(Bone.TAIL, _dark(c, 0.88), -0.2, 5.2, -5.9, 0.35, 5.7, -5.3)
	_b(Bone.TAIL, _dark(c, 0.88), 0.1, 5.6, -6.2, 0.6, 6.4, -5.7)
	_b(Bone.HEAD, c, -1.7, 3.6, 3.6, 1.7, 7.2, 6.2)
	_b(Bone.HEAD, c, -1.0, 3.7, 6.2, 1.0, 5.6, 7.2)
	_b(Bone.HEAD, SNOUT.lightened(0.12), -0.95, 3.8, 7.2, 0.95, 5.5, 7.6)
	_pair(Bone.HEAD, _dark(SNOUT, 0.55), 0.2, 4.3, 7.6, 0.55, 5.0, 7.66)
	_pair(Bone.HEAD, EYE, 0.95, 5.6, 6.2, 1.45, 6.2, 6.27)
	_pair(Bone.HEAD, _dark(c, 0.88), 0.7, 6.8, 4.2, 2.0, 8.2, 5.1)
	for front: bool in [true, false]:
		var z := 2.8 if front else -3.4
		_legs(front, MUD if muddy else c, 0.5, 1.6, z - 0.8, 1.8, 3.9, z + 0.8)
		_legs(front, _dark(c, 0.8), 0.6, 0, z - 0.6, 1.7, 1.7, z + 0.7)


# --- the bear ----------------------------------------------------------------------------------------------

const BEAR := Color("#7a4a2a")
const MUZZLE := Color("#c79a68")
const CLAW := Color("#e2d6bd")


## Large, round and brown, with a hump over the shoulders and small ears. With a pot of honey it has it on its nose.
func _bear(pot: bool) -> void:
	var c := BEAR
	_b(Bone.BODY, c, -5.0, 8.4, -11.6, 5.0, 18.6, 9.2)
	_b(Bone.BODY, c, -5.8, 9.4, -10.6, 5.8, 17.4, 8.4)
	_b(Bone.BODY, c, -4.2, 9.4, -12.6, 4.2, 17.4, 10.2)
	_b(Bone.BODY, _light(c), -4.0, 18.4, -9.4, 4.0, 19.4, 8.2)
	_b(Bone.BODY, _light(c), -3.4, 19.2, 1.4, 3.4, 20.6, 7.6)
	_b(Bone.BODY, _dark(c), -4.2, 7.6, -9.6, 4.2, 8.6, 7.6)
	_b(Bone.TAIL, _dark(c), -1.1, 14.6, -13.8, 1.1, 16.8, -12.4)
	_b(Bone.NECK, c, -4.0, 11.4, 8.4, 4.0, 18.8, 12.4)
	_bear_head(Vector3(0, 0, 0))
	if pot:
		_pot(Bone.HEAD, Vector3(0, 13.6, 17.4), true)
	for front: bool in [true, false]:
		var z := 6.4 if front else -8.4
		_legs(front, c, 1.4, 4.6, z - 2.3, 5.3, 11.0, z + 2.3)
		_legs(front, _dark(c, 0.88), 1.6, 1.4, z - 1.9, 5.0, 4.8, z + 1.9)
		_legs(front, _dark(c, 0.76), 1.5, 0, z - 1.9, 5.2, 1.5, z + 2.9)
		for i: int in 3:
			_legs(front, CLAW, 1.9 + i * 1.1, 0.1, z + 2.9, 2.5 + i * 1.1, 0.7, z + 3.5)


## The head as it is when it stands, moved by `by`.
func _bear_head(by: Vector3) -> void:
	var c := BEAR
	for r: Array in [[c, -3.7, 12.2, 11.4, 3.7, 19.2, 16.2], [c, -4.1, 13.0, 12.0, 4.1, 17.8, 15.6], [c, -3.0, 18.8, 12.0, 3.0, 19.9, 15.4],
			[MUZZLE, -2.1, 12.4, 16.2, 2.1, 15.8, 19.6], [_dark(MUZZLE, 0.86), -1.7, 12.0, 16.2, 1.7, 12.6, 19.0], [EYE, -1.1, 14.8, 19.2, 1.1, 16.2, 20.0]]:
		_b(Bone.HEAD, r[0], r[1], float(r[2]) + by.y, float(r[3]) + by.z, r[4], float(r[5]) + by.y, float(r[6]) + by.z)
	for r: Array in [[EYE, 1.7, 16.2, 16.2, 2.7, 17.4, 16.32], [Color("#f4eee0"), 1.75, 16.9, 16.3, 2.1, 17.3, 16.38], [c, 2.2, 18.6, 12.8, 4.6, 21.0, 14.4], [MUZZLE, 2.8, 19.0, 14.38, 4.1, 20.4, 14.5]]:
		_pair(Bone.HEAD, r[0], r[1], float(r[2]) + by.y, float(r[3]) + by.z, r[4], float(r[5]) + by.y, float(r[6]) + by.z)


## A clay pot with honey running down its side; `on_nose`: its opening looks back at the bear, else up.
func _pot(bone: Bone, at: Vector3, on_nose: bool) -> void:
	var clay := Color("#c98552")
	var honey := Color("#e8962a")
	if on_nose:
		for r: Array in [[-2.6, 3.0, 0.0, 1.0, _light(clay)], [-3.2, 3.6, 1.0, 4.4, clay], [-2.5, 2.9, 4.4, 5.4, _dark(clay, 0.9)]]:
			_b(bone, r[4], -float(r[1]) + 0.2, at.y + float(r[0]), at.z + float(r[2]), float(r[1]) - 0.2, at.y + float(r[1]), at.z + float(r[3]))
		_b(bone, honey, -1.0, at.y - 4.4, at.z + 0.2, 0.2, at.y - 2.5, at.z + 1.1)
		_b(bone, honey, 1.2, at.y - 3.3, at.z + 0.3, 1.9, at.y - 2.5, at.z + 1.0)
		return
	_b(bone, _dark(clay, 0.9), at.x - 2.4, at.y, at.z - 2.4, at.x + 2.4, at.y + 1.0, at.z + 2.4)
	_b(bone, clay, at.x - 3.1, at.y + 1.0, at.z - 3.1, at.x + 3.1, at.y + 4.6, at.z + 3.1)
	_b(bone, _light(clay), at.x - 2.6, at.y + 4.6, at.z - 2.6, at.x + 2.6, at.y + 5.4, at.z + 2.6)
	_b(bone, honey, at.x - 2.0, at.y + 5.3, at.z - 2.0, at.x + 2.0, at.y + 5.5, at.z + 2.0)
	_b(bone, honey, at.x + 0.4, at.y + 2.6, at.z + 3.0, at.x + 1.5, at.y + 5.5, at.z + 3.25)


## Sitting on its behind like somebody at a picnic, hind paws forward, the pot in its arms.
func _bear_sits() -> void:
	var c := BEAR
	_b(Bone.BODY, c, -5.4, 0.0, -5.6, 5.4, 9.0, 4.4)
	_b(Bone.BODY, c, -4.8, 0.6, -6.6, 4.8, 8.0, 5.2)
	_b(Bone.BODY, c, -4.9, 9.0, -5.2, 4.9, 16.6, 3.4)
	_b(Bone.BODY, c, -4.0, 16.4, -4.6, 4.0, 18.0, 2.6)
	_b(Bone.BODY, _light(c), -3.4, 2.0, 5.1, 3.4, 8.4, 5.5)
	_b(Bone.BODY, _dark(c), -1.1, 1.6, -7.8, 1.1, 3.6, -6.4)
	# hind legs and their soles
	_pair(Bone.BODY, c, 3.4, 0.0, 1.6, 7.2, 4.4, 9.4)
	_pair(Bone.BODY, _dark(c, 0.86), 3.2, 0.0, 9.2, 7.4, 5.4, 11.0)
	_pair(Bone.BODY, MUZZLE, 4.1, 0.9, 10.98, 6.5, 2.9, 11.12)
	for i: int in 3:
		_pair(Bone.BODY, MUZZLE, 3.7 + i * 1.2, 3.5, 10.98, 4.5 + i * 1.2, 4.4, 11.12)
	# arms around the pot
	_pair(Bone.BODY, c, 4.4, 10.4, -1.6, 7.4, 15.8, 2.2)
	_pair(Bone.BODY, c, 4.2, 8.4, 1.0, 7.0, 11.8, 7.6)
	_pair(Bone.BODY, _dark(c, 0.86), 2.9, 7.6, 6.0, 5.6, 11.0, 9.8)
	_pot(Bone.BODY, Vector3(0, 5.8, 8.2), false)
	_b(Bone.NECK, c, -3.4, 16.4, -3.6, 3.4, 19.0, 2.4)
	_bear_head(Vector3(0, 5.6, -13.0))
	# honey on its nose
	_b(Bone.HEAD, Color("#e8962a"), -1.6, 17.8, 6.55, 0.4, 19.6, 6.75)


# --- cattle ------------------------------------------------------------------------------------------------

const COW_RED := Color("#b0592c")
const COW_DARK := Color("#332c2a")
const COW_WHITE := Color("#f0e6d6")
const COW_PINK := Color("#e0a08e")
const HORN := Color("#e6d9b4")


## Seen from the side a long box on thin legs, with patches no two of which are alike; a bull has more neck than manners.
func _cow(c: Color, patch: Color, bull: bool) -> void:
	var w := 5.2 if bull else 4.9
	_b(Bone.BODY, c, -w, 11.6, -13, w, 23.2, -4)
	_b(Bone.BODY, c, -w - 0.2, 10.8, -4, w + 0.2, 23.0, 4.4)
	_b(Bone.BODY, c, -w, 11.2, 4.4, w, 24.6 if bull else 23.4, 11)
	_b(Bone.BODY, c, -w + 0.8, 12.6, -14, w - 0.8, 22.6, -13)
	_b(Bone.BODY, c, -w + 0.9, 12.4, 11, w - 0.9, 21.8, 12.4)
	_b(Bone.BODY, _dark(c, 0.94), -w + 1.4, 23.2, -12.6, w - 1.4, 24.0, 4)
	_b(Bone.BODY, patch if not bull else _dark(c), -w + 1.0, 10.0, -5, w - 1.0, 11.0, 8)
	if bull:
		_b(Bone.BODY, c, -w + 0.6, 24.4, 5, w - 0.6, 25.8, 10.6)
	else:
		# large flecks with crooked rims, several boxes each: [side, z, y, to z, to y]
		for f: Array in [[1, -12, 15, -6.5, 20], [1, -13.0, 17.4, -8.5, 23.2], [1, -9.6, 12.6, -5.4, 16.6], [1, -0.6, 17.4, 3.6, 23.0], [1, -2.4, 20.2, 2.0, 23.0], [1, 1.2, 15.0, 3.0, 18.4],
				[1, 6.4, 11.2, 9.6, 15.8], [1, 7.6, 13.6, 11.0, 18.6], [-1, -9.6, 17.6, -3.4, 23.0], [-1, -7.6, 14.4, -2.2, 18.8], [-1, -11.4, 20.2, -8.8, 23.2],
				[-1, 1.4, 10.8, 5.6, 16.4], [-1, 3.0, 14.4, 8.4, 19.4], [-1, 5.4, 18.4, 8.0, 21.4], [-1, 9.4, 11.2, 11.0, 14.0]]:
			var side: float = f[0]
			_b(Bone.BODY, patch, minf(side * (w - 0.3), side * (w + 0.26)), f[2], f[1], maxf(side * (w - 0.3), side * (w + 0.26)), f[4], f[3])
		_b(Bone.BODY, patch, 0.6, 23.9, -12.4, 3.52, 24.12, -8.8)
		_b(Bone.BODY, patch, -3.52, 23.9, -9.6, -0.4, 24.12, -3.6)
		_b(Bone.BODY, patch, -0.8, 23.9, -7.2, 1.0, 24.12, -4.4)
		_b(Bone.BODY, patch, 0.4, 23.9, -1.8, 3.52, 24.12, 3.2)
		_b(Bone.BODY, patch, -3.3, 14.4, -14.1, 1.6, 20.5, -13.9)
		_b(Bone.BODY, patch, -1.0, 13.0, -14.1, 3.3, 17.5, -13.9)
		# the udder
		_b(Bone.BODY, COW_PINK, -2.6, 8.9, -8.6, 2.6, 11.6, -3.8)
		for x: float in [-1.7, 0.9]:
			for z: float in [-7.7, -5.4]:
				_b(Bone.BODY, _dark(COW_PINK, 0.86), x, 7.9, z, x + 0.8, 9.0, z + 0.8)
	# tail with a tuft
	_b(Bone.TAIL, c, -0.5, 14.5, -14.9, 0.5, 22.6, -14)
	_b(Bone.TAIL, _dark(c) if bull else patch, -0.8, 11.0, -15.2, 0.8, 14.6, -13.8)
	# neck
	for i: int in 3:
		var half := (4.1 if bull else 2.9) - i * 0.4
		_b(Bone.NECK, c, -half, 14.6 + i * 1.6, 9.5 + i * 2.2, half, (24.6 if bull else 22.8) + i * 0.7, 13.6 + i * 2.2)
	_b(Bone.NECK, patch if not bull else _dark(c), -1.2, 13.4, 10.8, 1.2, 16.2, 14.2)
	if not bull:
		# a collar with a bell
		_b(Bone.NECK, Color("#6d3b22"), -2.8, 16.9, 13.4, 2.8, 24.2, 14.4)
		_b(Bone.NECK, Color("#d9a63a"), -0.95, 14.6, 13.6, 0.95, 16.9, 15.4)
		_b(Bone.NECK, Color("#a87a22"), -1.15, 14.2, 13.4, 1.15, 14.8, 15.6)
	# head
	_b(Bone.HEAD, c, -2.6, 20.4, 15.6, 2.6, 26.4, 20.4)
	_b(Bone.HEAD, c, -2.0, 20.0, 20.4, 2.0, 24.4, 23.6)
	_b(Bone.HEAD, patch if not bull else _dark(c, 0.9), -0.9, 21.4, 20.3, 0.9, 26.5, 20.55)
	_b(Bone.HEAD, patch if not bull else _dark(c, 0.9), -0.8, 24.3, 20.4, 0.8, 24.5, 23.0)
	_b(Bone.HEAD, COW_PINK if not bull else Color("#b98474"), -2.2, 19.7, 23.4, 2.2, 23.4, 25.2)
	_pair(Bone.HEAD, _dark(COW_PINK, 0.5), 0.7, 21.7, 25.2, 1.4, 22.5, 25.27)
	_b(Bone.HEAD, _dark(COW_PINK, 0.68), -1.5, 20.3, 25.2, 1.5, 20.6, 25.26)
	_pair(Bone.HEAD, EYE, 2.6, 23.4, 18.6, 2.72, 24.7, 19.8)
	_pair(Bone.HEAD, Color("#ffffff"), 2.68, 24.3, 19.3, 2.76, 24.6, 19.6)
	_pair(Bone.HEAD, _dark(c, 0.9), 2.5, 23.6, 16.2, 5.2, 25.3, 17.2)
	_pair(Bone.HEAD, COW_PINK, 2.9, 23.8, 17.2, 4.7, 24.8, 17.26)
	if bull:
		_pair(Bone.HEAD, HORN, 2.2, 25.8, 17.0, 5.0, 27.0, 18.2)
		_pair(Bone.HEAD, HORN, 4.4, 26.8, 17.2, 5.5, 28.4, 18.3)
		_pair(Bone.HEAD, _dark(HORN, 0.6), 4.7, 28.4, 17.6, 5.4, 29.4, 18.5)
		_b(Bone.HEAD, _dark(c, 0.8), -1.8, 26.2, 16.4, 1.8, 27.4, 20.7)
		# a ring in the nose
		_b(Bone.HEAD, Color("#d9a63a"), -0.7, 20.0, 25.3, 0.7, 20.3, 25.6)
		_pair(Bone.HEAD, Color("#d9a63a"), 0.5, 20.2, 25.3, 0.8, 21.3, 25.6)
	else:
		_pair(Bone.HEAD, HORN, 1.7, 26.2, 17.0, 2.9, 27.3, 18.0)
		_pair(Bone.HEAD, HORN, 2.5, 27.1, 17.2, 3.4, 28.5, 18.1)
		_b(Bone.HEAD, patch, -1.5, 26.3, 16.8, 1.5, 27.0, 20.0)
	for front: bool in [true, false]:
		var z := 8.4 if front else -10.8
		_legs(front, c, 1.6, 5.2, z - 1.7, w - 0.1, 12.6, z + (1.9 if front else 2.4))
		_legs(front, patch if not bull else c, 1.9, 1.6, z - 1.2, 4.3, 5.8, z + 1.3)
		_legs(front, HOOF, 1.8, 0, z - 1.3, 4.4, 1.7, z + 1.6)


func _calf(c: Color) -> void:
	var white := COW_WHITE
	_b(Bone.BODY, c, -2.7, 8.4, -6.4, 2.7, 14.4, 5.4)
	_b(Bone.BODY, c, -2.2, 8.9, -7.1, 2.2, 14.0, 6.2)
	_b(Bone.BODY, white, -2.0, 8.0, -4, 2.0, 8.6, 4)
	_b(Bone.BODY, white, 2.4, 10.4, -4.6, 2.8, 13.6, -1.4)
	_b(Bone.BODY, white, -2.8, 9.6, 0.4, -2.4, 13.2, 3.6)
	_b(Bone.BODY, white, -1.4, 14.2, -1.6, 1.8, 14.55, 1.2)
	_b(Bone.TAIL, c, -0.35, 9.6, -7.8, 0.35, 13.8, -7.1)
	_b(Bone.TAIL, white, -0.5, 8.2, -7.9, 0.5, 9.8, -7.0)
	_b(Bone.NECK, c, -1.7, 10.4, 4.6, 1.7, 15.6, 8.0)
	_b(Bone.HEAD, c, -1.9, 13.6, 7.6, 1.9, 17.6, 11.0)
	_b(Bone.HEAD, c, -1.4, 13.5, 11.0, 1.4, 16.2, 12.6)
	_b(Bone.HEAD, white, -0.6, 14.8, 10.9, 0.6, 17.7, 11.12)
	_b(Bone.HEAD, COW_PINK, -1.5, 13.3, 12.6, 1.5, 15.5, 13.5)
	_pair(Bone.HEAD, _dark(COW_PINK, 0.5), 0.4, 14.5, 13.5, 0.9, 15.0, 13.56)
	_pair(Bone.HEAD, EYE, 1.9, 15.2, 9.5, 2.0, 16.4, 10.5)
	_pair(Bone.HEAD, Color("#ffffff"), 1.97, 16.0, 10.0, 2.04, 16.3, 10.3)
	_pair(Bone.HEAD, _dark(c, 0.9), 1.8, 15.6, 7.9, 4.0, 17.0, 8.7)
	for front: bool in [true, false]:
		var z := 4.4 if front else -5.6
		_legs(front, c, 0.8, 4.0, z - 1.0, 2.5, 9.0, z + 1.1)
		_legs(front, white, 0.9, 1.0, z - 0.75, 2.2, 4.4, z + 0.8)
		_legs(front, HOOF, 0.85, 0, z - 0.8, 2.25, 1.1, z + 1.0)


## Coats as in cart.gdshader: brown, dark, light, grey. Then manes and lower legs.
const COATS: Array[Color] = [Color(0.5, 0.31, 0.18), Color(0.3, 0.195, 0.135), Color(0.72, 0.49, 0.29), Color(0.72, 0.71, 0.69)]
const MANES: Array[Color] = [Color("#33241c"), Color("#1d1715"), Color("#ecd9b0"), Color("#8b8b8f")]
const SHINS: Array[Color] = [Color("#e9dcc2"), Color("#1f1815"), Color("#f0e6d2"), Color("#77777b")]


## A sturdy horse with feathered feet (after stable_v01.jpg).
func _horse(coat: int) -> void:
	var c := COATS[coat]
	var mane := MANES[coat]
	var shin := SHINS[coat]
	var feathers := shin if coat != 1 else Color("#3a2d27")
	const MUZZLE: Array[Color] = [Color("#6d4a3c"), Color("#4a3a35"), Color("#c99a80"), Color("#6f6a6c")]
	_b(Bone.BODY, c, -5.2, 17.0, -13.4, 5.2, 28.4, -4.4)
	_b(Bone.BODY, c, -5.4, 16.0, -4.4, 5.4, 27.2, 5.0)
	_b(Bone.BODY, c, -5.2, 16.4, 5.0, 5.2, 28.2, 12.4)
	_b(Bone.BODY, c, -4.4, 18.0, -14.6, 4.4, 27.2, -13.4)
	_b(Bone.BODY, c, -4.2, 17.6, 12.4, 4.2, 26.6, 13.8)
	_b(Bone.BODY, _dark(c, 0.95), -3.8, 28.2, -12.2, 3.8, 29.0, -5.2)
	_b(Bone.BODY, _dark(c, 0.95), -3.4, 27.8, 6.4, 3.4, 29.0, 11.4)
	_b(Bone.BODY, _dark(c, 0.86), -4.2, 15.4, -5, 4.2, 16.2, 6)
	if coat == 3:
		for f: Array in [[1, -10, 22], [1, -6, 25], [1, -3, 21.4], [1, -8, 19], [1, 1, 24.6], [1, 3.4, 20.4], [-1, -11, 24], [-1, -7.4, 20.4], [-1, -4.6, 24.6], [-1, 0, 22], [-1, 4, 25], [-1, -1.4, 18.4], [1, 7, 24], [-1, 8, 22]]:
			var side: float = f[0]
			_b(Bone.BODY, Color("#e6e5e1"), minf(side * 5.0, side * 5.52), f[2], f[1], maxf(side * 5.0, side * 5.52), float(f[2]) + 1.3, float(f[1]) + 1.4)
	# a full tail
	_b(Bone.TAIL, mane, -1.1, 20.4, -16.4, 1.1, 27.4, -14.6)
	_b(Bone.TAIL, mane, -1.5, 11.6, -17.2, 1.5, 21.4, -14.8)
	_b(Bone.TAIL, _dark(mane, 0.9), -1.0, 8.2, -16.8, 1.0, 11.8, -15.2)
	# the neck rises in steps
	for i: int in 5:
		var half := 3.9 - i * 0.32
		_b(Bone.NECK, c, -half, 19.4 + i * 3.1, 9.4 + i * 1.5, half, 27.4 + i * 2.5, 15.4 + i * 1.1)
		_b(Bone.NECK, mane, -0.9, 26.6 + i * 2.5, 8.2 + i * 1.5, 0.9, 29.2 + i * 2.5, 11.4 + i * 1.5)
		_b(Bone.NECK, mane, half - 0.2, 22.6 + i * 2.9, 9.0 + i * 1.5, half + 0.4, 27.8 + i * 2.5, 11.4 + i * 1.5)
	# a long head
	_b(Bone.HEAD, c, -2.8, 31.0, 15.4, 2.8, 38.2, 21.6)
	_b(Bone.HEAD, c, -2.3, 30.2, 21.4, 2.3, 35.8, 26.2)
	_b(Bone.HEAD, MUZZLE[coat], -2.5, 29.4, 26.0, 2.5, 34.2, 28.6)
	if coat != 1:
		_b(Bone.HEAD, Color("#f5efe2"), -0.9, 33.6, 21.5, 0.9, 37.4, 21.85)
		_b(Bone.HEAD, Color("#f5efe2"), -1.0, 35.7, 21.6, 1.0, 36.05, 26.0)
	else:
		_b(Bone.HEAD, Color("#f5efe2"), -0.9, 35.6, 21.5, 0.9, 37.2, 21.85)
	_pair(Bone.HEAD, _dark(MUZZLE[coat], 0.5), 2.5, 32.2, 27.2, 2.58, 33.1, 28.0)
	_b(Bone.HEAD, _dark(MUZZLE[coat], 0.62), -2.0, 30.6, 28.6, 2.0, 30.9, 28.68)
	_pair(Bone.HEAD, EYE, 2.8, 34.6, 19.4, 2.94, 36.2, 20.8)
	_pair(Bone.HEAD, Color("#ffffff"), 2.88, 35.6, 20.2, 2.98, 36.0, 20.6)
	_pair(Bone.HEAD, c, 1.0, 38.0, 15.8, 2.5, 41.2, 17.0)
	_pair(Bone.HEAD, _dark(c, 0.6), 1.3, 38.4, 17.0, 2.2, 40.4, 17.1)
	_b(Bone.HEAD, mane, -1.2, 38.0, 15.0, 1.2, 39.6, 19.4)
	_b(Bone.HEAD, mane, -1.0, 36.4, 21.4, 1.0, 38.8, 22.2)
	for front: bool in [true, false]:
		var z := 10.4 if front else -10.8
		_legs(front, c, 1.6, 8.6, z - 2.0, 5.0, 18.4, z + (2.1 if front else 2.8))
		_legs(front, shin, 2.0, 3.6, z - 1.5, 4.6, 9.0, z + 1.5)
		_legs(front, feathers, 1.4, 1.6, z - 2.2, 5.2, 4.6, z + 2.1)
		_legs(front, HOOF, 1.6, 0, z - 1.9, 5.0, 1.8, z + 2.5)


func _foal(coat: int) -> void:
	var c := COATS[coat].lightened(0.08)
	var mane := MANES[coat]
	var shin := SHINS[coat]
	_b(Bone.BODY, c, -2.9, 12.2, -7.4, 2.9, 18.8, 6.4)
	_b(Bone.BODY, c, -2.4, 12.8, -8.2, 2.4, 18.2, 7.4)
	_b(Bone.BODY, _dark(c, 0.95), -2.0, 18.6, -6.8, 2.0, 19.2, -2.4)
	_b(Bone.TAIL, mane, -0.8, 13.0, -9.4, 0.8, 18.4, -8.2)
	_b(Bone.TAIL, mane, -0.6, 11.0, -9.6, 0.6, 13.2, -8.4)
	for i: int in 3:
		var half := 2.0 - i * 0.2
		_b(Bone.NECK, c, -half, 14.4 + i * 2.8, 5.0 + i * 1.3, half, 19.6 + i * 2.6, 8.6 + i * 1.0)
		_b(Bone.NECK, mane, -0.6, 19.2 + i * 2.6, 4.6 + i * 1.3, 0.6, 21.0 + i * 2.6, 6.4 + i * 1.3)
	_b(Bone.HEAD, c, -2.0, 21.2, 8.2, 2.0, 26.2, 12.4)
	_b(Bone.HEAD, c, -1.6, 20.8, 12.2, 1.6, 24.2, 15.0)
	_b(Bone.HEAD, _dark(c, 0.7), -1.7, 20.4, 14.8, 1.7, 23.2, 16.4)
	_b(Bone.HEAD, Color("#f5efe2"), -0.6, 23.4, 12.3, 0.6, 25.6, 12.6)
	_pair(Bone.HEAD, EYE, 2.0, 23.2, 10.6, 2.12, 24.6, 11.8)
	_pair(Bone.HEAD, Color("#ffffff"), 2.08, 24.1, 11.3, 2.16, 24.4, 11.6)
	_pair(Bone.HEAD, c, 0.7, 26.0, 8.4, 1.8, 28.4, 9.4)
	_b(Bone.HEAD, mane, -0.8, 26.0, 8.0, 0.8, 27.0, 11.0)
	for front: bool in [true, false]:
		var z := 5.6 if front else -6.2
		_legs(front, c, 0.8, 6.2, z - 1.1, 2.7, 13.0, z + (1.2 if front else 1.6))
		_legs(front, shin if coat != 3 else c, 1.0, 1.2, z - 0.85, 2.4, 6.6, z + 0.9)
		_legs(front, HOOF, 0.9, 0, z - 0.95, 2.5, 1.4, z + 1.2)


# --- small ones -------------------------------------------------------------------------------------------

func _hare() -> void:
	var c := Color("#a47e55")
	var pale := Color("#dcc6a4")
	_b(Bone.BODY, c, -1.6, 1.8, -3.8, 1.6, 5.4, 1)
	_b(Bone.BODY, c, -1.35, 2, 1, 1.35, 4.8, 3.6)
	_b(Bone.BODY, pale, -1, 1.5, -2.8, 1, 1.9, 3)
	_b(Bone.TAIL, WHITE_FUR, -0.7, 2.8, -4.9, 0.7, 4.4, -3.8)
	_b(Bone.HEAD, c, -1.2, 4.2, 2.8, 1.2, 6.8, 5.2)
	_b(Bone.HEAD, c, -0.8, 4.2, 5.2, 0.8, 5.8, 6.2)
	_b(Bone.HEAD, pale, -0.75, 4.1, 5.0, 0.75, 4.8, 6.3)
	_b(Bone.HEAD, Color("#c98d80"), -0.25, 5.2, 6.2, 0.25, 5.6, 6.32)
	_pair(Bone.HEAD, EYE, 1.2, 5.4, 4.1, 1.28, 6.1, 4.8)
	for i: int in 3:
		_pair(Bone.HEAD, c if i < 2 else _dark(c, 0.55), 0.25 + i * 0.12, 6.8 + i * 1.3, 3.2 - i * 0.35, 1.0 + i * 0.12, 8.1 + i * 1.3, 3.8 - i * 0.35)
	_legs(true, _dark(c, 0.95), 0.4, 0, 2.1, 1.3, 2.8, 3.1)
	_legs(true, pale, 0.4, 0, 3.1, 1.3, 0.6, 3.6)
	_legs(false, c, 0.6, 1.0, -3.8, 1.9, 4.2, -0.8)
	_legs(false, pale, 0.7, 0, -3.8, 1.7, 1.0, -0.2)


const WHITE_FUR := Color("#f2ece0")


## Wings lie along x and are folded by the shader.
func _wings(a: Color, tip: Color, y: float, z0: float, z1: float, near: float, reach: float) -> void:
	_pair(Bone.WING, a, near, y, z0, near + reach * 0.5, y + 0.5, z1)
	_pair(Bone.WING_TIP, tip, near + reach * 0.5, y, z0, near + reach, y + 0.45, z1 - 0.6)


func _bird_legs(c: Color, high: float, z := 0.0) -> void:
	_legs(false, c, 0.5, 0.3, z - 0.2, 0.95, high, z + 0.25)
	_legs(false, c, 0.3, 0, z - 0.4, 1.2, 0.35, z + 1.2)


func _pheasant(cock: bool) -> void:
	var c := Color("#8c3a22") if cock else Color("#a98560")
	var breast := Color("#c8662a") if cock else Color("#c6a47c")
	_b(Bone.BODY, c, -1.9, 3.6, -3, 1.9, 7, 2)
	_b(Bone.BODY, breast, -1.6, 3.6, 2, 1.6, 7.2, 3.3)
	_b(Bone.BODY, Color("#4a2030") if cock else _dark(c), -1.4, 3.1, -2.4, 1.4, 3.7, 2.4)
	for i: int in 6:
		_pair(Bone.BODY, (Color("#e8a23a") if cock else _dark(c, 0.7)), 1.9, 4.2 + (i % 3) * 0.9, -2.4 + i * 0.75, 1.96, 4.7 + (i % 3) * 0.9, -2.0 + i * 0.75)
	# the tail: long and thin, striped
	var n := 9 if cock else 5
	for i: int in n:
		var half := 1.1 - i * 0.09
		var y := 6 + i * (0.42 if cock else 0.05)
		_b(Bone.BODY, (Color("#c9964f") if i % 2 else Color("#7c5230")) if cock else (_dark(c, 0.95 if i % 2 else 0.75)), -half, y, -4 - i * 1.1, half, y + 0.7, -2.9 - i * 1.1)
	for i: int in 3:
		_b(Bone.NECK, (Color("#f4f0e6") if i == 0 else Color("#1f5a5a")) if cock else c, -1.05, 6.6 + i, 1.8 + i * 0.35, 1.05, 7.7 + i, 3.8 + i * 0.35)
	_b(Bone.HEAD, Color("#1d4f63") if cock else c, -1.05, 9.4, 2.4, 1.05, 11.4, 4.6)
	_pair(Bone.HEAD, Color("#cf2f2a") if cock else c.lightened(0.15), 1.05, 9.9, 3.2, 1.14, 11, 4.5)
	_pair(Bone.HEAD, EYE, 1.14, 10.3, 3.7, 1.2, 10.7, 4.1)
	_b(Bone.HEAD, Color("#e6d3a0"), -0.35, 9.9, 4.6, 0.35, 10.6, 5.6)
	_wings(Color("#b07a48") if cock else _dark(c, 0.88), _dark(c, 0.75), 6.2, -2.2, 2.0, 1.9, 7.6)
	_bird_legs(Color("#8a8f78"), 4)


func _duck(drake: bool) -> void:
	var grey := Color("#c9c6bf") if drake else Color("#a8845a")
	_b(Bone.BODY, grey, -1.9, 2.4, -3.4, 1.9, 5.4, 1.4)
	_b(Bone.BODY, Color("#7a4632") if drake else Color("#8d6a45"), -1.7, 2.6, 1.4, 1.7, 5.8, 3.2)
	_b(Bone.BODY, Color("#2f3a35") if drake else _dark(grey), -1.2, 4, -4.8, 1.2, 5.2, -3.4)
	_b(Bone.BODY, WHITE_FUR if drake else _dark(grey, 0.9), -0.8, 4.9, -5.4, 0.8, 5.6, -4.4)
	_pair(Bone.BODY, Color("#3557a8"), 1.9, 3.8, -2.2, 2.4, 4.6, -0.8)
	_b(Bone.NECK, WHITE_FUR if drake else grey, -0.9, 5.4, 1.8, 0.9, 6.2, 3.4)
	_b(Bone.NECK, Color("#1f7a45") if drake else grey, -0.95, 6.2, 1.9, 0.95, 8.4, 3.6)
	_b(Bone.HEAD, Color("#1f7a45") if drake else _dark(grey, 0.9), -1.15, 8, 1.9, 1.15, 10.2, 4.3)
	_pair(Bone.HEAD, EYE, 1.15, 9.1, 3.2, 1.22, 9.6, 3.7)
	_b(Bone.HEAD, Color("#e8b433") if drake else Color("#c98a3c"), -0.7, 8.4, 4.3, 0.7, 9, 6)
	_wings(_dark(grey, 0.86), _dark(grey, 0.6), 4.8, -2.4, 1.2, 1.9, 7.0)
	_bird_legs(Color("#e07a2c"), 2.6)


## Yellow with a brown cap, hardly bigger than a fist.
func _duckling() -> void:
	var c := Color("#f0cf52")
	_b(Bone.BODY, c, -0.95, 1.0, -1.5, 0.95, 2.6, 1.0)
	_b(Bone.BODY, Color("#8a6a3a"), -0.7, 2.6, -1.4, 0.7, 2.85, 0.7)
	_b(Bone.BODY, _dark(c, 0.9), -0.5, 2.0, -2.0, 0.5, 2.6, -1.5)
	_b(Bone.NECK, c, -0.5, 2.2, 0.5, 0.5, 3.2, 1.3)
	_b(Bone.HEAD, c, -0.75, 3.0, 0.4, 0.75, 4.3, 1.7)
	_b(Bone.HEAD, Color("#8a6a3a"), -0.6, 4.3, 0.45, 0.6, 4.5, 1.4)
	_pair(Bone.HEAD, EYE, 0.75, 3.6, 1.0, 0.8, 3.95, 1.35)
	_b(Bone.HEAD, Color("#e0913a"), -0.38, 3.2, 1.7, 0.38, 3.55, 2.4)
	_wings(_dark(c, 0.88), _dark(c, 0.8), 2.1, -0.9, 0.5, 0.95, 1.5)
	_legs(false, Color("#e07a2c"), 0.25, 0.1, -0.1, 0.5, 1.3, 0.15)


## A hen of the coop, or the rooster with his tail.
func _fowl(c: Color, dark: Color, rooster: bool) -> void:
	var red := Color("#d3322b")
	var legs := Color("#e8a63a")
	var green := Color("#1f5c50")
	var breast := green if rooster else c
	_b(Bone.BODY, c, -2.3, 3.8, -2.6, 2.3, 7.4, 2.0)
	_b(Bone.BODY, _light(c), -1.8, 7.4, -2.4, 1.8, 8.0, 1.6)
	_b(Bone.BODY, breast, -1.9, 3.6, 2.0, 1.9, 7.4, 3.1)
	_b(Bone.BODY, breast if rooster else _dark(c, 0.9), -1.7, 2.9, -2.0, 1.7, 3.8, 2.4)
	_b(Bone.BODY, dark, -1.7, 4.6, -3.5, 1.7, 7.9, -2.6)
	if rooster:
		# an arch of long feathers
		for i: int in 6:
			var a := 2.2 - i * 0.42
			var y := 7.2 + sin(a) * 4.2
			var z := -4.6 + cos(a) * 2.4 - i * 0.32
			_b(Bone.BODY, green if i % 2 else Color("#2c7a64"), -1.0 + i * 0.07, y - 1.0, z - 0.8, 1.0 - i * 0.07, y + 0.7, z + 0.8)
		_pair(Bone.BODY, Color("#173f3d"), 0.5, 6.0, -5.2, 1.4, 9.6, -3.2)
	else:
		for i: int in 3:
			_b(Bone.BODY, dark if i == 2 else c, -1.4 + i * 0.25, 6.6 + i * 1.1, -4.0 - i * 0.7, 1.4 - i * 0.25, 8.4 + i * 1.1, -2.6 - i * 0.7)
	var neck := Color("#e2963a") if rooster else c
	for i: int in 3:
		var half := 1.7 - i * 0.22
		_b(Bone.NECK, neck if i else _dark(neck, 0.93), -half, 6.4 + i * 1.1, 0.6 + i * 0.45, half, 7.8 + i * 1.1, 3.3 + i * 0.2)
	_b(Bone.HEAD, neck, -1.2, 9.2, 1.7, 1.2, 11.4, 4.0)
	_pair(Bone.HEAD, EYE, 1.2, 10.3, 2.9, 1.27, 10.9, 3.5)
	_pair(Bone.HEAD, red, 1.2, 9.4, 2.7, 1.25, 10.2, 3.7)
	_b(Bone.HEAD, Color("#efbb45"), -0.45, 9.7, 4.0, 0.45, 10.4, 5.1)
	_b(Bone.HEAD, red, -0.5, 8.5 if not rooster else 8.0, 3.6, 0.5, 9.6, 4.4)
	for i: int in 4 if rooster else 3:
		_b(Bone.HEAD, red, -0.28, 11.2, 1.7 + i * 0.7, 0.28, 12.1 + (0.7 if rooster else 0.0) + 0.35 * (i % 2), 2.35 + i * 0.7)
	if c.b > 0.6 and dark.b < 0.5:
		# speckles
		for i: int in 20:
			var z := -2.4 + (i * 7 % 10) * 0.45
			var y := 4.4 + (i * 3 % 7) * 0.45
			_pair(Bone.BODY, dark if i % 2 else _light(c), 2.3, y, z, 2.36, y + 0.35, z + 0.4)
			if i < 9:
				_pair(Bone.BODY, dark, 0.3 + (i % 3) * 0.5, 8.0, -2.3 + i * 0.42, 0.65 + (i % 3) * 0.5, 8.06, -2.0 + i * 0.42)
	_wings(green if rooster else _dark(c, 0.9) if dark.b > 0.5 else dark, dark, 6.6, -2.4, 1.8, 2.3, 5.0)
	_bird_legs(legs, 3.8)


func _chick() -> void:
	var c := Color("#f7d653")
	_b(Bone.BODY, c, -1.1, 1.0, -1.4, 1.1, 2.9, 0.9)
	_b(Bone.BODY, _light(c), -0.8, 2.9, -1.1, 0.8, 3.1, 0.6)
	_b(Bone.BODY, _dark(c, 0.92), -0.5, 1.9, -1.8, 0.5, 2.7, -1.4)
	_pair(Bone.BODY, _dark(c, 0.9), 1.1, 1.6, -0.9, 1.25, 2.4, 0.4)
	_b(Bone.HEAD, c, -0.85, 2.6, 0.1, 0.85, 4.3, 1.6)
	_pair(Bone.HEAD, EYE, 0.85, 3.4, 0.9, 0.9, 3.8, 1.25)
	_b(Bone.HEAD, Color("#ee9a3a"), -0.25, 3.0, 1.6, 0.25, 3.4, 2.2)
	_legs(false, Color("#e8953a"), 0.3, 0.0, -0.15, 0.6, 1.1, 0.15)
	_legs(false, Color("#e8953a"), 0.2, 0.0, -0.15, 0.7, 0.2, 0.6)


static func _light(c: Color) -> Color:
	return c.lightened(0.08)


func _fox() -> void:
	var c := Color("#d9692a")
	var dark := Color("#3a2620")
	_b(Bone.BODY, c, -1.9, 5.6, -5.8, 1.9, 9.6, 5)
	_b(Bone.BODY, WHITE_FUR, -1.3, 5.2, 0, 1.3, 5.7, 5)
	_b(Bone.BODY, WHITE_FUR, -1.2, 5.6, 5, 1.2, 9, 5.5)
	for i: int in 4:
		var half: float = [0.9, 1.4, 1.5, 1.0][i]
		_b(Bone.TAIL, c if i < 3 else WHITE_FUR, -half, 7.4 - i * 1.0 - half, -8 - i * 2.1, half, 7.6 - i * 1.0 + half, -5.7 - i * 2.1)
	_b(Bone.NECK, c, -1.5, 7.4, 4, 1.5, 11, 7)
	_b(Bone.HEAD, c, -1.8, 9.4, 6, 1.8, 12.4, 8.8)
	_b(Bone.HEAD, c, -0.9, 9.6, 8.8, 0.9, 11, 11)
	_b(Bone.HEAD, WHITE_FUR, -1.4, 9.1, 7.4, 1.4, 9.8, 10.6)
	_b(Bone.HEAD, EYE, -0.4, 10.4, 11, 0.4, 11.1, 11.4)
	_pair(Bone.HEAD, EYE, 1.0, 11, 8.8, 1.5, 11.6, 8.9)
	_pair(Bone.HEAD, c, 0.7, 12.4, 6.4, 1.9, 13.6, 7.2)
	_pair(Bone.HEAD, dark, 0.95, 13.6, 6.5, 1.7, 14.6, 7.1)
	for front: bool in [true, false]:
		var z := 4.0 if front else -4.8
		_legs(front, c, 0.6, 3.6, z - 1.0, 1.8, 7, z + 1.0)
		_legs(front, dark, 0.7, 0, z - 0.6, 1.6, 3.7, z + 0.6)
		_legs(front, dark, 0.7, 0, z + 0.6, 1.6, 0.6, z + 1.1)


func _squirrel() -> void:
	var c := Color("#b95a26")
	_b(Bone.BODY, c, -1.1, 0.8, -1.6, 1.1, 3.4, 1.0)
	_b(Bone.BODY, WHITE_FUR, -0.7, 1, 1.0, 0.7, 3.2, 1.25)
	for part: Array in [[1.0, 2.6, -2.7, -1.6], [2.0, 5.2, -3.6, -2.0], [4.4, 6.4, -3.2, -1.4], [5.4, 6.6, -2.0, -0.9]]:
		_b(Bone.TAIL, c, -0.75, part[0], part[2], 0.75, part[1], part[3])
	_b(Bone.HEAD, c, -0.95, 3.4, 0, 0.95, 5.1, 2.0)
	_b(Bone.HEAD, c, -0.5, 3.5, 2.0, 0.5, 4.4, 2.6)
	_pair(Bone.HEAD, EYE, 0.95, 4.2, 1.1, 1.02, 4.7, 1.6)
	_pair(Bone.HEAD, _dark(c), 0.45, 5.1, 0.3, 0.9, 6.2, 0.7)
	_legs(true, c, 0.3, 1.9, 0.8, 0.8, 2.6, 2.0)
	_legs(false, c, 0.5, 0, -1.4, 1.4, 1.7, 0.4)
	_legs(false, _dark(c), 0.5, 0, 0.4, 1.3, 0.4, 1.1)


func _hedgehog() -> void:
	var c := Color("#5d4a3a")
	_b(Bone.BODY, c, -1.8, 0.7, -2.4, 1.8, 2.7, 1.6)
	_b(Bone.BODY, _dark(c, 0.9), -1.4, 2.7, -1.9, 1.4, 3.3, 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i: int in 34:
		var x := rng.randf_range(-1.7, 1.7)
		var z := rng.randf_range(-2.4, 1.5)
		var y := 3.2 if absf(x) < 1.3 and z > -1.8 and z < 1.1 else 2.6
		_b(Bone.BODY, Color("#a99476"), x - 0.1, y, z - 0.1, x + 0.1, y + 0.45, z + 0.1)
	_b(Bone.HEAD, Color("#c4a27c"), -1.1, 0.6, 1.6, 1.1, 2.2, 2.7)
	_b(Bone.HEAD, Color("#c4a27c"), -0.5, 0.7, 2.7, 0.5, 1.4, 3.6)
	_b(Bone.HEAD, EYE, -0.25, 1.0, 3.6, 0.25, 1.4, 3.8)
	_pair(Bone.HEAD, EYE, 0.6, 1.5, 2.7, 0.9, 1.8, 2.76)
	for front: bool in [true, false]:
		var z := 1.0 if front else -1.6
		_legs(front, Color("#8a6d52"), 0.6, 0, z - 0.4, 1.4, 0.9, z + 0.6)


func _owl() -> void:
	var c := Color("#8a6238")
	var face := Color("#ecd9b4")
	_b(Bone.BODY, c, -1.9, 1.2, -1.6, 1.9, 6.6, 1.2)
	_b(Bone.BODY, face, -1.5, 1.4, 1.2, 1.5, 6.2, 1.6)
	for i: int in 7:
		_b(Bone.BODY, c, -1.2 + (i % 3) * 0.95, 1.9 + i * 0.55, 1.6, -0.9 + (i % 3) * 0.95, 2.4 + i * 0.55, 1.65)
	_b(Bone.BODY, _dark(c, 0.8), -1.1, 0, -2.2, 1.1, 2.6, -1.4)
	_b(Bone.HEAD, c, -2, 6.4, -1.5, 2, 9.8, 1.2)
	_b(Bone.HEAD, face, -1.7, 6.7, 1.2, 1.7, 9.2, 1.6)
	_pair(Bone.HEAD, EYE, 0.4, 7.7, 1.6, 1.2, 8.5, 1.7)
	_b(Bone.HEAD, Color("#c98a3c"), -0.25, 7.1, 1.6, 0.25, 7.8, 2.0)
	for i: int in 3:
		_pair(Bone.BODY, _dark(c, 0.88 - i * 0.08), 1.9, 1.6 + i * 0.3, -1.9 + i * 0.4, 2.35 - i * 0.05, 6.2 - i * 1.4, 0.9 - i * 0.5)
	_legs(false, Color("#d8bd8e"), 0.4, 0, 0, 1.2, 1.3, 1.0)
