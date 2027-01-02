class_name Smithing
extends RefCounted
## The governor as a smith: iron in the fire until it has the right colour, blows where the finger says and as strong as it was
## held, as long as the iron is hot, back into the fire, into the water at a cherry red, and to the grindstone. Nothing can be
## spoilt for good: even a crooked hook holds a hat. In real seconds and degrees Celsius.

signal told(words: String)
## A blow fell there (0..1 along the piece), so hard; cold: the iron only rang.
signal struck(at: float, force: float, cold: bool)
signal pumped(strength: float)
signal quenched
## The next kind of work on the same piece, or the shape is finished.
signal turned
signal done

enum Stage { FIRE, ANVIL, WATER, WHEEL, SHOWN }

const COLD := 20.0
## Below this iron does not give way, from there it is as soft as it gets; above BURNS it throws sparks and burns.
const STIFF := 700.0
const SOFT := 980.0
const BURNS := 1240.0
const HOTTEST := 1340.0
## The fire without bellows, and how much hotter it is with all its breath.
const FIRE := 620.0
const BREATH := 800.0
const HEATS := 0.42
const FADES := 0.24
const PUFF := 0.36
## A full breath of the bellows (s).
const FILLS := 0.95
## Share of its heat that iron loses on the anvil in a second.
const COOLS := 0.05
## From a tap to the strongest blow, the blow itself, and a breath after it.
const LIFTS := 0.55
const FALLS := 0.11
const RESTS := 0.14
const WEAKEST := 0.45
const GAIN := 0.62
const BESIDE := 0.45
## A part is finished there, more than that is too much.
const ENOUGH := 0.86
const MUCH := 1.3
## The right colour for the water, and how far from it nothing good is left of it.
const HARD := Vector2(750, 900)
const OFF := 260.0
const SINKS := 2.4
const GRINDS := 2.3
const SHARES: Array[float] = [0.45, 0.2, 0.2, 0.15]
const WORDS: Array[String] = ["Dzyń! Równo.", "Siadło jak trzeba.", "Żelazo słucha.", "Ładnie poszło!"]
const COLD_WORDS: Array[String] = ["Zimne żelazo tylko dzwoni. Do ognia!", "Dzyń. I nic. Ono już ostygło.", "Kuj żelazo, póki gorące! To właśnie o tym było."]

var piece: ForgedPiece
var stage := Stage.FIRE
var heat := COLD
## How much breath is in the fire (0..1), and in the bellows.
var blast := 0.0
var air := 1.0
## 0..1 through a pull at the lever (1 = at rest).
var pull := 1.0
## How far the hammer is up, while it is held; and where the next blow falls (0..1 along the piece).
var lift := 0.0
var held := false
var aim := 0.5
## Seconds left of a blow that falls, and of the rest after it.
var falling := 0.0
var resting := 0.0
var _force := 0.0
## Seconds in the water; how hard it got (0..1); seconds of burning; blows at cold iron; all blows.
var sunk := 0.0
var hardness := 0.0
var burnt := 0.0
var rang := 0
var blows := 0
## Where it touches the stone (below 0 = it does not).
var touches := -1.0
var rng := RandomNumberGenerator.new()
var _warned := false


func start(kind: int) -> void:
	piece = ForgedPiece.new(kind)
	stage = Stage.FIRE
	heat = COLD
	blast = 0.25
	air = 1.0
	pull = 1.0
	burnt = 0.0
	rang = 0
	blows = 0
	hardness = 0.0
	sunk = 0.0
	touches = -1.0
	_rest()


func _rest() -> void:
	held = false
	lift = 0.0
	falling = 0.0
	resting = 0.0


func shaped() -> bool:
	return piece != null and piece.shaped()


## 0 = the hammer moves nothing, 1 = like butter.
func softness() -> float:
	return smoothstep(STIFF, SOFT, heat)


## The heat to wait for now.
func wanted() -> Vector2:
	return HARD if shaped() else Vector2(SOFT - 40.0, BURNS - 40.0)


# --- the fire ---------------------------------------------------------------------------------------------------

func pump() -> void:
	if stage != Stage.FIRE:
		return
	# half a breath is worth much less than a half
	var strength := pow(air, 1.7)
	blast = minf(blast + PUFF * strength, 1.0)
	air = 0.0
	pull = 0.0
	pumped.emit(strength)


func to_anvil() -> void:
	_rest()
	stage = Stage.ANVIL
	_warned = false


