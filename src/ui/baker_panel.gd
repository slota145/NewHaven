class_name BakerPanel
extends CraftPanel
## The governor at the baker's table: what shall it be, how smooth the dough is and how much it sticks, how big it got, the golden
## lines, what is strewn, how brown each side is, and at the end what they have made.

var work: Baking
## The stage that is drawn (-1 = none), and the golden lines on the screen that are still to do.
var stage := -1
var goals: Array[PackedVector2Array] = []


func _init() -> void:
	super()
	question = "Co dziś upieczesz?"
	pictures = ["baked_loaf", "baked_braid", "baked_pretzel", "baked_own"]
	titles = BakedLoaf.TITLES
	about = ["Okrągły, z kratką od noża. Dobry na początek.", "Trzy wałki splecione w warkocz.", "Jeden wałek i dwa skrzyżowania.", "Narysuj ciastem, co chcesz. Nawet kotwicę!"]
	grades = ["Zwykła robota", "Ładna robota", "MISTRZOWSKA ROBOTA"]
	marks = ["Ciasto", "Kształt", "Skórka"]
	never = "Jeszcze nie było"


func _ready() -> void:
	super()
	var row := tools()
	for i: int in LoafView.BITS.size():
		row.add_child(_tool(func() -> void: work.what = i, func(b: Button) -> void: _bits(b, i)))


func _bits(b: Button, i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + i
	b.draw_circle(b.size * 0.5, 22.0, Color("#4a2c1a"))
	b.draw_circle(b.size * 0.5, 19.5, Color("#c98745"))
	for k: int in 16:
		var at := b.size * 0.5 + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 16.0
		b.draw_rect(Rect2(at - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), LoafView.BITS[i])
	if work.what == i:
		_chosen(b)


func ask(flour: int, best: Dictionary[int, int]) -> void:
	choose("Mąka w składzie i piekarni: %d. Jedna mąka to jeden wypiek, mistrzowski liczy się za dwa." % flour if flour > 0 \
			else "Nie ma mąki, więc pieczesz dla wprawy z resztek. Najładniejszy i tak trafi na stragan.", best)


func close() -> void:
	super()
	stage = -1


func _process(delta: float) -> void:
	super(delta)
	show_tools(visible and stage == Baking.Stage.TOP)


func _draw() -> void:
	super()
	match stage:
		Baking.Stage.KNEAD:
			_column(gauge(), work.smooth, Color("#f0d9a0") if work.smooth < Baking.SMOOTH else Color("#9fd36a"), "Gładkość")
			var g := gauge()
			g.position.x += 84
			var bad := work.sticks >= Baking.STICKY
			_column(g, work.sticks, Color("#e0563a") if bad and fposmod(_time, 0.6) < 0.3 else Color("#c98a5a"), "Klei się")
		Baking.Stage.RISE:
			var g := gauge()
			_column(g, (work.size - 1.0) / (Baking.MOST - 1.0), Color("#f0d9a0"), "Rośnie")
			_frame_at(g, (Baking.RIGHT.x - 1.0) / (Baking.MOST - 1.0), (Baking.RIGHT.y - 1.0) / (Baking.MOST - 1.0), work.size >= Baking.RIGHT.x and work.size <= Baking.RIGHT.y)
		Baking.Stage.SHAPE:
			for line: PackedVector2Array in goals:
				for i: int in range(0, line.size() - 1, 2):
					draw_line(line[i], line[i + 1], DARK, 8.0, true)
					draw_line(line[i], line[i + 1], Color("#ffd257"), 4.0, true)
				if not line.is_empty():
					draw_arc(line[0], 13.0 + 3.0 * sin(_time * 5.0), 0.0, TAU, 24, DARK, 8.0, true)
					draw_arc(line[0], 13.0 + 3.0 * sin(_time * 5.0), 0.0, TAU, 24, Color("#ffd257"), 4.0, true)
		Baking.Stage.OVEN:
			for side: int in 2:
				var g := gauge()
				g.position.x += side * 84
				# by the place, not by the side: when it is turned the arrows change places
				_crust(g, work.loaf.brown[1 - side if work.swapped else side], ["Brzeg", "Ogień"][side])


func _frame_at(g: Rect2, low: float, high: float, right: bool) -> void:
	draw_rect(Rect2(g.position.x - 5, g.end.y - high * g.size.y, g.size.x + 10, (high - low) * g.size.y), Color("#ffe27a") if right else Color("#e9b44c"), false, 5.0 if right else 3.0)


## From raw to coal, with an arrow.
func _crust(g: Rect2, brown: float, word: String) -> void:
	draw_rect(g.grow(7.0), DARK)
	const STEPS := 30
	var ramp: Array[Color] = [Color("#f2dcae"), Color("#e0a050"), Color("#a65b26"), Color("#3a221a"), Color("#171313")]
	for i: int in STEPS:
		var f := (i + 0.5) / STEPS * 4.0
		draw_rect(Rect2(g.position.x, g.end.y - (i + 1) * g.size.y / STEPS, g.size.x, g.size.y / STEPS + 1.0), ramp[floori(f)].lerp(ramp[mini(floori(f) + 1, 4)], f - floorf(f)))
	_frame_at(g, Baking.GOLDEN.x * 0.5, Baking.GOLDEN.y * 0.5, brown >= Baking.GOLDEN.x and brown <= Baking.GOLDEN.y)
	var y := g.end.y - clampf(brown * 0.5, 0.0, 1.0) * g.size.y
	draw_colored_polygon(PackedVector2Array([Vector2(g.end.x + 1, y), Vector2(g.end.x + 23, y - 13), Vector2(g.end.x + 23, y + 13)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(g.end.x + 5, y), Vector2(g.end.x + 21, y - 9), Vector2(g.end.x + 21, y + 9)]), Color("#f6e8c8"))
	var font := get_theme_default_font()
	var at := Vector2(g.position.x - 20, g.end.y + 30)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, 7, DARK)
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, Color("#f6e8c8"))
