class_name CommissionDef
extends Resource
## Something the king would like to have done on the open sea (docs/VISION.md, section 10): which ships of the Raven Brotherhood
## are there, how good they are, and what he gives for it. Nobody has to do it. Instances live in res://data/commissions/*.tres
## (made by tools/make_data.gd).

@export var id: StringName
## 1 = easy, 2 = middling, 3 = hard.
@export var level: int = 1
@export var title: String
@export_multiline var text: String
## Names of the ships one meets there.
@export var ships: Array[String] = []
@export var gold: int = 10
## The weather there (0 = fine, 1 = sunset, 2 = fog, 3 = storm), and whether there are rocks.
@export var sky: int = 0
@export var rocks: bool = false
## Of each ship: what it stands, how far off its shots fall (m), how long it loads (ticks), how much sail its captain dares.
@export var strength: int = 90
@export var errs: float = 6.0
@export var loads: int = 40
@export var hurry: float = 0.78
## What the king writes afterwards, whether it was won or not. No harm in losing: the enemy was busy for a while.
@export_multiline var thanks: String
@export_multiline var comfort: String
