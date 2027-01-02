class_name PotterPanel
extends CraftPanel
## The governor at the potter's wheel: what shall it be, the shape to reach, how wet the clay is, paints and stamps, the heat of
## the kiln, and at the end what they have made.

signal washed

const PAINT_SIZE := 58.0

var work: Throwing
## The stage that is drawn (-1 = none), and the lines of the goal on the screen.
var stage := -1
var goal_left := PackedVector2Array()
var goal_right := PackedVector2Array()
var _bar := PanelContainer.new()
var _tools: Array[Button] = []


func _init() -> void:
	super()
	question = "Co dziś ulepisz?"
	pictures = ["thrown_bowl", "thrown_jug", "thrown_vase", "thrown_own"]
	titles = ThrownPot.TITLES
	about = ["Niska i szeroka, dobra na początek.", "Brzuch, szyjka i ucho. Klasyka!", "Smukły jak wieża. Lubi spokojne ręce.", "Bez wzoru. Co sobie wymyślisz."]
	grades = ["Zwykła robota", "Ładna robota", "MISTRZOWSKA ROBOTA"]
	marks = ["Kształt", "Ręka", "Wypał"]
	never = "Jeszcze nie było"


func _ready() -> void:
	super()
	_bar.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(16, 10)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_bar.add_child(row)
	for i: int in range(1, ThrownPot.PAINTS.size()):
		row.add_child(_tool(func() -> void: work.colour = i, func(b: Button) -> void: _blot(b, i)))
	row.add_child(VSeparator.new())
	for i: int in 3:
		row.add_child(_tool(func() -> void: work.tool = i as Throwing.Tool, func(b: Button) -> void: _stamp(b, i)))
	row.add_child(VSeparator.new())
	row.add_child(_tool(func() -> void: work.spins = not work.spins, _turns))
	row.add_child(_tool(func() -> void: washed.emit(), _sponge))
	add_child(_bar)
	_bar.hide()


func _tool(does: Callable, draws: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2.ONE * PAINT_SIZE
	b.focus_mode = Control.FOCUS_NONE
	TowerPicker.mark(b, false)
	b.pressed.connect(func() -> void:
		UiSound.tap()
		does.call())
	b.draw.connect(draws.bind(b))
	_tools.append(b)
	return b


func _chosen(b: Button) -> void:
	b.draw_rect(Rect2(Vector2(3, 3), b.size - Vector2(6, 6)), Color("#c98a1e"), false, 4.0)


func _blot(b: Button, i: int) -> void:
	b.draw_circle(b.size * 0.5, 19.0, Color("#4a2c1a"))
	b.draw_circle(b.size * 0.5, 16.0, ThrownPot.PAINTS[i])
	if work.colour == i:
		_chosen(b)


func _stamp(b: Button, i: int) -> void:
	var c := ThrownPot.PAINTS[work.colour]
	if i == Throwing.Tool.BRUSH:
		var way := Vector2(1, -1).normalized()
		var at := b.size * 0.5
		b.draw_line(at - way * 17, at - way * 6, Color("#4a2c1a"), 13.0)
		b.draw_line(at - way * 16, at - way * 6, c, 8.0)
		b.draw_line(at - way * 5, at + way * 20, Color("#4a2c1a"), 9.0)
		b.draw_line(at - way * 4, at + way * 18, Color("#c79a5b"), 5.0)
	else:
		var what := ThrownPot.GULL if i == Throwing.Tool.GULL else ThrownPot.SHIP
		var s := 4.4
		var from := (b.size - Vector2(what[0].length(), what.size()) * s) * 0.5
		for pass_: int in 2:
			for y: int in what.size():
				for x: int in what[y].length():
					if what[y][x] == "#":
						var r := Rect2(from + Vector2(x, y) * s, Vector2(s, s))
						b.draw_rect(r.grow(2.0) if pass_ == 0 else r.grow(0.2), Color("#4a2c1a") if pass_ == 0 else c)
	if work.tool == i:
		_chosen(b)


func _turns(b: Button) -> void:
	var at := b.size * 0.5
	const INK := Color("#4a2c1a")
	if work.spins:
		b.draw_rect(Rect2(at - Vector2(13, 14), Vector2(9, 28)), INK)
		b.draw_rect(Rect2(at + Vector2(4, -14), Vector2(9, 28)), INK)
	else:
		b.draw_arc(at, 15.0, -0.3, 4.6, 24, INK, 5.0, true)
		b.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -24), at + Vector2(-2, -6), at + Vector2(12, -15)]), INK)


func _sponge(b: Button) -> void:
	var t := UiTheme.symbol("rain")
	b.draw_texture_rect(t, Rect2(b.size * 0.5 - Vector2(19, 19), Vector2(38, 38)), false)


func ask(clay: int, best: Dictionary[int, int]) -> void:
	choose("Glina w składzie i garncarni: %d. Jedna bryła to jedno naczynie, mistrzowskie liczy się za dwa." % clay if clay > 0 \
			else "Nie ma gliny, więc lepisz dla wprawy z resztek. Najładniejsze i tak stanie na ławie.", best)


func close() -> void:
	super()
	stage = -1
	_bar.hide()


## The finger is on the paints, not on the pot.
func covers(at: Vector2) -> bool:
	return _bar.visible and _bar.get_rect().grow(8.0).has_point(at)


func _process(delta: float) -> void:
	super(delta)
	var paints := visible and stage == Throwing.Stage.PAINT
	if _bar.visible != paints:
		_bar.visible = paints
		_arrange()
	if paints:
		for b: Button in _tools:
			b.queue_redraw()


func _arrange() -> void:
	super()
	_bar.reset_size()
	# beside the round buttons on the right
	_bar.position = Vector2(minf((size.x - _bar.size.x) * 0.5, size.x - 330.0 - _bar.size.x), size.y - _bar.size.y - 18.0)


func _draw() -> void:
	super()
	if stage == Throwing.Stage.THROW:
		for line: PackedVector2Array in [goal_left, goal_right]:
			for i: int in range(0, line.size() - 1, 2):
				draw_line(line[i], line[i + 1], DARK, 8.0, true)
				draw_line(line[i], line[i + 1], Color("#ffd257"), 4.0, true)
		_water()
		# the other circle: where the finger works
	elif stage == Throwing.Stage.CENTRE:
		var g := gauge()
		_column(g, 1.0 - work.askew, Color("#9fd36a"), "Środek")
	elif stage == Throwing.Stage.KILN:
		draw_heat(work.heat, Throwing.RIGHT, 200.0, Throwing.HOT)


func _water() -> void:
	var low := work.wet < Throwing.DRY + 0.1
	_column(gauge(), work.wet, Color("#e0563a") if low and fposmod(_time, 0.6) < 0.3 else Color("#5aa7d6"), "Woda")


func _column(g: Rect2, full: float, c: Color, word: String) -> void:
	draw_rect(g.grow(7.0), DARK)
	draw_rect(Rect2(g.position.x, g.end.y - g.size.y * full, g.size.x, g.size.y * full), c)
	var font := get_theme_default_font()
	var at := Vector2(g.position.x - 20, g.end.y + 30)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, 7, DARK)
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, Color("#f6e8c8"))
