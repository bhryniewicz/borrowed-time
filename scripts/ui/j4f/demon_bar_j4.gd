# Demon na dolnym pasku Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/demon-avatar-bubble.png`, system `DemonDialog`):
# awatar 84×84 (miniatura Zawoalowanego wg fazy – D183) w ramce `ink` 3 + `scab` 4 stoi na pasku zawsze – klik w
# demona = Lada (`open_counter`). Dymek `bone` (obrys `ink` 4, cień 6, ogon w lewo) tylko przy kwestii (W2):
# `THE DEMON` + `CLICK HIM · COUNTER`, tekst Pixelify 22 literka po literce (30 ms); klik w dymek – najpierw dopisuje
# tekst, potem `dismiss_speech`. Mówienie: taśma Animatora `demon_avatar_talk` (animacja `talk` / `talk_p2` / `talk_p3`
# wg fazy), gdy jest; inaczej podmiana miniatur neutral/speaking co 0,25 s (ruch tylko klatkami). `reduce_motion`:
# pełny tekst, bez podmiany i wsuwania. SPEECH_STAYS (wzorzec J4 – autor jeszcze potwierdza): po końcu kwestii dymek
# zostaje z ostatnią kwestią, przygaszony (`bone-shade`, tekst `flesh-dark`); false = dymek znika jak w W2.
# Na ekranie: awatar (418, 976), dymek od x 545, dół 1066. Zdarzenia `demon_speech` / `demon_speech_ended`
# (API.md §3), faza ze snapshotu (J4Bits.demon_phase). Nic nie liczy.
# Piwnica v4 (`v4 = true`, Z05/Z11 – makieta ScreenCellar-v4 `.dgrp`, D222): bez popiersia na stałe – mała ikona
# 56×56 (ramka `ink` 3 + `scab` 2, cień 3; taśma `demon_avatar_talk`) i dymek 620 px na środku dołu (grupa wyśrodkowana
# na x 766, dół 22 px nad krawędzią ekranu), tylko gdy demon mówi; po `demon_speech_ended` znikają oba; bez
# `CLICK HIM · COUNTER` i bez kliku w demona (Lada – karta DEMON w panelu). Logika czasu kwestii (4 s, odstępy) –
# Z11 po stronie DemonSystem. Rama Zaplecza i pomieszczeń (RoomFrameV3) też w trybie v4 (D212, recenzja 13.11).
# Z11 (D212): tempo pisania `ui.demon_type_cps` (35 zn./s; klik kończy tekst od razu, drugi klik – `dismiss_speech`),
# dymek znika z `demon_speech_ended` (koniec `ttl_s` = pisanie + `ui.demon_hold_s`); w v4 dodatkowo strażnik: pusty
# `run.speech` w snapshocie = brak dymka i ikony.
# Z24 Danina (D225, D228; makieta v4 `.say` z `.pay`, `.tm`): stan z `run.tribute` (nie z dymka). `announced` – nagłówek
# `THE DEMON · TRIBUTE`, z prawej `TRIBUTE IN 0:10` (`next_s`); `demanded` – z prawej czas do końca okna
# (`deadline_s`), pod tekstem `TributeSlot`: dwa przyciski `PAY · N` z ikoną Krwi i Dusz (`pay_tribute {currency}`;
# brak waluty – `can_*` false → przycisk wyłączony) i pasek odliczania `alarm` (`left_s / total_s`, ramka `ink`).
# Dymek stoi przez całe okno Daniny, nawet gdy kwestia już zgasła (tekst zapasowy `DEMON_TRIBUTE_DEMAND`). Ta sama
# klasa w ramie Zaplecza (RoomFrameV3) – przyciski działają nad każdym panelem, który nie pauzuje (D228).
# D246 (feedback 14.11): licznik Daniny stoi stale na polu (J4TributeBadge), więc zapowiedź (`announced`) nie trzyma
# już dymka na siłę – dymek zapowiedzi żyje tyle, co kwestia demona (nagłówek `TRIBUTE IN m:ss`, gdy widoczny);
# na siłę stoi tylko żądanie (`demanded` – przyciski PAY).
# D256 T3 Nadpłata (Q-317): pod PAY drugi rząd `PAY ×2 · N · +0:10` (ButtonSecondary, ikona waluty) – akcja
# `pay_tribute {currency, overpay: true}`; kwota `overpay_blood/_souls`, mnożnik `overpay_mult`, piasek
# `overpay_sand_s`, dostępność `can_overpay_*` (brak waluty / limit `overpaid` ≥ `overpay_limit` – tooltip powodu).
class_name J4DemonBar
extends Control

