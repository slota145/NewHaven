class_name Baking
extends RefCounted
## The governor at the baker's table: dough that wants to be pushed from all sides and sticks without flour, a while of rising,
## a rope that lies down where the finger goes (or a knife that cuts), something strewn on it, and an oven that is hotter on one
## side. Nothing is lost: even coal can be eaten by somebody. In real seconds and metres.

signal told(words: String)
signal floured
## A push is done, and whether it was a good one.
signal pushed(good: bool)
signal laid(stays: bool)
signal turned_round
## On to the next kind of work.
signal turned
signal done

enum Stage { KNEAD, RISE, SHAPE, TOP, OVEN, SHOWN }

const FAR := 0.11
## What a push brings, what it takes of it from the same side as the one before, and how the dough starts to stick.
const PUSH := 0.1
const SAME := 0.3
const STICKS := 0.17
const STICKY := 0.7
## From here on one may go on.
const SMOOTH := 0.6
## How fast it rises; so big it is right, and so big it can get.
const RISES := 0.16
const RIGHT := Vector2(1.75, 2.05)
const MOST := 2.5
## Browning in a second on the side of the fire and on the other one; so brown it is right.
const NEAR := 0.1
const AWAY := 0.045
const GOLDEN := Vector2(0.85, 1.18)
const SLIDES := 0.9
const TURNS := 0.9
const SHARES: Array[float] = [0.3, 0.4, 0.3]

var loaf: BakedLoaf
var stage := Stage.KNEAD
## 0 = lumps, 1 = like silk; how much it sticks; too much flour makes it dry.
var smooth := 0.0
var sticks := 0.0
var dry := 0.0
## The dough under the hands: how far it is pushed away from its middle.
var pull := Vector2.ZERO
var held := false
var at := Vector2.ZERO
var _from := Vector2.ZERO
var _way := Vector2.ZERO
var _counted := false
var pushes := 0
var size := 1.0
var _rose := 0.0
## What is strewn.
var what := 0
var _bit := 0.0
## The time in the oven, whether the left side is at the fire (else the right one), and how far it is turned (0..1).
var baked := 0.0
var swapped := false
var spin := 1.0
var rng := RandomNumberGenerator.new()
var _warned := false


func start(kind: int) -> void:
	loaf = BakedLoaf.new(kind)
	stage = Stage.KNEAD
	smooth = 0.0
	sticks = 0.25
	dry = 0.0
	pull = Vector2.ZERO
	held = false
	_way = Vector2.ZERO
	pushes = 0
	size = 1.0
	_rose = 0.0
	what = 0
	baked = 0.0
	swapped = false
	spin = 1.0
	_warned = false


# --- hands ------------------------------------------------------------------------------------------------------

func hold(place: Vector2) -> void:
	var first := not held
	held = true
	if first:
		_from = place
		_counted = false
	at = place
	match stage:
		Stage.KNEAD:
			pull = (place - _from).limit_length(FAR)
			if pull.length() >= FAR * 0.9 and not _counted:
				_counted = true
				_push(pull.normalized())
		Stage.SHAPE:
			if first:
				if loaf.strokes.size() >= (BakedLoaf.MOST if loaf.kind == BakedLoaf.OWN else BakedLoaf.goals(loaf.kind).size()) or loaf.kind != BakedLoaf.LOAF and loaf.laid() >= BakedLoaf.DOUGH:
					held = false
					told.emit("Ciasto się skończyło. Dalej!")
					return
				loaf.begin_stroke()
			loaf.extend(place)


func let_go() -> void:
	if held and stage == Stage.SHAPE and not loaf.strokes.is_empty():
		var stays := loaf.end_stroke()
		laid.emit(stays)
		if not stays:
			told.emit("Za krótko albo za daleko od złotej linii. Spróbuj jeszcze raz." if loaf.kind != BakedLoaf.OWN else "Z takiego okruszka nic nie będzie.")
	held = false


func _push(way: Vector2) -> void:
	pushes += 1
	# from the other side is as good as from a new one
	var good := _way == Vector2.ZERO or way.dot(_way) < 0.8
	_way = way
	var stuck := sticks >= STICKY
	smooth = minf(smooth + PUSH * (1.0 if good else SAME) * (0.25 if stuck else 1.0), 1.0)
	sticks = minf(sticks + STICKS, 1.0)
	if stuck and not _warned:
		_warned = true
		told.emit("Klei się do rąk! Podsyp mąki.")
	elif not good:
		told.emit("Teraz z innej strony, ciasto lubi zmiany.")
	pushed.emit(good and not stuck)


