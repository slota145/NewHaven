class_name SeaStorm
extends Node3D
## A storm over a battle: rain around the eye of the player, and lightning far out, with its thunder a little later. The sky and
## the light are DayNightView's (`flash`).

const SELDOM := Vector2(5.0, 12.0)
const LASTS := 0.42
const FAR := Vector2(190.0, 430.0)
const SOUND := 230.0

signal thunder(at: Vector3, strength: float)

var on := false
## How bright the sky is now because of it, 0..1.
var flash := 0.0
var _rain := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _bolt := MeshInstance3D.new()
var _next := 4.0
var _since := 99.0
var _rolls := -1.0
var _at := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	_look.shader = RainView.SHADER
	_rain.mesh = RainView._streaks()
	_rain.material_override = _look
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(9000, 400, 9000))
	_look.set_shader_parameter("strength", 1.0)
	_look.set_shader_parameter("gale", 0.8)
	_look.set_shader_parameter("box", Vector3(46, 26, 46))
	_look.set_shader_parameter("size", 1.1)
	_look.set_shader_parameter("dry", Vector4.ZERO)
	add_child(_rain)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.disable_fog = true
	light.albedo_color = Color("#eef2ff")
	_bolt.material_override = light
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	_rain.hide()
	_bolt.hide()


func begin(yes: bool) -> void:
	on = yes
	_rain.visible = yes
	_bolt.hide()
	flash = 0.0
	_since = 99.0
	_rolls = -1.0
	_next = 4.0


## Down in crooked steps, and a smaller one that changed its mind.
static func bolt(rng: RandomNumberGenerator, high: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var p := Vector3(0, high, 0)
	while p.y > 0.0:
		var q := p + Vector3(rng.randf_range(-11, 11), -rng.randf_range(11, 21), rng.randf_range(-11, 11))
		m.beam(p, q, 1.5, Color.WHITE)
		if rng.randf() < 0.32:
			m.beam(q, q + Vector3(rng.randf_range(-20, 20), -rng.randf_range(8, 18), rng.randf_range(-8, 8)), 0.8, Color.WHITE)
		p = q
	return m.build()


## eye: where one looks from; the next flash comes at the edge of the picture, never on a ship.
func step(delta: float, eye: Camera3D) -> void:
	if not on or eye == null:
		return
	var ahead := -eye.global_basis.z
	_look.set_shader_parameter("centre", eye.global_position + Vector3(ahead.x, 0, ahead.z) * 15.0 + Vector3(0, 2, 0))
	_since += delta
	_next -= delta
	if _next <= 0.0:
		strike(eye)
	# one glow that fades, no flicker
	flash = clampf(1.0 - _since / LASTS, 0.0, 1.0)
	flash *= flash
	_bolt.visible = _since < LASTS * 0.6
	if _rolls >= 0.0:
		_rolls -= delta
		if _rolls < 0.0:
			thunder.emit(_at, 1.0)


func strike(eye: Camera3D) -> void:
	_next = _rng.randf_range(SELDOM.x, SELDOM.y)
	_since = 0.0
	var a := atan2(-eye.global_basis.z.x, -eye.global_basis.z.z) + _rng.randf_range(-0.75, 0.75)
	var far := _rng.randf_range(FAR.x, FAR.y)
	_at = Vector3(eye.global_position.x + sin(a) * far, 0, eye.global_position.z + cos(a) * far)
	_bolt.mesh = bolt(_rng, 130.0)
	_bolt.position = _at
	_rolls = far / SOUND
	# the ear hears it from that side, not from so far
	_at = eye.global_position + Vector3(sin(a), 0, cos(a)) * 30.0
