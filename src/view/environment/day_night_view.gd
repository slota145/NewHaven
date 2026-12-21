class_name DayNightView
extends Node3D
## Light and sky from the game time: the sun rises in the east and sets in the west, warm light at dawn
## and dusk, a dim bluish moon light at night, sky colour and fog to match. Also passes the season
## (with a gradual blend at the end of each season) to the region's materials.
## Pure presentation: reads the simulation's tick, never changes it.

## Sky by hour of day (colours from docs/STYLE_GUIDE.md).
const SKY_KEYS: Array[Array] = [
	[0.0, Color("#141c33")], [4.5, Color("#1d2747")], [5.5, Color("#26345c")], [6.5, Color("#e8a070")],
	[8.0, Color("#9fd3e8")], [17.0, Color("#9fd3e8")], [18.5, Color("#e8873a")], [20.0, Color("#26345c")],
	[21.5, Color("#141c33")], [24.0, Color("#141c33")],
]
const SUN_DAY := Color("#fff4e0")
const SUN_LOW := Color("#ffb070")
const MOON := Color("#8fa8d8")

var _sim: Simulation
var _clock: SimClock
var _region: RegionView
var _light := DirectionalLight3D.new()
var _env := Environment.new()


func setup(sim: Simulation, clock: SimClock, region: RegionView) -> void:
	_sim = sim
	_clock = clock
	_region = region


func _ready() -> void:
	_light.shadow_enabled = true
	_light.directional_shadow_max_distance = 140.0
	add_child(_light)
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_density = 0.0008
	_env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var cal := _sim.calendar
	var hours := (cal.minute_of_day(_sim.tick) + _clock.alpha()) / 60.0
	var sky := sky_color(hours)
	_env.background_color = sky
	_env.fog_light_color = sky
	# sun: 6:00 rises in the east, 12:00 highest, 18:00 sets in the west
	var day_t := (hours - 6.0) / 12.0
	var elevation := sin(day_t * PI)
	var is_day := day_t > -0.04 and day_t < 1.04
	if is_day:
		var low := 1.0 - smoothstep(0.0, 0.35, elevation)
		_light.light_color = SUN_DAY.lerp(SUN_LOW, low)
		_light.light_energy = lerpf(0.35, 1.15, smoothstep(-0.05, 0.3, elevation))
		_light.rotation = Vector3(-deg_to_rad(maxf(elevation, 0.06) * 62.0), deg_to_rad(lerpf(80.0, -80.0, day_t) + 200.0), 0.0)
	else:
		_light.light_color = MOON
		_light.light_energy = 0.28
		_light.rotation = Vector3(-deg_to_rad(45.0), deg_to_rad(150.0), 0.0)
	var night := 1.0 - smoothstep(-0.08, 0.12, elevation) if is_day else 1.0
	_env.ambient_light_color = sky.lerp(Color("#9fb0d0"), 0.35)
	_env.ambient_light_energy = lerpf(0.55, 0.3, night)
	if _region:
		var season := float(cal.season(_sim.tick))
		_region.set_season(season + smoothstep(0.75, 1.0, cal.season_progress(_sim.tick)))


static func sky_color(hours: float) -> Color:
	for i: int in range(1, SKY_KEYS.size()):
		var b: Array = SKY_KEYS[i]
		if hours <= b[0]:
			var a: Array = SKY_KEYS[i - 1]
			return (a[1] as Color).lerp(b[1], inverse_lerp(a[0], b[0], hours))
	return SKY_KEYS[-1][1]
