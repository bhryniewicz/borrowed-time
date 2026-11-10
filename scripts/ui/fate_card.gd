# v3 (09.11.2026): ramki, rewersy i ilustracje rysowane w stałym rozmiarze ekranu (CardBits.fit) – pixel art albo
# ilustracja v3 (filtr z manifestu – UiAssets); ramka v3 rz. 7 – pętla holo `card_frame_holo_loop` (Animator, A3).
# FateCard (system designu `FateCard`, kamień M8 §5; spec docs/grafika/ekrany/envelope.md): Karta Losu 240×344
# (120×172 ×2). Rewers wspólny (`card_back`, z 1–3 pieczęciami `card_back_seal<n>` – Drobny Druk, D106: bez
# rodzaju klątwy) – rzadkości nie widać przed odsłonięciem (zasada 10). Awers: ilustracja `art_id` karty
# (`card_art_<id>`, 108×72 ×2) w oknie ramki, ramka `card_frame_r<1..7>` / `card_frame_bad_r<1..6>`, rz. 7 – holo
# w paletach (shaders/demonic_holo.gdshader, skokowo; `reduce_motion` → statyczne), pasek `RODZAJ · CZAS`, nazwa,
# opis (Pixelify 22, liczby z `desc_args`), klauzula Popielatej (`CLAUSE · …` `alarm`).
# Stany: zakryta / zakryta z pieczęciami / odkryta / wybrana (`PICKED` – obrys `bone` 4 px) / spalona (taśma
# `card_burn` – ostatnia klatka = popiół; bez ruchu: szachownica) / nieaktywna (szachownica).
# Odsłonięcie `reveal(c)` – wołane dopiero, gdy stan pokazuje kartę odkrytą (wynik ustalony, `card_revealed`):
# [pęknięcie pieczęci `card_seal_break_<n>` – Drobny Druk po SIGN] → [wahanie nad rewersem: rz. 5–6
# `card_hesitate`, rz. 7 `card_hesitate_r7`, drżenie 1 px – D108, Reżyser] → obrót `card_flip` (taki sam dla każdej
# karty, bez skali ułamkowej) → awers → efekt wg PRAWDZIWEJ rzadkości `card_reveal_r<1..7>` / `card_reveal_bad`
# (`_reduced` wg trybu krwi), rz. 6 wstrząs 2 px, zła karta drganie 1 px, rz. 7 holo zostaje. Bez fałszywego
# near-miss: wahanie 5–6 i 7 różnią się od pierwszej klatki, obrót jest identyczny. Brak taśmy → krok pominięty.
# `reduce_motion`: stan końcowy od razu (bez obrotu, wahania, wstrząsu i pętli).
# Komponent nic nie liczy: dostaje słownik karty ze stanu (sesja Koperty / Ręka) i emituje `pressed`.
class_name FateCard
extends Control

signal pressed
signal reveal_done

const HOLO := preload("res://shaders/demonic_holo.gdshader")
const SHAKE_R6: Array[int] = [2, -2, 2, -2, 0]  # wstrząs rz. 6 (px, skokami)
const SHAKE_BAD: Array[int] = [1, -1, 1, -1, 0]  # zła karta: 1 px ×4
const SHAKE_HESITATE: Array[int] = [1, -1, 0, 1, -1, 0, 1, -1, 0, 1, -1, 0, 1, -1, 0, 0]  # drżenie przy wahaniu
const SHAKE_STEP_S := 0.04
const FX_PAD := Vector2(24, 24)  # klatka efektu 144×196 ×2 wokół karty 240×344
const TITLE_24_MAX := 12
const DESC_LINES := 4  # Pixelify 22/28 w oknie 208×112; dłuższy opis – wielokropek, pełny tekst w podpowiedzi
const DESC_LINES_CLAUSE := 2  # klauzula Popielatej zasłania dolne linie

var card: Dictionary = {}
var picked := false
var burnt := false
var dimmed := false

var _back: TextureRect
var _art: TextureRect
var _frame: TextureRect
var _kind: Label
var _name: Label
var _desc: Label
var _clause: PanelContainer
var _clause_label: Label
var _over: Control  # wybór / spalenie
var _cover: TextureRect  # obrót, pieczęcie, spalenie (kadr karty 120×172 ×2)
var _fx: TextureRect  # wahanie i efekt rzadkości (kadr 144×196 ×2)
var _art_anim := UiAnim.new()
var _frame_anim := UiAnim.new()  # v3: holo ramki rz. 7 (`reduce_motion` → klatka 0 – UiAnim)
var _cover_anim := UiAnim.new()
var _fx_anim := UiAnim.new()
var _steps: Array[Dictionary] = []
var _step: Dictionary = {}
var _wait := 0.0
var _pending: Dictionary = {}
var _shake: Array[int] = []
var _shake_t := 0.0
var _base_x := 0.0
var _ashes := false
var _burning := false


