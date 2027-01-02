class_name SoldierCrafts
extends RefCounted
## What soldiers become with practice: archers at the targets, gunners at the guns and engines. Nobody is sent to a school;
## everybody has a bent of their own, and the castle sees to it that there are some of each. Archers keep watch with a bow and
## make their own arrows; gunners look after guns and engines, and with one of them in the crew more shots hit. Nothing has to
## be bought for it, and whoever stays a soldier with a spear is no worse.

enum Craft { NONE, ARCHER, GUNNER }

## Ticks at the targets or at a gun after which somebody is a master.
const MASTER := 320
## What one finished drill is worth, and how many times more when a gunner shows how it is done.
const DRILL := 60
const SHOWN := 2
## How much surer a shot is with a gunner in the crew, and from an engine that has been looked after today.
const SURE := 0.15
const TENDED := 0.1
## Whoever leans to guns goes up first: so many ticks others leave one place in the crew to them.
const FIRST := 100


## The bent of somebody new: whatever the castle has the fewest of. Night watches go round by threes (Garrison.has_night), so
## the order moves on by one after every three; otherwise all gunners would sleep on the same mornings.
static func bent_for(soldiers: Dictionary[int, Garrison.Soldier]) -> int:
	var n: Array[int] = [0, 0, 0]
	var all := 0
	for s: Garrison.Soldier in soldiers.values():
		if s.bent >= 0:
			n[s.bent] += 1
			all += 1
	var order: Array[int] = [Craft.ARCHER, Craft.GUNNER, Craft.NONE]
	var best := order[posmod(all + floori(all / 3.0), 3)]
	for i: int in 3:
		var craft := order[posmod(all + floori(all / 3.0) + i, 3)]
		if n[craft] < n[best]:
			best = craft
	return best


## How much more gladly somebody does this than others do.
static func likes(s: Garrison.Soldier, does: int) -> float:
	match does:
		Garrison.Does.BOW:
			return 2.5 if s.bent == Craft.ARCHER else 1.0
		Garrison.Does.FLETCH:
			return 1.0 if s.craft == Craft.ARCHER else 0.0
		Garrison.Does.TEND:
			return 2.5 if s.craft == Craft.GUNNER else 1.0 if s.bent == Craft.GUNNER else 0.3
		Garrison.Does.TOP:
			return 1.6 if s.craft == Craft.ARCHER else 1.0
		Garrison.Does.BALLS:
			return 2.0 if s.bent == Craft.GUNNER else 1.0
		Garrison.Does.SHAFT:
			return 2.0 if s.bent == Craft.ARCHER else 1.0
	return 1.0


## What somebody does once every day, whatever else there is: a master makes arrows or takes a rag, one who wants to become
## an archer shoots.
static func chore(s: Garrison.Soldier) -> int:
	if s.bent == Craft.ARCHER:
		return Garrison.Does.FLETCH if s.craft else Garrison.Does.BOW
	return Garrison.Does.TEND if s.bent == Craft.GUNNER else -1


## So many ticks of it more. True = now they are a master.
static func learns(s: Garrison.Soldier, craft: int, ticks: int) -> bool:
	if craft == Craft.ARCHER:
		s.bow += ticks
	else:
		s.gun += ticks
	if s.craft or s.bent != craft or not s.ready() or (s.bow if craft == Craft.ARCHER else s.gun) < MASTER:
		return false
	s.craft = craft
	return true
