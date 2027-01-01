class_name BattleMode
extends RefCounted
## The part of steering a warship (HelmMode) that takes place on the open sea: a curtain while the ship sails out, the battle
## (SeaBattle) with the governor at the helm, and home again. The settlement stands still meanwhile (`went`).

enum State { ASHORE, OUT, FIGHT, SWAP, OVER, HOME }

## Out and back: the curtain closes, stays shut for a moment, and opens (s).
const CLOSES := 0.7
const SHUT := 1.1
const OPENS := 0.9
## After the last shot there is this long to look at what one has done; losers go home by themselves (s).
const LOOKS := 5.0
const LOSES := 6.5
## Some moments go by more slowly: at which pace, for how long (s), and not again within so many seconds.
const SLOWLY := 0.3
const SLOW := 1.25
const SLOW_LAST := 2.1
const SELDOM := 7.0
const SLOW_RAM := 0.9
## Who sees a mast come down from that far has something of it (m).
const SEES := 85.0
## After a victory the view goes round the ship by itself (radians per second), once nobody has touched it for a while (s).
const ROUND := 0.13
const HANDS_OFF := 2.0
## Never more steps in a frame.
const MOST := 6
const OUTWARD := ["Wypływamy na pełne morze…", "Fale rosną, śniadanie prosi o ostrożność."]
const HOMEWARD := ["Wracamy do zatoki…", "Dziurami miło wieje. Mewy pokazują drogę."]
const TRIED := ["Koniec próby!", "Bosman zapisuje wyniki na serwetce."]
const MEETS := "Zielone żagle na horyzoncie! To „%s” z Bractwa Kruka."
const NOBODY := "Pusto aż po horyzont. Kruki dziś śpią, a działa mamy całe dla siebie!"
const ABOARD := ["Szalupa wiezie gubernatora…", "Kapelusz suchy. Nowy pokład już czeka!"]
## A look at the own ship that has had enough, before the boat comes (s).
const SWAPS := 2.6
const TRUSTED := "Kruki machają do „%s”: myślą, że to ich kolega! Dopóki nie strzeli, nikt w niego nie celuje."
const KNOWN := "Kruki już wiedzą, czyj to okręt. Są bardzo obrażone!"
const MEETS_MANY := "Zielono na horyzoncie! Kruków: %d, prowadzi „%s”."
const WE_ARE := "Płynie z Tobą cała flota. Rozkazy wydajesz po lewej!"
const MEETS_TWO := "Dwa okręty Bractwa! „%s” już tu jest, „%s” jeszcze szuka drogi."
const ONE_LESS := "Jeden Kruk wiosłuje do domu! Zostało: %d. Gonimy!"
const MATE_OUT := "„%s” ma dość i stawia zupę. Załoga cała, walczymy dalej!"
const MATE_MAST := "„%s” traci czubek masztu, ale nie humor."
const SWAPPING := "Nasz okręt ma dość! Szalupa wiezie nas na „%s”."
const ORDERED: Array[Array] = [
	["„%s”: Płyniemy za kapeluszem!", "„%s”: Za Tobą choćby na obiad!"],
	["„%s”: Do ataku! Kucharz trzyma garnki!", "„%s”: Nareszcie! Kruki, idziemy!"],
	["„%s”: Czekamy z tyłu. Herbata się parzy.", "„%s”: Rozumiemy, najpierw popatrzymy."]]
const IN_LINE := "Nasi w linii strzału! Kanonierzy czekają."
const HITS: Array[Array] = [
	["Jest dziura! Kucharz Kruków ma teraz okno.", "Trafiony! Klapki poleciały aż do chmur.", "W burtę! Ktoś tam stracił półkę z przyprawami."],
	["Dwie kule w celu! Kruki łapią kapelusze.", "Podwójnie! Bosman bije brawo łokciami."],
	["Prawie cała salwa! Deski fruwają jak mewy.", "Co za salwa! Kruki liczą dziury na palcach."]]
