# Mały wskaźnik Podejrzenia w Piwnicy (lewy dolny róg, nad paskiem perków): „KONTROLA +N%” i pasek. Widać go tylko,
# gdy działają umowy na boku; w dymku lista umów, szansa na zakręcenie i umowa, która przepadnie. Gdy kontroler
# unieważni umowę, na VOID_S sekund bez nakładek staje tu stempel „UMOWA UNIEWAŻNIONA” z jego kwestią.
# Czyta run.side_deals, nic nie liczy.
extends Control

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const SuspicionMeter := preload("res://scripts/ui/side_deal/side_deal_meter.gd")
const SIZE := Vector2(236, 52)
const LEFT := 24.0
const BOTTOM := 140.0  # nad paskiem perków (PerkStrip)
const BAR := Rect2(12, 33, 212, 9)
const VOID_S := 6.0
const VOID_W := 560.0

var _deals: Dictionary = {}
var _label: Label
var _note: PanelContainer  # unieważnienie
var _note_left := 0.0
var _sig := ""


func _init() -> void:
	name = "SuspicionHud"
	size = SIZE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = LEFT
	offset_right = LEFT + SIZE.x
	offset_top = -BOTTOM - SIZE.y
	offset_bottom = -BOTTOM
	mouse_filter = Control.MOUSE_FILTER_PASS
	self_modulate.a = 0.0


func _ready() -> void:
	_label = LevelPaper.ink("", 16, Pal.BONE, Rect2(12, 7, SIZE.x - 24, 22))
	add_child(_label)
	EventBus.side_deal_voided.connect(_on_voided)
	for s: Signal in [EventBus.life_started, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: _drop_note())


func shown() -> bool:
	return self_modulate.a > 0.0


## Co klatkę z Piwnicy: run.side_deals.
func sync(deals: Dictionary, delta: float) -> void:
	_deals = deals
	var on := float(deals.get("suspicion", 0.0)) > 0.0
	self_modulate.a = 1.0 if on else 0.0
	_label.visible = on
	mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_IGNORE
	var sig := "%s|%s|%s" % [deals.get("suspicion", 0.0), deals.get("at_risk", ""), TranslationServer.get_locale()]
	if sig != _sig:
		_sig = sig
		if on:
			_label.text = Bits.text("SIDE_UI_SUSPICION_FMT", {"pct": roundi(float(deals["suspicion"]))})
			tooltip_text = _tip()
		queue_redraw()
	if _note != null and GameAPI.overlay() == &"" and not GameAPI.menu_open:
		_note.visible = true
		_note_left -= delta
		if _note_left <= 0.0:
			_drop_note()


func _tip() -> String:
	var out: Array[String] = [tr("SIDE_UI_SIGNED_LIST")]
	for s: Dictionary in _deals["signed"]:
		out.append("- %s (+%d%%)" % [tr(str(s["name_key"])), roundi(float(s["risk_pct"]))])
		if str(s["id"]) == str(_deals["at_risk"]):
			out.append("  " + tr("SIDE_UI_VOIDABLE"))
	out.append(Bits.text("SIDE_UI_CHANCE_NOW_FMT", {"a": Bits.chance(float(_deals["controller_chance"]))}))
	return "\n".join(out)


func _on_voided(p: Dictionary) -> void:
	_drop_note()
	var key := str(Run.side_deals.offer_def(str(p["id"])).get("name_key", ""))
	_note = UiTip.panel()
	_note.name = "Voided"
	var box := UiBits.vbox(4)
	var head := UiTip.head(tr("SIDE_UI_VOIDED"))
	head.add_theme_color_override(&"font_color", Pal.BLOOD)
	box.add_child(head)
	var n := int(p.get("depth", 0)) + (Run.side_deals.voided as Array).size()
	box.add_child(UiTip.text(Bits.text("SIDE_VOID_%d" % (posmod(n, Bits.LINES) + 1), {"name": tr(key)}), VOID_W))
	_note.add_child(box)
	_note.visible = false  # pokaże się po wizycie
	add_child(_note)
	_note.reset_size()
	_note.position = Vector2(0, -_note.size.y - 12.0)
	_note_left = VOID_S


func _drop_note() -> void:
	if _note != null:
		_note.queue_free()
		_note = null


func _draw() -> void:
	draw_rect(Rect2(Vector2(4, 4), SIZE), Pal.INK)
	draw_rect(Rect2(Vector2.ZERO, SIZE), Pal.VOID)
	draw_rect(Rect2(Vector2.ONE * 3, SIZE - Vector2.ONE * 6), Pal.VOID_2)
	if float(_deals.get("suspicion", 0.0)) > 0.0:
		SuspicionMeter.draw_bar(self, BAR, _deals)
