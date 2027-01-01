# Przejścia ekranów v3 (D185, E7): nakładka nad wszystkimi ekranami (CanvasLayer).
# Słucha EventBus screen_opened / screen_closed i gra taśmę Animatora (assets/anim/transition/transition.tres:
# sand 450 ms, ink 400 ms, veil 450 ms, hourglass 700 ms; kadr 640×360 skalowany do widocznego okna, LINEAR).
# Ekran pod spodem zmienia się od razu (Piwnica/router reagują na to samo zdarzenie), dlatego nakładka chwyta
# ostatnią narysowaną klatkę (stary ekran) i trzyma ją pod taśmą do klatki `hit_frame` (metadata taśmy) – wtedy
# znika i spod zakrytej taśmy wychodzi nowy ekran. animation_finished → wszystko ukryte.
# Zasady: tylko wygląd (nie woła GameAPI, nie rusza Hourglass – pauza piasku bez zmian); wejście myszy blokowane
# najwyżej przez czas animacji (twardy limit liczony deltą klatek); w trakcie przejścia kolejne zdarzenia są
# pomijane; Settings.reduce_motion → podmiana bez nakładki; headless – bez przejść.
#
# Krata piwnicy (`gate`, 17.12.2026 – autor: żaluzja z ditherem „dziwna, niezachęcająca”): zakładki MACHINES, SHOP,
# ALEMBIC, SOON (`tab_<id>`) – shader `shaders/cellar_gate.gdshader` + iskry kodem, bez taśmy. Tylko pole gry
# (x 0 … szer. − SidePanelJ4.frame_width()), panel zostaje i nie jest blokowany. Wejście 0,41 s: żelazna krata z nitami
# i kolcami spada z góry na stary ekran (zrzut gaśnie za nią), stuk (`shackle_pick`) – wstrząs 3 px i iskry z kolców,
# 2 klatki pełnego zakrycia (zrzut znika, pod spodem już nowa zakładka), krata się unosi, a pomieszczenie zapala się
# od środka jak od płomyka (ciemność schodzi ditherem, na czole żar `scab-dark`). Wyjście 0,28 s – to samo, krócej,
# cichszy stuk (`ui_lock`). Ogranicz ruch: zrzut pola gaśnie w 0,12 s (bez kraty, wstrząsu i iskier). Kierunek:
# `tab_<id>` – przełącznik (jedna zakładka naraz); drugie wywołanie w tej samej klatce tylko podmienia kierunek
# (zamknięcie jednej zakładki + otwarcie innej = jedno wejście).
# Pełne sceny trasy (PanelTabs `full_screen`, RoomChoiceScreen; 01.01.2027): `play_full` / `enter_full` – żelazna roleta
# na cały ekran (transitions/stop_shutter.gd); „Ogranicz ruch” – zrzut starego obrazu gaśnie w GATE_FADE_S. Pierwsza
# scena po wczytaniu zapisu stoi od razu.
class_name TransitionLayer
extends CanvasLayer

const FRAMES_PATH := "res://assets/anim/transition/transition.tres"
const FRAME_PX := Vector2(640, 360)
## Krata zakładek – shader + iskry kodem (nie taśma).
const GATE := &"gate"
const GATE_SHADER := preload("res://shaders/cellar_gate.gdshader")
## Fazy [spadek, zakrycie, uniesienie] w s: wejście / wyjście.
const GATE_IN := [0.13, 0.035, 0.245]
const GATE_OUT := [0.1, 0.03, 0.15]
const GATE_FADE_S := 0.12
const SHUTTER := preload("res://scripts/ui/transitions/stop_shutter.gd")
const GATE_SFX := {true: "shackle_pick", false: "ui_lock"}
## Wstrząs po stuknięciu (px na kolejne klatki 60 fps).
const SHAKE := [Vector2(0, 3), Vector2(-2, -2), Vector2(2, 1), Vector2(-1, 0), Vector2(0, 1)]
const SHAKE_FPS := 60.0
const SPARKS := 22
const SPARK_LIFE := 0.26
const SPARK_GRAV := 2600.0
const BAR_PITCH := 112.0
## id ekranu (screen_opened/closed) → animacja (D185 przypisanie).
const ANIM_BY_SCREEN := {
	"share_track": &"ink",
	# zakładki prawego panelu (PanelTabs): krata piwnicy (17.12.2026, zamiast żaluzji)
	"tab_machines": GATE, "tab_shop": GATE, "tab_alembic": GATE, "tab_journal": GATE,
	"tab_encounter": GATE,
}
## Zapas na twardy limit blokady (s) ponad czas taśmy (czas klatek, ten sam co taśmy – nie zegar ścienny).
const BLOCK_MARGIN_S := 0.05

