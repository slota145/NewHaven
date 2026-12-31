class_name BattleMode
extends RefCounted
## The part of steering a warship (HelmMode) that takes place on the open sea: a curtain while the ship sails out, the battle
## (SeaBattle) with the governor at the helm, and home again. The settlement stands still meanwhile (`went`).

enum State { ASHORE, OUT, FIGHT, OVER, HOME }

## Out and back: the curtain closes, stays shut for a moment, and opens (s).
const CLOSES := 0.7
const SHUT := 1.1
const OPENS := 0.9
## After the last shot there is this long to look at what one has done; losers go home by themselves (s).
const LOOKS := 5.0
const LOSES := 6.5
## Never more steps in a frame.
const MOST := 6
const OUTWARD := ["Wypływamy na pełne morze…", "Fale rosną, śniadanie prosi o ostrożność."]
const HOMEWARD := ["Wracamy do zatoki…", "Dziurami miło wieje. Mewy pokazują drogę."]
const MEETS := "Zielone żagle na horyzoncie! To „%s” z Bractwa Kruka."
const MEETS_TWO := "Dwa okręty Bractwa! „%s” już tu jest, „%s” jeszcze szuka drogi."
const ONE_LESS := "Jeden odpływa szalupą, drugi udaje, że go nie zna. Gonimy!"
const HITS: Array[Array] = [
	["Jest dziura! Kucharz Kruków ma teraz okno.", "Trafiony! Klapki poleciały aż do chmur.", "W burtę! Ktoś tam stracił półkę z przyprawami."],
	["Dwie kule w celu! Kruki łapią kapelusze.", "Podwójnie! Bosman bije brawo łokciami."],
	["Prawie cała salwa! Deski fruwają jak mewy.", "Co za salwa! Kruki liczą dziury na palcach."]]
const MISSES := ["Pudło! Śledzie składają zażalenie.", "Obok. Morze trafione, Kruki nie.", "Za wcześnie albo za późno. Kanonierzy winią falę."]
const OUCH := ["Oberwaliśmy! Bosman szuka korka.", "Trafili nas! Zupa się wylała, załoga cała.", "Dziura w burcie! Widok z niej za to piękny."]
const MAST_OURS := "Czubek masztu poszedł do wody! Trzyma się reszta i załoga."
const MAST_THEIRS := "Ich maszt się złamał! Teraz pływają wolniej."
const WON := "Kruk zdejmuje banderę i wciąga koszulę kucharza. Wygrana!"
const LOST := "Kapitan zarządza odwrót. Król na pewno coś napisze."

signal went(out: bool)
## How it ended, once the curtain is up again.
signal told(commission: CommissionDef, won: bool)

var state := State.ASHORE
var battle: SeaBattle
var view: SeaBattleView
## 0 = open, 1 = shut.
var curtain := 0.0
var words: Array = OUTWARD
var _helm_mode: HelmMode
var _mode: StrollMode
var _since := 0.0
var _part := 0.0
var _at_home := Vector3.ZERO
var _ended := SeaBattle.State.FIGHT
var _volley := -1
var _hits_before := 0
var _strength := 0
## Ships whose mast, or whose end, was already told.
var _masts: Array[int] = []
var _beaten: Array[int] = []
var _target := false
var _count := 0
## What the king wanted (null = just a battle).
var _wish: CommissionDef
var _tells := false


func _init(helm_mode: HelmMode, mode: StrollMode) -> void:
	_helm_mode = helm_mode
	_mode = mode


func on() -> bool:
	return state != State.ASHORE


## The ships of the battle are in the picture.
func there() -> bool:
	return battle != null


func set_out(commission := &"") -> void:
	if state != State.ASHORE or not _mode.sim.gunnery.may_go_out(_helm_mode._boat):
		return
	_wish = _mode.sim.commissions.def(commission)
	state = State.OUT
	_since = 0.0
	words = OUTWARD
	_mode.controls.sail(false)


## Enough of it, whatever has happened so far.
func go_home() -> void:
	if state not in [State.FIGHT, State.OVER]:
		return
	_ended = battle.state
	state = State.HOME
	_since = 0.0
	words = HOMEWARD
	_mode.controls.sail(false)


## Without a curtain, because the walk is over.
func drop() -> void:
	if battle:
		_ended = battle.state
		_arrive_home()
	state = State.ASHORE
	curtain = 0.0


