# DemonSpeech na dolnym pasku Piwnicy (makieta ScreenCellar, wariant D: awatar 84×84 z ramką `scab`, dymek
# `bone` 700 px z ogonem). Demon jest tylko przy dialogu/ofercie (W2) – bez dymka pasek jest pusty.
# Tekst literka po literce (1 znak / 30 ms), awatar wsuwa się od dołu w 3 klatkach (pozycje skokowe).
# reduce_motion: pełny tekst od razu, bez wsuwania. Klik w dymek/awatar → GameAPI.decide(dismiss_speech).
# UI nie zmienia kolejki dymków – robi to DemonSystem po akcji.
# M12: blip co drugi znak (`demon_blip_low|mid|high`, MenuBits.blip); kwestie samouczka idą tym samym dymkiem,
# podświetlenie celu – TutorialHint (main.tscn/Overlay).
# Awatar `demon_avatar_talk` (2 kl., 4 fps, UiAnim) gra tylko, gdy dymek pisze; potem klatka 0 (= portret).
extends Control

const CHAR_S := 0.03  # typewriter: +1 znak co 30 ms (02_komponenty / skill ekrany-ui)
const SLIDE_S := 0.05  # jedna klatka wsuwania awatara
const SLIDE_STEPS: Array[int] = [56, 28, 0]  # przesunięcie w dół (px) w kolejnych klatkach

var _chars_t := 0.0
var _slide_i := -1
var _slide_t := 0.0
var _talk := UiAnim.new()

@onready var _avatar: Control = %Avatar
@onready var _portrait: TextureRect = %Portrait
@onready var _tail: TextureRect = %Tail
@onready var _bubble: Control = %Bubble
@onready var _who: Label = %Who
@onready var _hint: Label = %Hint
@onready var _line: Label = %Line


func _ready() -> void:
	UiAssets.set_sprite(_portrait, &"demon_portrait")
	_talk.target = _portrait
	_talk.paused = true
	add_child(_talk)
	_talk.play(&"demon_avatar_talk")
	UiAssets.set_sprite(_tail, &"speech_tail")
	_hint.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_bubble.gui_input.connect(_on_click)
	_avatar.gui_input.connect(_on_click)
	EventBus.demon_speech.connect(_on_speech)
	EventBus.demon_speech_ended.connect(_on_ended)
	_set_shown(false)
	var cur: Dictionary = Run.demon.current_json() if Run.demon != null else {}
	if not cur.is_empty():
		_on_speech(cur)


func _process(delta: float) -> void:
	if _slide_i >= 0:
		_slide_t += delta
		if _slide_t >= SLIDE_S:
			_slide_t = 0.0
			_slide_i += 1
			if _slide_i >= SLIDE_STEPS.size():
				_slide_i = -1
			_place_avatar()
	var typing := _line.visible_characters >= 0 and _line.visible_characters < _line.get_total_character_count()
	if _talk.paused == typing:
		_talk.paused = not typing
		if not typing:
			_talk.reset()
	if typing:
		_chars_t += delta
		while _chars_t >= CHAR_S and _line.visible_characters >= 0:
			_chars_t -= CHAR_S
			MenuBits.blip(_line.text, _line.visible_characters)  # M12: blipy demona (AudioHub, szyna Voice)
			_line.visible_characters += 1
			if _line.visible_characters >= _line.get_total_character_count():
				_line.visible_characters = -1


func _on_speech(p: Dictionary) -> void:
	var key := String(p.get("key", ""))
	var args: Dictionary = p.get("args", {})
	_who.text = tr("HUD_SPEECH_WHO")
	_hint.text = tr("HUD_SPEECH_HINT")
	_line.text = tr(key).format(args)
	var was_shown := _bubble.visible
	_set_shown(true)
	if Settings.reduce_motion:
		_line.visible_characters = -1
		_slide_i = -1
	else:
		_line.visible_characters = 0
		_chars_t = 0.0
		if not was_shown:
			_slide_i = 0
			_slide_t = 0.0
	_place_avatar()


func _on_ended(_p: Dictionary) -> void:
	# Następny dymek z kolejki przychodzi osobnym `demon_speech` w tym samym ticku.
	_set_shown(false)


func _on_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _line.visible_characters >= 0:
			_line.visible_characters = -1  # pierwszy klik dopisuje tekst do końca
		else:
			GameAPI.decide({"id": &"dismiss_speech", "params": {}})
		accept_event()


func _set_shown(on: bool) -> void:
	_avatar.visible = on
	_tail.visible = on
	_bubble.visible = on


func _place_avatar() -> void:
	_avatar.position.y = SLIDE_STEPS[_slide_i] if _slide_i >= 0 else 0
