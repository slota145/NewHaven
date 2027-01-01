class_name Swimmers
extends MultiMeshInstance3D
## Ravens who have left their ship a little early: a big arc over the rail, a splash, and then they float there, quite unhurt
## and very offended, until their friends have time for them. They stay in the picture as long as the battle does.

const MOST := 30
const FLIES := 1.35
## They come up again after so long, paddle about, and then cross their arms (s).
const UNDER := 0.55
const PADDLES := 4.2
const SEEN := 210.0
const LEAPS := 338.0
const AFLOAT := 340.0
const DEEP := 1.02


class Swimmer:
	extends RefCounted
	var from := Vector3.ZERO
	var to := Vector2.ZERO
	var yaw := 0.0
	var since := 0.0
	var wet := false
	var number := 0


var all: Array[Swimmer] = []
## Where somebody has just come down.
var splashes: Array[Vector3] = []


func setup(look: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = PersonMeshes.whole(PersonMeshes.CORSAIR, false, true)
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = look
	custom_aabb = AABB(Vector3(-4000, -20, -4000), Vector3(8000, 80, 8000))


## late: after so many seconds.
func jump(from: Vector3, to: Vector2, late: float) -> void:
	if all.size() >= MOST:
		return
	var s := Swimmer.new()
	s.from = from
	s.to = to
	s.yaw = atan2(to.x - from.x, to.y - from.z)
	s.since = -late
	s.number = all.size()
	all.append(s)


func clear() -> void:
	all.clear()
	splashes.clear()
	if multimesh:
		multimesh.visible_instance_count = 0


## middle: where the player is; somebody close to a hull is washed aside (`push`: place -> way out of it).
func step(delta: float, level: float, middle: Vector2, push: Callable) -> void:
	splashes.clear()
	for i: int in all.size():
		var s := all[i]
		s.since += delta
		var look := Color(3 if i % 2 else 0, 1 + 16 * (i % 3), i % 5, 0)
		var at := Vector3(s.to.x, 0, s.to.y)
		var t := maxf(s.since, 0.0)
		if t < FLIES:
			var u := t / FLIES
			at = s.from.lerp(Vector3(s.to.x, level - 0.4, s.to.y), u) + Vector3(0, 9.5 * u * (1.0 - u), 0)
			look.a = BatteryView.HAT if s.since < 0.0 else LEAPS + fposmod(t / 0.55, 1.0) * 0.999
		else:
			if not s.wet:
				s.wet = true
				splashes.append(Vector3(s.to.x, level + Waves.height(s.to.x, s.to.y), s.to.y))
			var away: Vector2 = push.call(s.to)
			s.to += away * minf(delta * 3.0, 1.0)
			var swum := t - FLIES
			at.y = level + Waves.height(s.to.x, s.to.y) - DEEP - 1.3 * (1.0 - smoothstep(0.0, UNDER, swum)) + 0.05 * sin(t * 2.2 + i)
			if swum < PADDLES:
				look.a = AFLOAT + fposmod(t / 0.8 + i * 0.3, 1.0) * 0.999
			else:
				# now and then a fist, else the arms stay crossed
				var mood := fposmod(t + i * 2.7, 11.0)
				look.a = 17.0 + fposmod(t / 0.5, 1.0) * 0.999 if mood < 1.8 else Idling.CROSSED + 0.3 + 0.2 * sin(t * 0.4)
				var back := middle - s.to
				s.yaw = lerp_angle(s.yaw, atan2(back.x, back.y) + 0.5 * sin(t * 0.3 + i), 1.0 - exp(-delta * 1.2))
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, s.yaw), at) if s.to.distance_to(middle) < SEEN else Transform3D(Basis.from_scale(Vector3.ZERO), at))
		multimesh.set_instance_custom_data(i, look)
	multimesh.visible_instance_count = all.size()