const AVATAR_AT := Vector2(418, 976)
const PORTRAIT := 84
const BUBBLE_X := 545.0
const BUBBLE_BOTTOM := 1066.0
const BUBBLE_MIN_W := 570.0
const BUBBLE_MAX_W := 680.0  # od x 1240 stoją przyciski ofert (FINE PRINT / SCHEMATIC OFFER)
const SPEECH_STAYS := true
const BUBBLE_PAD := Vector4(16, 10, 18, 12)
const CHAR_S := 0.03  # zapas, gdy brak `ui.demon_type_cps`
const TALK_S := 0.25
const SLIDE_STEPS: Array[int] = [56, 28, 0]
const SLIDE_S := 0.05
const TALK_TAPE := &"demon_avatar_talk"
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

var _avatar: J4Box
var _portrait: TextureRect
var _tail: Control
var _bubble: J4Box
var _who: Label
var _hint: Label
var _line: Label
var _talk := UiAnim.new()
var _phase := 1
var _chars_t := 0.0
var _talk_t := 0.0
var _talk_frame := 0
var _slide_i := -1
var _slide_t := 0.0
var _dim := false
## Wyciszony pasek (Piwnica pod ramą Zaplecza – RoomFrameV3 ma własny J4DemonBar): bez blipów liter.
var muted := false
var _talk_anim: StringName = &""
var _tribute: VBoxContainer  # Z24: PAY · n ×2 + pasek odliczania
var _pay: Dictionary = {}  # waluta → Button
var _over: Dictionary = {}  # D256: waluta → Button PAY ×2 (Nadpłata)
var _bar: Control
var _bar_frac := 0.0
var _tr_state := "idle"
var _tr_sig := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if v4:
		_avatar = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID, 3, Vector4.ZERO)
	else:
		_avatar = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 4]], Pal.VOID, 0, Vector4.ZERO)
	_avatar.position = AVATAR_AT
	_portrait = UiAssets.boxed(J4Bits.demon_mini(1), Vector2(_portrait_px(), _portrait_px()))
	_avatar.add_child(_portrait)
	if not v4:
		_avatar.tooltip_text = tr("HUD_J4_DEMON_TIP")
		J4Bits.clickable(_avatar, func() -> void: GameAPI.decide({"id": &"open_counter", "params": {}}))
	add_child(_avatar)
	TutorialHint.tag(_avatar, "demon_bar")  # samouczek modalny (D250)
	_talk.target = _portrait
	_talk.paused = true
	add_child(_talk)
	_bubble = J4Box.make([[Pal.INK, 4]], Pal.BONE, 6, BUBBLE_PAD)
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
	_tribute = _tribute_slot()
	col.add_child(_tribute)
	TutorialHint.tag(_tribute, "tribute")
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
	EventBus.demon_speech_ended.connect(func(_p: Dictionary) -> void:
		if _tr_state == "demanded":
			return  # Z24: dymek żądania Daniny stoi przez całe okno (stan z run.tribute)
		if SPEECH_STAYS and not v4:
			_set_dim(true)
		else:
			_set_shown(false))
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _show_portrait())
	EventBus.life_started.connect(func(_p: Dictionary) -> void:  # nowe życie – bez ostatniej kwestii poprzedniego
		_set_dim(false)
		_set_shown(false))
	_set_shown(false)
	var cur: Dictionary = Run.demon.current_json() if Run.is_alive and Run.demon != null else {}
	if not cur.is_empty():
		_on_speech(cur)


