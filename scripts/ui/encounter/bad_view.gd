# Zły event (tylko pod „?”): pełny ekran z ilustracją autora, po prawej jeden druk (bad_card.gd). Kto odejdzie bez
# decyzji, i tak ponosi stratę (logika). Dane i akcje: run.phase.encounter, `encounter_accept`, `encounter_pay`.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Card := preload("res://scripts/ui/encounter/bad_card.gd")
const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
## rodzaj → tło; kolejność = numer druku (Z-1…Z-4)
const BGS := {
	"saboteur": &"encounter_bad_saboteur_bg",
	"capsule_escape": &"encounter_bad_escape_bg",
	"broken_drum": &"encounter_bad_drum_bg",
	"clockmaker": &"encounter_bad_clockmaker_bg",
}

var buttons: Array[Control] = []  # [druk] albo [płacę, godzę się]
var card: Card
var _shell: Control
var _kind := ""


static func bg(met: Dictionary) -> StringName:
	return BGS[met["kind"]]


static func title(met: Dictionary) -> String:
	return met["data"]["name_key"]


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	_kind = str(met["kind"])
	var can_pay: bool = _shell.call(&"actions", Bad.ACTION_PAY).any(func(a: Dictionary) -> bool: return a["enabled"])
	card = Card.new(_kind, met["data"], Bits.sheet_at(Card.BOX), Bits.text("ENCOUNTER_BAD_CODE_FMT",
		{"n": BGS.keys().find(_kind) + 1}), can_pay or met["done"])
	card.pressed.connect(decide.bind(false))
	card.chosen.connect(decide)
	add_child(card)
	buttons.assign(card.signs if not card.signs.is_empty() else [card])
	if met["done"]:
		card.finish(_kind, met["result"], true)


func busy() -> bool:
	return false


func decide(pays: bool) -> void:
	var r: Dictionary = _shell.call(&"decide", Bad.ACTION_PAY if pays else Bad.ACTION, {})
	if not r.is_empty():
		card.finish(_kind, r, false)
