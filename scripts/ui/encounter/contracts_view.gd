# Dział umów (tylko pod „?”; autor 30.12.2026: event zamiast karteczki w sali, bez hazardu): pełny ekran z urzędnikiem,
# po prawej jeden druk (contracts_card.gd). Odmowa = wyjście paskiem trasy. Dane i akcje: run.phase.encounter,
# `contracts_sign`. Kara `decree` wzywa Kontrolę: jej oprawę i wybór Rozporządzenia kładzie nad tym ekranem
# ControllerVisitFlow, a pasek trasy puszcza dalej dopiero po wyborze (`run.phase.can_advance`).
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Card := preload("res://scripts/ui/encounter/contracts_card.gd")
const Contracts := preload("res://scripts/systems/encounters/contracts.gd")
const BG := &"credit_hour_bg"

var buttons: Array[Control] = []
var card: Card
var _shell: Control


static func bg(_met: Dictionary) -> StringName:
	return BG


static func title(met: Dictionary) -> String:
	return met["data"]["name_key"]


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	card = Card.new(met["data"], Bits.sheet_at(Card.BOX), Bits.text("ENCOUNTER_CONTRACTS_CODE"))
	card.chosen.connect(sign_term)
	add_child(card)
	buttons.assign(card.fields)
	if met["done"]:
		card.finish(int(met["result"]["index"]), true)


func busy() -> bool:
	return false


func sign_term(index: int) -> void:
	var r: Dictionary = _shell.call(&"decide", Contracts.ACTION, {"index": index})
	if not r.is_empty():
		card.finish(int(r["index"]), false)
