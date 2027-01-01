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
## Under rain clouds.
const GREY := Color("#8d9ba8")
## In a storm.
const STORM := Color("#55656f")
const MOON := Color("#8fa8d8")
## The light turns in steps of this many degrees, not every frame: a shadow map redrawn from a light that
## moves a little each frame makes the shadow edges crawl and shimmer.
const SUN_STEP_DEG := 0.2

## The camera, to fit the shadow distance to the zoom (optional).
var rig: CameraRig

## Out on the open sea the time of the settlement does not count, but that of the battle (SeaSky.Kind): the hour of the sky, the
## hour of the sun, clouds, storm, thickness of the fog.
const OUT_THERE: Array[Array] = [[9.6, 9.6, 0.12, 0.0, 0.0], [6.66, 17.3, 0.14, 0.0, 0.001], [8.4, 9.0, 0.72, 0.0, 0.0165], [13.0, 13.0, 0.9, 0.72, 0.0034]]
var high_noon := false
var sea_sky := SeaSky.Kind.DAY
## Lightning, 0..1.
var flash := 0.0

var _sky := SkyView.new()
var _sim: Simulation
var _clock: SimClock
var _region: RegionView
var _light := DirectionalLight3D.new()
var _env := Environment.new()
var _clouds := 0.0


func setup(sim: Simulation, clock: SimClock, region: RegionView) -> void:
	_sim = sim
	_clock = clock
	_region = region


func _ready() -> void:
	# sharper, softer-edged shadows (set from code, not in project.godot)
	var mobile := OS.has_feature("mobile")
	RenderingServer.directional_shadow_atlas_set_size(2048 if mobile else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if mobile else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	_light.shadow_enabled = true
	_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_light.directional_shadow_split_1 = 0.25
	_light.directional_shadow_blend_splits = true
	_light.directional_shadow_max_distance = 140.0
	_light.shadow_blur = 1.2
	# a too small bias lets the ground shadow itself in stripes ("shadow acne"), worst with a low sun
	# and on phones (smaller atlas, less precise depth), so they get a larger one
	_light.shadow_bias = 0.15 if mobile else 0.1
	_light.shadow_normal_bias = 2.0 if mobile else 1.5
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
	add_child(_sky)


## The clouds come and go gently, also when the game runs fast.
func _follow(wanted: float, delta: float) -> float:
	_clouds = move_toward(_clouds, wanted, delta / 2.0 if _sim.weather.forced < 0.0 else 1.0)
	return _clouds


func _process(delta: float) -> void:
	if _sim == null:
		return
	var cal := _sim.calendar
	var hours := (cal.minute_of_day(_sim.tick) + _clock.alpha()) / 60.0
	var clouds := _follow(_sim.weather.clouds_at(_sim.tick + _clock.alpha()), delta)
	var gale := RainView.gale
	var sky_hours := hours
	var haze := 0.0
	if high_noon:
		var out: Array = OUT_THERE[sea_sky]
		sky_hours = out[0]
		hours = out[1]
		clouds = out[2]
		gale = out[3]
		haze = out[4]
	var clear := sky_color(sky_hours)
	var sky := clear.lerp(GREY.lerp(STORM, gale) * maxf(clear.get_luminance() * 1.35, 0.05), clouds * lerpf(0.85, 0.96, gale))
	if high_noon and flash > 0.0:
		sky = sky.lerp(Color("#c9d3f2"), 0.5 * flash)
	if high_noon and sea_sky == SeaSky.Kind.STORM:
		sky = sky.lerp(Color("#5b6a72"), 0.5)
	elif high_noon and sea_sky == SeaSky.Kind.FOG:
		sky = Color("#aab4b8")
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
		_light.rotation = Vector3(-deg_to_rad(snappedf(maxf(elevation, 0.06) * 62.0, SUN_STEP_DEG)),
			deg_to_rad(snappedf(lerpf(80.0, -80.0, day_t) + 200.0, SUN_STEP_DEG)), 0.0)
	else:
		_light.light_color = MOON
		_light.light_energy = 0.28
		_light.rotation = Vector3(-deg_to_rad(45.0), deg_to_rad(150.0), 0.0)
	# grey light without hard shadows, and a little mist
	_light.light_color = _light.light_color.lerp(Color("#c9d6e2"), clouds * 0.8)
	_light.light_energy *= 1.0 - (0.5 + 0.14 * gale) * clouds
	_light.shadow_opacity = 1.0 - 0.6 * clouds
	_env.fog_density = lerpf(0.0008, 0.0013, clouds)
	if haze > 0.0:
		_env.fog_density = haze
	elif rig:
		# high over a big region the land would sink in the haze
		_env.fog_density *= minf(pow(CameraRig.MAX_DISTANCE / maxf(rig.distance, 1.0), 1.5), 1.0)
	if rig:
		# shadows only as far as needed: more detail when zoomed in (in steps, so zooming does not shimmer)
		_light.directional_shadow_max_distance = clampf(snappedf(rig.distance * 2.2 + 30.0, 20.0), 60.0, maxf(380.0, rig.distance * 1.6))
	var night := 1.0 - smoothstep(-0.08, 0.12, elevation) if is_day else 1.0
	if rig:
		_sky.show_from(rig.camera, rig.walk_part(), sky, night, clouds, _light.global_basis.z, Time.get_ticks_msec() / 1000.0)
		_sky.over((sea_sky as int) as SkyView.Over if high_noon else SkyView.Over.NOTHING, flash)
	_env.ambient_light_color = sky.lerp(Color("#9fb0d0"), 0.35)
	_env.ambient_light_energy = lerpf(0.55, 0.3, night) * (1.0 + 0.35 * clouds - 0.05 * gale)
	if high_noon and flash > 0.0:
		_light.light_energy += 0.9 * flash
		_env.ambient_light_energy += 0.35 * flash
	if _region:
		_region.set_sky(sky)
		var season := float(cal.season(_sim.tick))
		_region.set_season(season + smoothstep(0.75, 1.0, cal.season_progress(_sim.tick)))


static func sky_color(hours: float) -> Color:
	for i: int in range(1, SKY_KEYS.size()):
		var b: Array = SKY_KEYS[i]
		if hours <= b[0]:
			var a: Array = SKY_KEYS[i - 1]
			return (a[1] as Color).lerp(b[1], inverse_lerp(a[0], b[0], hours))
	return SKY_KEYS[-1][1]