func _init() -> void:
	custom_minimum_size = CardBits.CARD
	size = CardBits.CARD
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_back = CardBits.sprite(&"card_back", CardBits.CARD)
	add_child(_back)
	_art = TextureRect.new()
	_art.position = CardBits.ART_AT
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_art_anim.target = _art
	add_child(_art_anim)
	_frame = CardBits.sprite(&"card_frame_r1", CardBits.CARD)
	add_child(_frame)
	_frame_anim.target = _frame
	add_child(_frame_anim)
	_kind = _label(Rect2(12, 6, 216, 26), &"LabelLabel")
	_name = _label(Rect2(12, 184, 216, 28), &"LabelLabel")
	_desc = _label(Rect2(16, 220, 208, 112), &"LabelBody")
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_clause = SchemBits.box(Pal.VOID, 3, Vector4(6, 4, 6, 4), Pal.ALARM)
	_clause.position = Vector2(12, 282)
	_clause.custom_minimum_size = Vector2(216, 0)
	_clause_label = UiBits.label("", &"LabelLabel", Pal.ALARM)
	_clause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clause_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clause.add_child(_clause_label)
	add_child(_clause)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.size = CardBits.CARD
	add_child(_over)
	_cover = _layer(Vector2.ZERO, CardBits.CARD)
	_cover_anim.target = _cover
	_cover_anim.finished.connect(_on_cover_done)
	add_child(_cover_anim)
	_fx = _layer(-FX_PAD, CardBits.CARD + FX_PAD * 2.0)
	_fx_anim.target = _fx
	_fx_anim.finished.connect(_on_fx_done)
	add_child(_fx_anim)
	gui_input.connect(_on_input)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void:
		if _steps.is_empty() and _step.is_empty():
			_apply())
	_apply()


func _label(r: Rect2, variation: StringName) -> Label:
	var l := UiBits.label("", variation)
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.uppercase = variation != &"LabelBody"
	l.clip_text = variation != &"LabelBody"
	add_child(l)
	return l


