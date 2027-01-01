class_name ShipDef
extends Resource
## A kind of ship a shipyard can build for the settlement. Instances live in res://data/ships/*.tres (made by
## tools/make_data.gd); how it looks is a matter of the view.

@export var id: StringName
@export var display_name: String
## "Zamów …"
@export var ordered: String
@export_multiline var description: String
## Goods for each of the stages it is built in.
@export var stage_cost: Dictionary[StringName, int] = {}
## Goods it takes on board.
@export var hold: int = 0
## Half of the hull's width with the fenders (m).
@export var half_width: float = 2.1
## Half of its length (cells) and the water it needs (m).
@export var half_long: int = 6
@export var depth: float = 1.5
## Built in the big yard only; it moors at high decks.
@export var big := false
## On the stocks its middle is so much nearer to the water than that of other ships of its yard (m).
@export var seaward := 0.0
## The privilege without which nobody can order it (empty = none).
@export var privilege: StringName
## What merchants pay for goods from such a ship, against the usual price.
@export var renown := 1.0
## Crews of net houses sail it, or it carries surplus goods to the Old Continent, or it fetches letters from there.
@export var fishes := false
@export var trades := false
@export var mails := false
## It belongs to a merchant from far away (MerchantDef): nobody builds it here.
@export var foreign := false
## How far one sees from its mast (m).
@export var lookout := 240.0
## Barrels of tar for its hull (0 = it is never tarred).
@export var tar := 0
## Iron fittings that make its hold roomier (0 = it never gets any).
@export var fittings := 0
## Pieces of blue cloth for its sails (0 = they stay as they are).
@export var cloth := 0
## Guns it can get in its yard (0 = none; half of them on each side), what each stage of that takes, and barrels of
## powder in its magazine. A barrel is good for one broadside.
@export var guns := 0
@export var arms_cost: Dictionary[StringName, int] = {}
## It is built with its one big gun at the bow, which fires ahead and never leaves it; and what the last
## stage of building takes besides everything else.
@export var bow_gun := false
@export var last_cost: Dictionary[StringName, int] = {}
@export var powder := 0
## Compared with the others.
@export var speed := 1.0
## How much faster it turns than others of its length, with the governor at the helm and in a battle.
@export var nimble := 1.0
## For the governor at its helm: how much farther than others its crew reaches for crates in the water (m), and whether one
## can fish from its deck.
@export var hook := 0.0
@export var rod := false
## It sails in a storm as well.
@export var steady := false
## Nobody builds it: it is won (only one, and nobody takes its guns or its looks from it).
@export var prize := false
## Names offered to the player.
@export var names: Array[String] = []
