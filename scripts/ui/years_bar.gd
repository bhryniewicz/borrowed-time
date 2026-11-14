# YearsBar (M9, L6; 03_ekrany §1 „do uzupełnienia”; spec docs/grafika/ekrany/shackles.md §HUD): blok Lat w HUD
# klepsydry, pod tempem – zastępuje wiersz M7 `YEARS n`.
#   wiersz 1: ikona Lat ×2, `YEARS 47 / 100` (hd-title)
#   wiersz 2: pasek Lat (Meter `years` = `blood` z blikiem `alarm`, krawędź `ink` 3) z kreskami progów
#             z `stage_pcts` (D244 Krąg I: 6 kresek 20/40/55/70/80/90%; `bone`, zaliczone – przekreślone `scab`)
#             i kreską Progu na końcu
#   wiersz 3: oko Niepokoju ×2 + etap ze stanu (`label_key`: CALM … FURIOUS, 7 etykiet; Gniew/Furia `bone`)
#   wiersz 4: rząd ikon Kajdan (`ShackleIcon`): Ostatnie (48 px, `alarm`) pierwsze, potem noszone (32 px, `blood`)
# Dane: `set_view(v)` – widok Lat `run.years_state` (API.md §4.7; HourglassHud odświeża go co 0,25 s i po zdarzeniach).
# Pasek pokazuje `years`, progi liczą się od `years_peak` (stan podaje `stages_done` – UI nie porównuje progów).
# Ruch (Animator, Q-172): `play_tick()` – świeca `years_tick` (+1 rok), `play_unrest(n)` – oko `unrest_to_<n>`,
# nowe Kajdany w rzędzie – zatrzask `shackle_lock_<klucz>` (ShackleIcon.play_lock). reduce_motion: od razu stan
# końcowy (statyczna ikona).
class_name YearsBar
extends VBoxContainer

const BAR_H := 20
const TICK_W := 3
const SEAL_W := 9  # Pieczęć na kresce progu: blok `scab` z „woskiem” `bone`
const TICK_AT := Vector2(-8, -24)  # kadr `years_tick` względem ikony Lat (×2)

var view: Dictionary = {}
var _label: Label
var _head_icon: TextureRect
var _head_hold: Control
var _stage_hold: Control
var _stage_icon: TextureRect
var _row_sig := ""
var _worn: Dictionary = {}  # id → true (Kajdany w rzędzie; nowe po pierwszym widoku → zatrzask)
var _seen := false
var _stage_label: Label
var _meter: Control
var _fill: ColorRect
var _shine: ColorRect
var _ticks: Control
var _row: HFlowContainer


func _init() -> void:
	TutorialHint.tag(self, "years")
	add_to_group(&"years_bar")  # Scena Demona: start komety piasku przy liczniku Lat
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	var head := UiBits.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	_head_icon = UiBits.icon(&"icon_years", 2)
	_head_hold = _holder(_head_icon)
	head.add_child(_head_hold)
	_label = UiBits.label("", &"LabelTitle", Pal.BONE)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_label)
	add_child(head)
	_meter = SchemBits.box(Pal.VOID, 3, Vector4(3, 3, 3, 3))
	_meter.custom_minimum_size = Vector2(0, BAR_H + 6)
	_meter.mouse_filter = Control.MOUSE_FILTER_STOP
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.custom_minimum_size = Vector2(0, BAR_H)
	_fill = CardBits.rect(Pal.BLOOD, Vector2.ZERO, Vector2(0, BAR_H))
	inner.add_child(_fill)
	_shine = CardBits.rect(Pal.ALARM, Vector2.ZERO, Vector2(0, 3))
	inner.add_child(_shine)
	_ticks = Control.new()
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.add_child(_ticks)
	inner.resized.connect(_layout_bar)
	_meter.add_child(inner)
	add_child(_meter)
	var stage_row := UiBits.hbox(8)
	stage_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_stage_icon = UiAssets.sprite(&"icon_unrest_0", 2)  # v3 (G7): `icon_unrest_n` 32 px
	_stage_hold = _holder(_stage_icon)
	stage_row.add_child(_stage_hold)
	_stage_label = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	stage_row.add_child(_stage_label)
	add_child(stage_row)
	_row = HFlowContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override(&"h_separation", 6)
	_row.add_theme_constant_override(&"v_separation", 6)
	add_child(_row)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _label != null:
		_apply()


## Widok Lat: years, threshold, stage (0–stage_count), label_key, stage_count, stage_pcts [n], stage_years [n],
## stage_counts [n], stages_done [n], stages [{stage, label_key…}], shackles [..], final_shackles [..], break_price.
## Brak pola → wartość neutralna (pusty pasek, etap 0). Liczba kresek = długość `stage_pcts` (D244: 6).
func set_view(v: Dictionary) -> void:
	view = v
	_apply()