func step(rudder: float, delta: float) -> void:
	_since += delta
	match state:
		State.OUT:
			curtain = clampf(_since / CLOSES, 0.0, 1.0)
			if curtain >= 1.0:
				_arrive()
		State.HOME:
			curtain = clampf(_since / CLOSES, 0.0, 1.0)
			if curtain >= 1.0:
				_arrive_home()
				state = State.ASHORE
				_since = 0.0
		State.FIGHT, State.OVER:
			curtain = 1.0 - smoothstep(SHUT, SHUT + OPENS, _since) if _count == 0 else 0.0
			if curtain < 0.6:
				_sail(rudder, delta)
			if curtain <= 0.0:
				_count = maxi(_count, 1)
	if battle:
		view.show_at(_part, delta, _helm_mode.helm.at)


## The curtain opens again over the bay.
func settle(delta: float) -> void:
	if curtain > 0.0:
		_since += delta
		curtain = 1.0 - smoothstep(SHUT * 0.5, SHUT * 0.5 + OPENS, _since)
		if curtain <= 0.0 and _tells:
			_tells = false
			told.emit(_wish, _ended == SeaBattle.State.WON)


func _arrive() -> void:
	var helm := _helm_mode.helm
	var boat := _helm_mode._boat
	_at_home = Vector3(helm.at.x, helm.at.y, helm.yaw)
	var copy := Boat.from_dict(boat.to_dict())
	# tar lasts longer than a battle (whose clock is another one)
	copy.tarred_until = 1 << 40 if boat.tarred_until > _mode.sim.tick else 0
	copy.track = PackedInt32Array([0, roundi(helm.at.x * 100.0), roundi(helm.at.y * 100.0), roundi(rad_to_deg(helm.yaw) * 100.0)])
	battle = SeaBattle.meeting(hash([_mode.sim.world_seed, _mode.sim.tick, boat.id]), copy, _at_home, _wish)
	helm.water = func(_p: Vector2) -> bool: return true
	helm.speed = 3.0
	helm.sail = 0.6
	helm.turning = 0.0
	went.emit(true)
	view.begin(battle)
	state = State.FIGHT
	_since = 0.0
	_part = 0.0
	_count = 0
	_volley = -1
	_masts.clear()
	_beaten.clear()
	if battle.flagship().mast_down:
		_masts.append(battle.flagship().id)
	_strength = battle.flagship().strength
	_mode.controls.sail(true, true)
	_mode.controls.sails = 0.6
	var them := battle.ships[1]
	var to := them.at - helm.at
	_mode.rig.yaw = wrapf(atan2(to.x, to.y) + PI, -PI, PI)
	_mode.rig._shown_yaw = _mode.rig.yaw
	_mode.controls.untouched = 0.0
	_mode.controls.note(MEETS % them.boat.name if battle.ships.size() == 2 else MEETS_TWO % [them.boat.name, battle.ships[2].boat.name])


func _arrive_home() -> void:
	var me := battle.flagship()
	var hurt := [me.holes[0], me.holes[1], me.torn, me.mast_down]
	view.end()
	battle = null
	_helm_mode.side = 0
	_helm_mode.helm.start(_at_home)
	_helm_mode.helm.water = _helm_mode.bay_water()
	went.emit(false)
	_mode.sim.submit(GovernorBattlesCommand.new(_ended, _wish.id if _wish else &"", hurt))
	_tells = _wish != null and _ended != SeaBattle.State.FIGHT
	_mode.controls.sail(true, Gunnery.armed(_helm_mode._boat))
	_mode.controls.note("Znowu w zatoce. Dziury są, humory też: załoga opowiada już o trzech okrętach." if _ended == SeaBattle.State.WON
		else "Znowu w zatoce. Ważne, że wszyscy cali i że zupa jeszcze ciepła.")


func _sail(rudder: float, delta: float) -> void:
	var helm := _helm_mode.helm
	var me := battle.flagship()
	helm.ships.clear()
	for s: BattleShip in battle.ships:
		if s != me:
			helm.ships.append([s.at, s.yaw, s.hull.half_long, s.hull.half_width, true])
	var course := helm.yaw
	var wish := _mode.controls.sails
	helm.step(0.0 if me.struck else rudder, 0.0 if me.struck else wish, delta)
	if _helm_mode.side:
		_mode.rig.rotate_by(wrapf(helm.yaw - course, -PI, PI))
	_mode.controls.sails_set = helm.sail
	_part += delta / SeaBattle.STEP_SECONDS
	var steps := mini(floori(_part), MOST)
	_part = _part - floorf(_part)
	for i: int in steps:
		battle.steer(helm.at, helm.yaw, helm.speed, helm.turning, helm.sail)
		battle.step()
	_tell()
	match state:
		State.FIGHT:
			if battle.state != SeaBattle.State.FIGHT:
				state = State.OVER
				_since = SHUT + OPENS
				_mode.controls.note(WON if battle.state == SeaBattle.State.WON else LOST)
				if battle.state == SeaBattle.State.WON:
					_mode._hear(&"cheer")
				else:
					_mode.controls.sail(false)
		State.OVER:
			if battle.state == SeaBattle.State.LOST and _since > SHUT + OPENS + LOSES:
				go_home()


