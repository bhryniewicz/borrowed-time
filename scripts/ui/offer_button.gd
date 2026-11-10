# Przycisk oferty schematu na dolnym pasku Piwnicy (M5; komponent FinePrintOffer – `.bt-fpo`, wariant schematu, W2:
# obok dymka demona). Widoczny, gdy `snapshot.run.schematics.offer` niepusta i okno oferty zamknięte: pieczęć tuszu
# ×3, `SCHEMATIC OFFER`, `CLICK TO SEE`, pasek pozostałego czasu (`offer.left_s` / ttl z danych),
# `0:20`. Klik → `decide(open_offer)`. Nic nie liczy.
class_name OfferButton
extends PanelContainer

const BAR := Vector2(200, 8)

var _bar_fill: ColorRect
var _time: Label
var _sig := ""


func _ready() -> void:
	TutorialHint.tag(self, "offer_button")
	add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID, 4, Vector4(12, 8, 12, 8), Pal.SCAB))
	var row := UiBits.hbox(10)
	var ic := CenterContainer.new()
	ic.custom_minimum_size = Vector2(40, 0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(UiAssets.sprite(&"schem_seal", 3))
	row.add_child(ic)
	var col := UiBits.vbox(6)
	col.add_child(UiBits.label(tr("UI_OFFER_BTN"), &"LabelTitle"))
	col.add_child(UiBits.label(tr("UI_OFFER_BTN_SUB"), &"LabelLabel", Pal.FLESH))
	var bar := SchemBits.box(Pal.VOID_2, 2, Vector4.ZERO)
	bar.custom_minimum_size = BAR
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill = ColorRect.new()
	_bar_fill.color = Pal.FLESH
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.anchor_bottom = 1.0
	holder.add_child(_bar_fill)
	bar.add_child(holder)
	col.add_child(bar)
	row.add_child(col)
	_time = UiBits.label("", &"LabelTitle")
	row.add_child(_time)
	add_child(row)
	RoomBits.clickable(self, func() -> void: GameAPI.decide({"id": "open_offer"}))
	visible = false


func _process(_delta: float) -> void:
	var offer: Dictionary = {}
	var fine_print := false
	if Run.is_alive:
		var snap := Run.snapshot()
		offer = (snap.get("schematics", {}) as Dictionary).get("offer", {})
		# M8: oferta schematu i Drobny Druk nie nakładają się – przy `fine_print` stoi FinePrintButton
		fine_print = str(((snap.get("demon", {}) as Dictionary).get("offer", {}) as Dictionary).get("type", "")) \
			== "fine_print"
	var on := not offer.is_empty() and Run.screen() == &"" and not fine_print
	var left := float(offer.get("left_s", 0.0))
	var sig := "%s|%d" % [on, ceili(left)]
	if sig == _sig:
		return
	_sig = sig
	visible = on
	var ttl := float(DB.balance.get_value("schematics.offer_ttl_s", 1.0))
	_bar_fill.anchor_right = clampf(left / maxf(ttl, 1.0), 0.0, 1.0)
	_time.text = RoomBits.mmss(left)