const MISSES := ["Pudło! Śledzie składają zażalenie.", "Obok. Morze trafione, Kruki nie.", "Za wcześnie albo za późno. Kanonierzy winią falę."]
const OUCH := ["Oberwaliśmy! Bosman szuka korka.", "Trafili nas! Zupa się wylała, załoga cała.", "Dziura w burcie! Widok z niej za to piękny."]
const RAKED := ["Przez rufę! Kula zwiedziła cały okręt.", "W rufę! Kapitan Kruków stracił okna i humor.", "Prosto przez kajutę! Tam była zupa."]
const RAMMED := ["BUM! Dziobem w burtę! Przepraszamy za parkowanie.", "Taran! Kruki zbierają talerze z pokładu.", "Dziób wytrzymał. Ich półki nie."]
const DASHES := ["Wszystkie żagle w górę! Nawet obrus!", "Zryw! Trzymajcie kapelusze!", "Cała naprzód! Kucharz dmucha w żagle!"]
const DASH_RESTS := "Załoga łapie oddech. Zaraz znowu pociągną!"
const ANCHORS := ["Kotwica za burtę! Trzymać się czegokolwiek!", "Zwrot na kotwicy! Herbata na własną odpowiedzialność!", "Rzucaj! Kręcimy się!"]
const ANCHOR_RESTS := "Kotwica jeszcze wraca na pokład. Chwilka!"
const ANCHOR_SLOW := "Za wolno! Kotwica obraca tylko rozpędzony okręt."
const HINT := "„Zryw” i dziobem w Kruka: taran! „Kotwica” obraca okręt prawie w miejscu, a w rufę boli najbardziej."
const BURNS := ["Mały pożar na pokładzie! Wiadra już biegną.", "Kambuz się przewrócił! Gasimy i ratujemy grzanki."]
const KEGS := ["BUM! Kruki trzymały proch obok świeczki. Wszyscy cali, tylko mokrzy!", "Beczka prochu! Kruki wyskoczyły popływać. Są obrażone."]
## Fire on a raven and powder that goes off are worth a look too (s).
const SLOW_KEG := 1.1
const ROCKS := ["Skała! Stała tu pierwsza.", "Łup o kamień! Ślimaki proszą o ciszę.", "Ostrożnie! Ta skała nie ustępuje nikomu."]
## The crew on the weather.
const WEATHER: Dictionary[SeaSky.Kind, String] = {
	SeaSky.Kind.SUNSET: "Jaki zachód! Bosman prosi, żeby strzelać mimo wszystko.",
	SeaSky.Kind.FOG: "Mgła jak zupa. Kruków nie widać, ale słychać, jak brzęczą łyżkami.",
	SeaSky.Kind.STORM: "Burza! Fale jak stodoły, a kule lecą, gdzie chcą. Trzymaj kapelusz!"}
const MAST_OURS := "Czubek masztu poszedł do wody! Trzyma się reszta i załoga."
const MAST_THEIRS := "Ich maszt się złamał! Teraz pływają wolniej."
const WON := "Kruk zdejmuje banderę i wciąga koszulę kucharza. Wygrana!"
const LOST := "Kapitan zarządza odwrót. Król na pewno coś napisze."

const BOARDS := ["Haki poszły! Chochle w dłoń, kto pierwszy, ten na pokładzie!", "Abordaż! Kucharz prosi, żeby chochle oddać czyste!"]
const DUEL := "Kapitan „%s” wyzywa na chochle! Zasłoń się z tej strony, z której bije."
const OPEN_NOW := "Odsłonił się! Pac go!"
const BOARDED := "Kapitan Kruków siada na beczce i liczy gwiazdki. Okręt jest nasz!"
const BOARDED_GOLD := "Wygrana na chochle! W kajucie było %d złota i bardzo dużo łyżek."
const REPELLED := "Trzy guzy i wracamy do siebie. Chochla cała, kapelusz też!"
const CUT := "Liny puszczone. Chochle do szuflady, walczymy dalej!"
const TOO_FAR := "Żeby rzucić haki, zrównaj się z Krukiem: burta przy burcie i podobna prędkość."
const CHARGES := ["Kruk pędzi prosto na nas! Uciekaj dziobem albo trzymaj kubek!", "Oni też chcą taranować! Widać, że pierwszy raz."]
const THEY_RAM := ["ŁUP! Kruki staranowały nas i złamały sobie maszt. Brawa za odwagę!", "Kruk trafił dziobem w nas, a masztem w siebie. Szyba stłuczona, humor cały."]
const SLOW_BONK := 0.9
## From astern between the two ships: how far off for the hooks, how far for the people on ropes, and how steep.
const BETWEEN := Vector3(13.0, 8.5, 0.42)
signal went(out: bool)
## The weather of the battle that begins now.
signal begins(sky: SeaSky.Kind)
## How it ended, once the curtain is up again.
signal told(commission: CommissionDef, won: bool)
## The curtain is shut after a trial battle.
signal tried(ended: SeaBattle.State)

var state := State.ASHORE
var battle: SeaBattle
var view: SeaBattleView
## 0 = open, 1 = shut.
var curtain := 0.0
## Seconds for which time still goes slowly.
var slow := 0.0
var _slow_before := 99.0
## Somebody has fired.
var _loud := false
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
## A ship of ours is before the guns.
var _friend := false

var _count := 0
## What the king wanted (null = just a battle).
var _wish: CommissionDef
var _tells := false
## What the king gives for the last victory.
var gold := 0
var _with: Array[int] = []
## A battle just for trying ships out: nothing of it reaches a settlement, and the next one begins behind the same curtain.
var trial := false
var _away := false
## Still to be told that one can give orders.
var _fooled := false
var _greets := false
var _forecast := false
var _forecast_late := false
var moves := Manoeuvres.new()
var _raked_before := 0
var _rammed := 0
var _looked := Vector3.ZERO
## The raven beside us was told about the hooks already.
var _told_hooks := false
## The governor has tried a dash or the anchor once; else the boatswain tells about them.
static var _knows := false
var _hinted := false


func _init(helm_mode: HelmMode, mode: StrollMode) -> void:
	_helm_mode = helm_mode
	_mode = mode


func on() -> bool:
	return state != State.ASHORE


