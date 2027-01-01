class_name RoadPlan
extends RefCounted
## What drawing a road from one cell to another would do (RoadSystem.plan): for the preview and for building.

## Cells that change -> what they become (RoadSystem.Kind; NONE = the road goes away).
var cells: Dictionary[int, int] = {}
## Height of the deck of new bridge cells, in centimetres.
var decks: Dictionary[int, int] = {}
## Cells the road cannot take (buildings, big rocks, the campfire); it goes on behind them.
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
## A pier or a quay: the level part (cells) and the deepest water under it (m).
var area := Rect2i()
var depth := 0.0
## The pier was to go on, but the water is too deep there.
var shortened := false
## New values of RoadSystem.flush.
var flush: Dictionary[int, int] = {}
## Cells by a deck of the other height: with stairs, or standing against the wall.
var stairs: Dictionary[int, bool] = {}
var walls: Dictionary[int, bool] = {}
## A tower of the castle that would stand there, towers that go, and the cells of the stroke that takes walls away.
var tower: CastleTower
var towers: Array[CastleTower] = []
## All parts of a gate (the first is `tower`), or a postern; by how many eighths the player turns it at a time.
var parts: Array[CastleTower] = []
var postern: CastleTowers.Postern
var turn_step := 1
## A moat: heights to dig to (steps), where roads get a bridge (cell -> it runs along x), and whether water comes in (MoatSystem._will_fill).
var levels: Dictionary[int, int] = {}
var crossing: Dictionary[int, bool] = {}
var water := 0
var stroke: Dictionary[int, bool] = {}
var problem := 0
