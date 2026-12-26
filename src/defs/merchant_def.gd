class_name MerchantDef
extends Resource
## A merchant from far away who calls at our harbour for a day or two: what their crew likes to eat and what they give for
## it. Instances live in res://data/merchants/*.tres (made by tools/make_data.gd); the ship and its flag are a matter of
## the view.

@export var id: StringName
@export var display_name: String
## "z Wysp Korzennych"
@export var home: String
## The ship (ShipDef, a foreign one), and what it is called.
@export var ship: StringName
@export var ship_name: String
@export_multiline var greeting: String
@export_multiline var farewell: String
## Goods their crew takes.
@export var wants: Array[StringName] = []
## What they give for them; now and then they pay in gold instead.
@export var gives: StringName
## Of the worth of our goods, how much they pay.
@export var rate := 0.8
