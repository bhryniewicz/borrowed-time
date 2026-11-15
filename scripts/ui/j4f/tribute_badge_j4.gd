# Licznik Daniny stale na polu Piwnicy (D246, feedback 14.11 – Q-292): plakietka w prawym górnym rogu pola (lustro
# timera fali nad Zsypem z lewej), żeby gracz widział, kiedy demon przyjdzie po daninę, i zdążył odłożyć Krew/Dusze.
#   kielich `icon_tribute` (v3, `_reduced` przy krwi ograniczonej) | `TRIBUTE` (hd-label) + czas `1:12` (hd-plaque)
#   pod spodem pasek 6 px: ile cyklu minęło (`progress` 0–1, `flesh` = piasek/czas; krawędź `ink`)
# Stany (ze snapshotu `run.tribute`, API.md §4.13): zwykły – ramka `ink` 3 + `scab` 2, czas `bone`;
# `announced` (ostatnie `announce_s` = 30 s) – ramka `alarm`, napis `TRIBUTE SOON`, czas i pasek `alarm`, ramka miga
# co 0,5 s `alarm` ↔ `scab` (kolor nie jest jedynym nośnikiem – zmienia się napis); `demanded` – `PAY NOW`, czas do
# końca okna (`deadline_s`), pasek = pozostały czas okna (`left_s / total_s`). Danina wyłączona (`enabled` false) –
# ukryta. „Ogranicz ruch”: bez migania (ramka stale `alarm`). UI nic nie liczy – liczby ze stanu.
# D256 (Q-317): dług Daniny (Godzina na Kredyt, Długa Noc) – pod paskiem wiersz `DEBT ×1.5 · 2` (`debt_next_mult`,
# `debt_left`) + tyle kwadracików `scab` (obrys `ink`), ile Danin z narzutem zostało; w trakcie żądania z narzutem
# (`debt_mult` > 1) – `DEBT ×1.5 · NOW`. Kolor nie jest jedynym nośnikiem (napis + liczba kwadracików).
class_name J4TributeBadge
extends Control

const MARGIN := Vector2(24, 20)  # od prawej i górnej krawędzi pola (PlayField)
const ICON := Vector2(36, 42)
const BAR_H := 6
const BLINK_S := 0.5
const MIN_W := 188  # stała szerokość – czas `m:ss` nie przesuwa ramki

var _box: J4Box
var _icon: TextureRect
var _head: Label
var _time: Label
var _bar: Control
var _frac := 0.0
var _bar_col := Pal.FLESH
var _state := ""
var _blink_t := 0.0
var _blink_on := true
var _blood_mode := &""
var _debt_row: HBoxContainer
var _debt_l: Label
var _debt_pips: Control
var _debt_n := 0
var _debt_sig := ""
const PIP := 8


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID, 3, Vector4(10, 6, 12, 8))
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.custom_minimum_size = Vector2(MIN_W, 0)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_icon = UiAssets.boxed(&"icon_tribute", ICON)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	var col := UiBits.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head = J4Bits.label(tr("UI_TRIBUTE_BADGE"), &"LabelLabel", Pal.BONE_SHADE)
	col.add_child(_head)
	_time = J4Bits.label("0:00", &"LabelPlaque", Pal.BONE)
	col.add_child(_time)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, BAR_H)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(func() -> void:
		_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), Pal.INK)
		var w := floorf((_bar.size.x - 2.0) * _frac)
		if w > 0.0:
			_bar.draw_rect(Rect2(Vector2(1, 1), Vector2(w, _bar.size.y - 2.0)), _bar_col))
	col.add_child(_bar)
	_debt_row = UiBits.hbox(6)
	_debt_row.visible = false
	_debt_l = J4Bits.label("", &"LabelLabel", Pal.BONE)
	_debt_row.add_child(_debt_l)
	_debt_pips = Control.new()
	_debt_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debt_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_debt_pips.draw.connect(func() -> void:
		for i in _debt_n:
			var r := Rect2(Vector2(i * (PIP + 3), 0), Vector2(PIP, PIP))
			_debt_pips.draw_rect(r, Pal.INK)
			_debt_pips.draw_rect(r.grow(-2), Pal.SCAB))
	_debt_row.add_child(_debt_pips)
	col.add_child(_debt_row)
	row.add_child(col)
	_box.add_child(row)
	add_child(_box)
	_box.resized.connect(_place)
	var par := get_parent() as Control
	if par != null:
		par.resized.connect(_place)
	visible = false