## The ships of the battle are in the picture.
func there() -> bool:
	return battle != null


## The ship the governor stands on: out there another one than in the bay, once they have changed ships.
func boat() -> Boat:
	return battle.flagship().boat if battle else _helm_mode._boat


## mates: the ships that sail along (their numbers).
func set_out(commission := &"", mates: Array[int] = []) -> void:
	if state != State.ASHORE or not _mode.sim.gunnery.may_go_out(_helm_mode._boat):
		return
	_wish = _mode.sim.commissions.def(commission)
	_with = mates.duplicate()
	state = State.OUT
	_since = 0.0
	words = OUTWARD
	_mode.controls.sail(false)


## Enough of it, whatever has happened so far.
func go_home() -> void:
	if state not in [State.FIGHT, State.SWAP, State.OVER]:
		return
	_ended = battle.state
	if boarding():
		_leave_duel()
		battle.boarding = null
	_mode.shouts.clear()
	state = State.HOME
	_since = 0.0
	words = TRIED if trial else HOMEWARD
	_mode.controls.sail(false)


## Without a curtain, because the walk is over.
func drop() -> void:
	_mode.shouts.clear()
	if boarding():
		_leave_duel()
	if battle and not trial:
		_ended = battle.state
		_arrive_home()
	state = State.ASHORE
	curtain = 0.0
	_play_along()


func step(rudder: float, delta: float) -> void:
	_since += delta
	delta = _slowed(delta)
	match state:
		State.OUT:
			curtain = clampf(_since / CLOSES, 0.0, 1.0)
			if curtain >= 1.0:
				_arrive()
		State.HOME:
			curtain = clampf(_since / CLOSES, 0.0, 1.0)
			if curtain >= 1.0:
				if trial:
					_end_trial()
					return
				_arrive_home()
				state = State.ASHORE
				_since = 0.0
		State.SWAP:
			curtain = clampf((_since - SWAPS) / CLOSES, 0.0, 1.0)
			if curtain < 1.0:
				_sail(0.0, delta)
			if state == State.SWAP and curtain >= 1.0:
				_change_ships()
		State.FIGHT, State.OVER:
			curtain = 1.0 - smoothstep(SHUT, SHUT + OPENS, _since) if _count == 0 else 0.0
			if curtain < 0.6:
				_sail(rudder, delta)
			if curtain <= 0.0:
				_count = maxi(_count, 1)
	if battle:
		_loud = _loud or not battle.balls.is_empty()
		view.show_at(_part, delta, _helm_mode.helm.at)
		_moments()
		_shout(delta)
		if state == State.OVER and battle.state == SeaBattle.State.WON and _mode.controls.untouched > HANDS_OFF:
			_mode.rig.rotate_by(ROUND * delta)
	_play_along()


## Time as the battle feels it.
func _slowed(delta: float) -> float:
	_slow_before += delta
	if slow <= 0.0:
		return delta
	slow = maxf(slow - delta, 0.0)
	# it runs on again smoothly
	var pace := lerpf(1.0, SLOWLY, smoothstep(0.0, 0.35, slow))
	Waves.hold(delta * (1.0 - pace))
	return delta * pace


## What is worth a longer look.
func _moments() -> void:
	for m: Array in view.moments:
		var s := battle.ship(m[1])
		var last: bool = m[0] == &"struck" and battle.state == SeaBattle.State.WON
		if last:
			slow = SLOW_LAST
			_slow_before = 0.0
		elif m[0] == &"ram":
			slow = maxf(slow, SLOW_RAM)
		elif m[0] == &"bonk":
			slow = SLOW_BONK
		elif m[0] == &"keg" and _slow_before > 4.0 and s.at.distance_to(_helm_mode.helm.at) < SEES:
			slow = SLOW_KEG
			_slow_before = 0.0
		elif m[0] == &"mast" and _slow_before > SELDOM and s.at.distance_to(_helm_mode.helm.at) < SEES:
			slow = SLOW
			_slow_before = 0.0
	view.moments.clear()


## What has happened is told by the crew, or shouted from deck to deck.
func _shout(delta: float) -> void:
	var shouts := _mode.shouts
	if not shouts.mouth.is_valid():
		shouts.mouth = view.mouth
		shouts.spoke = view.speaks
	var me := battle.flagship()
	for n: Array in view.news:
		var s := battle.ship(n[1])
		if n[0] == &"fire" and s == me:
			_mode.controls.note(BURNS[randi() % BURNS.size()])
		elif n[0] == &"duel":
			_mode.controls.note(DUEL % s.boat.name)
		elif n[0] == &"boarded":
			_mode.controls.note(BOARDED if _wish == null else BOARDED_GOLD % Commissions.CABIN)
		elif n[0] == &"repelled":
			_mode.controls.note(REPELLED)
		elif n[0] == &"charge" and s.at.distance_to(me.at) < 110.0:
			_mode.controls.note(CHARGES[randi() % CHARGES.size()])
		elif n[0] == &"rammed_us":
			_strength = me.strength
			_mode.controls.note(THEY_RAM[randi() % THEY_RAM.size()])
		elif n[0] == &"keg" and s.at.distance_to(me.at) < 160.0:
			_mode.controls.note(KEGS[randi() % KEGS.size()])
		if state != State.FIGHT or me.struck:
			continue
		var them := battle.nearest_enemy(me) if s == me else s
		if them == null or them.struck or them.team == me.team or them.captain == null or them.at.distance_to(me.at) > ShipShouts.HEARD:
			continue
		var what: StringName = n[0]
		if what == &"hit":
			what = &"they_hit" if s == me else &"we_hit"
		elif what in [&"fuse", &"keg", &"ram"] and s == me:
			continue
		shouts.about(what, me.id, them.id, _names(me, them), s == me and what == &"fire")
	view.news.clear()
	var near := battle.nearest_enemy(me)
	if state == State.FIGHT and near and near.captain and not me.struck and curtain <= 0.0 and near.at.distance_to(me.at) < ShipShouts.HEARD:
		shouts.about(&"near", me.id, near.id, _names(me, near), randf() < 0.3)
	shouts.visible = _mode.controls.visible
	shouts.step(delta)


