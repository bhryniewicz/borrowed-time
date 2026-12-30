# Dar: jeden pionowy druk po prawej – kto to, co mówi, nagroda (ikona i ilość albo przedmiot z opisem) i ODBIERZ.
# Po odebraniu pieczątka. Kto odejdzie bez klikania, i tak dostaje nagrodę (logika). Dane i akcje:
# run.phase.encounter i `gift_take`.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Gift := preload("res://scripts/systems/encounters/gift.gd")
const TITLE := "UI_CHOICE_GIFT"
const BG := &"journal_bg"  # ZASTĘPCZE: kancelaria z Dziennika
const BG_FOCUS := Vector2(0.5, 1.0)
const PAPER := &"form_worker_card"
const SHEET := Rect2(1444, 280, 440, 640)
const PAD := 36.0
const W := 368.0
const ICON := 96.0
const ICON_AT := Vector2(220, 320)
const BUTTON := Rect2(85, 532, 270, 64)
const STAMP := Rect2(105, 482, 230, 150)

var buttons: Array[PlaqueButton] = []
var _shell: Control
var _sheet: Control


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var d: Dictionary = met["data"]
	var r: Dictionary = d["reward"]
	_sheet = Bits.paper(PAPER, SHEET, true)
	_sheet.name = "Gift"
	add_child(_sheet)
	var mid := HORIZONTAL_ALIGNMENT_CENTER
	_sheet.add_child(Bits.line(tr("UI_FORM_COMPANY"), Bits.HEAD_PX, Pal.BONE, Rect2(PAD, 23, W, 25), true))
	_sheet.add_child(Bits.line(tr(d["name_key"]), 36, Pal.INK, Rect2(PAD, 72, W, 56), true, mid))
	_wrapped(("„%s”" if TranslationServer.get_locale().begins_with("pl") else "“%s”") % tr(d["desc_key"]), 24,
		Rect2(PAD, 136, W, 112))
	_sheet.add_child(_reward_icon(r))
	var name_l := Bits.line(reward_text(r), 34, Pal.INK, Rect2(PAD, 382, W, 48), true, mid)
	name_l.name = "Reward"
	_sheet.add_child(name_l)
	var about := ""
	if r["kind"] == Gift.ITEM:
		about = tr(r["desc_key"]).format(r["desc_args"])
	elif r["kind"] == Gift.CRYSTAL:
		about = MachinePanelTray.effect_of(StringName(str(r["crystal"])), &"mech")
	if about != "":
		_wrapped(about, 20, Rect2(PAD, 432, W, 88))
	var b := PlaqueButton.make_plain(tr("ACTION_GIFT_TAKE"), BUTTON.size, true)
	b.name = "Take"
	b.position = BUTTON.position
	b.pressed.connect(take)
	_sheet.add_child(b)
	buttons.append(b)
	if met["done"]:
		_finish(true)


func busy() -> bool:
	return false


static func reward_text(r: Dictionary) -> String:
	match str(r["kind"]):
		Gift.ITEM:
			return Bits.text(r["name_key"])
		Gift.CRYSTAL:
			return Bits.crystals(r["crystal"], int(r["amount"]))
	return "+" + Bits.amount(r["kind"], int(r["amount"]))


func _reward_icon(r: Dictionary) -> TextureRect:
	if r["kind"] != Gift.ITEM:
		return Bits.icon(r["kind"], str(r.get("crystal", "")), ICON, ICON_AT)
	var t := UiAssets.boxed(StringName(str(r["icon_id"])), Vector2.ONE * ICON)
	t.position = ICON_AT - t.size * 0.5
	return t


## Zdanie łamane na wiersze, wyśrodkowane w polu.
func _wrapped(s: String, px: int, r: Rect2) -> void:
	var l := Bits.Deal.typed(s, px, Pal.INK, r)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


func take() -> void:
	if not _shell.call(&"decide", Gift.ACTION, {}).is_empty():
		_finish(false)


func _finish(still: bool) -> void:
	buttons[0].visible = false
	Bits.stamp(_sheet, &"undevil_stamp", STAMP, still)
