# Plansza odblokowania postaci (ScreenCharacterUnlock, 03_ekrany §11; spec docs/grafika/ekrany/character_unlock.md;
# H3). Pokazywana po rozliczeniu, przed podsumowaniem (kolejka `start_flow.unlocks_pending`). Bez demona.
# v6 (15.11.2026, wygląd jak wybór postaci v6 – dziedziczy elementy CharacterSelectScreen): tło postaci na cały
# ekran z winietą, tytuł `+ NEW CHARACTER UNLOCKED +` 48 na ścianie, postać v4d 448×700 na (421, 196) z wjazdem
# `unlock_enter` (sylwetka → kolor), pasek głów 112×112 (nowa postać w ramce `alarm`, bez klików, bez chevronów),
# prawy panel 630×1080: imię 56, opis, `CONDITION MET` z kaflami spełnionych celów, BOON / BANE; przy dole
# tabliczki `PLAY AS <NAME>` (wyróżniona) i `CONTINUE` (PlaqueButton, D261).
# Akcje: `play_as {character}` / `continue_unlock` (Enter / Esc = CONTINUE).
# Przy `Settings.reduce_motion` (i bez taśmy) postać od razu w kolorze.
class_name CharacterUnlockScreen
extends CharacterSelectScreen

const BTN_GAP := 16

var _c: Dictionary = {}
var _frames: Array[Texture2D] = []
var _frame_t: Array[float] = []  # czas klatki (s)
var _frame_i := 0
var _frame_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var id := str(args.get("character", ""))
	if id == "":
		var pend: Array = (_snap.get("start_flow", {}) as Dictionary).get("unlocks_pending", [])
		id = str(pend[0]) if not pend.is_empty() else ""
	_sel = CharBits.find(_chars, id)
	_c = _cur()
	add_child(_rect(Rect2(0, 0, 1920, 1080), Pal.INK))
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.texture = UiAssets.texture(UiAssets.blood_variant(StringName(str(_c.get("background_id", "")))),
		Vector2i(1920, 1080))
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_bg)
	var dim := _rect(Rect2(0, 0, 1920, 1080), Pal.INK)
	var mat := ShaderMaterial.new()
	mat.shader = DIM_SHADER
	mat.set_shader_parameter(&"ink", Pal.INK)
	dim.material = mat
	add_child(dim)
	_build_hero()
	var tex := UiAssets.texture(UiAssets.blood_variant(StringName(str(_c.get("portrait_id", "")))), Vector2i(256, 400))
	for t: TextureRect in [_hero_sh, _hero_art]:
		t.texture = tex
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hero_sh.modulate = Color(Pal.INK, 0.6)
	add_child(_title())
	_roster = Control.new()
	_roster.position = Vector2(0, ROSTER_Y)
	_roster.size = Vector2(FIELD_W, 1080 - ROSTER_Y)
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(_roster, &"center", &"end")
	add_child(_roster)
	_build_roster()
	_build_side()
	_build_unlock_body()
	_build_buttons()
	play_enter()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## `+ NEW CHARACTER UNLOCKED +` – Silkscreen 48 `bone` (plusy `blood`), twardy cień 5 `ink`, na ścianie.
func _title() -> Control:
	var row := UiBits.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.position = TITLE_POS
	for part: Array in [["+", Pal.BLOOD], [tr("UI_NEW_CHARACTER_UNLOCKED"), Pal.BONE], ["+", Pal.BLOOD]]:
		var l := UiBits.label(part[0], &"LabelPlaque", part[1])
		l.add_theme_font_size_override(&"font_size", 48)
		l.uppercase = true
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		CharBits.text_shadow(l, Pal.INK, 5)
		row.add_child(l)
	return row


## Hook Animatora (M11 `unlock_enter`): sylwetka → kolor 7 klatek z wpisu `char_<id>_unlock_enter`; brak taśmy albo
## reduce_motion → postać od razu w kolorze (statyczny sprite).
## Pasek głów jak na wyborze, ale tylko do oglądania: nowa postać zaznaczona, klik nic nie robi.
func _build_roster() -> void:
	UiBits.clear(_roster)
	var n := _chars.size()
	var x0 := roundf((FIELD_W - (n * TILE + (n - 1) * ROSTER_GAP)) / 2.0)
	for i in n:
		var item := _roster_item(_chars[i], i == _sel, func() -> void: pass)
		item.mouse_default_cursor_shape = Control.CURSOR_ARROW
		item.position = Vector2(x0 + i * (TILE + ROSTER_GAP), 0)
		_roster.add_child(item)