## Z24: przyciski `PAY · N` (Krew, Dusze) i pasek odliczania `alarm` pod tekstem dymka; widoczne tylko w `demanded`.
func _tribute_slot() -> VBoxContainer:
	var box := UiBits.vbox(12)
	box.name = "TributeSlot"
	box.visible = false
	var row := UiBits.hbox(16)
	for cur: String in ["blood", "souls"]:
		# 15.11: tabliczka PlaqueButton 64 px – napis `PAY · N`, ikona waluty przy prawej krawędzi lica
		var b := PlaqueButton.make("", Vector2(0, 64))
		b.name = "Pay_" + cur
		var pi := UiAssets.boxed(&"icon_blood" if cur == "blood" else &"icon_soul", Vector2(24, 24))
		UiAssets.apply_filter(pi, &"icon_soul")
		pi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pi.anchor_left = 1.0
		pi.anchor_right = 1.0
		pi.anchor_top = 0.5
		pi.anchor_bottom = 0.5
		pi.offset_left = -PlaqueButton.SHADOW - 54
		pi.offset_right = -PlaqueButton.SHADOW - 30
		pi.offset_top = -15
		pi.offset_bottom = 9
		b.add_child(pi)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pay_tribute.bind(cur))
		row.add_child(b)
		_pay[cur] = b
	box.add_child(row)
	var orow := UiBits.hbox(16)
	orow.name = "Overpay"
	for cur: String in ["blood", "souls"]:
		var ob := Button.new()
		ob.name = "Overpay_" + cur
		ob.theme_type_variation = &"ButtonSecondary"
		ob.focus_mode = Control.FOCUS_NONE
		ob.custom_minimum_size = Vector2(0, 40)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.icon = UiAssets.texture(&"icon_blood" if cur == "blood" else &"icon_soul")
		ob.expand_icon = true
		ob.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ob.add_theme_constant_override(&"icon_max_width", 20)
		ob.add_theme_font_size_override(&"font_size", 16)
		UiAssets.apply_filter(ob, &"icon_soul")
		ob.pressed.connect(_pay_tribute.bind(cur, true))
		orow.add_child(ob)
		_over[cur] = ob
	box.add_child(orow)
	_bar = Control.new()
	_bar.name = "Countdown"
	_bar.custom_minimum_size = Vector2(0, 10)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(func() -> void:
		_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), Pal.INK)
		_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(roundf(_bar.size.x * _bar_frac), _bar.size.y)), Pal.ALARM))
	box.add_child(_bar)
	return box


func _pay_tribute(cur: String, overpay := false) -> void:
	var params := {"currency": cur, "overpay": true} if overpay else {"currency": cur}
	GameAPI.decide({"id": &"pay_tribute", "params": params})


## Z24: stan Daniny ze snapshotu `run.tribute` – nagłówek, licznik, przyciski, pasek; dymek stoi przez całe okno.
func _sync_tribute(t: Dictionary) -> void:
	var st := str(t.get("state", "idle"))
	var forced := st == "demanded"
	var active := forced or (st == "announced" and _bubble.visible and not _dim)  # D246: zapowiedź – tylko z kwestią
	if active:
		if forced and (not _bubble.visible or _dim):
			if _line.text == "" or not _bubble.visible:
				_line.text = tr("DEMON_TRIBUTE_DEMAND").format({"blood": int(t.get("blood", 0)),
					"souls": int(t.get("souls", 0))}) if st == "demanded" else tr("DEMON_TRIBUTE_SOON").format(
					{"s": ceili(float(t.get("next_s", 0.0)))})
				_line.visible_characters = -1
			_set_dim(false)
			_set_shown(true)
			_place_bubble()
		_who.text = tr("UI_TRIBUTE_WHO")
		_hint.visible = true
		if st == "announced":
			_hint.text = tr("UI_TRIBUTE_IN_FMT").format({"t": Hourglass.format_seconds(ceili(float(t.get("next_s", 0.0))))})
		else:
			_hint.text = Hourglass.format_seconds(ceili(float(t.get("deadline_s", t.get("left_s", 0.0)))))
		_hint.add_theme_color_override(&"font_color", Pal.SCAB)
		var demanded := st == "demanded"
		if _tribute.visible != demanded:
			_tribute.visible = demanded
			_place_bubble()
		if demanded:
			var sig := "%d|%d|%s|%s|%s|%s|%d" % [int(t.get("blood", 0)), int(t.get("souls", 0)),
				t.get("can_blood", false), t.get("can_souls", false), t.get("can_overpay_blood", false),
				t.get("can_overpay_souls", false), int(t.get("overpaid", 0))]
			if sig != _tr_sig:
				_tr_sig = sig
				for cur: String in _pay:
					var b: Button = _pay[cur]
					b.text = tr("UI_TRIBUTE_PAY_FMT").format({"n": int(t.get(cur, 0))})
					b.disabled = not bool(t.get("can_" + cur, false))
					b.tooltip_text = tr("WHY_NO_CURRENCY") if b.disabled else tr("ACTION_PAY_TRIBUTE")
				_sync_overpay(t)
			var total := float(t.get("total_s", 0.0))
			var f := clampf(float(t.get("left_s", 0.0)) / total, 0.0, 1.0) if total > 0.0 else 0.0
			if not is_equal_approx(f, _bar_frac):
				_bar_frac = f
				_bar.queue_redraw()
	elif _tr_state != "idle" and _tr_state != "" and (_tribute.visible or _who.text != tr("HUD_SPEECH_WHO")):
		# koniec okna (albo zapowiedź bez dymka) – zwykły nagłówek, bez przycisków
		_who.text = tr("HUD_SPEECH_WHO")
		_hint.text = tr("HUD_J4_SPEECH_HINT")
		_hint.visible = not v4
		_hint.remove_theme_color_override(&"font_color")
		_tribute.visible = false
		_tr_sig = ""
		_place_bubble()
	_tr_state = st