## Co klatkę z warstwy Piwnicy: snapshot `run` (pole `tribute`).
func sync(snap: Dictionary, delta: float) -> void:
	var t: Dictionary = snap.get("tribute", {})
	var on := not t.is_empty() and bool(t.get("enabled", true))
	if visible != on:
		visible = on
	if not on:
		return
	_place()  # pole rośnie przy innych proporcjach ekranu (aspect expand) – prawy górny róg co klatkę
	if Settings.blood_mode != _blood_mode:
		_blood_mode = Settings.blood_mode
		UiAssets.fit(_icon, UiAssets.blood_variant(&"icon_tribute"), ICON)
	var st := "demanded" if bool(t.get("demanded", false)) else ("announced" if bool(t.get("announced", false)) \
		else "idle")
	var secs := float(t.get("deadline_s", 0.0)) if st == "demanded" else float(t.get("next_in_s", 0.0))
	var txt := Hourglass.format_seconds(ceili(secs))
	if _time.text != txt:
		_time.text = txt
	var f := clampf(float(t.get("left_s", 0.0)) / float(t.get("total_s", 1.0)), 0.0, 1.0) \
		if st == "demanded" and float(t.get("total_s", 0.0)) > 0.0 else clampf(float(t.get("progress", 0.0)), 0.0, 1.0)
	if not is_equal_approx(f, _frac):
		_frac = f
		_bar.queue_redraw()
	_sync_debt(t, st)
	if st != _state:
		_state = st
		_blink_t = 0.0
		_blink_on = true
		_apply_state()  # podpowiedź (cykl + dług) ustawia _sync_debt – sygnatura zawiera stan
	if st != "idle" and not Settings.reduce_motion:
		_blink_t += delta
		if _blink_t >= BLINK_S:
			_blink_t -= BLINK_S
			_blink_on = not _blink_on
			_set_ring(Pal.ALARM if _blink_on else Pal.SCAB)


## D256: tekst długu ze snapshotu `run.tribute` – `DEBT ×1.5 · 2` (kolejne Daniny z narzutem) albo `DEBT ×1.5 · NOW`
## (bieżące żądanie z narzutem); "" – bez długu. Wspólny dla plakietki i Lady.
static func debt_text(t: Dictionary) -> String:
	var left := int(t.get("debt_left", 0))
	if left > 0:
		return TranslationServer.translate("UI_TRIBUTE_DEBT_FMT").format({
			"m": TextFmt.fmt(float(t.get("debt_next_mult", 1.0)), "mult"), "n": left})
	if bool(t.get("demanded", false)) and float(t.get("debt_mult", 1.0)) > 1.0:
		return TranslationServer.translate("UI_TRIBUTE_DEBT_NOW_FMT").format({
			"m": TextFmt.fmt(float(t.get("debt_mult", 1.0)), "mult")})
	return ""


func _sync_debt(t: Dictionary, st: String) -> void:
	var txt := debt_text(t)
	var sig := "%s|%s" % [txt, st]
	if sig == _debt_sig:
		return
	_debt_sig = sig
	_debt_row.visible = txt != ""
	_debt_l.text = txt
	_debt_n = int(t.get("debt_left", 0))
	_debt_pips.custom_minimum_size = Vector2(maxi(0, _debt_n * (PIP + 3) - 3), PIP)
	_debt_pips.queue_redraw()
	_box.tooltip_text = tr("UI_TRIBUTE_BADGE_TIP_FMT").format({"every": Hourglass.format_seconds(
		ceili(float(t.get("cycle_s", t.get("interval_s", 0.0)))))})
	if txt != "":
		_box.tooltip_text += "\n" + tr("UI_TRIBUTE_DEBT_TIP_FMT").format({"n": maxi(1, _debt_n),
			"pct": TextFmt.fmt(float(t.get("debt_next_mult" if _debt_n > 0 else "debt_mult", 1.0)), "over_pct")})


func _apply_state() -> void:
	var hot := _state != "idle"
	_head.text = tr({"idle": "UI_TRIBUTE_BADGE", "announced": "UI_TRIBUTE_BADGE_SOON",
		"demanded": "UI_TRIBUTE_BADGE_DUE"}[_state])
	_head.add_theme_color_override(&"font_color", Pal.BONE if hot else Pal.BONE_SHADE)
	_time.add_theme_color_override(&"font_color", Pal.ALARM if hot else Pal.BONE)
	_bar_col = Pal.ALARM if hot else Pal.FLESH
	_bar.queue_redraw()
	_set_ring(Pal.ALARM if hot else Pal.SCAB)


func _set_ring(c: Color) -> void:
	_box.rings = [[Pal.INK, 3], [c, 2]]
	_box.restyle()


## Prawy górny róg rodzica (PlayField – rośnie przy innych proporcjach ekranu).
func _place() -> void:
	var p := get_parent() as Control
	if p == null or _box == null:
		return
	var at := Vector2(roundf(p.size.x - MARGIN.x - _box.size.x), MARGIN.y)
	if _box.position != at:
		_box.position = at


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _head != null and _state != "":
		_apply_state()
