# CreditHourForm – wniosek o nadgodziny (`WNIOSEK N-1`) na ekranie działu kadr, w stylu druku poziomu
# (LevelOrderForm): papier `form_credit` (art/v3/gen_credit_hour.py) o oderwanych brzegach, pismo maszynowe
# (DocFont). Na druku: pracownik, powód, przyznany czas, trzy warunki (CreditHourTerm), pole podpisu (CreditHourSign)
# i pole pieczątki. Przebieg: zaznaczony warunek → klik w pole podpisu → podpis tuszem → stempel spada (te same czasy
# co SurvivorForm) → w chwili uderzenia sygnał `stamped`, zostaje odcisk. „Ogranicz ruch”: druk i podpis od razu
# gotowe, bez stempla i drgań. Nic nie liczy – dane ze snapshotu.
class_name CreditHourForm
extends Control

signal stamped(term: String)
signal refused  # klauzula losowa: odmowa, bez pieczątki firmy

const ART := &"form_credit"
const SIZE := Vector2(880, 892)
const TEXT_X := 36.0
const TEXT_W := 814.0
const FIELD_X := 280.0  # lewa krawędź wpisanych wartości
const HEAD := Rect2(36, 23, 814, 24)
const TITLE := Rect2(36, 57, 814, 58)
const WHO_Y := 115.0
const WHY_Y := 153.0
const HOURS := Rect2(36, 196, 814, 80)
const PICK := Rect2(36, 283, 814, 34)
const TERMS_Y := 320.0
const TERM_H := 104.0
const CAPTION_Y := 642.0
const SIGN := Rect2(36, 676, 448, 160)  # gen_credit_hour.py: SIGN, SEAL
const SEAL := Rect2(550, 676, 300, 160)
# Pismo jak na druku poziomu (LevelOrderForm.TYPE): tytuł, liczba, etykieta, opis.
const TITLE_PX := 50
const VALUE_PX := 58
const NOTE_PX := 26
const TEXT_PX := 23
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const SLIDE_S := 0.42
const SLIDE_STEP := 6.0
const STAMP_PAD := 10.0
const STAMP_DEG := -4.0
const TOOL := Vector2(190, 261)
const TOOL_FALL := 230.0
const SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1)]
const SHAKE_STEP_S := 0.034

# Klauzula losowa §7 (PROPOZYCJA 23.12.2026) – tylko gdy `gamble` ustawione przed `setup`.
const CLAUSE_AT := Vector2(36, 530)
const TERMS_Y_TIGHT := 317.0
const DATER_HOME := Vector2(443, 640)
const WAIVED_AT := Vector2(452, 428)
const DENIED_AT := Vector2(452, 420)
const DOUBLE_AT := Vector2(690, 0)  # y – z wiersza warunku
const REFUSED_REST_S := 0.7
const VOID_A := 0.45  # przygaszone warunki po umorzeniu

var gamble: StringName = &""  # &"double" | &"refuse"
var gamble_win := false  # wynik podany z zewnątrz (docelowo z logiki)
var outcome := ""  # po losowaniu: win | double | refuse
var clause: CreditGambleClause
var terms: Array[CreditHourTerm] = []
var picked := ""
var _body: Control
var _sign: CreditHourSign
var _imprint: TextureRect
var _tool: TextureRect
var _slide_t := -1.0  # < 0 – jeszcze schowany
var _stamp_t := -1.0  # < 0 – stempel nie ruszył
var _hit := false
var _locked := false
var _gambling := false
var _hours: Label
var _verdict: TextureRect
var _dater: CreditGambleDater
var _verdict_t := -1.0


func _init() -> void:
	name = "Form"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = Control.new()
	_body.name = "Body"
	_body.size = SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.visible = false
	add_child(_body)
	var tex := UiAssets.texture(ART, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(shade)
	_body.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))