## false = przejścia wyłączone (zrzuty „przed”, testy).
static var enabled := true
## Bieżąca nakładka (main.tscn) – dla ekranów otwieranych bez EventBus (zakładki panelu: PanelTabs).
static var instance: TransitionLayer = null
## Liczniki (testy / sondy).
var played: int = 0
var last_anim: StringName = &""

var _block: Control
var _freeze: TextureRect
var _anim: AnimatedSprite2D
var _hit := 0
var _left_s := 0.0
var _gate: ColorRect
var _sparks: Control
var _mat: ShaderMaterial
var _g_t := 0.0
var _g_in := true
var _g_fade := false
var _g_full := false  # wygaszenie całego ekranu zamiast kraty
var _shutter := SHUTTER.new()
var _loaded := ""  # przystanek z wczytanego zapisu: jego scena nie wjeżdża
var _g_ph: Array = GATE_IN
var _g_frame := -1
var _g_hit := false
var _spark: Array = []  # [pos, vel, size]
var _tab_open := {}


func _ready() -> void:
	instance = self
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_block = $Block
	_freeze = $Block/Freeze
	_anim = $Anim
	_gate = $Gate
	_sparks = $Gate/Sparks
	_mat = ShaderMaterial.new()
	_mat.shader = GATE_SHADER
	_gate.material = _mat
	_sparks.draw.connect(_draw_sparks)
	var cols := {
		"c_dark": Pal.VOID_DEEP, "c_ink": Pal.INK, "c_iron": Pal.PANEL, "c_iron_hi": Pal.ASH_LIGHT,
		"c_iron_lo": Pal.IRON_SHADOW, "c_rust": Pal.SCAB, "c_rivet": Pal.BONE_SHADE, "c_ember": Pal.SCAB_DARK,
		"c_warm": Pal.FLESH,
	}
	for k: String in cols:
		_mat.set_shader_parameter(k, cols[k])
	if _anim.sprite_frames == null and ResourceLoader.exists(FRAMES_PATH):
		_anim.sprite_frames = load(FRAMES_PATH) as SpriteFrames
	_anim.frame_changed.connect(_on_frame)
	_anim.animation_finished.connect(_finish)
	_finish()
	add_child(_shutter)
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void:
		_shutter.finish()
		_loaded = _spot())
	EventBus.screen_opened.connect(func(p: Dictionary) -> void: play_for(str(p.get("id", "")), 1))
	EventBus.screen_closed.connect(func(p: Dictionary) -> void: play_for(str(p.get("id", "")), 0))


func active() -> bool:
	return _anim.visible or _gate.visible or _shutter.active()


## Przejście dla ekranu `id` (brak w mapie / ruch ograniczony / trwa inne przejście → nic).
## `dir`: 1 = otwarcie, 0 = zamknięcie, -1 = przełącznik (zakładki panelu `tab_<id>`).
func play_for(id: String, dir := -1) -> bool:
	if not ANIM_BY_SCREEN.has(id):
		return false
	if ANIM_BY_SCREEN[id] == GATE:
		var opening := dir == 1
		if dir < 0:
			opening = not bool(_tab_open.get(id, false))
			_tab_open.clear()
			if opening:
				_tab_open[id] = true
		return play_gate(opening)
	return play(ANIM_BY_SCREEN[id])