static func _names(me: BattleShip, them: BattleShip) -> Array[String]:
	return ["Bosman", "Kapitan „%s”" % them.boat.name]


func _play_along() -> void:
	if view == null or view.ears == null:
		return
	var mood := BattleMusic.Mood.NONE
	if battle and state not in [State.HOME, State.ASHORE] and battle.ships.any(func(s: BattleShip) -> bool: return s.team == BattleShip.Team.RAVENS):
		match battle.state:
			SeaBattle.State.WON:
				mood = BattleMusic.Mood.WON
			SeaBattle.State.LOST:
				mood = BattleMusic.Mood.LOST
			_:
				mood = BattleMusic.Mood.FIGHT if _loud else BattleMusic.Mood.NEAR
	view.ears.battle.feel(mood)


## The curtain opens again over the bay.
func settle(delta: float) -> void:
	if trial:
		return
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
	var mates: Array[Boat] = []
	for other: Boat in _mode.sim.gunnery.mates():
		if other.id in _with:
			var twin := Boat.from_dict(other.to_dict())
			twin.tarred_until = 1 << 40 if other.tarred_until > _mode.sim.tick else 0
			twin.track = PackedInt32Array()
			mates.append(twin)
	_open(SeaBattle.meeting(hash([_mode.sim.world_seed, _mode.sim.tick, boat.id]), copy, _at_home, _wish, mates))


## The curtain is shut: a trial battle is there at once.
func try_out(plan: BattlePlan, number: int) -> void:
	trial = true
	var helm := _helm_mode.helm
	_at_home = Vector3(helm.at.x, helm.at.y, helm.yaw)
	var ours := plan.boats(_mode.sim.ship_defs)
	words = OUTWARD
	curtain = 1.0
	_open(SeaBattle.trial(number, plan, ours, _at_home))


func _open(with: SeaBattle) -> void:
	battle = with
	_loud = false
	slow = 0.0
	_slow_before = 99.0
	var helm := _helm_mode.helm
	var alone := battle.line().size() < 2
	var rocks := battle.rocks
	helm.water = func(p: Vector2) -> bool: return not rocks.any(func(r: Vector3) -> bool: return Vector2(r.x, r.y).distance_to(p) < r.z + 0.3)
	helm.speed = 3.0
	helm.sail = 0.6
	helm.turning = 0.0
	if not _away:
		_away = true
		went.emit(true)
	begins.emit(battle.sky)
	view.begin(battle)
	state = State.FIGHT
	_since = 0.0
	_part = 0.0
	_count = 0
	_volley = -1
	_masts.clear()
	_beaten.clear()
	for s: BattleShip in battle.ships:
		if s.mast_down:
			_masts.append(s.id)
	_strength = battle.flagship().strength
	_rammed = 0
	_hinted = false
	moves.begin()
	_mode.controls.sail(true, true)
	_mode.controls.manoeuvre(true)
	_mode.controls.sails = 0.6
	var them := battle.nearest_enemy(battle.flagship())
	_mode.controls.command(not alone)
	_mode.controls.ordered = battle.orders
	var to := them.at - helm.at if them else Vector2(sin(helm.yaw), cos(helm.yaw))
	_mode.rig.yaw = wrapf(atan2(to.x, to.y) + PI, -PI, PI)
	_mode.rig._shown_yaw = _mode.rig.yaw
	_mode.controls.untouched = 0.0
	_mode.controls.note(NOBODY if them == null else MEETS % them.boat.name if battle.ravens() == 1 else MEETS_TWO % [them.boat.name, battle.ships.back().boat.name] if battle.ravens() == 2
		else MEETS_MANY % [battle.ravens(), them.boat.name])
	_greets = not alone or _trusted() != null and battle.ravens() > 0
	_fooled = _trusted() != null
	_forecast = battle.sky in WEATHER
	_forecast_late = _greets


