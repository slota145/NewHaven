class_name SpeechBubbles
extends Control
## Speech bubbles over the people: now and then somebody near the middle of the picture says something, two who chat
## answer each other, and whoever is tapped turns round, waves and always has something to say.
## Few at a time, only from near by, not while the game is paused or runs fast (a tap works always).

signal purred(at: Vector3)

const BODY := preload("res://assets/ui/bubble.png")
const TAIL := preload("res://assets/ui/bubble_tail.png")
const CLOUD := preload("res://assets/ui/bubble_thought.png")
const INK := Color("#4a2c1a")
const MAX_OWN := 2
## People talk by themselves only when the camera is this near.
const REACH := 62.0
## Seconds between two bubbles, often and sometimes.
const GAPS: Array[Vector2] = [Vector2(4.5, 10.0), Vector2(16.0, 34.0)]
## Nobody speaks by themselves twice within so many seconds.
const REST := 80.0
const WIDTH := 330.0
const FONT_SIZE := 19
const SIDES := 10.0
const TOP := 84.0

class Bubble:
	var who := 0
	var node: Control
	var body: Control
	var tail: TextureRect
	var left := 0.0
	var age := 0.0
	var own := true
	var cloud := false
	## Who answers what when this one is over.
	var next_who := 0
	var next_text := ""

var chatter: Chatter
var citizens: CitizensView
var camera: Camera3D
var rig: CameraRig
## Something covers the screen (menu) or the game tests itself: silence.
var silent := false
var bubbles: Array[Bubble] = []
var _sim: Simulation
var _clock: SimClock
var _wait := 5.0
var _spoke: Dictionary[int, float] = {}
var _time := 0.0
var _poked := 0
var _pokes := 0
var _poke_time := -100.0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	chatter = Chatter.new(sim)
	sim.events.chronicle_added.connect(func(entry: Dictionary) -> void:
		if chatter.hear_news(entry):
			_wait = minf(_wait, 2.5))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if _sim == null or citizens == null:
		return
	_time += delta
	chatter.pass_time(delta)
	for b: Bubble in bubbles.duplicate():
		_update(b, delta)
	_keep_apart()
	if silent or _clock.paused or _clock.speed() > 2 or rig.distance > REACH or TalkSettings.mode() == TalkSettings.Mode.TAP_ONLY:
		return
	_wait -= delta
	if _wait <= 0.0:
		var gap := GAPS[TalkSettings.mode()]
		_wait = chatter.random.randf_range(gap.x, gap.y)
		_somebody()


## A cat was tapped: it says what cats say, and meows.
func _poke_cat(id: int) -> void:
	for b: Bubble in bubbles.duplicate():
		if b.who == id or not b.own:
			_remove(b)
	var text := SpeechLines.cat(id, chatter.random.randi())
	var b := Bubble.new()
	b.who = id
	b.own = false
	b.left = 2.6 + text.length() * 0.062
	_build(b, text, SpeechLines.cat_name(id))
	bubbles.append(b)
	purred.emit(citizens.cats[id])
	_update(b, 0.0)


## Somebody was tapped.
func poke(id: int) -> void:
	if citizens.cats.has(id):
		_poke_cat(id)
		return
	var c: Citizen = _sim.population.citizens.get(id)
	if c == null:
		return
	_pokes = _pokes + 1 if id == _poked and _time - _poke_time < 12.0 else 1
	_poked = id
	_poke_time = _time
	for b: Bubble in bubbles.duplicate():
		if b.who == id or not b.own:
			_remove(b)
	var text := chatter.hail(c) if chatter.among and _pokes == 1 else ""
	if text == "":
		text = chatter.line(c, _pokes)
	if text == "":
		return
	citizens.greet(id)
	say(id, text, false)


## Somebody greets the governor; false when they have nothing to say.
func hail(id: int, waved := false, about := &"") -> bool:
	var c: Citizen = _sim.population.citizens.get(id)
	if c == null or not citizens.heads.has(id) or bubbles.any(func(b: Bubble) -> bool: return b.who == id or b.next_who == id):
		return false
	var text := chatter.hail(c, waved, about)
	if text == "":
		return false
	citizens.greet(id)
	say(id, text)
	return true


## Shows a bubble over somebody.
func say(id: int, text: String, own := true) -> Bubble:
	var c: Citizen = _sim.population.citizens[id]
	var b := Bubble.new()
	b.who = id
	b.own = own
	b.left = 2.6 + text.length() * 0.062
	b.cloud = chatter.situations(c).has(&"asleep")
	_build(b, text, "" if own else chatter.title(c))
	bubbles.append(b)
	_spoke[id] = _time
	citizens.talk(id, b.left)
	_update(b, 0.0)
	return b


