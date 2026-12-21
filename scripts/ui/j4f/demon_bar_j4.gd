# Demon na dolnym pasku Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/demon-avatar-bubble.png`, system `DemonDialog`):
# awatar 84×84 (miniatura Zawoalowanego wg fazy – D183) w ramce `ink` 3 + `scab` 4 (21.12: tylko przy kwestii,
# bez kliku w Ladę). Dymek `bone` (obrys `ink` 4, cień 6, ogon w lewo) tylko przy kwestii (W2):
# `THE DEMON` + `CLICK HIM · COUNTER`, tekst Pixelify 22 literka po literce (30 ms); klik w dymek – najpierw dopisuje
# tekst, potem `dismiss_speech`. Mówienie (nowy styl 22.11, INSTRUKCJA §9): statyczny portret fazy
# + `DemonMotion` talk (puls skali co `ui.demon_talk_s`) w czasie pisania – bez taśm. `reduce_motion`:
# pełny tekst, bez pulsu i wsuwania. Po końcu kwestii dymek znika (W2; dawne SPEECH_STAYS usunięte 21.12).
# Na ekranie: awatar (418, 976), dymek od x 545, dół 1066. Zdarzenia `demon_speech` / `demon_speech_ended`
# (API.md §3), faza ze snapshotu (J4Bits.demon_phase). Nic nie liczy.
# Piwnica v4 (`v4 = true`, Z05/Z11 – makieta ScreenCellar-v4 `.dgrp`, D222): bez popiersia na stałe – mała ikona
# 56×56 (ramka `ink` 3 + `scab` 2, cień 3; ruch `DemonMotion`) i dymek 620 px na środku dołu (grupa wyśrodkowana
# na x 766, dół 22 px nad krawędzią ekranu), tylko gdy demon mówi; po `demon_speech_ended` znikają oba; bez
# `CLICK HIM · COUNTER` i bez kliku w demona (Lada – karta DEMON w panelu). Logika czasu kwestii (4 s, odstępy) –
# Z11 po stronie DemonSystem. Rama Zaplecza i pomieszczeń (RoomFrameV3) też w trybie v4 (D212, recenzja 13.11).
# Z11 (D212): tempo pisania `ui.demon_type_cps` (35 zn./s; klik kończy tekst od razu, drugi klik – `dismiss_speech`),
# dymek znika z `demon_speech_ended` (koniec `ttl_s` = pisanie + `ui.demon_hold_s`); w v4 dodatkowo strażnik: pusty
# `run.speech` w snapshocie = brak dymka i ikony.
# 21.12.2026 (decyzja autora – zmiana koncepcji): demon NIE mówi do gracza w trakcie gry. Dymek i ikona pokazują
# wyłącznie kwestie samouczka (`demon_speech` z `kind` z SHOWN_KINDS). Komentarze, kwestie przy zdarzeniach, oferty,
# powitania – logika (DemonSystem) dalej je kolejkuje, UI ich nie pokazuje; poza samouczkiem pole na dole jest wolne
# (ikona i dymek ukryte – także w trybie bez v4: bez stałego awatara, kliku w Ladę i przygaszonej kwestii).
class_name J4DemonBar
extends Control

const AVATAR_AT := Vector2(418, 976)
const PORTRAIT := 84
const BUBBLE_X := 545.0
const BUBBLE_BOTTOM := 1066.0
const BUBBLE_MIN_W := 570.0
const BUBBLE_MAX_W := 680.0  # od x 1240 stoi przycisk oferty (FINE PRINT)
## 21.12.2026: rodzaje kwestii (`DemonSystem.KIND_*`), które dymek pokazuje – tylko samouczek.
const SHOWN_KINDS: Array[String] = ["tutorial"]
const BUBBLE_PAD := Vector4(16, 10, 18, 12)
const CHAR_S := 0.03  # zapas, gdy brak `ui.demon_type_cps`
const SLIDE_STEPS: Array[int] = [56, 28, 0]
const SLIDE_S := 0.05
## v4: grupa ikona + dymek
const V4_CENTER_X := 766.0
const V4_BOTTOM := 1058.0
const V4_ICON := 56
const V4_GAP := 22
const V4_BUBBLE_W := 620.0
const V4_ICON_LIFT := 8.0

## Piwnica v4: ikona i dymek tylko przy kwestii, na środku dołu (eksport – ustawia cellar.tscn i RoomFrameV3, D212).
@export var v4 := false
## v4: środek grupy ikona + dymek w poziomie (Piwnica – środek pola 766; rama pomieszczeń – środek ekranu 960).
@export var v4_center_x := V4_CENTER_X
## v4: dół grupy ikona + dymek (px rodzica). 18.12.2026: Piwnica stawia dymek nad paskiem perków (PerkStrip zostaje
## widoczny, nie zjeżdża); rama pomieszczeń – domyślny V4_BOTTOM. Dłuższa kwestia rośnie w górę.
@export var v4_bottom := V4_BOTTOM:
	set(v):
		if v4_bottom != v:
			v4_bottom = v
			if _tail != null:
				_place_bubble()