## The curtain is shut: the governor climbs on board of the next one.
func _change_ships() -> void:
	_beaten.append(battle.flag)
	_masts.append(battle.flag)
	battle.take_over()
	_mode.shouts.clear()
	var me := battle.flagship()
	var helm := _helm_mode.helm
	helm.start(me.pose())
	helm.half_long = me.hull.half_long
	helm.half_width = me.hull.half_width
	helm.quick = _mode.sim.fleet.def_of(me.boat.kind).speed
	helm.nimble = me.hull.nimble
	helm.speed = me.speed
	helm.sail = me.sail
	helm.turning = me.turning
	_helm_mode.side = 0
	_volley = -1
	_strength = me.strength
	state = State.FIGHT
	_since = SHUT * 0.6
	_count = 0
	_mode.controls.sail(true, true)
	_mode.controls.manoeuvre(true)
	moves.begin()
	_mode.controls.sails = me.sail
	_mode.controls.command(battle.line().size() > 1)
	_mode.rig.yaw = wrapf(helm.yaw + PI, -PI, PI)
	_mode.rig._shown_yaw = _mode.rig.yaw


## To all captains at once.
func give_order(order: int) -> void:
	if battle == null or battle.state != SeaBattle.State.FIGHT or battle.line().size() < 2:
		return
	battle.orders = order as SeaBattle.Orders
	_mode.controls.ordered = order
	var words: Array = ORDERED[order]
	_mode.controls.note(words[randi() % words.size()] % battle.line()[1 + randi() % (battle.line().size() - 1)].boat.name)
	_mode._hear(&"bell")


func _end_trial() -> void:
	view.end()
	battle = null
	_helm_mode.side = 0
	_helm_mode.helm.start(_at_home)
	_mode.controls.command(false)
	_mode.controls.show_fleet([] as Array[Array])
	state = State.ASHORE
	curtain = 1.0
	_play_along()
	tried.emit(_ended)


func _arrive_home() -> void:
	_away = false
	var hurt := []
	var with: Dictionary[int, Array] = {}
	for s: BattleShip in battle.ships:
		var state_ := [s.holes[0], s.holes[1], s.torn, s.mast_down]
		if s.real == _helm_mode._boat.id:
			hurt = state_
		elif s.real:
			with[s.real] = state_
	var cabins := battle.cabins
	gold = Commissions.gold_of(_wish, with.size()) + cabins * Commissions.CABIN if _wish else 0
	view.end()
	battle = null
	_helm_mode.side = 0
	_helm_mode.helm.start(_at_home)
	var def := _mode.sim.fleet.def_of(_helm_mode._boat.kind)
	_helm_mode.helm.half_long = def.half_long
	_helm_mode.helm.half_width = def.half_width
	_helm_mode.helm.quick = def.speed
	_helm_mode.helm.nimble = def.nimble
	_mode.controls.command(false)
	_helm_mode.helm.water = _helm_mode.bay_water()
	went.emit(false)
	_mode.sim.submit(GovernorBattlesCommand.new(_ended, _wish.id if _wish else &"", hurt, with, cabins))
	_tells = _wish != null and _ended != SeaBattle.State.FIGHT
	_mode.controls.sail(true, Gunnery.armed(_helm_mode._boat))
	_mode.controls.note("Znowu w zatoce. Dziury są, humory też: załoga dolicza Krukom po dwa okręty." if _ended == SeaBattle.State.WON
		else "Znowu w zatoce. Ważne, że wszyscy cali i że zupa jeszcze ciepła.")


# --- ropes and ladles -----------------------------------------------------------------------------------------

func boarding() -> bool:
	return battle != null and battle.boarding != null


## Near enough, slow enough, side by side.
func _may_hook() -> bool:
	return state == State.FIGHT and curtain <= 0.0 and battle.to_board() != null


func board() -> void:
	if state != State.FIGHT or boarding():
		return
	if not battle.board():
		_mode.controls.note(TOO_FAR)
		return
	moves.begin()
	_helm_mode.helm.haste = 1.0
	_helm_mode.helm.swing = 0.0
	view.weigh_anchor()
	_helm_mode.side = 0
	var rig := _mode.rig
	_looked = Vector3(rig.walk_distance, rig.walk_pitch, 1.0)
	_mode.controls.duel(true)
	_mode.controls.note(BOARDS[randi() % BOARDS.size()])
	_mode.figure.hold(&"duel_ladle")


func parry(to: int) -> void:
	if boarding() and battle.boarding.phase == Boarding.Phase.DUEL:
		var before := battle.boarding.guarded
		battle.boarding.parry(to)
		if battle.boarding.guard == to and battle.boarding.guarded != before:
			view.boarding.parried(to)


func strike() -> void:
	if boarding():
		battle.boarding.strike(battle.events)


## The ropes are off, whoever won.
func _leave_duel() -> void:
	_mode.controls.duel(false)
	_mode.controls.command(battle != null and state == State.FIGHT and battle.state == SeaBattle.State.FIGHT and battle.line().size() > 1)
	_mode.figure.hold(&"axe")
	_mode.figure.work = -1.0
	if _looked.z > 0.0:
		_mode.rig.walk_distance = _looked.x
		_mode.rig.distance = _looked.x
		_mode.rig.walk_pitch = _looked.y
		_looked = Vector3.ZERO
	_mode.controls.untouched = 0.0
	_helm_mode.helm.sail = 0.0
	_mode.controls.sails = 0.35 if battle and battle.state == SeaBattle.State.FIGHT else 0.0


