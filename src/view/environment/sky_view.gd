class_name SkyView
extends Control
## Stand-in for the 3D world until M2: the sky colour follows the time of day and the ground colour follows
## the season (colours from docs/STYLE_GUIDE.md). Reads the simulation, never changes it.
## Later the same time values drive the DirectionalLight3D, the WorldEnvironment and the season shader.

## Sky by hour of day.
const SKY_KEYS: Array[Array] = [
	[0.0, Color("#141c33")], [4.5, Color("#1d2747")], [5.5, Color("#26345c")], [6.5, Color("#e8a070")],
	[8.0, Color("#9fd3e8")], [17.0, Color("#9fd3e8")], [18.5, Color("#e8873a")], [20.0, Color("#26345c")],
	[21.5, Color("#141c33")], [24.0, Color("#141c33")],
]
## Ground by season: spring, summer, autumn, winter.
const GROUND: Array[Color] = [Color("#7ea83a"), Color("#5c7f2c"), Color("#c99636"), Color("#f0f2f0")]

var _sim: Simulation
var _clock: SimClock
var _sky: ColorRect
var _ground: ColorRect


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky = ColorRect.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	_ground = ColorRect.new()
	_ground.anchor_top = 0.68
	_ground.anchor_right = 1.0
	_ground.anchor_bottom = 1.0
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ground)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var cal := _sim.calendar
	# fractional tick for smooth colours between ticks
	var hours := (cal.minute_of_day(_sim.tick) + _clock.alpha()) / 60.0
	var sky := sky_color(hours)
	_sky.color = sky
	var season := cal.season(_sim.tick)
	var t := smoothstep(0.75, 1.0, cal.season_progress(_sim.tick))  # blend into the next season at the end
	var ground := GROUND[season].lerp(GROUND[(season + 1) % GROUND.size()], t)
	_ground.color = ground * sky.lerp(Color.WHITE, 0.6)  # darker at night


static func sky_color(hours: float) -> Color:
	for i: int in range(1, SKY_KEYS.size()):
		var b: Array = SKY_KEYS[i]
		if hours <= b[0]:
			var a: Array = SKY_KEYS[i - 1]
			return (a[1] as Color).lerp(b[1], inverse_lerp(a[0], b[0], hours))
	return SKY_KEYS[-1][1]
