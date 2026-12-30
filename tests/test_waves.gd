extends "res://tests/test_base.gd"
## The waves: the same for the shaders and for what swims on them; ships ride them, boats do not leak; and the wake, which
## stays where a ship has been.

const SIZE := 64


func run() -> void:
	_sea()
	_boats()
	_wake()
	Waves.begin(0)
	Waves.gale = 0.0


## Land in the first ten rows, then deep water; a wall in the column 40.
func _bay() -> void:
	var sea := PackedByteArray()
	sea.resize(SIZE * SIZE * 2)
	for z: int in SIZE:
		for x: int in SIZE:
			var way := mini(maxi(z - 9, 0), absi(x - 40))
			sea[(z * SIZE + x) * 2] = 255 if way > 0 else 0
			sea[(z * SIZE + x) * 2 + 1] = clampi(roundi(way / RegionView.SHORE_M * 255.0), 0, 255)
	Waves.begin(SIZE)
	Waves.know(sea, SIZE, null)
	Waves.gale = 0.0


func _sea() -> void:
	_bay()
	var code := FileAccess.get_file_as_string("res://assets/shaders/waves.gdshaderinc")
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/water.gdshader")
	Waves.join(look)
	for i: int in 3:
		var w := Waves.numbers()[i]
		var rounds := w.z * Waves.ROUND / TAU
		check(absf(rounds - roundf(rounds)) < 0.001 and w.y < 0.0, "wave %d fits into a round and runs to the land" % i)
		check(code.contains("uniform vec4 wave_%s" % "abc"[i]) and look.get_shader_parameter("wave_%s" % "abc"[i]) == w, "its shader knows it")
	check(Waves.room(20.5, 40.5) > 0.99 and Waves.room(20.5, 11.5) < 0.4 and Waves.room(41.5, 40.5) < 0.4, "low by the shore and by a wall")
	check(Waves.room(-30.0, 40.0) == 0.0 and Waves.room(20.5, 63.5) == 0.0 and Waves.room(20.5, 4.5) == 0.0, "none outside and on land")
	var low := INF
	var high := -INF
	for i: int in 200:
		Waves.now = i * 0.37
		low = minf(low, Waves.height(20.5, 40.5))
		high = maxf(high, Waves.height(20.5, 40.5))
	check(high > 0.18 and high < 0.4 and low < -0.18, "waves of %.2f to %.2f m" % [low, high])
	Waves.gale = 1.0
	check(Waves.room(20.5, 40.5) > 2.5, "much higher in a storm")


## Nobody gets wet feet, in calm weather and in a storm, wherever a boat or a ship lies.
func _boats() -> void:
	for gale: float in [0.0, 1.0]:
		_bay()
		Waves.gale = gale
		RainView.gale = gale
		var lowest := INF
		var deck := INF
		var lifted := 0.0
		for i: int in 900:
			Waves.now = i * 0.61
			var at := Vector2(12.0 + (i * 7) % 26, 14.0 + (i * 5) % 40)
			var yaw := i * 0.7
			var there := Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, 0, at.y))
			var boat := there * PortLifeView.boat_on_waves(there, i * 0.61, i)
			for corner: Vector3 in [Vector3(-0.6, 0, -1.6), Vector3(0.6, 0, -1.6), Vector3(-0.3, 0, 1.4), Vector3(0.3, 0, 1.4), Vector3.ZERO]:
				var p := boat * (corner + Vector3(0, PortMeshes.BOAT_FLOOR + PortLifeView.BOAT_ABOVE, 0))
				lowest = minf(lowest, p.y - Waves.height(p.x, p.z))
			var half := Vector2(2.4, 9.0)
			var hull := there * ShipView.on_waves(Vector3(at.x, at.y, yaw), half)
			lifted = maxf(lifted, absf(hull.origin.y))
			for side: Vector3 in [Vector3(half.x, 1.5, 0), Vector3(-half.x, 1.5, 0), Vector3(half.x, 1.5, 4), Vector3(-half.x, 1.5, -4)]:
				var p := hull * side
				deck = minf(deck, p.y - Waves.height(p.x, p.z))
		check(lowest > 0.0, "boats do not leak (gale %d: %.2f m)" % [gale, lowest])
		check(deck > 0.45, "nor does the sea come on deck (%.2f m)" % deck)
		check(lifted > 0.06, "a ship rises with the waves (%.2f m)" % lifted)
	RainView.gale = 0.0


func _wake() -> void:
	_bay()
	var view := WakeView.new()
	root.add_child(view)
	view.setup(null, 0.0, SIZE)
	view.set_process(false)
	view._process(0.05)
	view.sail(1, Vector3(20, 20, 0), Vector2(2, 8), 6.0)
	check(view.left() == 0 and not view.visible, "nothing yet")
	view.steered = true
	# (in an array: a lambda has its own copy of a vector)
	var at: Array[Vector3] = [Vector3(20, 20, 0)]
	var go := func(seconds: float, speed: float, turn: float) -> void:
		for i: int in roundi(seconds / 0.05):
			view._process(0.05)
			at[0].z += turn * 0.05
			at[0] += Vector3(sin(at[0].z), cos(at[0].z), 0) * speed * 0.05
			view.sail(1, at[0], Vector2(2, 8), 6.0)
	go.call(2.0, 5.0, 0.0)
	var first := view.left()
	view._process(0.05)
	check(first > 60 and view.visible, "it leaves foam (%d)" % first)
	go.call(3.0, 5.0, 0.5)
	var pose := at[0]
	var stern := Vector2(pose.x, pose.y) - Vector2(sin(pose.z), cos(pose.z)) * 8.0
	check(view.left() > first and view.newest.distance_to(stern) < 3.0, "the newest is at its stern (%s, %s)" % [view.newest, stern])
	var before := view.left()
	go.call(1.0, 0.1, 0.0)
	check(view.left() == before, "none from one that hardly moves")
	view.sail(1, at[0] + Vector3(30, 0, 0), Vector2(2, 8), 6.0)
	check(view.left() == before, "nor from one that was put somewhere else")
	for i: int in 200:
		view._process(0.05)
	check(not view.visible, "and all of it is gone after a while")
	# round and round: the oldest make room
	for i: int in 40:
		go.call(1.0, 6.0, 0.3)
	check(view.multimesh.instance_count == WakeView.MOST, "never more than there is room for")
	view.free()
