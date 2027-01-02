class_name SmithPanel
extends CraftPanel
## The governor at the forge: what shall it be, how hot the iron is, where it still needs blows, how high the hammer is lifted,
## and at the end what they have made.

const LOW := 300.0

## What is drawn: the heat (below 0 = no gauge), the heat to wait for, [place, share] of every piece of the iron that is to be
## hit, where the next blow falls (INF = nowhere) and how far the hammer is up.
var heat := -1.0
var wanted := Vector2.ZERO
var spots: Array[Array] = []
var aim := Vector2.INF
var lift := 0.0


func _init() -> void:
	super()
	question = "Co dziś wykujesz?"
	pictures = ["forged_hook", "forged_shoe", "forged_axe", "forged_sword"]
	titles = ForgedPiece.TITLES
	about = ["Dobry na początek: szpic, zagięcie i ucho.", "Gorące żelazo zawinięte w łuk, sześć dziur.", "Szerokie ostrze i oko na trzonek.", "Długa robota dla cierpliwych. Warto!"]
	grades = ["Zwykła robota", "Ładna robota", "MISTRZOWSKA ROBOTA"]
	marks = ["Kształt", "Ogień", "Hart", "Połysk"]
	never = "Jeszcze nie wykuto"


## iron: bars there are; best: kind -> marks.
func ask(iron: int, best: Dictionary[int, int]) -> void:
	_nothing()
	choose("Żelazo w składzie i kuźni: %d. Jedna sztaba to jedna rzecz, mistrzowska liczy się za dwie." % iron if iron > 0 \
			else "Nie ma żelaza, więc kujesz ze złomu, dla wprawy. Najlepsze prace i tak zawisną na ścianie.", best)


func tell(title: String, all: int, each: Array[int], words: String) -> void:
	_nothing()
	super(title, all, each, words)


func _nothing() -> void:
	heat = -1.0
	spots = []
	aim = Vector2.INF


func _draw() -> void:
	if heat >= 0.0:
		draw_heat(heat, wanted, LOW, Smithing.HOTTEST)
	for one: Array in spots:
		var p: Vector2 = one[0]
		var s: float = one[1]
		if s >= 1.0:
			draw_circle(p, 4.5, DARK)
			draw_circle(p, 3.0, Color("#9fd36a"))
			continue
		var r := 9.0 + 1.5 * sin(_time * 5.0)
		draw_circle(p, r + 2.0, DARK)
		draw_arc(p, r - 1.0, 0.0, TAU, 20, Color("#f6e8c8", 0.55), 2.0, true)
		draw_arc(p, r - 1.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(s, 0.02), 20, Color("#ffd257"), 4.0, true)
	if aim != Vector2.INF:
		var r := lerpf(46.0, 20.0, lift)
		draw_arc(aim, r, 0.0, TAU, 36, DARK, 8.0, true)
		draw_arc(aim, r, 0.0, TAU, 36, Color("#ffd257") if lift >= 1.0 else Color("#f6e8c8"), 4.0, true)
