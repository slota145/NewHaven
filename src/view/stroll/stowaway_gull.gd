class_name StowawayGull
extends RefCounted
## A gull that would rather ride than fly: comes down on a crate in the governor's arms, looks about like a passenger, soon
## moves up to the hat, where the view is better (and from where it is seen past the governor's back), and gets off when the crate is put down, or when it has seen enough. Only a picture; it eats nothing.

signal told(words: String)
signal called

enum Does { AWAY, COME, RIDE, GO }

const COMES := 2.4
const GOES := 2.6
## The first crate always has a passenger, later ones only now and then.
## It has enough of the crate after so long, and is so long in the air on the way to the hat.
const MOVES := 5.0
const HOP := 0.55
const OFTEN := 0.5
const ON := ["Mewa wsiada na skrzynię. Biletu nie pokazuje.", "Mewa na gapę! Udaje, że jest częścią ładunku.", "Masz pasażera. Dziób trzyma prosto, jak bosman."]
const UP := ["Mewa przesiada się na kapelusz. Pierwsza klasa!", "Z kapelusza lepszy widok. Mewa już tam siedzi.", "Mewa zajęła kapelusz. Proszę nie kłaniać się nisko."]
const OFF := ["Mewa wysiada. Napiwku nie zostawia.", "Koniec trasy! Mewa odlatuje bez słowa.", "Mewa wysiadła na swoim przystanku."]

var does := Does.AWAY
var since := 0.0
var trips := 0
var rng := RandomNumberGenerator.new()
## Which side it comes from.
var side := 0.0
## 0 = on the crate, 1 = on the hat.
var up := 0.0
var _left := INF
var _carried := false
var _clock := 0.0


## carrying: there is a crate in the arms; walked: metres per second; awake: gulls fly now.
func step(delta: float, carrying: bool, walked: float, awake: bool) -> void:
	since += delta
	_clock += delta
	if carrying and not _carried:
		_left = rng.randf_range(1.5, 3.5) if trips == 0 or rng.randf() < OFTEN else INF
	_carried = carrying
	match does:
		Does.AWAY:
			if carrying and awake and walked > 0.6:
				_left -= delta
				if _left <= 0.0:
					side = rng.randf_range(-1.2, 1.2)
					_go(Does.COME)
		Does.COME:
			if not carrying:
				_go(Does.GO)
			elif since >= COMES:
				up = 0.0
				trips += 1
				_left = rng.randf_range(16.0, 32.0)
				_go(Does.RIDE)
				called.emit()
				told.emit(ON[rng.randi() % ON.size()])
		Does.RIDE:
			_left -= delta
			if since > MOVES and up < 1.0:
				up = minf(up + delta / HOP, 1.0)
				if up == 1.0:
					told.emit(UP[rng.randi() % UP.size()])
			if not carrying or _left <= 0.0 or not awake:
				_left = INF
				_go(Does.GO)
				called.emit()
				told.emit(OFF[rng.randi() % OFF.size()])
		Does.GO:
			if since >= GOES:
				up = 0.0
				_go(Does.AWAY)


func rides() -> bool:
	return does == Does.RIDE


func seen() -> bool:
	return does != Does.AWAY


## seat: the top of the crate, z ahead; hat: the top of the hat. Down from high above, so that no roof or mast is in the way.
func pose(seat: Transform3D, hat: Vector3, runs: bool) -> Transform3D:
	var place := seat.origin.lerp(hat, smoothstep(0.0, 1.0, up)) + Vector3(0, 0.3 * sin(PI * up), 0)
	var yaw := seat.basis.get_euler().y
	if does == Does.RIDE:
		# looks left and right; at a run it leans into the wind
		var look := yaw + 0.9 * sin(floorf(_clock * 0.6) * 2.3) * (0.3 if runs else 1.0)
		return Transform3D(Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, 0.35 if runs else 0.08 * sin(_clock * 2.0)), place)
	var far := 1.0 - smoothstep(0.0, 1.0, since / COMES) if does == Does.COME else pow(clampf(since / GOES, 0.0, 1.0), 1.5)
	var way := yaw + side + (PI if does == Does.COME else 0.0) + far * 0.9
	var off := Vector3(sin(way), 0, cos(way))
	var flies := atan2(off.x, off.z) + (PI if does == Does.COME else 0.0)
	return Transform3D(Basis(Vector3.UP, lerp_angle(yaw, flies, clampf(far * 6.0, 0.0, 1.0))), place + off * 5.0 * far + Vector3(0, 9.0 * far, 0))


## For gull.gdshader: the lift of the wings, and 1 = folded.
func wings(runs: bool) -> Color:
	if does == Does.RIDE and up > 0.0 and up < 1.0:
		return Color(sin(_clock * 18.0) * 0.9, 0, 0, 0)
	if does == Does.RIDE:
		return Color(0.5 + 0.35 * sin(_clock * 11.0), 0.45, 0, 0) if runs else Color(0, 1, 0, 0)
	return Color(sin(_clock * 13.0) * 0.8, smoothstep(0.93, 1.0, since / COMES) if does == Does.COME else 1.0 - smoothstep(0.0, 0.08, since / GOES), 0, 0)


func leave() -> void:
	does = Does.AWAY
	up = 0.0
	_carried = false
	_left = INF


func _go(what: Does) -> void:
	does = what
	since = 0.0
