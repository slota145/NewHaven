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

