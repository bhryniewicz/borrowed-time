# AlembicDistillPanel – prawy panel na czas destylacji zamienia się w maszynę Alembiku (autor 24.12.2026): przejście
# w języku wejścia w bonus (te same taśmy szczelin i kurtyny co ReelBonusMorph), ale w zieleni – shaders/alembic_morph.
# Zostaje tylko zegar w swoim miejscu; waluty, wajcha, bębny, czaszka i zakładki znikają pod skórką
# (`distill_panel_*`: kamień ramy v6 w zgniłej zieleni + szkło i miedź z three.js, art/v3/three/alembic_distill/).
# Skórka zasłania cały panel i zatrzymuje mysz; elementy panelu chowane są z zewnątrz (`visible`) i wracają przy
# powrocie. Bęben (AlembicDistillDrum) leży pod otworem kamiennej wnęki, klawisze (AlembicDistillKeys) – w gniazdach.
# Przebieg: open() → `opened` → … → close() → `closed`. `dismiss()` – ekran Alembiku zamknięto w połowie: panel sam
# wraca i zwalnia się. „Ogranicz ruch” – krótkie przenikanie, bez kurtyny, drżenia i pulsu.
class_name AlembicDistillPanel
extends Control

signal opened
signal closed

enum St { OFF, IN, ON, OUT }

const CRACKS := &"reel_morph_pekniecia"
const CURTAIN_IN := &"reel_morph_kurtyna_we"
const CURTAIN_OUT := &"reel_morph_kurtyna_wy"
const TAPES := [CRACKS, CURTAIN_IN, CURTAIN_OUT]
const MORPH := preload("res://shaders/alembic_morph.gdshader")
const SKIN := [&"distill_panel_top", &"distill_panel_fill", &"distill_panel_bottom"]
const W := 519.0
const H := 1080.0
const Z := 8  # nad wszystkim w panelu (czaszka i napisy mocy klasy mają własne z)
const MOUTH := Vector2(256, 126)  # czaszka w łuku / kolba w bulaju – tu wpada zawartość naczynia
## światła skórki: środek, promień, siła
const LIGHTS := [[MOUTH, 96.0, 0.20], [Vector2(186, 903), 74.0, 0.13], [Vector2(328, 912), 46.0, 0.09]]
## bąble w kolbach: środek dna, pół szerokości, wysokość drogi
const BUBBLES := [[Vector2(249, 152), 13.0, 22.0], [Vector2(186, 922), 12.0, 20.0]]
const BUBBLE_N := 4
const BUBBLE_S := 1.7
const BREATH_S := 3.2
# --- przemiana (s) ---
const CRACK_AT := 0.34  # iskry z naczynia dolatują do łuku
const CURTAIN_AT := 0.62
const OPEN_S := 1.75
const BACK_AT := 0.10
const CLOSE_S := 1.05
const LIGHT_IN := Vector2(1.15, 1.75)  # światło w bębnie po zejściu kurtyny
const SHAKE_PX := 5.0

var drum: AlembicDistillDrum
var keys: AlembicDistillKeys
var tapes: ReelBonusFrames  # wczytane w tle przez ekran Alembiku

var _state := St.OFF
var _t := 0.0
var _clock := 0.0
var _host: SidePanelJ4
var _niche: HourglassNiche
var _band: Control
var _inner: Control
var _pieces: Array[TextureRect] = []
var _low: Control
var _top: Control
var _glow: Control
var _hidden: Array[CanvasItem] = []
var _shake_base := Vector2.ZERO
var _shaking := false
var _flash := 0.0
var _flash_color := Color.WHITE
var _leave_after := false
var _sounded := false


## Panel gry w drzewie albo null (sam ekran Alembiku, np. w teście).
static func find_host(tree: SceneTree) -> SidePanelJ4:
	var all := tree.root.find_children("*", "SidePanelJ4", true, false)
	return all[0] as SidePanelJ4 if not all.is_empty() else null


## Wpina maszynę w panel `host`; poprzednia, jeszcze wracająca, znika od razu.
static func attach(host: SidePanelJ4, crystals: Array[String], p_tapes: ReelBonusFrames) -> AlembicDistillPanel:
	for c in host.get_children():
		if c is AlembicDistillPanel:
			(c as AlembicDistillPanel)._restore()
			c.queue_free()
	var p := make(crystals, p_tapes)
	p._host = host
	host.add_child(p)
	return p


static func make(crystals: Array[String], p_tapes: ReelBonusFrames) -> AlembicDistillPanel:
	var p := AlembicDistillPanel.new()
	p.tapes = p_tapes
	p.drum = AlembicDistillDrum.new()
	p.drum.crystals = crystals
	return p


func _init() -> void:
	name = "DistillPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(W, H)
	z_index = Z
	visible = false
	set_process(false)


