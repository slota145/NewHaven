class_name LetterCommand
extends SimCommand
## The player opens a letter from the Old Continent, accepts it or puts it aside.

enum What { OPEN, ACCEPT, DROP }

var letter: int
var what: What


func _init(p_letter: int, p_what: What) -> void:
	letter = p_letter
	what = p_what


func apply(sim: Simulation) -> void:
	match what:
		What.OPEN:
			sim.letters.open(letter)
		What.ACCEPT:
			sim.letters.accept(letter)
		What.DROP:
			sim.letters.drop(letter)
