class_name TrialBattle
extends Control
## "Bitwa próbna" from the main menu: a game screen that shows nothing but the open sea (BattleMode), with the ships of a
## BattlePlan. Afterwards the plan can be changed behind the shut curtain and the next battle begins at once. Nothing is
## saved except the plan itself.

const FILE := "user://trial_battle.json"
const SEED := 4242

signal left

var game: Node
var panel: TrialPanel
## Somebody else says what comes after a battle (the performance test).
var led := false
var _plan: BattlePlan
var _count := 0


## A small region nobody will look at.
static func setup() -> GameSetup:
	var s := DefDatabase.setup(&"sandbox")
	s.settlement_name = "Bitwa próbna"
	s.world_seed = SEED
	s.region_size = 128
	s.starting_families = 1
	s.starting_children = 0
	return s


static func last_plan() -> BattlePlan:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if d is Dictionary:
		return BattlePlan.from_dict(d, DefDatabase.ships)
	return BattlePlan.new()


static func keep(plan: BattlePlan) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(plan.to_dict()))


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func begin(plan: BattlePlan) -> void:
	var stroll: StrollMode = game.stroll
	var sim := stroll.sim
	sim.weather.forced = 0.0
	stroll.enter(Vector2(sim.region.heart), true)
	stroll.ship.sea.tried.connect(_over)
	_sail(plan)


func _sail(plan: BattlePlan) -> void:
	_plan = plan
	_count += 1
	var stroll: StrollMode = game.stroll
	var sim := stroll.sim
	var mine := plan.boats(sim.ship_defs)[0]
	mine.phase = Boat.Phase.HELM
	var at := Vector2(sim.region.size * 0.5, sim.region.size + 60.0)
	mine.add_key(sim.tick, at, 0.0)
	sim.fleet.boats.clear()
	sim.fleet.boats[mine.id] = mine
	sim.governor.helm.aboard = mine.id
	stroll.ship.put_to_sea(at)
	stroll.controls.show()
	stroll.ship.sea.try_out(plan, hash([Time.get_ticks_usec(), _count]) & 0xffffff)
	stroll.set_process(true)


## The curtain is shut: what next?
func _over(ended: SeaBattle.State) -> void:
	var stroll: StrollMode = game.stroll
	stroll.set_process(false)
	stroll.controls.let_go()
	stroll.controls.hide()
	if led:
		return
	panel = TrialPanel.new()
	panel.plan = _plan
	panel.ended = ended
	panel.again = true
	add_child(panel)
	panel.back_pressed.connect(left.emit)
	panel.start_pressed.connect(func(plan: BattlePlan) -> void:
		keep(plan)
		panel.queue_free()
		panel = null
		_sail(plan))