func _layer(at: Vector2, sz: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.position = at
	t.size = sz
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.visible = false
	add_child(t)
	return t


## Ustawia kartę bez animacji (stan z sesji / Ręki).
func set_card(c: Dictionary) -> void:
	card = c
	if is_node_ready() and _steps.is_empty() and _step.is_empty():
		_apply()


func set_state(p_picked: bool, p_burnt: bool, p_dimmed := false) -> void:
	picked = p_picked
	burnt = p_burnt
	dimmed = p_dimmed
	if is_node_ready():
		_apply_over()


## Czy trwa sekwencja odsłaniania (pieczęć / wahanie / obrót).
func is_revealing() -> bool:
	return not _steps.is_empty() or not _step.is_empty()


## Odsłonięcie karty `c` (już odkrytej w stanie): `delay` – kolejność przy REVEAL ALL, `seals` – pieczęcie na
## rewersie przed SIGN (Drobny Druk). `reduce_motion` → od razu awers.
func reveal(c: Dictionary, delay := 0.0, seals := 0) -> void:
	if Settings.reduce_motion or not is_node_ready():
		card = c
		if is_node_ready():
			_apply()
		reveal_done.emit()
		return
	_pending = c
	_steps.clear()
	if delay > 0.0:
		_steps.append({"wait": delay})
	if seals > 0:
		_steps.append({"cover": StringName("card_seal_break_%d" % clampi(seals, 1, 3))})
	var r := int(c.get("rarity", 1))
	if r >= 7:
		_steps.append({"fx": &"card_hesitate_r7"})
	elif r >= 5:
		_steps.append({"fx": &"card_hesitate"})
	_steps.append({"cover": &"card_flip", "flip": true})
	_steps.append({"face": true})
	_next()


## Spalenie (Popielata – niewybrane): taśma `card_burn`, ostatnia klatka (popiół) zostaje. Bez ruchu – szachownica.
func burn() -> void:
	if _ashes or _burning:
		return
	if Settings.reduce_motion or not is_node_ready() or UiAssets.sprite_frames(&"card_burn") == null:
		set_state(picked, true, dimmed)
		return
	_burning = true
	_cover.visible = true
	_match_filter(_cover, &"card_burn")
	_cover_anim.play(&"card_burn")


func _next() -> void:
	_step = {} if _steps.is_empty() else _steps.pop_front()
	if _step.is_empty():
		return
	if _step.has("wait"):
		_wait = float(_step["wait"])
	elif _step.has("cover"):
		var id: StringName = _step["cover"]
		if UiAssets.sprite_frames(id) == null:
			_next()
			return
		_cover.visible = true
		_match_filter(_cover, id)
		if bool(_step.get("flip", false)):
			for n: CanvasItem in [_back, _art, _frame, _kind, _name, _desc, _clause]:
				n.visible = false
		_cover_anim.play(id)
	elif _step.has("fx"):
		var fx: StringName = _step["fx"]
		if UiAssets.sprite_frames(fx) == null:
			_next()
			return
		_fx.visible = true
		_match_filter(_fx, fx)
		_fx_anim.play(fx)
		_start_shake(SHAKE_HESITATE)
	elif _step.has("face"):
		_step = {}
		card = _pending
		_pending = {}
		_apply()
		_after_reveal()
		reveal_done.emit()


func _on_cover_done() -> void:
	if _burning:
		_burning = false
		_ashes = true
		_cover_anim.stop()  # ostatnia klatka (popiół) zostaje także przy „Ogranicz ruch”
		return
	_cover_anim.stop()
	_cover.visible = false
	if _step.has("cover"):
		_next()


func _on_fx_done() -> void:
	_fx.visible = false
	_fx_anim.stop()
	if _step.has("fx"):
		_next()


func _finish_now() -> void:
	_steps.clear()
	_step = {}
	_wait = 0.0
	_cover.visible = _ashes
	_fx.visible = false
	_cover_anim.stop()
	_fx_anim.stop()
	_stop_shake()
	if not _pending.is_empty():
		card = _pending
		_pending = {}
		_apply()
		reveal_done.emit()


func _process(delta: float) -> void:
	if is_revealing() and Settings.reduce_motion:
		_finish_now()
		return
	if _step.has("wait"):
		_wait -= delta
		if _wait <= 0.0:
			_next()
	if not _shake.is_empty():
		_shake_t += delta
		if _shake_t >= SHAKE_STEP_S:
			_shake_t = 0.0
			position.x = _base_x + _shake.pop_front()


## Filtr warstwy taśmy z manifestu: v3 – liniowo, pixel art ×2 – Nearest z projektu.
func _match_filter(layer: TextureRect, id: StringName) -> void:
	UiAssets.apply_filter(layer, id)


func _start_shake(seq: Array[int]) -> void:
	if Settings.reduce_motion:
		return
	if _shake.is_empty():
		_base_x = position.x
	_shake = seq.duplicate()
	_shake_t = 0.0


func _stop_shake() -> void:
	if not _shake.is_empty():
		position.x = _base_x
		_shake.clear()


## Efekt po obrocie wg prawdziwej rzadkości (D108) – rz. 1–7 `card_reveal_r<n>`, zła `card_reveal_bad`.
func _after_reveal() -> void:
	var r := clampi(int(card.get("rarity", 1)), 1, 7)
	var bad := bool(card.get("is_bad", false))
	var fx := UiAssets.blood_variant(&"card_reveal_bad" if bad else StringName("card_reveal_r%d" % r))
	if UiAssets.sprite_frames(fx) != null:
		_fx.visible = true
		_match_filter(_fx, fx)
		_fx_anim.play(fx)
	if bad:
		_start_shake(SHAKE_BAD)
	elif r == 6:
		_start_shake(SHAKE_R6)


func _apply() -> void:
	var up := bool(card.get("revealed", false))
	_back.visible = not up
	_cover.visible = _ashes
	tooltip_text = ""
	for n: CanvasItem in [_art, _frame, _kind, _name, _desc]:
		n.visible = up
	_clause.visible = false
	if not up:
		var seals := clampi(int(card.get("seals", 0)), 0, 3)
		CardBits.fit(_back, StringName("card_back_seal%d" % seals) if seals > 0 else &"card_back", CardBits.CARD)
		_art_anim.stop()
		_apply_over()
		return
	var r := clampi(int(card.get("rarity", 1)), 1, 7)
	var bad := bool(card.get("is_bad", false))
	var fid := StringName("card_frame_bad_r%d" % mini(r, 6)) if bad else StringName("card_frame_r%d" % r)
	_frame_anim.stop()
	CardBits.fit(_frame, fid, CardBits.CARD)
	_frame.material = null
	# rz. 7: ramka v3 – pętla holo `card_frame_holo_loop` (klatka 0 = statyka r7); pixel art – holo w paletach (shader)
	if r == 7 and not bad and UiAssets.is_art(fid):
		UiAssets.show_in(_frame, _frame_anim, &"card_frame_holo_loop", CardBits.CARD)
	elif r == 7 and not bad:
		var m := ShaderMaterial.new()
		m.shader = HOLO
		m.set_shader_parameter(&"c_bone", Pal.BONE)
		m.set_shader_parameter(&"c_alarm", Pal.ALARM)
		m.set_shader_parameter(&"c_blood", Pal.BLOOD)
		m.set_shader_parameter(&"frozen", Settings.reduce_motion)
		_frame.material = m
	# F4: wariant `_reduced` ilustracji (krew ograniczona); pętla – `<id>_loop` albo jej `_reduced`. Gdy ilustracja ma
	# wariant bez krwi, a taśma nie – zostaje statyczna ilustracja `_reduced` (bez krwi na ekranie).
	var base := CardBits.art_id(card)
	var art_id := UiAssets.blood_variant(base)
	var loop_id := UiAssets.blood_variant(StringName("%s_loop" % base))
	if art_id != base and loop_id == StringName("%s_loop" % base):
		loop_id = &""
	# v3: pętla pixel art (kadr 108×72) nie gra na ilustracji v3 – do czasu taśm v3 Animatora (`fate-<id>-strip`)
	# zostaje statyczna ilustracja v3. Pixel art / v3 rozpoznaje manifest (`filter`).
	var v3_art := UiAssets.has_file(art_id) and UiAssets.is_art(art_id)
	var pixel_loop := not UiAssets.is_art(loop_id)
	if not Settings.reduce_motion and loop_id != &"" and UiAssets.sprite_frames(loop_id) != null \
			and not (v3_art and pixel_loop):
		# kadr na ekranie zawsze 216×144: pixel art 108×72 ×2 (Nearest) albo taśma v3 (liniowo) – filtr z manifestu
		UiAssets.show_in(_art, _art_anim, loop_id, CardBits.ART)
	else:
		_art_anim.stop()
		if UiAssets.has_file(art_id):
			CardBits.fit(_art, art_id, CardBits.ART)
		else:
			_art.texture = UiAssets.missing(&"card_art_missing", CardBits.ART_PX)  # karta D107 bez ilustracji
			_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_art.stretch_mode = TextureRect.STRETCH_SCALE
			_art.size = CardBits.ART
			_art.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_kind.text = CardBits.kind_line(card)
	_kind.add_theme_color_override(&"font_color", Pal.ALARM if bad else Pal.BONE_SHADE)
	_name.text = CardBits.card_name(card)
	# README FateCard: tytuł Silkscreen 24 do 12 znaków, dłuższe 16
	_name.theme_type_variation = &"LabelTitle" if _name.text.length() <= TITLE_24_MAX else &"LabelLabel"
	_name.add_theme_color_override(&"font_color", Pal.ALARM if bad else Pal.BONE)
	_desc.text = CardBits.card_desc(card)
	var cl := CardBits.clause_text(card)
	_clause.visible = cl != ""
	_clause_label.text = cl
	_desc.max_lines_visible = DESC_LINES_CLAUSE if cl != "" else DESC_LINES
	var fb := CardBits.fallback_text(card)
	tooltip_text = "%s\n%s%s%s" % [_name.text, _desc.text, ("\n" + cl) if cl != "" else "",
		("\n" + fb) if fb != "" else ""]
	_apply_over()


func _apply_over() -> void:
	UiBits.clear(_over)
	if picked:
		CardBits.outline(_over, CardBits.CARD, Pal.BONE)
	if (burnt and not _ashes and not _burning) or dimmed:
		var ch := TextureRect.new()
		ch.texture = UiAssets.texture(&"theme_9p_checker")
		ch.stretch_mode = TextureRect.STRETCH_TILE
		ch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ch.size = CardBits.CARD
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over.add_child(ch)


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
