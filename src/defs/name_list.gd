class_name NameList
extends Resource
## Names for new citizens (res://data/names/). Fictional epoch (decision D16): old-Slavic-sounding given names
## and trade-like family names. Children take the father's family name; a wife takes her husband's.

## Typed arrays on purpose: values of Packed...Array type are lost when Godot 4.7.2 exports the game
## (tests/test_export.gd guards the exported data).
@export var female: Array[String] = []
@export var male: Array[String] = []
@export var family: Array[String] = []
## Ideas for the settlement's name on the "New game" screen.
@export var settlement: Array[String] = []
