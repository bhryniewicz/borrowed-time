# Przegrupowanie: pełny ekran (ilustracja zastępcza – Sprzątaczka przy kotle), po lewej na dole kartka z historyjką, po
# prawej trzy druki obok siebie jak u Pasera. Klik w druk = wybór (regroup_card.gd). Dane i akcje: run.phase.encounter
# i `regroup_pick` (encounter_screen.gd).
extends Control

const Card := preload("res://scripts/ui/encounter/regroup_card.gd")
const Regroup := preload("res://scripts/systems/encounters/regroup.gd")
const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const BG := &"regroup_bg"
const STORY := Rect2(108, 776, 600, 212)
const STORY_IN := Rect2(34, 54, 532, 132)  # napis na kartce
const STORY_PX := 22

var buttons: Array[Control] = []
var bg_zoom := 1.2  # tło przesunięte w lewo: postać mieści się obok druków
var _shell: Control


static func bg(_met: Dictionary) -> StringName:
	return BG


static func title(met: Dictionary) -> String:
	return met["data"]["name_key"]


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var options: Array = met["data"]["options"]
	var step := Card.BOX.x + Bits.TRADE_GAP
	var row := Vector2(options.size() * step - Bits.TRADE_GAP, Card.BOX.y)
	var at := Bits.sheet_at(row, Bits.TRADE_MID, Bits.TRADE_RIGHT)
	for i in options.size():
		var card := Card.new(options[i], at + Vector2(i * step, 0))
		card.pressed.connect(take.bind(i))
		add_child(card)
		buttons.append(card)
	_story(str(met["data"]["desc_key"]))
	if met["done"]:
		_finish(int(met["result"]["index"]), true)


func _story(key: String) -> void:
	var sheet := Bits.paper(Card.PAPER, STORY, true)
	sheet.name = "StorySheet"
	Bits.head(sheet, Bits.text("ENCOUNTER_REGROUP_CODE_FMT", {"n": 0}))
	var l := Bits.wrapped(Bits.text(key), STORY_PX, STORY_IN)
	l.name = "Story"
	sheet.add_child(l)
	add_child(sheet)


func busy() -> bool:
	return false


func take(index: int) -> void:
	if not _shell.call(&"decide", Regroup.ACTION, {"index": index}).is_empty():
		_finish(index, false)


func _finish(index: int, still: bool) -> void:
	for i in buttons.size():
		buttons[i].call(&"close", i == index, still)