## What the crew has to say about it.
func _tell() -> void:
	var controls := _mode.controls
	var me := battle.flagship()
	for s: BattleShip in battle.ships:
		if s.struck and s != me and s.id not in _beaten:
			_beaten.append(s.id)
			if battle.state == SeaBattle.State.FIGHT:
				controls.note(ONE_LESS)
				_mode._hear(&"cheer")
				return
		if s.mast_down and s.id not in _masts:
			_masts.append(s.id)
			controls.note(MAST_OURS if s == me else MAST_THEIRS)
			return
	if battle.state != SeaBattle.State.FIGHT:
		return
	if _volley >= 0 and not battle.balls.any(func(b: SeaBattle.Ball) -> bool: return b.from_ship == me.id):
		_volley = -1
		var n := battle.hits - _hits_before
		var list: Array = MISSES if n == 0 else HITS[mini(n, HITS.size()) - 1]
		controls.note(list[randi() % list.size()])
		_strength = me.strength
	elif me.strength <= _strength - BattleShip.HULL_HIT * 2:
		_strength = me.strength
		if _volley < 0:
			controls.note(OUCH[randi() % OUCH.size()])


## As HelmMode._aim, with the open sea all around.
func aim() -> void:
	_target = false
	if state != State.FIGHT or battle.state != SeaBattle.State.FIGHT:
		_helm_mode.side = 0
		return
	var side := _helm_mode.looks_over()
	_helm_mode.side = side
	if side:
		var rig := _mode.rig
		_helm_mode.shot = battle.helped(side, rig.yaw + PI, ShipLook.of(_helm_mode._boat.kind).gun_eye.y / tan(maxf(rig.walk_pitch, 0.05)))
		_target = battle.would_hit(battle.flagship(), side, _helm_mode.shot) > 0
	_mode.controls.gun_word("Spójrz w bok" if side == 0 else "Lewa burta" if side > 0 else "Prawa burta")
	_mode.controls.hush(side == 0 or battle.waits(battle.flagship(), side))


## A broadside now would do something.
func ship_ready() -> bool:
	return _target and _helm_mode.side != 0 and not battle.waits(battle.flagship(), _helm_mode.side)


func fire() -> void:
	var side := _helm_mode.side
	if state != State.FIGHT:
		return
	if side == 0:
		_mode.controls.note("Spójrz w bok, za burtę, a działa same się wycelują.")
	elif battle.waits(battle.flagship(), side):
		_mode.controls.note(HelmMode.LOADING[randi() % HelmMode.LOADING.size()])
	elif battle.fire(battle.flagship(), side, _helm_mode.shot):
		_volley = battle.tick()
		_hits_before = battle.hits


func show_aim() -> void:
	var marks := view.cannonade
	var side := _helm_mode.side
	if side == 0:
		marks.hide_marks()
		return
	var fleet := _mode.fleet
	marks.show_marks(_helm_mode.shot, side, fleet.muzzles(1, side), fleet.water(),
		CannonadeView.LOADING if battle.waits(battle.flagship(), side) else CannonadeView.ON_TARGET if _target else CannonadeView.READY)


func offer() -> void:
	var controls := _mode.controls
	controls.float_at = Vector3.INF
	if battle == null or curtain > 0.6:
		controls.offer("")
		controls.task("")
		return
	controls.offer("Do domu" if state == State.OVER else "Odwrót", UiTheme.symbol("anchor"))
	if state == State.OVER:
		controls.task("Bractwo Kruka wiosłuje do domu. My też możemy." if battle.state == SeaBattle.State.WON else "")
		return
	var them := battle.nearest_enemy(battle.flagship())
	if them == null:
		return
	var to := them.at - battle.flagship().at
	var yaw := _mode.rig.yaw
	controls.task("%s: %d m" % [them.boat.name, roundi(to.length())], Vector2(-sin(yaw), -cos(yaw)).angle_to(to))