func setup(run: Dictionary) -> void:
	var credit: Dictionary = run.get("credit", {})
	_band(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(tr("UI_CREDIT_FORM_NO"), HORIZONTAL_ALIGNMENT_RIGHT)
	_text(tr("UI_CREDIT_FORM_NAME"), TITLE_PX, Pal.INK, TITLE)
	_field(WHO_Y, "UI_CREDIT_WHO", _who())
	_field(WHY_Y, "UI_CREDIT_WHY", tr("UI_CREDIT_REASON"))
	_text(tr("UI_CREDIT_HOURS"), TEXT_PX, Pal.VOID, HOURS, true)
	_hours = _text("+" + Hourglass.format_seconds(roundi(float(credit.get("sand_s", 0.0)))), VALUE_PX, Pal.INK,
		Rect2(FIELD_X, HOURS.position.y + 5, 330, HOURS.size.y), true)
	var glass := UiAssets.boxed(&"ui_hourglass_small", Vector2(56, 64))
	glass.position = Vector2(TEXT_X + TEXT_W - 64, HOURS.position.y + 10)
	glass.size = Vector2(56, 64)
	_body.add_child(glass)
	_text(tr("UI_CREDIT_PICK"), NOTE_PX, Pal.SCAB, PICK, true)
	for t: Dictionary in credit.get("terms", []):
		var row := CreditHourTerm.new(t, run, gamble != &"")
		row.position = Vector2(TEXT_X - 6, TERMS_Y + TERM_H * terms.size() if gamble == &"" \
			else TERMS_Y_TIGHT + CreditHourTerm.TIGHT_H * terms.size())
		row.chosen.connect(pick)
		terms.append(row)
		_body.add_child(row)
	_text(tr("UI_CREDIT_SIGN_LABEL"), TEXT_PX, Pal.VOID, Rect2(SIGN.position.x, CAPTION_Y, SIGN.size.x, 32), true)
	_text(tr("UI_CREDIT_OFFICE"), TEXT_PX, Pal.VOID, Rect2(SEAL.position.x, CAPTION_Y, SEAL.size.x, 32), true)
	_sign = CreditHourSign.new()
	_sign.position = SIGN.position
	_sign.size = SIGN.size
	_sign.pressed.connect(sign_here)
	_sign.finished.connect(_after_sign)
	_body.add_child(_sign)
	_build_seal()
	if gamble != &"":
		_build_gamble()


func _who() -> String:
	var chars := CharBits.characters(GameAPI.snapshot())
	return tr(str((chars[CharBits.find(chars, str(Run.character))] as Dictionary).get("name_key", ""))) \
		if not chars.is_empty() else ""


func _build_seal() -> void:
	_imprint = LevelPaper.stamp(SEAL.grow(-STAMP_PAD), STAMP_DEG)
	_imprint.name = "Stamp"
	_imprint.visible = false
	_body.add_child(_imprint)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_body.add_child(_tool)


func _field(y: float, key: String, value: String) -> void:
	_text(tr(key), TEXT_PX, Pal.VOID, Rect2(TEXT_X, y + 1, FIELD_X - TEXT_X, 38), true)
	_text(value, TEXT_PX, Pal.SCAB_DEEP, Rect2(FIELD_X, y + 1, TEXT_X + TEXT_W - FIELD_X, 38)).uppercase = false


## Napis na bordowym pasku (Silkscreen 16, jak druk poziomu).
func _band(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, HEAD, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(l)


func _text(s: String, px: int, col: Color, r: Rect2, bold := false) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px, bold)
	_body.add_child(l)
	return l


# --- wybór i podpis ---

func locked() -> bool:
	return _locked


func lock() -> void:
	_locked = true
	for t in terms:
		t.locked = true


func reset() -> void:
	_locked = false
	_stamp_t = -1.0
	_hit = false
	_imprint.visible = false
	_sign.clear()
	for t in terms:
		t.locked = false


## Pieczątka już uderzyła.
func has_seal() -> bool:
	return _hit


func pick(id: String) -> void:
	if _locked:
		return
	picked = id
	for t in terms:
		t.on = t.id() == id
		if t.on and clause != null:
			clause.set_stake(t.price(2))
	if clause != null:
		_gambling = _gambling and gamble == &"double"
		clause.mark(_gambling, gamble == &"double")
	_sign.ready_to_sign = true
	AudioHub.play("ui_click")


func pick_at(i: int) -> void:
	if i < terms.size():
		terms[i].press()
	elif clause != null:
		_pick_clause(true)


## Klik w pole podpisu: bez warunku – odmowa, z warunkiem – podpis i dalej samo.
func sign_here() -> void:
	if _locked:
		return
	if picked == "" and not (_gambling and gamble == &"refuse"):
		LevelPaper.jolt(_sign)
		return
	lock()
	_sign.write()


func focus_first(after: Control) -> void:
	var chain: Array[Control] = []
	chain.assign(terms)
	if clause != null:
		chain.append_array(clause.options())
	chain.append(_sign)
	chain.append(after)
	for i in chain.size():
		var up := chain[(i - 1 + chain.size()) % chain.size()].get_path()
		var down := chain[(i + 1) % chain.size()].get_path()
		chain[i].focus_neighbor_top = up
		chain[i].focus_neighbor_bottom = down
		chain[i].focus_neighbor_left = up
		chain[i].focus_neighbor_right = down
	chain[0].grab_focus()


# --- klauzula losowa §7 (propozycja) ---

func _build_gamble() -> void:
	clause = CreditGambleClause.new(gamble)
	clause.position = CLAUSE_AT
	clause.chosen.connect(_pick_clause)
	_body.add_child(clause)
	_dater = CreditGambleDater.new()
	_dater.home = DATER_HOME
	_dater.hit.connect(_on_verdict)
	_dater.finished.connect(_after_verdict)
	_body.add_child(_dater)


func _pick_clause(yes: bool) -> void:
	if _locked:
		return
	_gambling = yes
	clause.mark(yes)
	if gamble == &"refuse":  # gra zamiast warunku
		picked = ""
		for t in terms:
			t.on = false
		_sign.ready_to_sign = true
	AudioHub.play("ui_click")


func _after_sign() -> void:
	if not _gambling:
		_drop_stamp()
		return
	outcome = "win" if gamble_win else String(gamble)
	var lang := "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	var ids := {"win": "credit_waived_", "double": "credit_double_", "refuse": "credit_denied_"}
	var id := StringName(str(ids[outcome]) + lang)
	var tex := UiAssets.texture(id, Vector2i(600, 156))
	var at := WAIVED_AT
	var px := Vector2(tex.get_size())
	var deg := -5.0
	if outcome == "refuse":
		at = DENIED_AT
		deg = -9.0
	elif outcome == "double":
		at = Vector2(DOUBLE_AT.x, _picked_row().position.y + _picked_row().size.y * 0.5)
		px = (px * 0.55).round()
		_dater.strike_scale = 0.62
	_verdict = LevelPaper.art(tex, Rect2((at - px * 0.5).round(), px))
	_verdict.pivot_offset = px * 0.5
	_verdict.rotation_degrees = deg
	_verdict.visible = false
	_body.add_child(_verdict)
	_body.move_child(_verdict, _dater.get_index())
	_dater.strike = at + Vector2(0, 28)
	_dater.run(gamble_win, tr("UI_CREDIT_GAMBLE_FACE_WIN"),
		tr("UI_CREDIT_GAMBLE_FACE_DOUBLE" if gamble == &"double" else "UI_CREDIT_GAMBLE_FACE_REFUSE"))


func _picked_row() -> CreditHourTerm:
	for t in terms:
		if t.id() == picked:
			return t
	return terms[0]


func _on_verdict() -> void:
	_verdict_t = 0.0
	AudioHub.play("stamp_hit")
	if outcome == "win":  # warunki już nie obowiązują
		for t in terms:
			t.modulate.a = VOID_A
	if outcome == "double":
		_picked_row().strike(_picked_row().price(2))
	elif outcome == "refuse":
		var y := _hours.position.y + _hours.size.y * 0.5
		var line := Line2D.new()
		line.points = [Vector2(FIELD_X - 12, y + 7), Vector2(FIELD_X + 70, y), Vector2(FIELD_X + 166, y - 5)]
		line.width = 7.0
		line.default_color = Pal.BLOOD
		line.antialiased = true
		_body.add_child(line)
		_body.move_child(line, _hours.get_index() + 1)


func _after_verdict() -> void:
	if outcome == "refuse":
		await get_tree().create_timer(REFUSED_REST_S).timeout
		refused.emit()
	else:
		_drop_stamp()


# --- ruch ---

func slide_in() -> void:
	_slide_t = SLIDE_S if Settings.reduce_motion else 0.0
	_body.visible = true
	AudioHub.play("papyrus_unroll")
	_apply_body()


func sliding() -> bool:
	return _slide_t < SLIDE_S


func skip_slide() -> void:
	_slide_t = SLIDE_S
	_body.visible = true
	_apply_body()


func _drop_stamp() -> void:
	_stamp_t = SurvivorForm.FALL_S if Settings.reduce_motion else 0.0


func _process(delta: float) -> void:
	if _slide_t >= 0.0 and _slide_t < SLIDE_S:
		_slide_t += delta
	if _verdict_t >= 0.0:
		_verdict_t += delta
		_verdict.visible = _dater.lifted()
	if _stamp_t >= 0.0:
		_stamp_t += delta
		_apply_stamp()
	_apply_body()


func _apply_body() -> void:
	var k := clampf(_slide_t / SLIDE_S, 0.0, 1.0)
	var up := snappedf((SIZE.y + position.y + SHADOW.y) * pow(1.0 - k, 2.0), SLIDE_STEP)
	var i := int((_stamp_t - SurvivorForm.FALL_S) / SHAKE_STEP_S) if _hit else int(_verdict_t / SHAKE_STEP_S)
	var hit := (_hit or _verdict_t >= 0.0) and i < SHAKE.size()
	var jolt: Vector2 = SHAKE[i] if hit and ScreenFX.enabled() else Vector2.ZERO
	_body.position = Vector2(0, -up) + jolt


## Stempel jak na drukach Ocalonego: spada przyspieszając, stoi, odskakuje; odcisk widać, gdy się podnosi.
func _apply_stamp() -> void:
	var still := Settings.reduce_motion
	var up_at := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
	if not _hit and _stamp_t >= SurvivorForm.FALL_S:
		_hit = true
		AudioHub.play("stamp_hit")
		stamped.emit(picked)
	_imprint.visible = _hit and (still or _stamp_t >= up_at)
	_tool.visible = not still and _stamp_t < up_at + SurvivorForm.LIFT_S
	if not _tool.visible:
		return
	var dy := 0.0
	var a := 1.0
	if _stamp_t < SurvivorForm.FALL_S:
		dy = -TOOL_FALL * (1.0 - pow(_stamp_t / SurvivorForm.FALL_S, 2.2))
		a = clampf(_stamp_t / 0.05, 0.0, 1.0)
	elif _stamp_t > up_at:
		var g := (_stamp_t - up_at) / SurvivorForm.LIFT_S
		dy = -TOOL_FALL * 0.7 * g
		a = 1.0 - g * g
	_tool.position = (SEAL.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - 28.0) + Vector2(0, dy)).round()
	_tool.modulate.a = a