var _avatar: J4Box
var _portrait: TextureRect
var _tail: Control
var _bubble: J4Box
var _who: Label
var _hint: Label
var _line: Label
var _talk := DemonMotion.new(null, Vector2(0.5, 0.5), false)
var _phase := 1
var _chars_t := 0.0
var _slide_i := -1
var _slide_t := 0.0
## Wyciszony pasek (Piwnica pod ramą Zaplecza – RoomFrameV3 ma własny J4DemonBar): bez blipów liter.
var muted := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if v4:
		_avatar = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID, 3, Vector4.ZERO)
	else:
		_avatar = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 4]], Pal.VOID, 0, Vector4.ZERO)
	_avatar.position = AVATAR_AT
	_portrait = UiAssets.boxed(J4Bits.demon_mini(1), Vector2(_portrait_px(), _portrait_px()))
	_avatar.add_child(_portrait)
	add_child(_avatar)
	TutorialHint.tag(_avatar, "demon_bar")  # samouczek modalny (D250)
	_talk.target = _portrait
	add_child(_talk)
	_bubble = J4Box.make([[Pal.INK, 4]], Pal.BONE, 6, BUBBLE_PAD)
	_bubble.name = "Bubble"
	var col := UiBits.vbox(4)
	var head := UiBits.hbox(24)
	_who = J4Bits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint = J4Bits.label(tr("HUD_J4_SPEECH_HINT"), &"LabelSpeechWho", Pal.FLESH_DARK)
	_hint.visible = not v4  # v4: bez `CLICK HIM · COUNTER` (plan §4)
	head.add_child(_who)
	head.add_child(_hint)
	col.add_child(head)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_line)
	_bubble.add_child(col)
	_bubble.gui_input.connect(_on_bubble)
	# Z01: tekst zawija się dopiero po ułożeniu – dymek rośnie w dół i wychodził poza dolną krawędź ekranu; przy
	# każdej zmianie rozmiaru dół wraca na BUBBLE_BOTTOM (dłuższa kwestia rośnie w górę).
	_bubble.resized.connect(_keep_bottom)
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bubble)
	TutorialHint.tag(_bubble, "demon_speech")
	_tail = Control.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)
	add_child(_tail)
	EventBus.demon_speech.connect(_on_speech)
	EventBus.demon_speech_ended.connect(func(_p: Dictionary) -> void: _set_shown(false))
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _show_portrait())
	EventBus.life_started.connect(func(_p: Dictionary) -> void:  # nowe życie – bez ostatniej kwestii poprzedniego
		_set_shown(false))
	_set_shown(false)
	var cur: Dictionary = Run.demon.current_json() if Run.is_alive and Run.demon != null else {}
	if not cur.is_empty():
		_on_speech(cur)


## Co klatkę z warstwy Piwnicy J4: faza demona ze snapshotu.
func sync(snap: Dictionary, _delta: float) -> void:
	if _bubble.visible and not shown_speech(snap.get("speech", {}) as Dictionary):
		_set_shown(false)  # Z11 / 21.12: dymek i ikona tylko przy kwestii samouczka
	var ph := J4Bits.demon_phase(snap)
	if ph != _phase:
		_phase = ph
		_show_portrait()


func _process(delta: float) -> void:
	if _slide_i >= 0:
		_slide_t += delta
		if _slide_t >= SLIDE_S:
			_slide_t = 0.0
			_slide_i += 1
			if _slide_i >= SLIDE_STEPS.size():
				_slide_i = -1
			_place_bubble()
	var typing := _bubble.visible and _line.visible_characters >= 0 \
		and _line.visible_characters < _line.get_total_character_count()
	_talk.talk(typing)
	if typing:
		_chars_t += delta
		var step := _char_s()
		while _chars_t >= step and _line.visible_characters >= 0:
			_chars_t -= step
			if not muted:
				MenuBits.blip(_line.text, _line.visible_characters)
			_line.visible_characters += 1
			if _line.visible_characters >= _line.get_total_character_count():
				_line.visible_characters = -1


## Sekundy na znak: `ui.demon_type_cps` (Z11; ta sama liczba w DemonSystem – czas dymka).
static func _char_s() -> float:
	var cps := float(DB.balance.get_value("ui.demon_type_cps", 0.0))
	return 1.0 / cps if cps > 0.0 else CHAR_S


## 21.12.2026: czy kwestię (payload `demon_speech` / `run.speech`) pokazać – tylko rodzaje z SHOWN_KINDS.
static func shown_speech(p: Dictionary) -> bool:
	return not p.is_empty() and SHOWN_KINDS.has(str(p.get("kind", "")))