## Krata zakładek: `opening` – wejście do zakładki, inaczej powrót (krócej, cichszy stuk).
func play_gate(opening: bool, full := false) -> bool:
	if not enabled or DisplayServer.get_name() == "headless":
		return false
	if _gate.visible and _g_frame == Engine.get_process_frames() and (_g_full or not full):
		_set_gate_dir(opening)  # druga prośba w tej samej klatce – ten sam zrzut, nowy kierunek
		return true
	if active() and _g_frame != Engine.get_process_frames():
		return false
	_g_full = full
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return false
	var rect := get_viewport().get_visible_rect()
	var field_w := rect.size.x if full else maxf(rect.size.x - float(SidePanelJ4.frame_width()), 0.0)
	var k := Vector2(img.get_width() / rect.size.x, img.get_height() / rect.size.y)
	_gate.position = rect.position
	_gate.size = Vector2(field_w, rect.size.y)
	_gate.mouse_filter = Control.MOUSE_FILTER_STOP
	_mat.set_shader_parameter(&"old_tex", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter(&"rect_size", _gate.size)
	var src := Vector4(0, 0, field_w * k.x / img.get_width(), rect.size.y * k.y / img.get_height())
	_mat.set_shader_parameter(&"src_rect", src)
	_g_frame = Engine.get_process_frames()
	_set_gate_dir(opening)
	_g_t = 0.0
	_g_hit = false
	_spark.clear()
	_gate.visible = true
	_apply_gate()
	played += 1
	last_anim = GATE
	return true


## Zmiana pełnej sceny trasy. `leaving` – stara scena do przejęcia (zwolni ją roleta; true = przejęta), null – ostatnia
## klatka ekranu.
func play_full(leaving: Control = null) -> bool:
	_tab_open.clear()
	var loaded := _loaded
	_loaded = ""
	if loaded != "" and loaded == _spot():
		return false
	if not rolls() or not Run.is_alive:  # wyjście do menu i koniec życia to nie jazda po trasie
		play_gate(true, true)
		return false
	_end_gate()
	_shutter.play(leaving)
	return leaving != null


## Nowa pełna scena pod roletą: jej druki wjadą po otwarciu.
func enter_full(scene: Control) -> void:
	_shutter.enter(scene)


## Czy pełne sceny zmienia roleta (inaczej krótkie przenikanie albo nic).
static func rolls() -> bool:
	return enabled and not Settings.reduce_motion and DisplayServer.get_name() != "headless" \
		and instance != null and is_instance_valid(instance)


## Czy to przejście pokazuje już roleta: wychodzimy z pełnej sceny, więc sala nie wjeżdża drugi raz.
static func covers_stop() -> bool:
	return rolls() and (PanelTabs.open_id() in [PanelTabs.SHOP, PanelTabs.ENCOUNTER] or instance._shutter.closing())


static func _spot() -> String:
	var p := Run.phase
	return "" if p == null else "%s:%d:%d" % [p.phase, p.depth, p.wave_idx]


func _set_gate_dir(opening: bool) -> void:
	_g_in = opening
	_g_fade = Settings.reduce_motion or _g_full
	_g_ph = GATE_IN if opening else GATE_OUT


func _fade_s() -> float:
	return GATE_FADE_S


func _gate_dur() -> float:
	return _fade_s() if _g_fade else float(_g_ph[0]) + float(_g_ph[1]) + float(_g_ph[2])


func play(anim: StringName, speed := 1.0) -> bool:
	if not enabled or Settings.reduce_motion or active() or DisplayServer.get_name() == "headless":
		return false
	var sf := _anim.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return false
	_capture()
	var hits: Variant = sf.get_meta(&"hit_frame", {})
	_hit = int((hits as Dictionary).get(String(anim), 0)) if hits is Dictionary else 0
	var rect := get_viewport().get_visible_rect()
	var k := maxf(rect.size.x / FRAME_PX.x, rect.size.y / FRAME_PX.y)
	_anim.position = rect.position
	_anim.scale = Vector2(k, k)
	_anim.speed_scale = speed
	_anim.visible = true
	_block.mouse_filter = Control.MOUSE_FILTER_STOP
	var dur := 0.0
	for i in sf.get_frame_count(anim):
		dur += sf.get_frame_duration(anim, i) / sf.get_animation_speed(anim)
	_left_s = dur / speed + BLOCK_MARGIN_S
	_anim.play(anim)
	played += 1
	last_anim = anim
	return true


## Ostatnia narysowana klatka (stary ekran) jako tło pod taśmą do klatki hit.
func _capture() -> void:
	_freeze.texture = null
	_freeze.visible = false
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	_freeze.texture = ImageTexture.create_from_image(img)
	_freeze.visible = true


func _on_frame() -> void:
	if _anim.frame >= _hit:
		_freeze.visible = false
		_freeze.texture = null


func _process(d: float) -> void:
	if _gate.visible:
		_g_t += d
		if _g_t >= _gate_dur():
			_end_gate()
		else:
			_apply_gate()
			_step_sparks(d)
	if not _anim.visible:
		return
	_left_s -= d
	if _left_s <= 0.0:
		_finish()


func _end_gate() -> void:
	_gate.visible = false
	_spark.clear()
	_mat.set_shader_parameter(&"old_tex", null)
	_mat.set_shader_parameter(&"has_old", false)
	_gate.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Uniformy kraty dla chwili `_g_t`: spadek (przyspieszenie) → stuk → zakrycie → uniesienie + światło od środka.
func _apply_gate() -> void:
	var h := _gate.size.y
	if _g_fade:
		_mat.set_shader_parameter(&"has_old", true)
		_mat.set_shader_parameter(&"old_alpha", 1.0 - clampf(_g_t / _fade_s(), 0.0, 1.0))
		_mat.set_shader_parameter(&"gate_y", -1.0)
		_mat.set_shader_parameter(&"light_r", 2.0)
		_mat.set_shader_parameter(&"shake", Vector2.ZERO)
		return
	var fall := float(_g_ph[0])
	var hold := float(_g_ph[1])
	var rise := float(_g_ph[2])
	var gy := h
	var shade := 0.92
	var light := 0.2
	var old := false
	if _g_t < fall:
		var p := _g_t / fall
		gy = h * p * p
		shade = 0.55 + 0.35 * p
		old = true
	elif _g_t < fall + hold:
		_impact()
	else:
		_impact()
		var p := clampf((_g_t - fall - hold) / rise, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - p, 2.2)  # szarpnięcie w górę, wyhamowanie u sufitu
		gy = h * (1.0 - e)
		shade = 0.92 - 0.5 * p
		light = 0.2 + 1.25 * e
	var sk := Vector2.ZERO
	if _g_hit:
		var i := int((_g_t - fall) * SHAKE_FPS)
		if i >= 0 and i < SHAKE.size():
			sk = SHAKE[i]
	_mat.set_shader_parameter(&"has_old", old)
	_mat.set_shader_parameter(&"old_alpha", 1.0)
	_mat.set_shader_parameter(&"gate_y", roundf(gy))
	_mat.set_shader_parameter(&"shade", shade)
	_mat.set_shader_parameter(&"light_r", light)
	_mat.set_shader_parameter(&"shake", sk)


## Stuknięcie kraty o posadzkę (raz): dźwięk i iskry z czubków kolców (rozrzut z hasha – bez RNG gry).
func _impact() -> void:
	if _g_hit:
		return
	_g_hit = true
	AudioHub.play(String(GATE_SFX[_g_in]))
	var w := _gate.size.x
	var h := _gate.size.y
	for i in SPARKS:
		var hx := _h(i * 3 + 1)
		var tips := floorf(w / BAR_PITCH)
		var x := (floorf(hx * tips) + 0.5) * BAR_PITCH + (_h(i * 7 + 2) - 0.5) * 10.0
		var vel := Vector2((_h(i * 5 + 3) - 0.5) * 700.0, -260.0 - _h(i * 11 + 4) * 520.0)
		_spark.append([Vector2(x, h - 2.0), vel, 4.0 if _h(i * 13 + 5) < 0.6 else 6.0, 0.0])


func _h(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


func _step_sparks(d: float) -> void:
	if _spark.is_empty():
		return
	var alive: Array = []
	for s: Array in _spark:
		s[3] = float(s[3]) + d
		if float(s[3]) >= SPARK_LIFE:
			continue
		s[1] = (s[1] as Vector2) + Vector2(0, SPARK_GRAV * d)
		s[0] = (s[0] as Vector2) + (s[1] as Vector2) * d
		alive.append(s)
	_spark = alive
	_sparks.queue_redraw()


## Iskry: kwadraty 4–6 px na siatce 2 px, kolor z wiekiem bone → flesh → scab.
func _draw_sparks() -> void:
	for s: Array in _spark:
		var a := float(s[3]) / SPARK_LIFE
		var col: Color = Pal.BONE if a < 0.3 else (Pal.FLESH if a < 0.65 else Pal.SCAB)
		var pos := (s[0] as Vector2).snapped(Vector2(2, 2))
		var sz := float(s[2])
		_sparks.draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5 - Vector2(1, 1), Vector2(sz + 2, sz + 2)), Pal.INK)
		_sparks.draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)


func _finish() -> void:
	_anim.stop()
	_anim.visible = false
	_freeze.visible = false
	_freeze.texture = null
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