## D256 T3: rząd Nadpłaty – `PAY ×2 · N · +0:10`; limit wyczerpany → `MAX` + tooltip; brak waluty → wyłączony.
func _sync_overpay(t: Dictionary) -> void:
	var limit := int(t.get("overpay_limit", 0))
	var used := int(t.get("overpaid", 0))
	var row := _over.get("blood", null) as Button
	if row != null:
		row.get_parent().visible = limit > 0
	for cur: String in _over:
		var ob: Button = _over[cur]
		ob.text = tr("UI_TRIBUTE_OVERPAY_FMT").format({"k": TextFmt.fmt(float(t.get("overpay_mult", 2.0)), "mult"),
			"n": int(t.get("overpay_" + cur, 0)), "t": Hourglass.format_seconds(ceili(float(t.get("overpay_sand_s",
			0.0))))})
		ob.disabled = not bool(t.get("can_overpay_" + cur, false))
		var why := "WHY_LIMIT" if used >= limit else "WHY_NO_CURRENCY"
		ob.tooltip_text = tr("UI_TRIBUTE_OVERPAY_TIP_FMT").format({"n": used, "max": limit}) + \
			("\n" + tr(why) if ob.disabled else "")


## Co klatkę z warstwy Piwnicy J4: faza demona ze snapshotu.
func sync(snap: Dictionary, _delta: float) -> void:
	var t: Dictionary = snap.get("tribute", {})
	_sync_tribute(t)
	var tribute_on := str(t.get("state", "idle")) == "demanded"
	if v4 and _bubble.visible and not tribute_on and (snap.get("speech", {}) as Dictionary).is_empty():
		_set_shown(false)  # Z11: dymek i ikona tylko, gdy demon mówi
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
	_animate_talk(typing, delta)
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


func _on_speech(p: Dictionary) -> void:
	_line.text = tr(String(p.get("key", ""))).format(p.get("args", {}))
	var was := _bubble.visible and not _dim
	_set_dim(false)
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
		if _dim:
			pass  # przygaszona ostatnia kwestia – nic do zamknięcia
		elif _line.visible_characters >= 0:
			_line.visible_characters = -1
		else:
			GameAPI.decide({"id": &"dismiss_speech", "params": {}})
		_bubble.accept_event()


func _set_shown(on: bool) -> void:
	_bubble.visible = on
	_tail.visible = on
	if v4:
		_avatar.visible = on
	if not on:
		_talk_frame = 0
		_show_portrait()


## Przygaszenie ostatniej kwestii (SPEECH_STAYS): tło `bone-shade`, tekst i podpis `flesh-dark`.
func _set_dim(on: bool) -> void:
	_dim = on
	_bubble.fill = Pal.BONE_SHADE if on else Pal.BONE
	_bubble.queue_redraw()
	if on:
		_line.visible_characters = -1
		_line.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	else:
		_line.remove_theme_color_override(&"font_color")
	_tail.queue_redraw()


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
		_avatar.position = Vector2(left, V4_BOTTOM - V4_ICON_LIFT - V4_ICON + slide)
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
	return V4_BOTTOM if v4 else BUBBLE_BOTTOM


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


func _animate_talk(typing: bool, delta: float) -> void:
	var anim := UiAssets.blood_anim(TALK_TAPE, &"talk" if _phase <= 1 else StringName("talk_p%d" % _phase))  # F4
	var sf := UiAssets.sprite_frames(TALK_TAPE)
	if sf != null and sf.has_animation(anim) and not Settings.reduce_motion:  # taśma Animatora – tylko przy pisaniu
		if typing:
			if _talk.paused or _talk_anim != anim:
				_talk_anim = anim
				_talk.paused = false
				_talk.play(TALK_TAPE, anim)
				UiAssets.apply_filter(_portrait, TALK_TAPE)
		elif not _talk.paused:
			_talk.paused = true
			_talk.stop()
			_talk_anim = &""
			_show_portrait()
		return
	if not typing or Settings.reduce_motion:
		if _talk_frame != 0:
			_talk_frame = 0
			_show_portrait()
		return
	_talk_t += delta
	if _talk_t >= TALK_S:
		_talk_t = 0.0
		_talk_frame = 1 - _talk_frame
		_show_portrait()


func _show_portrait() -> void:
	if _portrait == null:
		return
	var id := J4Bits.demon_mini(_phase, _talk_frame == 1)
	UiAssets.fit(_portrait, id, Vector2(_portrait_px(), _portrait_px()))