## The governor and the camera while they are not at the wheel.
func place_duel(figure: GovernorView, wheel: Vector3, delta: float) -> void:
	var duel := view.boarding
	var b := battle.boarding
	if not duel.on():
		return
	if duel.pose >= 0.0:
		figure.transform = duel.place
		figure.work = duel.pose
		figure.show_pose()
	var rig := _mode.rig
	var there := battle_middle()
	# while hooks and people fly the look is from astern, between the two ships, where nothing stands in the way
	var flies := b.phase <= Boarding.Phase.PULL and not duel.armed or b.over() and not duel.armed
	if flies:
		_look_between(b, wheel, delta)
		return
	rig.target = rig.target.lerp(there, 1.0 - exp(-delta * 7.0))
	rig.eye_part = 0.0
	rig.walk_distance = lerpf(rig.walk_distance, BoardingView.LOOKS.x, 1.0 - exp(-delta * 5.0))
	rig.distance = rig.walk_distance
	rig.walk_pitch = lerpf(rig.walk_pitch, BoardingView.LOOKS.y, 1.0 - exp(-delta * 4.0))
	var way := _fleet_basis(b.theirs.id) * duel.facing
	var yaw := atan2(way.x, way.z) + PI + (BoardingView.LOOKS.z) * duel.looks
	rig.rotate_by(wrapf(yaw - rig.yaw, -PI, PI) * (1.0 - exp(-delta * 4.5)))
	var t := Time.get_ticks_msec() / 1000.0
	rig.target += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), cos(t * 43.0)) * view.shake * 0.35
	rig.tips = lerpf(rig.tips, 0.0, 1.0 - exp(-delta * 4.0))
	rig.wider = lerpf(rig.wider, 0.0, 1.0 - exp(-delta * 3.0))


## Along the water between the two hulls.
func _look_between(b: Boarding, wheel: Vector3, delta: float) -> void:
	var rig := _mode.rig
	var ours := _mode.fleet.ship_node(b.ours.id).hull.transform.orthonormalized()
	var duel := view.boarding
	var rail := ours * Vector3(b.side * (b.ours.hull.half_width + 1.0), 0, 0)
	rail.y = wheel.y
	var far := BETWEEN.x * (0.75 if b.ours.hull.half_long < 8.0 else 1.0)
	if duel.pose >= 0.0:
		# after whoever hangs on the rope
		rail = rail.lerp(duel.place.origin, 0.65)
		far = BETWEEN.y
	rig.eye_part = 0.0
	rig.target = rig.target.lerp(rail, 1.0 - exp(-delta * 6.0))
	rig.walk_distance = lerpf(rig.walk_distance, far, 1.0 - exp(-delta * 4.0))
	rig.distance = rig.walk_distance
	rig.walk_pitch = lerpf(rig.walk_pitch, BETWEEN.z, 1.0 - exp(-delta * 4.0))
	rig.rotate_by(wrapf(b.ours.yaw + PI + b.side * 0.12 - rig.yaw, -PI, PI) * (1.0 - exp(-delta * 5.0)))


func battle_middle() -> Vector3:
	return _mode.fleet.ship_node(battle.boarding.theirs.id).hull.transform * (view.boarding.middle - view.boarding.facing * 0.1) - Vector3(0, 0.3, 0)


func _fleet_basis(id: int) -> Basis:
	return _mode.fleet.ship_node(id).hull.transform.basis.orthonormalized()


func _sail(rudder: float, delta: float) -> void:
	var helm := _helm_mode.helm
	var me := battle.flagship()
	var hooked := boarding()
	if hooked:
		rudder = 0.0
	helm.ships.clear()
	for s: BattleShip in battle.ships:
		if s != me and not battle.rams(s) and not (s.captain and s.captain.charging) and not (hooked and battle.boarding.in_it(s)):
			helm.ships.append([s.at, s.yaw, s.hull.half_long, s.hull.half_width, true])
	var course := helm.yaw
	var wish := _mode.controls.sails
	if me.kicked:
		me.kicked = false
		helm.speed = BattleShip.thrown_back(helm.speed)
	_manoeuvre(delta)
	helm.step(0.0 if me.struck else rudder, 0.0 if me.struck or hooked else wish, delta)
	if _helm_mode.side:
		_mode.rig.rotate_by(wrapf(helm.yaw - course, -PI, PI))
	_mode.controls.sails_set = helm.sail
	_part += delta / SeaBattle.STEP_SECONDS
	var steps := mini(floori(_part), MOST)
	_part = _part - floorf(_part)
	var from := Time.get_ticks_usec()
	for i: int in steps:
		battle.steer(helm.at, helm.yaw, helm.speed, helm.turning, helm.sail)
		battle.step()
		if me.bounced:
			me.bounced = false
			moves.dashing = 0.0
			helm.bounce(SeaBattle.RECOIL)
	if hooked and not boarding():
		_leave_duel()
	if view.watched:
		view.spent[&"steps"] = view.spent.get(&"steps", 0) + Time.get_ticks_usec() - from
	_show_fleet()
	if state != State.SWAP:
		_tell()
	if state == State.FIGHT and me.struck and battle.state == SeaBattle.State.FIGHT:
		state = State.SWAP
		_since = 0.0
		words = ABOARD
		_helm_mode.side = 0
		var next: Array[BattleShip] = battle.line().slice(1)
		next.sort_custom(func(a: BattleShip, b: BattleShip) -> bool: return a.health() > b.health())
		_mode.controls.sail(true)
		_mode.controls.command(false)
		_mode.controls.note(SWAPPING % next[0].boat.name)
	match state:
		State.FIGHT, State.SWAP:
			if battle.state != SeaBattle.State.FIGHT:
				state = State.OVER
				_mode.controls.command(false)
				_since = SHUT + OPENS
				_mode.controls.note(WON if battle.state == SeaBattle.State.WON else LOST)
				if battle.state == SeaBattle.State.WON:
					_mode._hear(&"cheer")
				else:
					_mode.controls.sail(false)
		State.OVER:
			if battle.state == SeaBattle.State.LOST and _since > SHUT + OPENS + LOSES:
				go_home()