## Picks one of the people in the picture; two who chat are asked more often.
func _somebody() -> void:
	var own := 0
	for b: Bubble in bubbles:
		own += 1 if b.own else 0
	if own >= MAX_OWN:
		return
	var ids: Array[int] = []
	var frame := get_viewport_rect().size
	for id: int in citizens.heads:
		if _time - _spoke.get(id, -REST) < REST or not _sim.population.citizens.has(id):
			continue
		var head := citizens.heads[id]
		if camera.is_position_behind(head):
			continue
		var at := camera.unproject_position(head)
		if at.x < frame.x * 0.15 or at.x > frame.x * 0.85 or at.y < frame.y * 0.33 or at.y > frame.y * 0.8:
			continue
		var crowded := false
		for b: Bubble in bubbles:
			crowded = crowded or b.who == id or b.next_who == id
		if crowded:
			continue
		for i: int in (4 if citizens.chats.has(id) else 1):
			ids.append(id)
	if ids.is_empty():
		_wait = minf(_wait, 2.0)
		return
	var who: int = ids[chatter.random.randi() % ids.size()]
	var c: Citizen = _sim.population.citizens[who]
	var other: Citizen = _sim.population.citizens.get(citizens.chats.get(who, 0))
	if other == null and c.act == Citizen.Act.BATH:
		other = _sim.bath.beside(c)
	if other and chatter.random.randf() < 0.75:
		var both := chatter.talk(c, other)
		if not both.is_empty():
			var first := say(who, both[0])
			first.next_who = other.id
			first.next_text = both[1]
			return
	var text := chatter.line(c)
	if text != "":
		say(who, text)


func _build(b: Bubble, text: String, title: String) -> void:
	b.node = Control.new()
	b.node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b.node)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	var font := get_theme_default_font()
	if title != "":
		words.add_child(_label(title, FONT_SIZE - 4, Color("#9a5a24")))
	var label := _label(text, FONT_SIZE, INK)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 2.0
	if wide > WIDTH and not b.cloud:
		# two or three lines of about the same length look better than one long and one short
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = clampf(wide / ceilf(wide / WIDTH) + 34.0, 200.0, WIDTH)
	words.add_child(label)
	if b.cloud:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var cloud := TextureRect.new()
		cloud.texture = CLOUD
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var size_ := Vector2(maxf(wide + 60.0, 116.0), 0)
		if title != "":
			size_.x = maxf(size_.x, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 4).x + 64.0)
		size_.y = clampf(size_.x * 0.75, 108.0, 150.0)
		cloud.size = size_
		b.node.add_child(cloud)
		words.position = Vector2(0, 0)
		words.size = Vector2(size_.x, size_.y * 0.75)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		for l: Node in words.get_children():
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cloud.add_child(words)
		b.body = cloud
		return
	var box := PanelContainer.new()
	var style := StyleBoxTexture.new()
	style.texture = BODY
	style.texture_margin_left = 14
	style.texture_margin_right = 14
	style.texture_margin_top = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	b.node.add_child(box)
	box.reset_size()
	b.body = box
	b.tail = TextureRect.new()
	b.tail.texture = TAIL
	b.tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.node.add_child(b.tail)


static func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -2)
	return l


func _update(b: Bubble, delta: float) -> void:
	b.age += delta
	b.left -= delta
	var cat := citizens.cats.has(b.who)
	var gone := not cat and (not citizens.heads.has(b.who) or not _sim.population.citizens.has(b.who))
	if b.left <= 0.0 or gone or (silent and b.own):
		_remove(b)
		if b.next_who and not gone and not silent and citizens.heads.has(b.next_who) and _sim.population.citizens.has(b.next_who):
			say(b.next_who, b.next_text)
		return
	_place(b, citizens.cats[b.who] if cat else citizens.heads[b.who])


## Over a head (in the world), popping up and fading.
func _place(b: Bubble, head: Vector3) -> void:
	b.node.visible = not camera.is_position_behind(head)
	var at := camera.unproject_position(head + Vector3(0, 0.12, 0))
	var frame := get_viewport_rect().size
	if not Rect2(Vector2(-30, 60), frame + Vector2(60, 0)).has_point(at):
		b.node.visible = false
	var body := b.body.size
	var up := 0.0 if b.cloud else 19.0
	# the tail leans to the left, so the bubble stands a little to the right of the head
	var x := clampf(at.x - body.x * (0.05 if b.cloud else 0.35), SIDES, maxf(frame.x - body.x - SIDES, SIDES))
	var y := at.y - body.y - up
	if y < TOP:
		# no room above the head: under the feet
		y = maxf(camera.unproject_position(head - Vector3(0, 2.0, 0)).y, TOP)
	b.node.position = Vector2(x, y).round()
	if b.tail:
		b.tail.position = Vector2(clampf(at.x - x - 20.0, 14.0, maxf(body.x - 36.0, 14.0)), body.y - 4.0).round()
		b.tail.visible = at.y > y + body.y
	# pops up, and fades at the end
	var pop := minf(b.age / 0.16, 1.0)
	b.node.pivot_offset = Vector2(at.x - x, body.y + up)
	b.node.scale = Vector2.ONE * (0.6 + 0.4 * sin(pop * PI * 0.5) + 0.06 * sin(pop * PI))
	b.node.modulate.a = minf(pop, clampf(b.left / 0.3, 0.0, 1.0))


## A bubble that would cover an older one stands above it.
func _keep_apart() -> void:
	for i: int in range(1, bubbles.size()):
		for k: int in i:
			var a := Rect2(bubbles[k].node.position, bubbles[k].body.size)
			var mine := Rect2(bubbles[i].node.position, bubbles[i].body.size)
			if bubbles[k].node.visible and mine.intersects(a):
				bubbles[i].node.position.y = maxf(a.position.y - mine.size.y - 4.0, 8.0)
				if bubbles[i].tail:
					bubbles[i].tail.visible = false


func _remove(b: Bubble) -> void:
	bubbles.erase(b)
	b.node.queue_free()
