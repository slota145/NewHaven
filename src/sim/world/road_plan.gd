class_name RoadPlan
extends RefCounted
## What drawing a road from one cell to another would do (RoadSystem.plan): for the preview and for building.

## Cells that change -> what they become (RoadSystem.Kind; NONE = the road goes away).
var cells: Dictionary[int, int] = {}
## Height of the deck of new bridge cells, in centimetres.
var decks: Dictionary[int, int] = {}
## Cells the road cannot take (buildings, the campfire); it goes on behind them.
var blocked: Array[int] = []
## The road runs along x (otherwise along z): planks lie across.
var along_x := true
## Where it really goes: near a wall of the grid and over water the line is straightened.
var from := Vector2i.ZERO
var to := Vector2i.ZERO
var cost: Dictionary[StringName, int] = {}
## Metres of road and of bridge in it.
var length := 0
var bridge_length := 0
var problem := 0