func _manoeuvre(delta: float) -> void:
	var hung := moves.swinging > 0.0
	moves.step(delta, _helm_mode.helm)
	if battle.flagship().struck:
		moves.swinging = 0.0
		moves.dashing = 0.0
		_helm_mode.helm.haste = 1.0
		_helm_mode.helm.swing = 0.0
	if hung and moves.swinging <= 0.0:
		view.weigh_anchor()
	_mode.controls.show_rest(moves.dash_rest(), moves.swing_rest(), moves.dashing > 0.0, moves.swinging > 0.0)


func _may_move() -> bool:
	return battle != null and not boarding() and state in [State.FIGHT, State.OVER] and not battle.flagship().struck and curtain < 0.6


## All the canvas there is, for a few seconds.
func dash() -> void:
	if not _may_move():
		return
	if not moves.can_dash():
		if moves.dashing <= 0.0:
			_mode.controls.note(DASH_RESTS)
		return
	_knows = true
	moves.dash()
	_mode.controls.sails = 1.0
	_mode.controls.note(DASHES[randi() % DASHES.size()])
	_mode._hear(&"gust")


## Round the anchor: to where the wheel is turned, else towards the nearest raven. Once more = let go.
func anchor() -> void:
	if not _may_move():
		return
	var helm := _helm_mode.helm
	if moves.swinging > 0.0:
		moves.let_go()
		view.weigh_anchor()
		return
	if not moves.can_anchor(helm):
		_mode.controls.note(ANCHOR_RESTS if moves.swing_rest() > 0.0 else ANCHOR_SLOW)
		return
	_knows = true
	var wheel := _mode.controls.rudder()
	var way := -1 if wheel > 0.0 else 1
	var them := battle.nearest_enemy(battle.flagship())
	if absf(wheel) < 0.15 and them:
		var to := them.at - helm.at
		way = 1 if wrapf(atan2(to.x, to.y) - helm.yaw, -PI, PI) > 0.0 else -1
	moves.anchor(helm, way)
	view.drop_anchor(helm.at + Helm.ahead_of(helm.yaw + moves.whole() * 0.5) * (helm.half_long + 7.0))
	_mode.controls.note(ANCHORS[randi() % ANCHORS.size()])


## Small bars for our ships, the governor's first.
func _show_fleet() -> void:
	var list: Array[Array] = []
	for s: BattleShip in battle.ships:
		if s.team == BattleShip.Team.OURS:
			list.append([s.boat.name, s.health(), s == battle.flagship()])
	if list.size() < 2:
		list.clear()
	_mode.controls.show_fleet(list)


## What the crew has to say about it.
## The ship of ours that the ravens take for one of theirs (null = none, or no longer).
func _trusted() -> BattleShip:
	for s: BattleShip in battle.ships:
		if s.trusted and not s.struck:
			return s
	return null


