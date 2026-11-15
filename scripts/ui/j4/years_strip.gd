# YearsStripJ4 – cienki pasek Lat do Progu pod rzędem małych walut Piwnicy v4 (decyzja autora 14.11.2026, feedback
# 14.11): gracz widzi, kiedy przyjdą kolejne Kajdany. Kompaktowa wersja YearsBar (HUD M9) bez nagłówka, oka i rzędu
# Kajdan. Rysunek (całe piksele, UI pikselowe): obrys `void` 1 + krawędź `ink` 2, wnętrze `void-2`, wypełnienie
# `blood` z blikiem `alarm` 1 px; kreski progów Kajdan `bone` 2 px wystające 2 px nad i pod pasek (zaliczone – `scab`),
# Pieczęć na najbliższej kresce (`seal_armed`) – blok `scab` z „woskiem” `bone`; Próg – kreska `bone` na końcu.
# Dane: `set_view(v)` – widok `run.years_state` (API.md §4.7): `years`, `threshold`, `stages[] {pct, years, count,
# done, label_key}` (rezerwa `stage_pcts` / `stages_done`), `seal_armed`. Liczba kresek = liczba etapów ze stanu –
# żadnych progów w kodzie. Podpowiedź: `YEARS n / Próg` + etap po etapie (nazwa · % · lata · liczba Kajdan).
# UI nic nie liczy poza położeniem kreski (ułamek × szerokość).
class_name YearsStripJ4
extends Control

const H := 14  # z kreskami; sam pasek BAR_H + obrys
const BAR_H := 6
const FRAME := 3  # void 1 + ink 2
const TICK_W := 2
const TICK_OUT := 2  # kreska wystaje nad i pod pasek

var view: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(0, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)


func set_view(v: Dictionary) -> void:
	if v == view:
		return
	view = v.duplicate(true)
	_tooltip()
	_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_tooltip()


## Etapy ze stanu: [{pct, years, count, done, stage, label_key}] – `stages[]`, bez niego z list równoległych.
func stages() -> Array:
	var st: Array = view.get("stages", [])
	if not st.is_empty():
		return st
	var out: Array = []
	var pcts: Array = view.get("stage_pcts", []) if view.get("stage_pcts", []) is Array else []
	var done: Array = view.get("stages_done", [])
	var yrs: Array = view.get("stage_years", [])
	var cnts: Array = view.get("stage_counts", [])
	for i in pcts.size():
		out.append({"stage": i + 1, "pct": float(pcts[i]), "done": i < done.size() and bool(done[i]),
			"years": yrs[i] if i < yrs.size() else 0, "count": cnts[i] if i < cnts.size() else 0})
	return out


func _tooltip() -> void:
	var threshold := int(view.get("threshold", 0))
	if threshold <= 0:
		tooltip_text = ""
		return
	var lines: Array[String] = [tr("UI_YEARS_THRESHOLD_FMT").format(
		{"n": int(floor(float(view.get("years", 0.0)))), "max": threshold})]
	for s: Dictionary in stages():
		var n := int(s.get("stage", 0))
		var key := str(s.get("label_key", ShackleBits.stage_key(view, n)))
		lines.append("%s · %s" % [ShackleBits.unrest_name(n, key),
			tr("UI_YEARS_STAGE_TIP_FMT").format({"pct": roundi(float(s.get("pct", 0.0)) * 100.0),
			"n": int(s.get("years", 0)), "count": int(s.get("count", 0))})])
	if bool(view.get("seal_armed", false)):
		lines.append(tr("UI_SEAL_NEXT"))
	tooltip_text = "\n".join(lines)


func _layout() -> void:
	UiBits.clear(self)
	var w := floorf(size.x)
	var threshold := float(view.get("threshold", 0))
	visible = threshold > 0.0
	if not visible or w < 2.0 * FRAME:
		return
	var top := float(TICK_OUT)
	add_child(CardBits.rect(Pal.VOID, Vector2(0, top), Vector2(w, BAR_H + 2 * FRAME)))
	add_child(CardBits.rect(Pal.INK, Vector2(1, top + 1), Vector2(w - 2, BAR_H + 2 * FRAME - 2)))
	var iw := w - 2 * FRAME
	var iy := top + FRAME
	add_child(CardBits.rect(Pal.VOID_2, Vector2(FRAME, iy), Vector2(iw, BAR_H)))
	var frac := clampf(float(view.get("years", 0.0)) / threshold, 0.0, 1.0)
	var fw := floorf(iw * frac)
	if fw > 0.0:
		add_child(CardBits.rect(Pal.BLOOD, Vector2(FRAME, iy), Vector2(fw, BAR_H)))
		add_child(CardBits.rect(Pal.ALARM, Vector2(FRAME, iy), Vector2(fw, 1)))
	var st := stages()
	var next := -1
	for i in st.size():
		var s: Dictionary = st[i]
		var passed := bool(s.get("done", false))
		if not passed and next < 0:
			next = i
		var x := FRAME + floorf(iw * clampf(float(s.get("pct", 0.0)), 0.0, 1.0)) - 1.0
		add_child(CardBits.rect(Pal.VOID, Vector2(x - 1, 0), Vector2(TICK_W + 2, H)))  # obrys kreski
		add_child(CardBits.rect(Pal.SCAB if passed else Pal.BONE, Vector2(x, 1), Vector2(TICK_W, H - 2)))
	if bool(view.get("seal_armed", false)) and next >= 0:
		var sx := FRAME + floorf(iw * float((st[next] as Dictionary).get("pct", 0.0))) - 3.0
		add_child(CardBits.rect(Pal.SCAB, Vector2(sx, 1), Vector2(6, H - 2)))
		add_child(CardBits.rect(Pal.BONE, Vector2(sx + 2, floorf(H * 0.5) - 1), Vector2(2, 2)))
	add_child(CardBits.rect(Pal.BONE, Vector2(w - FRAME - TICK_W, iy), Vector2(TICK_W, BAR_H)))  # Próg
