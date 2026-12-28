# Druk pytania przed pierwszym zleceniem: „Uruchomić szkolenie wstępne?” – TAK / NIE (papier `form_credit_warning`,
# kreskowane pola na pieczątkę: stamp_field.gd). Po wyborze stempel wbija w pole odcisk firmy (TAK) albo X (NIE)
# i dopiero potem idzie `answered(yes)`; decyzję woła _hub.gd. „Ogranicz ruch”: odcisk od razu, bez stempla i wstrząsu.
extends Control

signal answered(yes: bool)

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const FIELD := preload("res://scripts/ui/tutorial/stamp_field.gd")
const PAPER := &"form_credit_warning"
const SIZE := Vector2(880, 420)
const HEAD := Rect2(36, 31, 814, 24)
const TITLE := Rect2(36, 84, 814, 50)  # stoi na linijce papieru
const TITLE_PX := 32
const YES := Rect2(56, 166, 368, 196)
const NO := Rect2(456, 166, 368, 196)
const WORD_PX := 26
const SHADOW := Vector2(8, 10)
const TOOL := Vector2(190, 261)
const TOOL_FOOT := 28.0
const TOOL_FALL := 230.0
const UP_S := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
const REST_S := 0.45  # odcisk widać, zanim druk zejdzie

var choices: Array[PaperChoice] = []
var _pick := 0
var _tool: TextureRect
var _chosen := -1
var _stamp_t := -1.0  # < 0 – jeszcze bez pieczątki
var _hit := false
var _home := Vector2.ZERO


func _init() -> void:
	name = "AskForm"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var tex := UiAssets.texture(PAPER, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, 0.6)
	add_child(shade)
	add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	for it: Array in [["UI_FORM_COMPANY", HORIZONTAL_ALIGNMENT_LEFT], ["UI_TUT_FORM_NO", HORIZONTAL_ALIGNMENT_RIGHT]]:
		var band := LevelPaper.ink(tr(it[0]), 16, Pal.BONE, HEAD, it[1])
		band.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(band)
	var q := tr("UI_TUT_ASK_TITLE")
	var title := ART.typed(q, ART.fit(DocFont.REGULAR, q, TITLE_PX, TITLE.size.x), Pal.INK, TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	_choice(YES, "UI_TUT_ASK_YES", true)
	_choice(NO, "UI_TUT_ASK_NO", false)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	add_child(_tool)


func _choice(r: Rect2, key: String, yes: bool) -> void:
	var c := FIELD.new(r, tr(key), ART.fit(DocFont.BOLD, tr(key), WORD_PX, r.size.x - 40.0), yes)
	c.pressed.connect(_stamp.bind(choices.size()))
	add_child(c)
	choices.append(c)


# --- pieczątka ---

## Wybór zapadł – nie da się go już zmienić ani cofnąć.
func stamped() -> bool:
	return _stamp_t >= 0.0


func _stamp(i: int) -> void:
	if stamped():
		return
	_chosen = i
	_home = position
	for k in choices.size():
		choices[k].close(k == i)
	_stamp_t = SurvivorForm.FALL_S if Settings.reduce_motion else 0.0
	_apply_stamp()


func _process(delta: float) -> void:
	if not stamped():
		return
	_stamp_t += delta
	_apply_stamp()
	if _stamp_t >= UP_S + SurvivorForm.LIFT_S + REST_S:
		set_process(false)
		answered.emit(_chosen == 0)


## Jak na innych drukach (czasy SurvivorForm): spada, stoi, odskakuje i odsłania odcisk.
func _apply_stamp() -> void:
	var still := Settings.reduce_motion
	if not _hit and _stamp_t >= SurvivorForm.FALL_S:
		_hit = true
		AudioHub.play("stamp_hit")
	var i := int((_stamp_t - SurvivorForm.FALL_S) / CreditHourForm.SHAKE_STEP_S)
	var shaken := _hit and i < CreditHourForm.SHAKE.size() and ScreenFX.enabled()
	position = _home + (CreditHourForm.SHAKE[i] if shaken else Vector2.ZERO)
	var field := choices[_chosen] as FIELD
	field.imprint.visible = _hit and (still or _stamp_t >= UP_S)
	_tool.visible = not still and _stamp_t < UP_S + SurvivorForm.LIFT_S
	if not _tool.visible:
		return
	var dy := 0.0
	var a := 1.0
	if _stamp_t < SurvivorForm.FALL_S:
		dy = -TOOL_FALL * (1.0 - pow(_stamp_t / SurvivorForm.FALL_S, 2.2))
		a = clampf(_stamp_t / 0.05, 0.0, 1.0)
	elif _stamp_t > UP_S:
		var g := (_stamp_t - UP_S) / SurvivorForm.LIFT_S
		dy = -TOOL_FALL * 0.7 * g
		a = 1.0 - g * g
	var foot := field.position + field.stamp_room().get_center()
	_tool.position = (foot - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


# --- klawisze (_hub.gd) ---

func pick(dir: int) -> void:
	if stamped():
		return
	if get_viewport().gui_get_focus_owner() in choices:
		_pick = posmod(_pick + dir, choices.size())
	choices[_pick].grab_focus()


func accept() -> void:
	if get_viewport().gui_get_focus_owner() in choices:
		_stamp(_pick)
	else:
		pick(0)
