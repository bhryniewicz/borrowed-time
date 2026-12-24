# StayScreen – ekran „Co dalej?” (24.12.2026; w grze otwiera go PhaseOfferFlow): po fali, gdy trafia się okazja zejścia
# – zostaję i czyszczę piętro dalej czy schodzę niżej. Wspólny ekran wyboru (ChoiceFullscreen: klik w druk,
# ←/→ + Enter, 1–2, stempel), tylko z malowanym sztandarem zamiast nagłówka. Pojawia się od razu; druki dojeżdżają
# jak przy perku.
# Dwa układy (`variant`): „a” – dwa druki obok siebie (StaySheet), „b” – jeden druk z zegarkiem pośrodku i dwoma polami
# stempla (StayOrderHalf na `form_stay_order`).
# `ask(dane)` → `decided(&"stay" | &"descend")` w chwili uderzenia stempla → `closed`.
# Dane: {floor_no, floor_name, floor_photo, wave, waves, time_left, time_total (s), chance: &"open"|&"last"|&"cleared",
#   next_wave: {count, blood, soul, scrap, crystal (%)}, have: {blood, soul, scrap, crystal},
#   next: {no, name, photo, rule, time_min, time_max (s)}} – ekran nic nie liczy i nie woła GameAPI.
# Brak kwoty w `next_wave` / `have` albo `rule` = wiersza nie ma; `next_wave.kind` „horde” – zapowiedź hordy.
# `chance`: „last” – następne zejście dopiero po wyczyszczeniu piętra; „cleared” – wyczyszczone, zostać się nie da.
class_name StayScreen
extends ChoiceFullscreen

signal decided(option: StringName)

const VARIANT := &"a"  # polecany
const OPTIONS: Array[StringName] = [&"stay", &"descend"]
const BANNER_Y := 14.0
const LINE_Y := 136.0
const SHEET_TOP := 192.0
const SHEET_GAP := 72.0
const PAPER := &"form_stay_order"
const PAPER_SIZE := Vector2(1300, 796)  # gen_stay_order.py
const PAPER_TITLE := Rect2(36, 70, 1228, 56)
const PAPER_TITLE_PX := 46
const MID := Rect2(446, 0, 408, 0)  # środkowa kolumna druku B
const WATCH := Rect2(446, 156, 408, 290)
const LEFT_HEAD_Y := 456.0
const LEFT_TIME_Y := 480.0
const LEFT_TIME_PX := 64
const WARN_Y := 566.0
const MARK_B := Rect2(466, 566, 368, 42)
const NEW_HEAD_Y := 640.0
const NEW_TIME_Y := 664.0
const NEW_TIME_PX := 36
const ICONS := {"blood": &"side_cur_v6_blood", "soul": &"side_cur_v6_soul", "scrap": &"side_cur_v6_slots",
	"crystal": &"icon_crystal_garnet"}

var variant := VARIANT
var _data: Dictionary = {}
var _banner: ScreenBannerCenter
var _paper: Control


func _ready() -> void:
	super()
	_title.visible = false
	(_line.get_parent() as Control).position.y = LINE_Y
	_banner = ScreenBannerCenter.attach_center(_box, "UI_STAY_TITLE")
	_banner.position = Vector2(roundf((FRAME.x - _banner.size.x) * 0.5), BANNER_Y)
	picked.connect(func(i: int) -> void: decided.emit(OPTIONS[i]))


func ask(data: Dictionary) -> void:
	_data = data
	if variant == &"b":
		_build_paper()
	var line := tr("UI_STAY_LINE_%s" % str(_chance()).to_upper())
	if _paper == null and _chance() != &"cleared":
		line = tr("UI_STAY_DONE_FMT").format({"n": data["wave"], "of": data["waves"]}) + " " + line
	open({"line": line}, [_stay(), _descend()])


func _chance() -> StringName:
	return StringName(str(_data.get("chance", &"open")))


func _new_sheet() -> ChoiceSheet:
	return StayOrderHalf.new() if variant == &"b" else StaySheet.new()


func drop() -> void:
	super()
	if _paper != null:
		_paper.queue_free()
		_paper = null


# --- treść ---

func _stay() -> Dictionary:
	var w: Dictionary = _data["next_wave"]
	var cleared := _chance() == &"cleared"
	var wave := "UI_PHASE_NEXT_HORDE_FMT" if str(w.get("kind", "")) == PhaseSystem.KIND_HORDE else "UI_STAY_WAVE_FMT"
	var cells: Array = []
	for id: String in ICONS:
		if not w.has(id):
			continue
		var fmt := "UI_STAY_CHANCE_FMT" if id == "crystal" else "UI_STAY_LOOT_FMT"
		cells.append(_cell(id, tr("UI_STAY_NONE") if cleared else tr(fmt).format({"n": w[id]})))
	return {"doc": tr("UI_STAY_DOC_FMT"), "photo": _data["floor_photo"], "name": tr("UI_STAY_STAY"),
		"time": MenuBits.mmss(_data["time_left"]),
		"sub": tr("UI_STAY_CLEARED") if cleared else tr(wave).format({"n": w["count"]}),
		"head": "" if cells.is_empty() else tr("UI_STAY_LOOT"), "cells": cells, "foot": "" if cleared else tr("UI_STAY_WARN"),
		"last": _chance() == &"last", "left": _left(),
		"enabled": not cleared}


