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

## Side of a region in metres (= cells of the 1 m building grid). Decision D12: 1024 later; the prototype
## starts small and grows after performance tests.
@export var region_size: int = 128
