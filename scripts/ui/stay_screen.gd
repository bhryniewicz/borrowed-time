# StayScreen – ekran „Co dalej?” po hordzie (w grze otwiera go PhaseOfferFlow): dwie karty (StayCard) „Zostaję”
# i „Schodzę”. Wspólny ekran wyboru (ChoiceFullscreen: klik w kartę, ←/→ + Enter, 1–2, stempel) z tym samym tytułem
# co inne wybory; pod nim jeden wiersz: piętro i ile fal za nami. Stoi od pierwszej klatki, bez wjazdu.
# Piętro wyczyszczone (`can_stay` = false): sama karta zejścia.
# `ask(dane)` → `decided(&"stay" | &"descend")` w chwili uderzenia stempla → `closed`.
# Dane: {floor_no, photo, wave, waves, can_stay, chance, chances (0 = bez wiersza), next_wave: {kind, count},
#   next: {no, photo, time_min, time_max (s)}} – ekran nic nie liczy i nie woła GameAPI.
class_name StayScreen
extends ChoiceFullscreen

signal decided(option: StringName)

const STAY := &"stay"
const DESCEND := &"descend"
const INFO_PX := 32
const INFO_GAP := 8
const CARD_GAP := 72.0

var _data: Dictionary = {}
var _options: Array[StringName] = []


func _ready() -> void:
	super()
	(_line.get_parent() as Control).add_theme_constant_override(&"separation", INFO_GAP)
	DocFont.apply(_line, INFO_PX)
	_line.add_theme_color_override(&"font_color", Pal.BONE)
	picked.connect(func(i: int) -> void: decided.emit(_options[i]))


func ask(data: Dictionary) -> void:
	_data = data
	var can_stay := bool(data["can_stay"])
	_options.assign([STAY, DESCEND] if can_stay else [DESCEND])
	var info := tr("UI_STAY_INFO_FMT").format({"floor": data["floor_no"], "n": data["wave"], "of": data["waves"]})
	open({"title": tr("UI_STAY_TITLE"), "line": info}, [_stay(), _descend()] if can_stay else [_descend()])
	AudioHub.play("card_flip")
	_ready_to_pick()
	_place()


## Co znaczy karta `i` (kolejność na ekranie).
func options() -> Array[StringName]:
	return _options


func _new_sheet() -> ChoiceSheet:
	return StayCard.new()


func _stay() -> Dictionary:
	var w: Dictionary = _data["next_wave"]
	var horde := str(w["kind"]) == PhaseSystem.KIND_HORDE
	return _card(_data["floor_no"], _data["photo"], "UI_STAY_STAY", [
		_row("UI_STAY_NEXT_WAVE", tr("UI_STAY_KIND_HORDE" if horde else "UI_STAY_KIND_WAVE")),
		_row("UI_STAY_DAMNED", str(w["count"]))])


func _descend() -> Dictionary:
	var n: Dictionary = _data["next"]
	var rows := [_row("UI_STAY_FLOOR_TIME", "%s–%s" % [MenuBits.mmss(n["time_min"]), MenuBits.mmss(n["time_max"])])]
	if not bool(_data["can_stay"]):
		return _card(n["no"], n["photo"], "UI_STAY_DESCEND", rows).merged({"note": tr("UI_STAY_CLEARED")})
	if int(_data["chances"]) > 0:
		rows.append(_row("UI_STAY_CHANCES", tr("UI_STAY_CHANCES_FMT").format({"n": _data["chance"],
			"of": _data["chances"]})))
	return _card(n["no"], n["photo"], "UI_STAY_DESCEND", rows)


func _card(floor_no: int, photo: StringName, title: String, rows: Array) -> Dictionary:
	return {"doc": tr("UI_STAY_DOC_FMT"), "photo": photo, "tag": tr("UI_STAY_FLOOR_FMT").format({"n": floor_no}),
		"name": tr(title), "rows": rows}


func _row(head: String, value: String) -> Dictionary:
	return {"head": tr(head), "value": value}


func _place() -> void:
	super()
	if _forms.size() == 2:
		var x := roundf((FRAME.x - CARD_GAP) * 0.5 - ChoiceSheet.SIZE.x)
		for i in 2:
			_forms[i].position.x = x + (ChoiceSheet.SIZE.x + CARD_GAP) * i