func _tell() -> void:
	if boarding():
		return
	var controls := _mode.controls
	var me := battle.flagship()
	for s: BattleShip in battle.ships:
		if s.struck and s != me and s.id not in _beaten:
			_beaten.append(s.id)
			if battle.state == SeaBattle.State.FIGHT and s.team == me.team:
				controls.note(MATE_OUT % s.boat.name)
				controls.command(battle.line().size() > 1)
				return
			if battle.state == SeaBattle.State.FIGHT:
				controls.note(ONE_LESS % battle.ravens())
				_mode._hear(&"cheer")
				return
		if s.mast_down and s.id not in _masts:
			_masts.append(s.id)
			controls.note(MAST_OURS if s == me else MATE_MAST % s.boat.name if s.team == me.team else MAST_THEIRS)
			return
	if battle.state != SeaBattle.State.FIGHT:
		return
	if _greets and _since > SHUT + OPENS + 5.0:
		_greets = false
		controls.note(TRUSTED % _trusted().boat.name if _trusted() else WE_ARE)
		return
	if _forecast and _since > SHUT + OPENS + (10.0 if _forecast_late else 4.0):
		_forecast = false
		controls.note(WEATHER[battle.sky])
		return
	if _fooled and _trusted() == null:
		_fooled = false
		controls.note(KNOWN)
		return
	if battle.rammed > _rammed:
		_rammed = battle.rammed
		_strength = me.strength
		controls.note(RAMMED[randi() % RAMMED.size()])
		return
	if not _hinted and not _knows and _since > SHUT + OPENS + 13.0 and battle.ravens() > 0:
		_hinted = true
		controls.note(HINT)
		return
	if _volley >= 0 and not battle.balls.any(func(b: SeaBattle.Ball) -> bool: return b.from_ship == me.id):
		_volley = -1
		var n := battle.hits - _hits_before
		var list: Array = MISSES if n == 0 else RAKED if battle.raked > _raked_before else HITS[mini(n, HITS.size()) - 1]
		controls.note(list[randi() % list.size()])
		_strength = me.strength
	elif me.strength <= _strength - BattleShip.HULL_HIT * 2:
		_strength = me.strength
		if _volley < 0:
			controls.note(OUCH[randi() % OUCH.size()])


## As HelmMode._aim, with the open sea all around.
func aim() -> void:
	_target = false
	_friend = false
	_mode.controls.may_board(_may_hook())
	if state != State.FIGHT or battle.state != SeaBattle.State.FIGHT or boarding():
		_helm_mode.side = 0
		return
	var side := _helm_mode.looks_over()
	_helm_mode.side = side
	if side:
		var rig := _mode.rig
		_helm_mode.shot = battle.helped(side, rig.yaw + PI - _helm_mode.aside(), _helm_mode.reach())
		_friend = battle.friend_in_way(battle.flagship(), side, _helm_mode.shot)
		_target = not _friend and battle.would_hit(battle.flagship(), side, _helm_mode.shot) > 0
	_mode.controls.gun_word(("Spójrz przed dziób" if Gunnery.bow_gun(boat()) else "Spójrz w bok") if side == 0 else "W rufę!" if _target and battle.would_rake(battle.flagship(), side, _helm_mode.shot) else HelmMode.word(side))
	_mode.controls.hush(side == 0 or _friend or battle.waits(battle.flagship(), side))


## A broadside now would do something.
func ship_ready() -> bool:
	return _target and _helm_mode.side != 0 and not battle.waits(battle.flagship(), _helm_mode.side)


func fire() -> void:
	var side := _helm_mode.side
	if state != State.FIGHT or boarding():
		return
	if side == 0:
		_mode.controls.note("Spójrz przed dziób i skieruj go na Kruka. Resztę zrobi działo." if Gunnery.bow_gun(boat()) else "Spójrz w bok, za burtę, a działa same się wycelują.")
	elif _friend:
		_mode.controls.note(IN_LINE)
	elif battle.waits(battle.flagship(), side):
		_mode.controls.note(HelmMode.LOADING[randi() % HelmMode.LOADING.size()])
	elif battle.fire(battle.flagship(), side, _helm_mode.shot):
		_volley = battle.tick()
		_hits_before = battle.hits
		_raked_before = battle.raked


func show_aim() -> void:
	var marks := view.cannonade
	var side := _helm_mode.side
	if side == 0:
		marks.hide_marks()
		return
	var fleet := _mode.fleet
	marks.show_marks(_helm_mode.shot, side, fleet.muzzles(battle.flag, side), fleet.water(),
		CannonadeView.BLOCKED if _friend else CannonadeView.LOADING if battle.waits(battle.flagship(), side) else CannonadeView.ON_TARGET if _target else CannonadeView.READY)


func offer() -> void:
	var controls := _mode.controls
	controls.float_at = Vector3.INF
	if battle == null or curtain > 0.6:
		controls.offer("")
		controls.task("")
		return
	if state == State.SWAP:
		controls.offer("")
		controls.task("")
		return
	if boarding():
		var b := battle.boarding
		controls.offer("" if b.over() else "Puść liny", UiTheme.symbol("hook"))
		controls.task(OPEN_NOW if b.move == Boarding.Move.OPEN and b.phase == Boarding.Phase.DUEL else "")
		controls.show_duel(b)
		return
	controls.offer("Koniec" if trial else "Do domu" if state == State.OVER else "Odwrót", UiTheme.symbol("house"))
	if state == State.OVER:
		controls.task("Bractwo Kruka wiosłuje do domu. My też możemy." if battle.state == SeaBattle.State.WON else "")
		return
	var them := battle.nearest_enemy(battle.flagship())
	if them == null:
		controls.task("Morze tylko dla nas. Pływaj i strzelaj, ile chcesz!")
		return
	var to := them.at - battle.flagship().at
	var yaw := _mode.rig.yaw
	var more := battle.ravens()
	controls.task("%s: %d m%s" % [them.boat.name, roundi(to.length()), " · Kruków: %d" % more if more > 1 else ""], Vector2(-sin(yaw), -cos(yaw)).angle_to(to))
