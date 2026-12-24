# CreditHourForm – druk „Przedłużenie terminu” (`WNIOSEK N-1`) na ekranie działu umów, w stylu druku poziomu
# (LevelOrderForm): papier `form_credit` (art/v3/gen_credit_hour.py) o oderwanych brzegach, pismo maszynowe (DocFont).
# Na druku: wykonawca, powód, dodatkowy czas, trzy kary do wyboru (CreditHourTerm – ikona i ilość), a na dole z lewej
# opcja WSZYSTKO ALBO NIC (CreditHourGamble), z prawej pole stempla PŁACĘ (CreditHourSeal). Na druku zostaje zawsze
# najwyżej jeden odcisk: teczka działu (zapłacono) albo wynik losowania (`stamp_verdict`).
# Przebieg: zaznaczona kara → klik w pole stempla → stempel spada (te same czasy co SurvivorForm) → w chwili uderzenia
# sygnał `stamped`; klik w grę → sygnał `gambled`, losowanie prowadzi ekran (GambleDraw). „Ogranicz ruch”:
# druk od razu gotowy, bez stempla i drgań. Nic nie liczy – dane ze snapshotu.
class_name CreditHourForm
extends Control

signal stamped(term: String)  # stempel uderzył – kara do pobrania
signal gambled(term: String)

const ART := &"form_credit"
const SIZE := Vector2(880, 1032)
const TEXT_X := 36.0
const TEXT_W := 814.0
const FIELD_X := 280.0  # lewa krawędź wpisanych wartości
const HEAD := Rect2(36, 31, 814, 24)
# Linie arkusza (gen_credit_hour.py): 142 pod tytułem, 196 i 250 wiersze, 348 nad karami, 746 nad polem stempla.
const TITLE := Rect2(36, 90, 814, 50)
const WHO_Y := 143.0
const WHY_Y := 197.0
const FIELD_H := 54.0
const HOURS := Rect2(36, 255, 814, 92)
const PICK := Rect2(36, 368, 814, 36)
const TERMS_Y := 416.0
const TERM_H := 106.0
const WATCH := Vector2(51, 50)  # zegarek tuż za liczbą, stoi na jej linii (art/v3/gen_time_icon.py)
const WATCH_GAP := 12.0
const WATCH_Y := 13.0  # od góry wiersza HOURS
const GAMBLE := Rect2(36, 780, 400, 190)  # oba pola równe (autor 24.12.2026)
const SEAL := Rect2(450, 780, 400, 190)  # gen_credit_hour.py: SEAL
const VERDICT_WON := &"stamp_waived"  # zerwane kajdany: kara umorzona
const VERDICT_LOST := &"stamp_double"  # rogata czaszka ×2
const VERDICT_END := &"stamp_abandoned"  # rozdarty druk: przegrana bez pokrycia kończy zlecenie
# Pismo jak na druku poziomu (LevelOrderForm.TYPE): tytuł, liczba, etykieta, opis.
const TITLE_PX := 46
const VALUE_PX := 58
const NOTE_PX := 26
const TEXT_PX := 23
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const SLIDE_S := 0.45
const SETTLE := 0.6  # osiadanie: druk zjeżdża ok. 12 px za nisko i wraca
const TOOL := Vector2(190, 261)
const TOOL_FALL := 230.0
const SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1)]
const SHAKE_STEP_S := 0.034

var terms: Array[CreditHourTerm] = []
var picked := ""
var _body: Control
var _seal: CreditHourSeal
var _gamble: CreditHourGamble
var _tool: TextureRect
var _slide_t := -1.0  # < 0 – jeszcze schowany
var _stamp_t := -1.0  # < 0 – stempel nie ruszył
var _hit := false
var _locked := false
var _verdict := ""  # nowa treść wiersza kary po losowaniu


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
	var hours := _text("+" + Hourglass.format_seconds(roundi(float(credit.get("sand_s", 0.0)))), VALUE_PX, Pal.INK,
		Rect2(FIELD_X, HOURS.position.y + 5, 330, HOURS.size.y), true)
	var end := FIELD_X + hours.get_theme_font(&"font").get_string_size(hours.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		VALUE_PX).x
	_body.add_child(LevelPaper.art(UiAssets.texture(&"form_time_icon"),
		Rect2(Vector2(roundf(end) + WATCH_GAP, HOURS.position.y + WATCH_Y), WATCH)))
	_text(tr("UI_CREDIT_PICK"), NOTE_PX, Pal.SCAB, PICK, true)
	for t: Dictionary in credit.get("terms", []):
		var row := CreditHourTerm.new(t)
		row.position = Vector2(TEXT_X - 6, TERMS_Y + TERM_H * terms.size())
		row.chosen.connect(pick)
		terms.append(row)
		_body.add_child(row)
	_gamble = CreditHourGamble.new(GAMBLE)
	_gamble.pressed.connect(gamble_here)
	_body.add_child(_gamble)
	_seal = CreditHourSeal.new(SEAL)
	_seal.pressed.connect(stamp_here)
	_body.add_child(_seal)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_body.add_child(_tool)