func _on_speech(p: Dictionary) -> void:
	if not shown_speech(p):
		if _bubble.visible:
			_set_shown(false)  # kwestia spoza samouczka wyparła samouczek – dymek znika, nic nie mówi
		return
	_line.text = tr(String(p.get("key", ""))).format(p.get("args", {}))
	var was := _bubble.visible
	_set_shown(true)
	if Settings.reduce_motion:
		_line.visible_characters = -1
		_slide_i = -1
	else:
		_line.visible_characters = 0
		_chars_t = 0.0
		if not was:
			_slide_i = 0
			_slide_t = 0.0
	_place_bubble()
	_place_bubble.call_deferred()  # po przeliczeniu zawijania tekstu (bez wsuwania nie ma kolejnych wywołań)


func _on_bubble(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _line.visible_characters >= 0:
			_line.visible_characters = -1
		else:
			GameAPI.decide({"id": &"dismiss_speech", "params": {}})
		_bubble.accept_event()


## Dymek widoczny (demon mówi).
func speaking() -> bool:
	return _bubble != null and _bubble.visible


func _set_shown(on: bool) -> void:
	_bubble.visible = on
	_tail.visible = on
	_avatar.visible = on  # 21.12: bez stałego awatara – ikona tylko przy kwestii samouczka
	if not on:
		_talk.talk(false)
		_show_portrait()


## Szerokość dymka wg tekstu (570…700), dół na BUBBLE_BOTTOM – dłuższa kwestia rośnie w górę.
func _place_bubble() -> void:
	var font := _line.get_theme_font(&"font")
	var fs := _line.get_theme_font_size(&"font_size")
	var tw := font.get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else BUBBLE_MAX_W
	var chrome := 8.0 + BUBBLE_PAD.x + BUBBLE_PAD.z
	var w := V4_BUBBLE_W if v4 else clampf(ceilf(tw + chrome), BUBBLE_MIN_W, BUBBLE_MAX_W)
	_line.custom_minimum_size = Vector2(w - chrome, 0)
	_bubble.custom_minimum_size = Vector2(w, 0)
	_bubble.reset_size()
	var slide := float(SLIDE_STEPS[_slide_i]) if _slide_i >= 0 else 0.0
	_bubble.position = Vector2(_bubble_x(), _bottom() - _bubble.size.y + slide)
	if v4:  # ikona przy dole dymka, ogon 22 px nad dołem dymka (makieta `.say:before`)
		var left := roundf(v4_center_x - (V4_ICON + V4_GAP + V4_BUBBLE_W) * 0.5)
		_avatar.position = Vector2(left, v4_bottom - V4_ICON_LIFT - V4_ICON + slide)
		_tail.position = Vector2(_bubble_x() - 20, _bubble.position.y + _bubble.size.y - 22 - 24)
	else:
		_tail.position = Vector2(BUBBLE_X - 20, _bubble.position.y + 22)
	_tail.size = Vector2(24, 24)
	_tail.queue_redraw()


func _keep_bottom() -> void:
	if _tail == null:
		return
	var slide := float(SLIDE_STEPS[_slide_i]) if _slide_i >= 0 else 0.0
	var y := _bottom() - _bubble.size.y + slide
	if _bubble.position.y != y:
		_bubble.position.y = y
		_tail.position.y = y + (_bubble.size.y - 46.0 if v4 else 22.0)


func _bubble_x() -> float:
	if v4:
		return roundf(v4_center_x - (V4_ICON + V4_GAP + V4_BUBBLE_W) * 0.5) + V4_ICON + V4_GAP
	return BUBBLE_X


func _bottom() -> float:
	return v4_bottom if v4 else BUBBLE_BOTTOM


func _portrait_px() -> int:
	return V4_ICON - 10 if v4 else PORTRAIT  # ramki 3 + 2 z każdej strony


## Ogon dymka w lewo (do awatara): trójkąt schodkami 4 px – `ink`, w środku `bone` (wchodzi na krawędź dymka).
func _draw_tail() -> void:
	for i in 6:
		var h := 4.0 + i * 4.0
		_tail.draw_rect(Rect2(Vector2(i * 4.0, 12.0 - h * 0.5), Vector2(4, h)), Pal.INK)
		if i >= 2:
			var h2 := h - 8.0
			_tail.draw_rect(Rect2(Vector2(i * 4.0, 12.0 - h2 * 0.5), Vector2(8 if i == 5 else 4, h2)), _bubble.fill)


func _show_portrait() -> void:
	if _portrait == null:
		return
	var id := J4Bits.demon_mini(_phase)
	UiAssets.fit(_portrait, id, Vector2(_portrait_px(), _portrait_px()))
