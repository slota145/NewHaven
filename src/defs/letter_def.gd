class_name LetterDef
extends Resource
## A request from the Old Continent (docs/VISION.md, section 9): who writes, what they ask for and what they give.
## Instances live in res://data/letters/*.tres (made by tools/make_data.gd); the numbers are for a settlement of 50 people.

@export var id: StringName
## king, cook, aunt, captain, merchant, builder, scholar or admiral.
@export var writer: StringName
@export_multiline var text: String
## What they answer when everything has come.
@export_multiline var thanks: String
@export var wants: Dictionary[StringName, int] = {}
@export var reward: Dictionary[StringName, int] = {}
## Families that come with the next ship.
@export var families: int = 0
## The very first letter of a settlement.
@export var first: bool = false
