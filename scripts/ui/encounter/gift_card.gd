# Druk Daru – w całości przycisk (story_card.gd): u góry historyjka osoby, w środku co gracz dostaje, na dole pole
# stempla. Zwykła nagroda: ikona, ilość albo nazwa i opis przedmiotu. Perk (Mentor): ulepszenie posiadanego – nazwa, ta
# sama ikona dwa razy z podpisami POZIOM n → POZIOM n+1 i opis z obiema liczbami; nowy – jedna ikona i sam poziom.
extends "res://scripts/ui/encounter/story_card.gd"

const Gift := preload("res://scripts/systems/encounters/gift.gd")
const PERK_NAME := Rect2(PAD, 270, W, 40)
const PERK_NAME_PX := 30
const PERK_ICON := 84.0
const PERK_ICON_Y := 352.0
const PERK_DX := 132.0  # od środka druku do środka ikony
const NEW_AT := Vector2(312, 366)  # y ikony i nazwy nowego perka
const LEVEL := Vector2(394, 30)  # y, wysokość; u nowego niżej o LEVEL_NEW
const LEVEL_NEW := 10.0
const LEVEL_W := 180.0
const LEVEL_PX := 24
const ABOUT_MIN_PX := 16


func _init(d: Dictionary, at: Vector2, code: String) -> void:
	super(Bits.text(d["desc_key"]), at, code)
	name = "Gift"
	var r: Dictionary = d["reward"]
	if r["kind"] == Gift.PERK:
		_perk(r)
	else:
		_goods(r)


static func reward_text(r: Dictionary) -> String:
	match str(r["kind"]):
		Gift.ITEM, Gift.PERK:
			return Bits.text(r["name_key"])
		Gift.CRYSTAL:
			return Bits.crystals(r["crystal"], int(r["amount"]))
	return "+" + Bits.amount(r["kind"], int(r["amount"]))


func _goods(r: Dictionary) -> void:
	_put(Bits.text("ENCOUNTER_GIFT_GET"), HEAD_PX, Pal.SCAB_DEEP, HEAD)
	if r["kind"] == Gift.ITEM:
		_icon(str(r["icon_id"]), ICON, Vector2(MID, ICON_Y))
	else:
		_body.add_child(Bits.icon(r["kind"], str(r["crystal"]), ICON, Vector2(MID, ICON_Y)))
	_put(reward_text(r), NAME_PX, Pal.INK, NAME).name = "Reward"
	if r["kind"] == Gift.ITEM:
		_about(Bits.text(r["desc_key"], r["desc_args"]))
	elif r["kind"] == Gift.CRYSTAL:
		_about(MachinePanelTray.effect_of(StringName(str(r["crystal"])), &"mech"))


func _perk(r: Dictionary) -> void:
	var from := int(r["level_from"])
	_put(Bits.text("UI_PERK_PICK_UPGRADE" if from > 0 else "UI_PERK_PICK_NEW"), HEAD_PX, Pal.SCAB_DEEP, HEAD)
	if from == 0:
		_new_perk(r)
		return
	_put(reward_text(r), PERK_NAME_PX, Pal.INK, PERK_NAME).name = "Reward"
	for side: int in [-1, 1]:
		var n := from if side < 0 else int(r["level_to"])
		var x := MID + PERK_DX * side
		_icon(str(r["icon_id"]), PERK_ICON, Vector2(x, PERK_ICON_Y))
		_put(Bits.text("UI_PERK_PICK_LEVEL_FMT", {"n": n}), LEVEL_PX, Pal.INK if side < 0 else Pal.BLOOD,
			Rect2(x - LEVEL_W * 0.5, LEVEL.x, LEVEL_W, LEVEL.y)).name = "Level_%d" % n
	var to := Bits.arrow(Vector2(MID, PERK_ICON_Y))
	to.rotation = -PI * 0.5
	_body.add_child(to)
	_body.add_child(ChoiceChange.text(ChoiceChange.changed(r["desc_key"], r["desc_args_from"], r["desc_args"]),
		ABOUT, ABOUT_PX, ABOUT_MIN_PX, true))


func _new_perk(r: Dictionary) -> void:
	_icon(str(r["icon_id"]), PERK_ICON, Vector2(MID, NEW_AT.x))
	_put(reward_text(r), PERK_NAME_PX, Pal.INK, Rect2(PAD, NEW_AT.y, W, PERK_NAME.size.y)).name = "Reward"
	_put(Bits.text("UI_PERK_PICK_LEVEL_FMT", {"n": r["level_to"]}), LEVEL_PX, Pal.BLOOD,
		Rect2(PAD, LEVEL.x + LEVEL_NEW, W, LEVEL.y)).name = "Level_%d" % int(r["level_to"])
	_about(Bits.text(r["desc_key"], r["desc_args"]))
