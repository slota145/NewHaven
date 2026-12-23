class_name ForagePlant
extends RefCounted
## A plant people gather from: a bush, a patch of herbs or mushrooms, a small apple tree. Where it grows follows from the
## region's seed and what state it is in from the calendar, so only what was gathered is saved (ForageSystem).

enum Kind { BLUEBERRY, RASPBERRY, MUSHROOM, HERBS, HAZEL, APPLE }
enum State { YOUNG, FLOWER, RIPE, GATHERED, WINTER }

var kind := Kind.BLUEBERRY
var cell := 0
## How much earlier than others of its kind it is, in seasons (0..0.15).
var early := 0.0