## Imię, opis, `CONDITION MET` (spełnione cele; tryb `all` – wszystkie), BOON / BANE.
func _build_unlock_body() -> void:
	UiBits.clear(_body)
	_body.add_child(_name(tr(str(_c.get("name_key", "")))))
	_body.add_child(_gap(22))
	_body.add_child(_wrap(_desc(_c), Pal.BONE_SHADE))
	_body.add_child(_gap(12))
	_body.add_child(_section(tr("UI_CONDITION_MET")))
	var shown := 0
	for g: Dictionary in _c.get("goals", []):
		if bool(g.get("met", false)) or str(_c.get("mode", "")) == "all":
			if shown > 0:
				_body.add_child(_gap(12))
			_body.add_child(_goal_tile(g))
			shown += 1
	_body.add_child(_gap(30))
	var cid := str(_c.get("id", ""))
	var icons: Dictionary = MOD_ICONS.get(cid, {})
	for kind: String in ["boon", "bane"]:
		var kargs: Dictionary = _c.get(kind + "_args", {})
		var text := CharBits.tr_key(str(_c.get(kind + "_key", "")), kargs)
		var title_key := "CHAR_%s_%s_TITLE" % [cid.to_upper(), kind.to_upper()]
		var desc_key := "CHAR_%s_%s_DESC" % [cid.to_upper(), kind.to_upper()]
		var title := CharBits.tr_key(title_key, kargs) if _has_key(title_key) else ""
		if _has_key(desc_key):
			text = tr(desc_key)
		var icon: StringName = icons.get(kind, StringName(str(_c.get(kind + "_icon", ""))))
		_body.add_child(_mod_tile(kind, icon, title, text))
		if kind == "boon":
			_body.add_child(_gap(18))


## Dwie tabliczki przy dole panelu: `PLAY AS <NAME>` (wyróżniona) nad `CONTINUE`.
func _build_buttons() -> void:
	UiBits.clear(_btn_box)
	var cname := tr(str(_c.get("name_key", "")))
	_btn_box.add_child(_flat_button(tr("UI_PLAY_AS_FMT").format({"name": cname}), true,
		Vector2(0, -BTN_H - BTN_GAP), _play_as))
	_btn_box.add_child(_flat_button(tr("UI_CONTINUE_CAPS"), false, Vector2.ZERO, _continue))


## Przycisk jak `BEGIN LIFE` z wyboru: tabliczka PlaqueButton (D261) szerokości panelu; `primary` – lampka świeci.
func _flat_button(text: String, primary: bool, pos: Vector2, on_press: Callable) -> Control:
	var b := PlaqueButton.make(text, Vector2(SIDE_W, BTN_H), primary)
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = b.custom_minimum_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(on_press)
	return b


## Hook Animatora (M11 `unlock_enter`): klatki taśmy `char_<id>_unlock_enter` (256×400, jak portret) podmieniane na
## postaci 448×700 z czasami z SpriteFrames; brak taśmy albo reduce_motion → postać od razu w kolorze.
func play_enter() -> void:
	var anim_id := StringName("%s_unlock_enter" % str(_c.get("portrait_id", "")))
	var sf := UiAssets.sprite_frames(anim_id)
	if Settings.reduce_motion or sf == null:
		return
	var anim := UiAssets.blood_anim(anim_id, &"unlock_enter")
	if not sf.has_animation(anim):
		return
	var fps := maxf(1.0, sf.get_animation_speed(anim))
	_frames.clear()
	_frame_t.clear()
	for i in sf.get_frame_count(anim):
		_frames.append(sf.get_frame_texture(anim, i))
		_frame_t.append(sf.get_frame_duration(anim, i) / fps)
	if _frames.is_empty():
		return
	_frame_i = 0
	_frame_left = _frame_t[0]
	_hero_art.texture = _frames[0]


func _process(delta: float) -> void:
	if _frames.is_empty():
		return
	_frame_left -= delta
	while _frame_left <= 0.0:
		_frame_i += 1
		if _frame_i >= _frames.size():
			_hero_art.texture = UiAssets.texture(UiAssets.blood_variant(StringName(str(_c.get("portrait_id", "")))),
				Vector2i(256, 400))
			_frames.clear()
			return
		_frame_left += _frame_t[_frame_i]
		_hero_art.texture = _frames[_frame_i]


func _play_as() -> void:
	GameAPI.decide({"id": "play_as", "params": {"character": str(_c.get("id", ""))}})


func _continue() -> void:
	GameAPI.decide({"id": "continue_unlock"})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_continue()