func _descend() -> Dictionary:
	var n: Dictionary = _data["next"]
	var cells: Array = []
	for id: String in ICONS:
		cells.append(_cell(id, str(_data["have"][id])))
	return {"doc": tr("UI_STAY_DOC_FMT"), "photo": n["photo"], "name": tr("UI_STAY_DESCEND"),
		"tag": _sign(n["no"], n["name"]), "sub": n.get("rule", ""), "head": tr("UI_STAY_TAKE"), "cells": cells,
		"foot": tr("UI_STAY_NEW_TIME_FMT").format({"t": _new_time()}), "foot_icon": &"perk_pick_icon_borrowed_minute"}


## Część czasu piętra, która została.
func _left() -> float:
	return clampf(float(_data["time_left"]) / maxf(1.0, float(_data["time_total"])), 0.0, 1.0)


func _cell(id: String, text: String) -> Dictionary:
	return {"icon": ICONS[id], "text": text, "name": tr("UI_STAY_%s" % id.to_upper())}


func _new_time() -> String:
	return "%s–%s" % [MenuBits.mmss(_data["next"]["time_min"]), MenuBits.mmss(_data["next"]["time_max"])]


## „P-002 - KATAKUMBY” – numer i nazwa jak na sztandarze piętra (FloorSignBanner).
func _sign(no: int, title: String) -> String:
	return tr("UI_FLOOR_SIGN_FMT") % [no, title]


# --- druk układu B ---

func _build_paper() -> void:
	if _paper != null:
		_paper.queue_free()
	_paper = ChoiceSheet._layer(Rect2(Vector2.ZERO, PAPER_SIZE), "Paper")
	_box.add_child(_paper)
	var tex := UiAssets.texture(PAPER, Vector2i(PAPER_SIZE))
	var shade := LevelPaper.art(tex, Rect2(ChoiceSheet.SHADOW, PAPER_SIZE))
	shade.self_modulate = Color(Pal.VOID, ChoiceSheet.SHADOW_A)
	_paper.add_child(shade)
	_paper.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, PAPER_SIZE)))
	var band := Rect2(36, 31, PAPER_SIZE.x - 72.0, 24)
	for h: Array in [["UI_FORM_COMPANY", HORIZONTAL_ALIGNMENT_LEFT], ["UI_STAY_ORDER_NO", HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(tr(h[0]), 16, Pal.BONE, band, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_paper.add_child(l)
	_mid(tr("UI_STAY_WHERE_FMT").format({"floor": _sign(_data["floor_no"], _data["floor_name"]), "n": _data["wave"],
		"of": _data["waves"]}), PAPER_TITLE.position.y, PAPER_TITLE.size.y, PAPER_TITLE_PX, Pal.INK, false)
	var title := _paper.get_child(-1) as Label
	title.position.x = PAPER_TITLE.position.x
	title.size.x = PAPER_TITLE.size.x
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_paper.add_child(StayWatch.new(WATCH, _left()))
	_mid(tr("UI_STAY_LEFT"), LEFT_HEAD_Y, 24, 22, Pal.SCAB)
	_mid(MenuBits.mmss(_data["time_left"]), LEFT_TIME_Y, 72, LEFT_TIME_PX, Pal.BLOOD)
	if _chance() == &"last":
		_paper.add_child(StaySheet.last_mark(MARK_B, 24))
	elif _chance() == &"open":
		_mid(tr("UI_STAY_WARN"), WARN_Y, 30, 21, Pal.SCAB_DEEP, false)
		(_paper.get_child(-1) as Label).uppercase = false
	_mid(tr("UI_STAY_NEW_TIME"), NEW_HEAD_Y, 24, 22, Pal.SCAB)
	_mid(_new_time(), NEW_TIME_Y, 44, NEW_TIME_PX, Pal.INK)


## Wiersz na środku środkowej kolumny.
func _mid(s: String, y: float, h: float, px: int, col: Color, bold := true) -> void:
	var l := LevelPaper.ink(s, px, col, Rect2(MID.position.x, y, MID.size.x, h), HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px, bold)
	_paper.add_child(l)


# --- ruch ---

## Ekran stoi od pierwszej klatki, bez rozjaśniania.
func _alpha() -> float:
	return 1.0 if state == St.IN else super()


func _entered(i: int) -> float:
	return clampf((_t - STAGGER_S * i) / ENTER_S, 0.0, 1.0) if state == St.IN else 1.0


func _place() -> void:
	super()
	if _forms.size() < 2:
		return
	var w := ChoiceSheet.SIZE.x
	if _paper == null:
		var x := roundf((FRAME.x - w * 2.0 - SHEET_GAP) * 0.5)
		for i in 2:
			_forms[i].position = Vector2(x + (w + SHEET_GAP) * i, _drop_y(i))
		return
	_paper.position = Vector2((FRAME.x - PAPER_SIZE.x) * 0.5, _drop_y(0))
	_forms[0].position = _paper.position
	_forms[1].position = _paper.position + Vector2(PAPER_SIZE.x - w, 0)


func _drop_y(i: int) -> float:
	return SHEET_TOP + roundf(ENTER_DY * pow(1.0 - _entered(i), 3.0))
