# Dar: jeden druk – kto to, co mówi, nagroda (ikona i ilość albo przedmiot z opisem) i ODBIERZ. Po odebraniu pieczątka.
# Kto odejdzie bez klikania, i tak dostaje nagrodę (logika). Dane i akcje: run.phase.encounter i `gift_take`.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Gift := preload("res://scripts/systems/encounters/gift.gd")
const TITLE := "UI_CHOICE_GIFT"
const BG := &"journal_bg"  # ZASTĘPCZE: kancelaria z Dziennika
const PAPER := &"form_credit_warning"
const SHEET := Rect2(260, 200, 880, 420)
const ICON := 76.0
const TEXT_X := 160.0

var buttons: Array[PlaqueButton] = []
var _shell: Control
var _sheet: Control


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var d: Dictionary = met["data"]
	var r: Dictionary = d["reward"]
	_sheet = Bits.paper(PAPER, SHEET)
	_sheet.name = "Gift"
	add_child(_sheet)
	var w := SHEET.size.x
	_sheet.add_child(Bits.line(tr("UI_FORM_COMPANY"), Bits.HEAD_PX, Pal.BONE, Rect2(36, 34, w - 72, 24)))
	_sheet.add_child(Bits.line(tr(d["name_key"]), 42, Pal.INK, Rect2(36, 74, w - 72, 60), true))
	_sheet.add_child(Bits.Deal.typed("„%s”" % tr(d["desc_key"]) if TranslationServer.get_locale().begins_with("pl")
		else "“%s”" % tr(d["desc_key"]), 28, Pal.INK, Rect2(36, 156, w - 72, 76)))
	_sheet.add_child(Bits.icon(Bits.CRYSTAL, r["crystal"], ICON, Vector2(88, 316)) if r["kind"] == Gift.CRYSTAL
		else (_item_icon(r) if r["kind"] == Gift.ITEM else Bits.icon(r["kind"], "", ICON, Vector2(88, 316))))
	var name_l := Bits.line(reward_text(r), 38, Pal.INK, Rect2(TEXT_X, 288, 390, 56), true)
	name_l.name = "Reward"
	_sheet.add_child(name_l)
	var about := ""
	if r["kind"] == Gift.ITEM:
		about = tr(r["desc_key"]).format(r["desc_args"])
	elif r["kind"] == Gift.CRYSTAL:
		about = MachinePanelTray.effect_of(StringName(str(r["crystal"])), &"mech")
	if about != "":
		name_l.position.y = 252
		_sheet.add_child(Bits.Deal.typed(about, 20, Pal.INK, Rect2(TEXT_X, 306, 390, 78)))
	var b := PlaqueButton.make_plain(tr("ACTION_GIFT_TAKE"), Vector2(270, 64), true)
	b.name = "Take"
	b.position = Vector2(576, 284)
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


func _item_icon(r: Dictionary) -> TextureRect:
	var t := UiAssets.boxed(StringName(str(r["icon_id"])), Vector2.ONE * ICON)
	t.position = Vector2(88, 316) - t.size * 0.5
	return t


func take() -> void:
	if not _shell.call(&"decide", Gift.ACTION, {}).is_empty():
		_finish(false)


func _finish(still: bool) -> void:
	buttons[0].visible = false
	Bits.stamp(_sheet, &"undevil_stamp", Rect2(600, 236, 230, 150), still)
