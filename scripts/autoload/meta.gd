# Stan trwaly miedzy zyciami. Logika od M5.
extends Node

var scars: int = 0
var years: int = 0
var lives: int = 0
var perks: Array[StringName] = []
var schematics: Array[StringName] = []
var keys: Array[StringName] = []
var chronicle: Array[StringName] = []
var stats: Dictionary = {}


## Numer biezacego zycia (1 = pierwsze); lives = zycia zakonczone.
func current_life() -> int:
	return lives + 1