func _ready() -> void:
	if _host != null:
		size = Vector2(W, maxf(H, _host.size.y))
		_niche = _host.get_node_or_null(^"HourglassNiche") as HourglassNiche
	_low = _layer("Cracks", self, _draw_cracks)
	_band = _layer("Band", self)
	_band.clip_contents = true
	_inner = _layer("Inner", _band)
	var pit := ColorRect.new()  # za bębnem
	pit.color = Pal.VOID_DEEP
	pit.position = AlembicDistillDrum.CENTER - AlembicDistillDrum.VIEW * 0.5
	pit.size = AlembicDistillDrum.VIEW
	pit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.add_child(pit)
	_inner.add_child(drum)
	for id: StringName in SKIN:
		var r := TextureRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.stretch_mode = TextureRect.STRETCH_TILE if id == SKIN[1] else TextureRect.STRETCH_KEEP
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture = UiAssets.texture(id, Vector2i(int(W), 24))
		UiAssets.apply_filter(r, id)
		_inner.add_child(r)
		_pieces.append(r)
	drum.add_pawl(_inner)
	keys = AlembicDistillKeys.new()
	_inner.add_child(keys)
	_glow = _layer("Glow", _inner, _draw_glow)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_top = _layer("Curtain", self, _draw_curtain)
	_top.z_index = 2  # nad zegarem
	var green := ShaderMaterial.new()
	green.shader = MORPH
	green.set_shader_parameter(&"deep", Pal.VOID_DEEP)
	green.set_shader_parameter(&"dark", Pal.GRACE_DARK)
	green.set_shader_parameter(&"light", Pal.GRACE)
	green.set_shader_parameter(&"pale", Pal.GRACE.lerp(Pal.BONE, 0.45))
	for c: Control in [_low, _top]:
		c.material = green
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _exit_tree() -> void:
	_restore()


func _layer(n: String, parent: Node, paint := Callable()) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	if paint.is_valid():
		c.draw.connect(paint)
	parent.add_child(c)
	return c


# --- przebieg -------------------------------------------------------------------------------------------------------

func open() -> void:
	for id: StringName in TAPES:
		tapes.get_sf(id)
	visible = true
	_state = St.IN
	_t = 0.0
	_sounded = false
	if _niche != null:
		_niche.z_index = Z + 1
	drum.power = 0.0
	set_process(true)
	_layout()


func close() -> void:
	if _state == St.OFF or _state == St.OUT:
		return
	_state = St.OUT
	_t = 0.0
	_sounded = false
	keys.close()
	_show_panel(true)
	set_process(true)


## Ekran Alembiku zniknął w połowie – panel wraca sam.
func dismiss() -> void:
	_leave_after = true
	close()


func is_open() -> bool:
	return _state == St.ON


## Miejsce w łuku panelu, do którego lecą iskry z naczynia (px ekranu).
func mouth() -> Vector2:
	return get_global_transform_with_canvas() * MOUTH


## Błysk światła na tabliczce, na której stanął bęben.
func flash(color: Color) -> void:
	if not Settings.reduce_motion:
		_flash = 1.0
		_flash_color = color


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	_flash = maxf(0.0, _flash - delta * 2.2)
	var still := Settings.reduce_motion
	match _state:
		St.IN:
			if _t >= CURTAIN_AT and not _sounded:
				_sounded = true
				if not still:
					AudioHub.play("reel_bonus_morph_back", {"pitch": 0.85})
			drum.power = 1.0 if still else smoothstep(LIGHT_IN.x, LIGHT_IN.y, _t)
			if _t >= (ReelBonusTime.RM_FADE_IN_S if still else OPEN_S):
				_state = St.ON
				drum.power = 1.0
				_show_panel(false)
				opened.emit()
		St.OUT:
			if _t >= BACK_AT and not _sounded:
				_sounded = true
				AudioHub.play("reel_bonus_morph_back")
			if _t >= (ReelBonusTime.RM_FADE_OUT_S if still else CLOSE_S):
				_restore()
				closed.emit()
				if _leave_after:
					queue_free()
				return
	_layout()
	_shake()
	for c: Control in [_low, _glow, _top]:
		c.queue_redraw()


## Pasmo [góra, dół] skórki: wejście odsłania ją od góry do kurtyny, powrót zabiera od góry.
func band() -> Vector2:
	if not Settings.reduce_motion:
		if _state == St.IN:
			return Vector2(0, _reveal(CURTAIN_IN, _t - CURTAIN_AT))
		if _state == St.OUT:
			return Vector2(_reveal(CURTAIN_OUT, _t - BACK_AT), size.y)
	return Vector2(0, size.y)


func _reveal(id: StringName, t: float) -> float:
	var ry: Array = UiAssets.entry(id).get("reveal_y", [])
	if t < 0.0:
		return 0.0
	var i := int(t * 30.0)
	return float(ry[i]) if i < ry.size() and float(ry[i]) < H else size.y