func _who() -> String:
	var chars := CharBits.characters(GameAPI.snapshot())
	return tr(str((chars[CharBits.find(chars, str(Run.character))] as Dictionary).get("name_key", ""))) \
		if not chars.is_empty() else ""


func _field(y: float, key: String, value: String) -> void:
	_text(tr(key), TEXT_PX, Pal.VOID, Rect2(TEXT_X, y + 1, FIELD_X - TEXT_X, FIELD_H), true)
	_text(value, TEXT_PX, Pal.SCAB_DEEP, Rect2(FIELD_X, y + 1, TEXT_X + TEXT_W - FIELD_X, FIELD_H)).uppercase = false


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


# --- wybór i stempel ---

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
	_seal.clear()
	_gamble.reopen()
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
	_seal.ready_to_stamp = true
	_gamble.show_term(picked_term().term)
	AudioHub.play("ui_click")


func pick_at(i: int) -> void:
	if i < terms.size():
		terms[i].press()


## Klik w pole stempla: bez zaznaczonej kary – odmowa, z karą – stempel.
func stamp_here() -> void:
	if _locked:
		return
	if picked == "":
		LevelPaper.jolt(_seal)
		return
	lock()
	_gamble.close(false)
	_drop()


## WSZYSTKO ALBO NIC: druk czeka na wynik losowania z pustym polem stempla.
func gamble_here() -> void:
	if _locked or not _gamble.available():
		return
	lock()
	_seal.close()
	_gamble.close(true)
	gambled.emit(picked)


## Po losowaniu spada jeden odcisk wyniku, a w chwili uderzenia zmienia się wiersz kary: UMORZONO, kara ×2 albo
## (`ends_run`) KONIEC ZLECENIA.
func stamp_verdict(won: bool, ends_run := false) -> void:
	if ends_run:
		_verdict = tr("UI_CREDIT_WAIVER_END")
	else:
		_verdict = tr("UI_CREDIT_WAIVER_WON") if won else CreditHourTerm.price(picked_term().term.get("waiver", {}))
	_seal.use(VERDICT_END if ends_run else (VERDICT_WON if won else VERDICT_LOST))
	_drop()


func _drop() -> void:
	_seal.close()
	_stamp_t = SurvivorForm.FALL_S if Settings.reduce_motion else 0.0


func picked_term() -> CreditHourTerm:
	for t in terms:
		if t.id() == picked:
			return t
	return null


func focus_first(after: Control) -> void:
	var chain: Array[Control] = []
	chain.assign(terms)
	chain.append(_gamble)
	chain.append(_seal)
	chain.append(after)
	for i in chain.size():
		var up := chain[(i - 1 + chain.size()) % chain.size()].get_path()
		var down := chain[(i + 1) % chain.size()].get_path()
		chain[i].focus_neighbor_top = up
		chain[i].focus_neighbor_bottom = down
		chain[i].focus_neighbor_left = up
		chain[i].focus_neighbor_right = down
	chain[0].grab_focus()


# --- ruch ---

## Zjazd z góry ekranu; po pominięciu wejścia nic nie robi.
func slide_in() -> void:
	if not sliding():
		return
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


func _process(delta: float) -> void:
	if _slide_t >= 0.0 and _slide_t < SLIDE_S:
		_slide_t += delta
	if _stamp_t >= 0.0:
		_stamp_t += delta
		_apply_stamp()
	_apply_body()


func _apply_body() -> void:
	var k := clampf(_slide_t / SLIDE_S, 0.0, 1.0)
	var q := 1.0 - k
	var up := roundf((SIZE.y + position.y + SHADOW.y) * q * q * ((SETTLE + 1.0) * q - SETTLE))
	var i := int((_stamp_t - SurvivorForm.FALL_S) / SHAKE_STEP_S)
	var jolt: Vector2 = SHAKE[i] if _hit and i < SHAKE.size() and ScreenFX.enabled() else Vector2.ZERO
	_body.position = Vector2(0, -up) + jolt


## Stempel jak na drukach Ocalonego: spada przyspieszając, stoi, odskakuje; odcisk widać, gdy się podnosi.
func _apply_stamp() -> void:
	var still := Settings.reduce_motion
	var up_at := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
	if not _hit and _stamp_t >= SurvivorForm.FALL_S:
		_hit = true
		AudioHub.play("stamp_hit")
		if _verdict != "":
			picked_term().strike(_verdict)
		stamped.emit(picked)
	_seal.close(_hit and (still or _stamp_t >= up_at))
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