func flour() -> void:
	if stage != Stage.KNEAD:
		return
	if sticks < 0.3:
		dry = minf(dry + 0.15, 0.6)
		told.emit("Apsik! Tej mąki już wystarczy.")
	sticks = 0.0
	_warned = false
	floured.emit()


## The last rope or cut was not it.
func undo() -> void:
	if stage == Stage.SHAPE and not held:
		loaf.drop()


# --- from one work to the next ----------------------------------------------------------------------------------

func to_rise() -> void:
	if stage == Stage.KNEAD and smooth >= SMOOTH:
		_go(Stage.RISE, "Pod ściereczkę! Złap chwilę, gdy urośnie w sam raz.")


func to_shape() -> void:
	if stage != Stage.RISE:
		return
	_rose = clampf(1.0 - maxf(maxf(RIGHT.x - size, size - RIGHT.y), 0.0) / 0.6, 0.0, 1.0)
	_go(Stage.SHAPE, ["Nóż w dłoń! Natnij bochen po złotych liniach.", "Trzy wałki, jeden na drugim. Prowadź palcem po złotej linii.", "Jeden długi wałek i dwa skrzyżowania. Prowadź palcem od końca do końca.", "Układaj wałki, jak chcesz. Kotwica? Serce? Inicjały?"][loaf.kind])


func to_top() -> void:
	if stage == Stage.SHAPE and not held and loaf.complete():
		_go(Stage.TOP, "Posyp, czym chcesz. Albo niczym, też pięknie.")


func to_oven() -> void:
	if stage == Stage.TOP:
		_go(Stage.OVEN, "Od ognia piecze się szybciej. W połowie obróć!")


func turn_round() -> void:
	if stage == Stage.OVEN and spin >= 1.0 and baked > SLIDES:
		swapped = not swapped
		spin = 0.0
		turned_round.emit()


func take_out() -> void:
	if stage == Stage.OVEN and baked > SLIDES + 1.0:
		_go(Stage.SHOWN, "")
		done.emit()


func _go(to: Stage, words: String) -> void:
	let_go()
	pull = Vector2.ZERO
	_warned = false
	stage = to
	told.emit(words)
	turned.emit()


## 0..100 for the dough, the shape and the crust.
func marks() -> Array[int]:
	var crust := 0.0
	for side: float in [loaf.brown.x, loaf.brown.y]:
		crust += 0.5 * clampf(1.0 - maxf(maxf(GOLDEN.x - side, side - GOLDEN.y), 0.0) / 0.5, 0.0, 1.0)
	return [roundi(clampf(0.6 * smooth + 0.4 * _rose - 0.3 * dry, 0.0, 1.0) * 100.0), roundi(loaf.likeness() * 100.0), roundi(crust * 100.0)]


func all_marks() -> int:
	var sum := 0.0
	var each := marks()
	for i: int in SHARES.size():
		sum += SHARES[i] * each[i]
	return roundi(sum)


# --- time -------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	match stage:
		Stage.KNEAD:
			if not held:
				pull = pull.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
		Stage.RISE:
			size = minf(size + RISES * delta * (1.0 if size < RIGHT.y else 0.6), MOST)
			if size > RIGHT.y + 0.1 and not _warned:
				_warned = true
				told.emit("Ucieka ze stołu! Łap je!")
		Stage.TOP:
			_bit -= delta
			if held and _bit <= 0.0:
				_bit = 0.05
				loaf.strew(at + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.035, what)
		Stage.OVEN:
			baked += delta
			spin = minf(spin + delta / TURNS, 1.0)
			if baked > SLIDES:
				var way := Vector2(NEAR, AWAY) if swapped else Vector2(AWAY, NEAR)
				loaf.brown = (loaf.brown + way * delta).clampf(0.0, 2.0)
			if maxf(loaf.brown.x, loaf.brown.y) > GOLDEN.y + 0.08 and not _warned:
				_warned = true
				told.emit("Czuć spaleniznę! Obróć albo wyjmuj!")