func _layout() -> void:
	var b := band()
	_band.position.y = b.x
	_band.size.y = maxf(0.0, b.y - b.x)
	_inner.position.y = -b.x
	var a := 1.0
	if Settings.reduce_motion and _state == St.IN:
		a = clampf(_t / ReelBonusTime.RM_FADE_IN_S, 0.0, 1.0)
	elif Settings.reduce_motion and _state == St.OUT:
		a = 1.0 - clampf(_t / ReelBonusTime.RM_FADE_OUT_S, 0.0, 1.0)
	_band.modulate.a = a
	var th := _pieces[0].texture.get_height()
	var bh := _pieces[2].texture.get_height()
	_pieces[0].size = Vector2(W, th)
	_pieces[2].position.y = size.y - bh
	_pieces[2].size = Vector2(W, bh)
	_pieces[1].position.y = th
	_pieces[1].size = Vector2(W, maxf(0.0, size.y - bh - th))
	if _niche != null:  # koszt pociągnięcia znika razem z wajchą: zostaje sam czas
		var y := SidePanelSlots.rect("timer").get_center().y
		_niche.clock_only = b.x < y and b.y > y


## Elementy panelu pod skórką: niewidoczne, więc nie reagują na klawisze i nie pracują. Czaszka i przycisk menu same
## pilnują swojej widoczności – zasłania je skórka (z, mysz).
func _show_panel(on: bool) -> void:
	if on:
		for c in _hidden:
			if is_instance_valid(c):
				c.visible = true
		_hidden.clear()
	elif _host != null and _hidden.is_empty():
		for c: CanvasItem in [_host.lever(), _host.tabs(), _host.get_node_or_null(^"Resources")]:
			if c != null and c.visible:
				c.visible = false
				_hidden.append(c)


func _restore() -> void:
	_state = St.OFF
	visible = false
	set_process(false)
	_show_panel(true)
	if _niche != null and is_instance_valid(_niche):
		_niche.z_index = 0
		_niche.clock_only = false
	if _shaking:
		_shaking = false
		_host.position = _shake_base


func _shake() -> void:
	if _host == null or Settings.reduce_motion or not Settings.screen_shake:
		return
	var off := drum.shake()
	if _state == St.IN and _t >= CRACK_AT:
		var k := maxf(0.0, 1.0 - absf(_t - CURTAIN_AT) / 0.42)
		off += Vector2(0.4 * sin(TAU * 31.0 * _t), sin(TAU * 23.0 * _t)) * SHAKE_PX * k
	off = off.round()
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = _host.position
	if _shaking:
		_host.position = _shake_base + off
		_shaking = off != Vector2.ZERO


# --- rysunek --------------------------------------------------------------------------------------------------------

func _draw_cracks() -> void:
	if _state != St.IN or _t < CRACK_AT or Settings.reduce_motion:
		return
	ReelBonusFrames.draw(_low, CRACKS, tapes.frame(CRACKS, _t - CRACK_AT), Vector2.ZERO)


func _draw_curtain() -> void:
	if Settings.reduce_motion or _state == St.OFF:
		return
	var id := CURTAIN_OUT if _state == St.OUT else CURTAIN_IN
	var t := _t - (BACK_AT if _state == St.OUT else CURTAIN_AT)
	if _state == St.ON:
		t += OPEN_S
		if t > 2.0:
			return
	if t >= 0.0:
		ReelBonusFrames.draw(_top, id, tapes.frame(id, t, false, true), Vector2.ZERO)


func _draw_glow() -> void:
	var still := Settings.reduce_motion
	for i in LIGHTS.size():
		var k := 1.0 if still else 1.0 + 0.28 * sin(TAU * _clock / BREATH_S + i * 1.7)
		SoftLight.disc(_glow, LIGHTS[i][0], LIGHTS[i][1], Color(Pal.GRACE, float(LIGHTS[i][2]) * k))
	if _flash > 0.0:
		SoftLight.disc(_glow, AlembicDistillDrum.CENTER, 210.0, Color(_flash_color, 0.55 * _flash * _flash))
	if still:
		return
	for i in BUBBLES.size() * BUBBLE_N:
		var b: Array = BUBBLES[i % BUBBLES.size()]
		var u := fposmod(_clock / BUBBLE_S + AlembicWinFx.rnd(i, 5.0), 1.0)
		var x := (AlembicWinFx.rnd(i, 6.0) - 0.5) * 2.0 * float(b[1]) + sin(u * 9.0 + i) * 1.5
		var p: Vector2 = b[0] + Vector2(x, -u * float(b[2]))
		_glow.draw_rect(Rect2(p.round(), Vector2.ONE * (2.0 if i % 3 else 3.0)), Color(Pal.GRACE, 0.75))