func to_fire() -> void:
	_rest()
	stage = Stage.FIRE


# --- the anvil --------------------------------------------------------------------------------------------------

func hold(at: float) -> void:
	if stage != Stage.ANVIL or shaped():
		return
	aim = clampf(at, 0.0, 1.0)
	held = true


func let_fall() -> void:
	if not held:
		return
	held = false
	if stage != Stage.ANVIL or falling > 0.0:
		return
	_force = lerpf(WEAKEST, 1.0, lift)
	falling = FALLS


func _blow() -> void:
	blows += 1
	resting = RESTS
	lift = 0.0
	var soft := softness()
	if soft < 0.04:
		rang += 1
		struck.emit(aim, _force, true)
		told.emit(COLD_WORDS[rng.randi() % COLD_WORDS.size()])
		return
	piece.hit(aim, _force * soft * GAIN)
	struck.emit(aim, _force, false)
	if piece.part_done():
		piece.next()
		told.emit("Kształt gotowy! Rozgrzej do wiśniowej czerwieni i do wody." if shaped() else ForgedPiece.TOLD[piece.kind][piece.part])
		turned.emit()
	elif blows % 5 == 0 and _force > 0.6:
		told.emit(WORDS[rng.randi() % WORDS.size()])


# --- water and stone --------------------------------------------------------------------------------------------

func to_water() -> void:
	if not shaped() or hardness > 0.0:
		return
	_rest()
	stage = Stage.WATER
	sunk = 0.0
	var off := maxf(HARD.x - heat, heat - HARD.y)
	hardness = clampf(1.0 - maxf(off, 0.0) / OFF, 0.05, 1.0)
	told.emit("Pssssss! W sam raz: twarde i sprężyste." if off <= 0.0 else "Psss… Trochę za zimne było, zostanie miękkie." if heat < HARD.x else "PSSSS! Za gorące: twarde jak szkło, oby nie tak kruche.")
	quenched.emit()


func touch(at: float) -> void:
	touches = clampf(at, 0.0, 1.0) if at >= 0.0 and stage == Stage.WHEEL else -1.0


func finish() -> void:
	if stage != Stage.WHEEL:
		return
	touches = -1.0
	stage = Stage.SHOWN
	done.emit()


## 0..100 for the shape, the care for the fire, the hardness and the shine.
func marks() -> Array[int]:
	var fire := clampf(1.0 - burnt * 0.12 - rang * 0.05, 0.0, 1.0)
	return [roundi(piece.evenness() * 100.0), roundi(fire * 100.0), roundi(hardness * 100.0), roundi(piece.shine() * 100.0)]


func all_marks() -> int:
	var sum := 0.0
	var each := marks()
	for i: int in SHARES.size():
		sum += SHARES[i] * each[i]
	return roundi(sum)


# --- time -------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	blast = maxf(blast - FADES * delta * (0.4 + blast), 0.0)
	air = minf(air + delta / FILLS, 1.0)
	pull = minf(pull + delta / FILLS, 1.0)
	match stage:
		Stage.FIRE:
			_heat(delta)
		Stage.ANVIL:
			_cool(COOLS, delta)
			_hammer(delta)
		Stage.WATER:
			sunk += delta
			_cool(1.9, delta)
			if sunk >= SINKS:
				stage = Stage.WHEEL
				told.emit("Teraz na kamień. Prowadź palcem po żelazie, aż zacznie błyszczeć.")
		Stage.WHEEL:
			if touches >= 0.0:
				piece.grind(touches, GRINDS * delta)
				if piece.shine() > 0.97:
					finish()


func _heat(delta: float) -> void:
	heat = minf(lerpf(heat, FIRE + BREATH * blast, 1.0 - exp(-HEATS * delta)), HOTTEST)
	if heat > BURNS:
		burnt += delta
		if not _warned:
			_warned = true
			told.emit("Iskrzy! Żelazo się pali, na kowadło z nim!")
	elif heat < BURNS - 60.0:
		_warned = false


func _cool(much: float, delta: float) -> void:
	heat = COLD + (heat - COLD) * exp(-much * delta)


func _hammer(delta: float) -> void:
	if falling > 0.0:
		falling -= delta
		if falling <= 0.0:
			falling = 0.0
			_blow()
		return
	resting = maxf(resting - delta, 0.0)
	if held and resting <= 0.0:
		lift = minf(lift + delta / LIFTS, 1.0)