func _apply() -> void:
	var years := int(floor(float(view.get("years", 0.0))))
	var threshold := int(view.get("threshold", 0))
	_label.text = tr("UI_YEARS_THRESHOLD_FMT").format({"n": years, "max": threshold}) if threshold > 0 \
			else tr("UI_YEARS_FMT").format({"n": years})
	var stage := int(view.get("stage", 0))
	var key := str(view.get("label_key", ""))
	UiAssets.set_sprite(_stage_icon, ShackleBits.unrest_icon(stage, key), 2)
	_stage_label.text = ShackleBits.unrest_name(stage, key)
	# Gniew, Furia – etykieta `bone` (16 px – `alarm` dopiero od 24 px); zagrożenie niesie oko `alarm`
	_stage_label.add_theme_color_override(&"font_color", Pal.BONE if ShackleBits.unrest_hot(stage, key) \
		else Pal.BONE_SHADE)
	var tips: Array[String] = []
	var pcts: Array = view.get("stage_pcts", [])
	var counts: Array = view.get("stage_counts", [])
	var at_years: Array = view.get("stage_years", [])  # lata progu podaje stan (Krąg II: 20/45/70/85% ze 125)
	for i in mini(pcts.size(), at_years.size()):
		tips.append("%s · %s" % [ShackleBits.unrest_name(i + 1, ShackleBits.stage_key(view, i + 1)),
			tr("UI_YEARS_STAGE_TIP_FMT").format({"pct": roundi(float(pcts[i]) * 100.0),
			"n": int(at_years[i]), "count": int(counts[i]) if i < counts.size() else 0})])
	if bool(view.get("seal_armed", false)):
		tips.append(tr("UI_SEAL_NEXT"))
	_meter.tooltip_text = "\n".join(tips)
	_apply_row()
	_layout_bar()


## Rząd Kajdan – przebudowa tylko przy zmianie listy (zatrzask nowych nie startuje od nowa co odświeżenie).
func _apply_row() -> void:
	var price := int(view.get("break_price", 0))
	var all: Array = []
	all.append_array(view.get("final_shackles", []))
	all.append_array(view.get("shackles", []))
	var ids: Array[String] = []
	for s: Dictionary in all:
		ids.append(str(s.get("id", "")))
	var sig := "%s|%d|%s" % [",".join(ids), price, TranslationServer.get_locale()]
	if sig == _row_sig:
		return
	_row_sig = sig
	UiBits.clear(_row)
	var now: Dictionary = {}
	for s: Dictionary in all:
		var id := str(s.get("id", ""))
		var ic := ShackleIcon.new(s, price)
		_row.add_child(ic)
		if _seen and not _worn.has(id):
			ic.play_lock()
		now[id] = true
	_worn = now
	_seen = true
	_row.visible = _row.get_child_count() > 0


## Nowe życie: rząd od zera bez zatrzasków za Kajdany z poprzedniego widoku.
func reset() -> void:
	_worn = {}
	_seen = false
	_row_sig = ""


## +1 rok: świeca `years_tick` (kadr 16×24 ×2, ikona Lat 8×12 w (4, 12) kadru) zamiast ikony na czas animacji.
func play_tick() -> void:
	_swap_anim(_head_hold, _head_icon, &"years_tick", TICK_AT)


## Zmiana etapu Niepokoju: oko `unrest_to_<n>` (n = indeks etykiety jak w `icon_unrest_<n>`, 1–6), potem statyczna
## ikona. Brak taśmy (D244: `unrest_to_5/6` – Animator) → od razu ikona. `key` – `label_key` z `unrest_stage`.
func play_unrest(stage: int, key := "") -> void:
	var n := ShackleBits.UNREST_KEYS.find(key) if key != "" else stage
	if n >= 1 and n < ShackleBits.UNREST_KEYS.size():
		_swap_anim(_stage_hold, _stage_icon, StringName("unrest_to_%d" % n), Vector2.ZERO)


func _swap_anim(hold: Control, still: TextureRect, id: StringName, at: Vector2) -> void:
	for c in hold.get_children():
		if c != still:
			c.queue_free()
	still.visible = true
	var a := ShackleBits.oneshot(hold, id, at, 2, func() -> void: still.visible = true)
	if a != null:
		still.visible = false


## Pojemnik bez układu (rozmiar = ikona) – animacja leży nad ikoną w tym samym miejscu.
static func _holder(still: TextureRect) -> Control:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size = still.custom_minimum_size
	h.add_child(still)
	return h


## Wypełnienie i kreski progów w pikselach (całe piksele, siatka 1 px UI); zaliczone progi przekreślone.
func _layout_bar() -> void:
	var inner := _fill.get_parent() as Control
	var w := inner.size.x
	var threshold := float(view.get("threshold", 0))
	var frac := clampf(float(view.get("years", 0.0)) / threshold, 0.0, 1.0) if threshold > 0.0 else 0.0
	var fw := floorf(w * frac)
	_fill.size = Vector2(fw, BAR_H)
	_shine.size = Vector2(fw, 3)
	UiBits.clear(_ticks)
	var done: Array = view.get("stages_done", [])
	var pcts: Array = view.get("stage_pcts", [])
	for i in pcts.size():
		var x := floorf(w * float(pcts[i])) - 1.0
		var passed := i < done.size() and bool(done[i])
		_ticks.add_child(CardBits.rect(Pal.SCAB if passed else Pal.BONE, Vector2(x, 0), Vector2(TICK_W, BAR_H)))
		if passed:  # przekreślenie: skos schodkami 2 px w poprzek kreski
			for k in 5:
				_ticks.add_child(CardBits.rect(Pal.BONE_SHADE, Vector2(x - 4 + k * 2, BAR_H - 4 - k * 3),
					Vector2(2, 3)))
	var next := done.find(false)
	if bool(view.get("seal_armed", false)) and next >= 0 and next < pcts.size():  # Pieczęć na najbliższej kresce
		var sx := floorf(w * float(pcts[next])) - 4.0
		_ticks.add_child(CardBits.rect(Pal.SCAB, Vector2(sx, 0), Vector2(SEAL_W, BAR_H)))
		_ticks.add_child(CardBits.rect(Pal.BONE, Vector2(sx + 3, floorf(BAR_H * 0.5) - 2), Vector2(3, 4)))
	if threshold > 0.0:  # Próg – podwójna kreska na końcu
		_ticks.add_child(CardBits.rect(Pal.BONE, Vector2(w - TICK_W, 0), Vector2(TICK_W, BAR_H)))
