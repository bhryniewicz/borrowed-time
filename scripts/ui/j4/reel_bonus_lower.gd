# ReelBonusLower – dół prawego panelu na czas bonusu (autor 24.12.2026: „większość symboli znika, taby itd. – zostaje
# tylko to, co dotyczy wygranej”). Zamiast kieszeni liczników i łuków zakładek – maszyneria pod wielkim bębnem, z tego
# samego żelaza co jego rama (three.js, art/v3/three/bonus_panel/): dwa wały obok zegara, tabliczka i okno przekładni,
# której koła kręcą się razem z bębnem (jedno pole bębna = jeden ząb).
# Tabliczka: nazwa bonusu; na chwilę wypłaty obraca się i pokazuje licznik TEJ JEDNEJ waluty, do którego lecą żetony
# (`counter_point()` – cel lotu). Czas leci do zegara. Schemat leci do zakładki MASZYNY: nad przekładnią zamyka się
# okrągła klapa (`hatch`) z jej ikoną.
# Leży w paśmie odsłanianym przez tę samą kurtynę co rama bonusowa (ReelBonus), nad licznikami i zakładkami – dlatego
# znikają i wracają dokładnie z krwią. Czas podaje ReelBonus (advance). „Ogranicz ruch”: koła stoją, tabliczka
# przenika bez obrotu. UI tylko czyta (Run, ResourceRowJ4.shown).
class_name ReelBonusLower
extends Control

const FRAME_AT := Vector2(0, 560)
const GEARS_RECT := Rect2(118, 829, 282, 166)
const PLATE_RECT := Rect2(118, 707, 282, 84)
const TAPE_COLS := 6
const TAPE_FRAMES := 24
const TAPE_TEETH := 3.0  # tyle zębów (= pól bębna) mija przez całą taśmę
const FLIP_S := 0.30
const HATCH_S := 0.22
const FIRE_AT := Vector2(300, 975)  # palenisko za kołami
const NAME_PX := 58.0
const NAME_W := 232.0
const ICON_H := 50.0
const ICON_GAP := 14.0
const NUM_SIZE := 40
const BUMP_S := 0.12
const ICONS := {&"blood": &"side_cur_v6_blood", &"souls": &"side_cur_v6_soul"}

var res_row: ResourceRowJ4
## środek ikony zakładki, nad którą zamyka się klapa (px panelu)
var hatch_at := Vector2.ZERO

var _gears: TextureRect
var _tape: AtlasTexture
var _fire: Control
var _plate: Control
var _face: Control  # nazwa bonusu
var _title := BonusTitle.new()
var _title_text := ""
var _count: Control  # ikona i liczba
var _icon: TextureRect
var _num: Label
var _hatch: TextureRect
var _key := &""  # waluta na tabliczce (&"" – nazwa)
var _want := &""
var _flip := 0.0  # 0 – nazwa, 1 – licznik
var _hatch_k := 0.0
var _hatch_on := false
var _teeth := 0.0
var _last_turn := 0.0
var _speed := 0.0
var _clock := 0.0
var _shown := 0
var _bump := 0.0


func _init() -> void:
	name = "BonusLower"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func _ready() -> void:
	_tape = AtlasTexture.new()
	_tape.atlas = UiAssets.texture(&"side_panel_bonus_gears", Vector2i(GEARS_RECT.size) * Vector2i(TAPE_COLS, 4))
	_gears = _pic("Gears", _tape, GEARS_RECT)
	_fire = Control.new()
	_fire.name = "Fire"
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire.position = GEARS_RECT.position
	_fire.size = GEARS_RECT.size
	_fire.clip_contents = true
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fire.material = add
	_fire.draw.connect(_draw_fire)
	add_child(_fire)
	var back := ColorRect.new()
	back.color = Pal.VOID_DEEP
	back.position = PLATE_RECT.position
	back.size = PLATE_RECT.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_plate = _pic("Plate", UiAssets.texture(&"side_panel_bonus_plate", Vector2i(PLATE_RECT.size)), PLATE_RECT)
	_plate.pivot_offset = PLATE_RECT.size * 0.5
	_face = Control.new()
	_face.name = "Name"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size = PLATE_RECT.size
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.draw.connect(_draw_name)
	_plate.add_child(_face)
	_count = Control.new()
	_count.name = "Counter"
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.size = PLATE_RECT.size
	_plate.add_child(_count)
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.add_child(_icon)
	_num = UiBits.label("0", &"LabelTitle", Pal.BONE_SHADE)
	_num.add_theme_font_size_override(&"font_size", NUM_SIZE)
	_num.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_num.add_theme_constant_override(&"shadow_offset_x", 3)
	_num.add_theme_constant_override(&"shadow_offset_y", 3)
	_num.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_count.add_child(_num)
	var fr := UiAssets.texture(&"side_panel_bonus_lower", Vector2i(519, 520))
	_pic("Housing", fr, Rect2(FRAME_AT, fr.get_size()))
	var ht := UiAssets.texture(&"side_panel_bonus_hatch", Vector2i(112, 112))
	_hatch = _pic("Hatch", ht, Rect2(Vector2.ZERO, ht.get_size()))
	_hatch.pivot_offset = ht.get_size() * 0.5
	reset()


