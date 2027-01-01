class_name BalanceConfig
extends Resource
## Game balance in one place (res://data/balance/balance_default.tres), tuned without touching code.
## Time: 1 tick = 1 game minute (docs/ARCHITECTURE.md, decision D5).

## Real seconds one game day lasts at 1× speed (7 minutes).
@export var day_real_seconds: float = 420.0
## Days in one season; a year has 4 seasons.
@export var days_per_season: int = 6
## Minute of the first day a new game starts at (06:00).
@export var start_minute_of_day: int = 360

@export_group("Work")
## Working hours of production buildings (minutes of the day): 06:00–20:00.
@export var work_start_minute: int = 360
@export var work_end_minute: int = 1200
## Days until a cut tree grows back.
@export var tree_regrow_days: int = 3

@export_group("Walking")
## Metres (cells) a person walks in a game minute on a meadow.
@export var walk_speed: float = 0.6
## How much one walk wears the ground and how much grows back each day (a path shows from about 40, a beaten one from 110).
@export var wear_per_walk: int = 6
@export var wear_regrow_per_day: int = 6
## The same for ground nobody walked on that day: forgotten paths turn to grass in a dozen days.
@export var wear_regrow_unused: int = 18

@export_group("Carrying")
## Goods one person carries at a time.
@export var carry_capacity: int = 8
## Goods a cart takes at a time, and how much faster than people it goes.
@export var cart_capacity: int = 32
@export var cart_pace: float = 1.5
## Piers and quays can stand where the water is this deep (m); later the capital teaches to build deeper.
@export var harbour_depth: float = 8.0

@export_group("Harbour")
## Days between two visits of ships.
@export var ship_gap_days: int = 6
## Worth of goods when bartering, and what part of it the merchant gives back in goods.
@export var trade_values: Dictionary[StringName, int] = {&"wood": 2, &"grain": 3, &"planks": 4, &"stone": 4, &"flour": 5, &"bread": 6, &"fish": 4, &"meat": 5, &"hide": 8, &"leather": 6, &"shoes": 14, &"coat": 26, &"berries": 3, &"mushrooms": 3, &"herbs": 3, &"nuts": 4, &"apples": 3, &"hops": 6, &"cider": 9, &"beer": 13, &"honey": 6, &"mead": 16, &"grapes": 4, &"wine": 15, &"raisins": 5, &"olives": 4, &"oil": 13, &"soap": 9, &"fresh_spices": 5, &"sachets": 8, &"woad": 3, &"blue_dye": 10, &"blue_cloth": 14, &"blue_coat": 40, &"gambeson": 20, &"arms": 26, &"gingerbread": 7, &"truffles": 18, &"amber": 20, &"salt": 5, &"salted_fish": 6, &"sauerkraut": 5, &"clay": 2, &"pots": 6, &"bricks": 4, &"tar": 7, &"coal": 4, &"ore": 4, &"iron": 11, &"powder": 24, &"cannon": 160, &"saltpetre": 6, &"dung": 1, &"tools": 18, &"fittings": 19, &"horse": 180, &"carrots": 3, &"onions": 4, &"beans": 4, &"pumpkins": 5, &"cabbages": 3, &"turnips": 2, &"eggs": 4, &"wool": 6, &"pancakes": 6, &"milk": 3, &"cheese": 7, &"spices": 16, &"glass": 12, &"seedlings": 10, &"gold": 10}
@export var trade_rate: float = 0.85

@export_group("Food")
## Goods people eat, in the order they are taken; and the minute of the day of the meal (20:30).
@export var foods: Array[StringName] = [&"berries", &"herbs", &"mushrooms", &"apples", &"grapes", &"olives", &"cabbages", &"carrots", &"turnips", &"beans", &"onions", &"pumpkins", &"nuts", &"eggs", &"milk", &"fish", &"meat", &"pancakes", &"gingerbread", &"bread", &"raisins", &"cheese", &"sauerkraut", &"salted_fish"]
@export var meal_minute: int = 1230

@export_group("Shoes")
## Days a pair of shoes lasts (some a little more, some less), and how much faster people walk in it.
@export var shoe_days: int = 24
@export var shoe_pace: float = 1.15

@export_group("Winter")
## Days a winter coat lasts (two winters). Without one people walk slower in winter, and rest one tick of so many at work
## outdoors.
@export var coat_days: int = 48
## And one of blue cloth (three winters).
@export var blue_coat_days: int = 72
@export var cold_pace: float = 0.9
## After an evening at a tavern people walk a little faster the next day, and every so many minutes of work count twice.
@export var rested_pace: float = 1.05
@export var rested_every: int = 10
@export var cold_rest_every: int = 10

@export_group("Population")
## Days from birth to adulthood (decision D5: about an hour of play at 1×, a day = 7 minutes).
@export var childhood_days: int = 8
## Days of adulthood before a citizen counts as an elder (no death: elders stay, D-vision).
@export var adulthood_days: int = 48
## Most children a family has.
@export var max_children: int = 3
## Daily chance that a family with room gets a child, and the shortest gap between children (days).
@export var birth_chance: float = 0.35
@export var birth_gap_days: int = 2
## Daily chance that a free woman and a free man become a couple (only with a free dwelling for them).
@export var pairing_chance: float = 0.5

