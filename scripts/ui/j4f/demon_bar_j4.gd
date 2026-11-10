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
const CHAR_S := 0.03
const TALK_S := 0.25
const SLIDE_STEPS: Array[int] = [56, 28, 0]
const SLIDE_S := 0.05
const TALK_TAPE := &"demon_avatar_talk"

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 4]], Pal.VOID, 0, Vector4.ZERO)
	_avatar.position = AVATAR_AT
	_portrait = UiAssets.boxed(J4Bits.demon_mini(1), Vector2(PORTRAIT, PORTRAIT))
	_avatar.add_child(_portrait)
	_avatar.tooltip_text = tr("HUD_J4_DEMON_TIP")
	J4Bits.clickable(_avatar, func() -> void: GameAPI.decide({"id": &"open_counter", "params": {}}))
	add_child(_avatar)
	_talk.target = _portrait
	_talk.paused = true
	add_child(_talk)
	_bubble = J4Box.make([[Pal.INK, 4]], Pal.BONE, 6, BUBBLE_PAD)
	var col := UiBits.vbox(4)
	var head := UiBits.hbox(24)
	_who = J4Bits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint = J4Bits.label(tr("HUD_J4_SPEECH_HINT"), &"LabelSpeechWho", Pal.FLESH_DARK)
	head.add_child(_who)
	head.add_child(_hint)
	col.add_child(head)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_line)
	_bubble.add_child(col)
	_bubble.gui_input.connect(_on_bubble)
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bubble)
	_tail = Control.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)
	add_child(_tail)
	EventBus.demon_speech.connect(_on_speech)
	EventBus.demon_speech_ended.connect(func(_p: Dictionary) -> void:
		if SPEECH_STAYS:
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


## Co klatkę z warstwy Piwnicy J4: faza demona ze snapshotu.
func sync(snap: Dictionary, _delta: float) -> void:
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
		while _chars_t >= CHAR_S and _line.visible_characters >= 0:
			_chars_t -= CHAR_S
			if not muted:
				MenuBits.blip(_line.text, _line.visible_characters)
			_line.visible_characters += 1
			if _line.visible_characters >= _line.get_total_character_count():
				_line.visible_characters = -1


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
	var w := clampf(ceilf(tw + chrome), BUBBLE_MIN_W, BUBBLE_MAX_W)
	_line.custom_minimum_size = Vector2(w - chrome, 0)
	_bubble.custom_minimum_size = Vector2(w, 0)
	_bubble.reset_size()
	var slide := float(SLIDE_STEPS[_slide_i]) if _slide_i >= 0 else 0.0
	_bubble.position = Vector2(BUBBLE_X, BUBBLE_BOTTOM - _bubble.size.y + slide)
	_tail.position = Vector2(BUBBLE_X - 20, _bubble.position.y + 22)
	_tail.size = Vector2(24, 24)
	_tail.queue_redraw()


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
	UiAssets.fit(_portrait, id, Vector2(PORTRAIT, PORTRAIT))