func _pic(n: String, tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.name = n
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = r.position
	t.size = r.size
	add_child(t)
	return t


# --- sterowanie (ReelBonus) ---

## Początek bonusu / powrót maszyny: tabliczka z nazwą, klapa otwarta – bez ruchu.
func reset() -> void:
	_want = &""
	_key = &""
	_flip = 0.0
	_hatch_on = false
	_hatch_k = 0.0
	_speed = 0.0
	var txt := tr(BonusStampEntry.NAME_KEY).to_upper()
	if txt != _title_text:
		_title_text = txt
		_title.build(txt, NAME_PX, BonusTitle.FLAT, NAME_W)
		_face.queue_redraw()
	_apply()


## Licznik na tabliczce: &"blood" / &"souls"; &"" – nazwa bonusu.
func show_counter(key: StringName) -> void:
	_want = key if ICONS.has(key) else &""


func counter() -> StringName:
	return _key


## Klapa z ikoną zakładki MASZYNY nad przekładnią.
func set_hatch(on: bool) -> void:
	_hatch_on = on


## 0…1 – widoczność klapy (ReelBonus przenika nią ikonę zakładki).
func hatch() -> float:
	return smoothstep(0.0, 1.0, _hatch_k)


## Cel lotu żetonów (px panelu) – ikona licznika na tabliczce.
func counter_point() -> Vector2:
	return PLATE_RECT.position + _icon.position + _icon.size * 0.5


## `turn` – obrót bębna w polach (ReelBonusDrum.turn).
func advance(delta: float, turn: float) -> void:
	_clock += delta
	var step := wrapf(turn - _last_turn, -4.0, 4.0)  # przeskok o całe obroty bębna nie rusza kół
	_last_turn = turn
	if not Settings.reduce_motion:
		_teeth = fposmod(_teeth + step, TAPE_TEETH)
		_speed = lerpf(_speed, absf(step) / maxf(delta, 0.0001), minf(1.0, delta * 6.0))
	if _want != _key and _want != &"" and _flip <= 0.0:
		_key = _want
		_shown = res_row.shown(_key) if res_row != null else 0
		_fit()
	_flip = move_toward(_flip, 1.0 if _want != &"" and _want == _key else 0.0, delta / FLIP_S)
	if _flip <= 0.0 and _want == &"":
		_key = &""
	_hatch_k = move_toward(_hatch_k, 1.0 if _hatch_on else 0.0, delta / HATCH_S)
	_bump = maxf(0.0, _bump - delta)
	_read()
	_apply()


# --- wygląd ---

func _read() -> void:
	if _key == &"" or res_row == null:
		return
	var n := res_row.shown(_key)
	if n == _shown:
		return
	if n > _shown and not Settings.reduce_motion:
		_bump = BUMP_S
	_shown = n
	_fit()


## Ikona i liczba – jedna grupa na środku tabliczki.
func _fit() -> void:
	ResourceRowJ4.fit_icon(_icon, ICONS[_key], ICON_H)
	_num.text = UiBits.short_num(_shown)
	_num.reset_size()
	var w := _icon.size.x + ICON_GAP + _num.size.x
	var x := roundf((PLATE_RECT.size.x - w) * 0.5)
	_icon.position = Vector2(x, roundf((PLATE_RECT.size.y - _icon.size.y) * 0.5))
	_num.position = Vector2(x + _icon.size.x + ICON_GAP, roundf((PLATE_RECT.size.y - _num.size.y) * 0.5))


func _apply() -> void:
	var f := floori(_teeth / TAPE_TEETH * TAPE_FRAMES) % TAPE_FRAMES
	_tape.region = Rect2(Vector2(f % TAPE_COLS, f / TAPE_COLS) * GEARS_RECT.size, GEARS_RECT.size)
	var u := smoothstep(0.0, 1.0, _flip)
	if Settings.reduce_motion:
		_plate.scale = Vector2.ONE
		_plate.self_modulate = Color.WHITE
		_face.modulate.a = 1.0 - u
		_count.modulate.a = u
	else:  # obrót wokół poziomej osi: lico zwęża się i ciemnieje, w połowie zmienia stronę
		var c := absf(cos(PI * u))
		_plate.scale = Vector2(1.0, maxf(c, 0.02))
		_plate.self_modulate = Color.WHITE.darkened(0.55 * (1.0 - c))
		_face.modulate.a = 1.0 if u < 0.5 else 0.0
		_count.modulate.a = 1.0 - _face.modulate.a
	_num.add_theme_color_override(&"font_color", Pal.BONE if _bump > 0.0 else Pal.BONE_SHADE)
	var k := hatch()
	_hatch.visible = k > 0.0
	_hatch.position = hatch_at - _hatch.size * 0.5
	_hatch.modulate.a = k
	_hatch.scale = Vector2.ONE * (1.0 if Settings.reduce_motion else lerpf(1.25, 1.0, k))
	_fire.queue_redraw()


func _draw_name() -> void:
	_title.draw(_face, PLATE_RECT.size * 0.5, Vector2.ONE, Color.WHITE)


## Żar paleniska: oddycha w spoczynku, rozpala się z obrotami.
func _draw_fire() -> void:
	var pulse := 0.0 if Settings.reduce_motion else 0.5 + 0.5 * sin(_clock * 2.6)
	var a := 0.06 + 0.05 * pulse + 0.18 * clampf(_speed / ReelBonusDrum.SPEED, 0.0, 1.0)
	SoftLight.disc(_fire, FIRE_AT - GEARS_RECT.position, 190.0, Color(Pal.ALARM, a))
