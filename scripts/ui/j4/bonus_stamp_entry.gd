# BonusStampEntry – wejście w bonus na polu gry (autor 24.12.2026: stempel z wariantu A z nazwą bonusu): cień
# rośnie → żelazny stempel wali w środek pola → wybuch spod gumy → odcisk bębna ze znakiem firmy i nazwą bonusu.
# Reżyseruje ReelBonus: `charge(t)` w czasie skróconego pokazu wygranej (t < 0 – sekundy do uderzenia), `start_blast()`
# w chwili uderzenia (= start przemiany panelu), `start(at)` bez stempla („Ogranicz ruch”, wczytany zapis), `leave()`
# po pociągnięciu wajchy. Oś `_t`: s od uderzenia.
# Taśmy (art/v3/three/bonus_entry/, three.js poza grą) wczytuje w tle `request()` – od wyniku pociągnięcia, na długo
# przed cieniem; zwalniane zaraz po odegraniu. Barwy tylko z `Pal` (shadery bonus_aura, bonus_blast).
# Nazwa bonusu jest częścią odcisku, w środku linii stempla (BonusStampInk; decyzja autora 24.12.2026 – bez osobnego
# napisu). Akord frazy wygranej (HEAT) trafia w dobicie: odcisk drga, nazwa rozżarza się, snopy błyskają.
# „Ogranicz ruch”: odcisk i nazwa wchodzą przenikaniem, bez stempla, wybuchu, wstrząsu i żaru.
class_name BonusStampEntry
extends Control

const BLAST := preload("res://shaders/bonus_blast.gdshader")
const AURA := preload("res://shaders/bonus_aura.gdshader")
const SLAM := preload("res://shaders/premul_clamp.gdshader")
const SLAM_ROWS := "res://assets/sprites/v3/bonus_entry/bonus_slam.json"
const TAPES := [&"bonus_blast", &"bonus_slam"]
const NAME_KEY := "HUD_REEL_BONUS_NAME"

const DESIGN_FIELD_W := 1401.0  # pole gry przy panelu 519 px
const LEAD_S := 0.87  # pokaz przed uderzeniem
const SETTLED := 4.0  # chwila osi po wszystkich wejściach (wczytany zapis)
const READY_S := 0.58  # od kiedy można ciągnąć wajchę
const HOLD_S := 0.05  # stempel stoi na polu (hit-stop)
const HIT_F := 14  # klatka taśmy tuż przed uderzeniem
const BLAST_S := 1.0  # koniec taśmy wybuchu
const CENTER_Y := 468.0  # środek odcisku
const TAPE_CENTER := Vector2(960, 392)  # środek stempla w klatkach taśmy (slam.js: UP)
const SCALE := 1.05  # odcisk i taśmy względem projektu STAMP_PX
const AIR_SCALE := 1.2  # stempel w locie i odłamki – kadr taśmy sięga góry ekranu
const AIR_F := 4.0  # klatki taśmy między AIR_SCALE a SCALE przed uderzeniem i po nim
const KNOB := Vector3(1095, 100, 129)  # gałka stojącego stempla w kadrze taśmy: środek, promień (szczyt poza kadrem)
const HEAT := Vector3(0.36, 0.44, 0.55)  # s osi: początek i szczyt rozżarzenia (akord frazy), czas stygnięcia
const STAMP_PX := Vector2(860, 424)
const STAMP_DEG := -6.0
const TAPE_PX := Vector2(1600, 1200)
const OUT_S := 0.55
const DIM := 0.62
const SHAKE := Vector2(16, 0.34)  # px, s
const SHAKE_2 := Vector2(8, 0.22)  # dobicie pod akord
const RM_FADE_S := 0.30
## Dźwięki wejścia (wybór autora 24.12.2026): podciąg, niskie uderzenie i od razu fraza wygranej przechodząca w pętlę
## czekania. id → [początek na osi (s od uderzenia), od której sekundy pliku, głośność dB]; kulminacje plików:
## tools/audio/gen_bonus_entry_sfx.py
const SOUNDS := {
	"bonus_entry_rise": [-LEAD_S, 0.0, 0.0], "bonus_entry_slam": [0.0, 0.0, 0.0], "bonus_entry_win": [0.0, 0.0, 0.0],
}

var sfx: ReelSfx
var field_right := DESIGN_FIELD_W  # px (lokalnie) prawej krawędzi pola gry – ustawia ReelBonus co klatkę
var flash: Control  # błysk całego ekranu – warstwa na wierzchu panelu (dodaje ReelBonus)

var _t := -INF  # −INF – ukryty
var _out := -1.0
var _sent := {}
var _late: Array[String] = []  # niepotrzebne taśmy, które wątek jeszcze wczytuje
var _tape: Dictionary = {}  # id → Texture2D
var _rows: Array = []
var _root: Control
var _dim_l: Control
var _aura: ColorRect
var _blast: Control
var _marks: Control
var _ink := BonusStampInk.new()
var _sparks: Control
var _slam: Control


func _init() -> void:
	name = "BonusStampEntry"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	visible = false
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dim_l = _layer(_root, _draw_dim)
	_aura = ColorRect.new()
	_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aura.material = _mat(AURA, ["dark", "violet", "scab", "blood", "alarm", "bone"])
	_root.add_child(_aura)
	_blast = _layer(_root, _draw_blast, _mat(BLAST, ["dark", "violet", "wine", "scab", "blood", "alarm", "bone"]))
	_marks = _layer(_root, _draw_marks)
	_marks.add_child(_ink)
	_sparks = _layer(_root, _draw_sparks)
	_slam = _layer(_root, _draw_slam, _mat(SLAM, []))
	flash = _layer(null, _draw_flash)
	flash.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(flash) and flash.get_parent() == null:
		flash.free()


func _mat(sh: Shader, cols: Array) -> ShaderMaterial:
	var pal := {"dark": Pal.VOID_DEEP, "violet": Pal.WALL_SEAM, "wine": Pal.SCAB_DARK, "scab": Pal.SCAB,
		"blood": Pal.BLOOD, "alarm": Pal.ALARM, "bone": Pal.BONE}
	var m := ShaderMaterial.new()
	m.shader = sh
	for c: String in cols:
		m.set_shader_parameter("c_" + c, pal[c])
	return m


func _layer(parent: Node, f: Callable, mat: Material = null) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.material = mat
	c.draw.connect(f)
	if parent != null:
		parent.add_child(c)
	return c


# --- taśmy ---

static func _path(id: StringName) -> String:
	var f := str(UiAssets.entry(id).get("file", ""))
	return "res://" + f if f != "" and ResourceLoader.exists("res://" + f) else ""


## Wczytanie w tle (wynik pociągnięcia znany – do uderzenia zostaje cały obrót bębnów).
func request() -> void:
	if Settings.reduce_motion:
		return
	_late.clear()  # znów potrzebne – odbierze je _take
	for id: StringName in TAPES:
		var p := _path(id)
		if p != "" and not _tape.has(id) and not _pending(p):
			ResourceLoader.load_threaded_request(p, "Texture2D")
	if _rows.is_empty():
		_rows = JSON.parse_string(FileAccess.get_file_as_string(SLAM_ROWS))


func _pending(p: String) -> bool:
	var st := ResourceLoader.load_threaded_get_status(p)
	return st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED


## Odbiera gotowe taśmy; `wait` – czeka na wątek (dopiero w uderzeniu, gdy dysk nie zdążył).
func _take(wait: bool) -> void:
	for id: StringName in TAPES:
		if _tape.has(id):
			continue
		var p := _path(id)
		if p == "":
			continue
		if wait or ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			_tape[id] = ResourceLoader.load_threaded_get(p) if _pending(p) else load(p)


## Zwalnia taśmy. Wczytany wątek trzeba odebrać, inaczej trzyma zasób; trwający odbierze `_process` – czekanie na
## niego w środku zdarzenia (koniec życia tuż po trafieniu) kończyło się błędem ResourceLoader i przycięciem gry.
func _release() -> void:
	_tape.clear()
	for id: StringName in TAPES:
		var p := _path(id)
		if p != "" and _pending(p) and not _late.has(p):
			_late.append(p)
	_collect()


func _collect() -> void:
	for p: String in _late.duplicate():
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(p)
		_late.erase(p)
	set_process(not _late.is_empty())


func _process(_delta: float) -> void:
	_collect()


# --- sterowanie (ReelBonus) ---

func _show() -> void:
	visible = true
	flash.visible = not Settings.reduce_motion
	_out = -1.0
	_sent.clear()
	_ink.setup(tr(NAME_KEY).to_upper())


## Czekanie na uderzenie: `t` < 0 – sekundy do niego (cień, smugi, opadający stempel).
func charge(t: float) -> void:
	if t < -LEAD_S or t >= 0.0 or Settings.reduce_motion:
		return
	if not visible:
		_show()
	_t = t
	_take(false)
	_cues()
	_apply()


## Uderzenie: wybuch, odcisk, nazwa.
func start_blast() -> void:
	if not visible:
		_show()
	_t = 0.0
	_take(true)
	_cues()
	_apply()


## Bez stempla: odcisk i nazwa przenikaniem (od `at` s osi).
func start(at := 0.0) -> void:
	_show()
	_t = at
	if at < HOLD_S and sfx != null:
		sfx.play("bonus_stamp_hit", 0.0, 1.0, -8.0)
	_apply()


func leave() -> void:
	if active() and _out < 0.0:
		_out = 0.0


func hide_now() -> void:
	_t = -INF
	_out = -1.0
	visible = false
	flash.visible = false
	_release()


func active() -> bool:
	return _t >= 0.0


## s od uderzenia (−INF – ukryty).
func time() -> float:
	return _t


func ready_for_pull() -> bool:
	return _t >= READY_S or (active() and Settings.reduce_motion)


func advance(delta: float) -> void:
	if not active():
		return
	_t += delta
	if _out >= 0.0:
		_out += delta
		if _out >= (RM_FADE_S if Settings.reduce_motion else OUT_S):
			hide_now()
			return
	if _t > BLAST_S and not _tape.is_empty():
		_release()
	_cues()
	_apply()


func _cues() -> void:
	if Settings.reduce_motion or sfx == null:
		return
	for id: String in SOUNDS:
		var c: Array = SOUNDS[id]
		var late := _t - float(c[0])
		if late >= 0.0 and not _sent.has(id):
			_sent[id] = true
			if late < 0.25:  # wejście od środka osi (wczytany zapis) – bez dźwięku
				sfx.play(id, float(c[1]) + late, 1.0, float(c[2]))


# --- układ ---

func _seg(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _gone() -> float:
	if _out < 0.0:
		return 0.0
	return smoothstep(0.0, RM_FADE_S if Settings.reduce_motion else OUT_S, _out)


## Widoczność odcisku i nazwy (przenikanie przy „Ogranicz ruch” i przy wyjściu).
func _live() -> float:
	return (_seg(0.0, RM_FADE_S) if Settings.reduce_motion else 1.0) * (1.0 - _gone())


## Pole gry (lokalnie, z zapasem na wstrząs): od lewej krawędzi okna do panelu.
func _field() -> Rect2:
	var o := global_position if is_inside_tree() else Vector2.ZERO
	var vh := get_viewport_rect().size.y if is_inside_tree() else size.y
	return Rect2(-o, Vector2(field_right + o.x, vh)).grow(40.0)


func _c() -> Vector2:
	return Vector2(roundf(_field().get_center().x), CENTER_Y)


## Dobicie (0…1) pod akord frazy wygranej – tam, gdzie dawniej wbijał się osobny napis.
func _heat() -> float:
	if Settings.reduce_motion or _t < HEAT.x:
		return 0.0
	return pow(_seg(HEAT.x, HEAT.y), 2.0) if _t < HEAT.y else pow(1.0 - _seg(HEAT.y, HEAT.y + HEAT.z), 2.0)


func _apply() -> void:
	var rm := Settings.reduce_motion
	var sh := Vector2.ZERO
	if _t > HOLD_S and not rm and Settings.screen_shake:
		sh = Vector2(sin(_t * 71.0) * 0.6, cos(_t * 88.0)) * SHAKE.x * pow(1.0 - _seg(HOLD_S, HOLD_S + SHAKE.y), 2.0)
	if _t >= HEAT.y and not rm and Settings.screen_shake:  # dobicie
		sh.y += SHAKE_2.x * cos((_t - HEAT.y) * 88.0) * pow(1.0 - _seg(HEAT.y, HEAT.y + SHAKE_2.y), 2.0)
	_root.position = sh
	var f := _field()
	_aura.position = f.position
	_aura.size = f.size
	var hit := _t >= 0.0
	var pre := _seg(-LEAD_S, 0.0)
	var m := _aura.material as ShaderMaterial
	m.set_shader_parameter(&"rect_px", f.size)
	m.set_shader_parameter(&"center_px", _c() - f.position)
	m.set_shader_parameter(&"box", STAMP_PX * 0.005 * SCALE)
	m.set_shader_parameter(&"tilt", deg_to_rad(STAMP_DEG))
	m.set_shader_parameter(&"time", maxf(_t, 0.0))
	m.set_shader_parameter(&"charge", 0.0 if hit else pre)
	m.set_shader_parameter(&"shadow", 0.0 if hit else pow(pre, 1.6))
	m.set_shader_parameter(&"power", 0.0 if rm else smoothstep(0.12, 0.75, _t) * (1.0 + 0.8 * _heat()) * _live())
	m.set_shader_parameter(&"scorch", _live() if hit else 0.0)
	for c: Control in [_dim_l, _blast, _marks, _sparks, _slam, flash]:
		c.queue_redraw()


# --- rysowanie ---

func _draw_dim() -> void:
	var k := _live() * (1.0 if Settings.reduce_motion else _seg(-LEAD_S, -LEAD_S + 0.25))
	_dim_l.draw_rect(_field(), Color(Pal.VOID_DEEP, DIM * k))


## Klatka taśmy wybuchu wg jej osi (0…11 co 1/60 s, dalej co 1/30 s) z przenikaniem do następnej.
func _draw_blast() -> void:
	var tex := _tape.get(&"bonus_blast") as Texture2D
	if tex == null or Settings.reduce_motion:
		return
	if _t < 0.0:  # niewidoczny punkt w czasie cienia: shader i tekstura gotowe, zanim padnie uderzenie
		_blast.draw_texture_rect(tex, Rect2(0, 0, 1, 1), false, Color(Color.WHITE, 0.0))
		return
	var f := _t * 60.0 if _t < 0.2 else 12.0 + (_t - 0.2) * 30.0
	if f >= 35.0:
		return
	var m := _blast.material as ShaderMaterial
	var i := int(f)
	var px := TAPE_PX * maxf(1.0, (1100.0 - TAPE_CENTER.y) / (TAPE_PX.y * 0.5)) * SCALE  # sięga dołu pola
	m.set_shader_parameter(&"cell", Vector2.ONE / 6.0)
	m.set_shader_parameter(&"frame", Vector2(i % 6, i / 6))
	m.set_shader_parameter(&"frame2", Vector2((i + 1) % 6, (i + 1) / 6))
	m.set_shader_parameter(&"blend", f - i)
	m.set_shader_parameter(&"gain", lerpf(1.0, 0.75, _seg(0.0, 0.4)))
	m.set_shader_parameter(&"size_px", px)
	m.set_shader_parameter(&"box", STAMP_PX * 0.5 * SCALE)
	m.set_shader_parameter(&"tilt", deg_to_rad(STAMP_DEG))
	_blast.draw_texture_rect(tex, Rect2(_c() - px * 0.5, px), false,
		Color(Color.WHITE, 1.0 - smoothstep(30.0, 35.0, f)))


## Odcisk: od razu w pełnym tuszu, chwilę rozżarzony; w dobiciu rozżarza się nazwa.
func _draw_marks() -> void:
	if _t < 0.0:
		_ink.paint(Color(Color.WHITE, 0.0), 0.0)  # niewidoczny: maska i shader gotowe przed uderzeniem
		return
	var rm := Settings.reduce_motion
	var live := _live()
	var hot := 0.0 if rm else exp(-_t * 6.0)
	var rest := rest_ink()
	var glow := rest.x + hot * 0.25 + (0.0 if rm else 0.05 * sin(_t * 2.1))
	var heat := _heat()
	_ink.position = _c()
	_ink.rotation = deg_to_rad(STAMP_DEG)
	_ink.scale = Vector2.ONE * STAMP_PX.x / BonusStampInk.PX.x * SCALE * (1.0 + 0.035 * heat) \
		* (1.0 - 0.12 * (0.0 if rm else _gone()))
	_ink.paint(Color(glow, glow + rest.y + hot, glow + rest.y + hot, live), maxf(heat * 0.9, rest.z))


## Tusz w spoczynku (`ui.bonus_stamp`): [mnożnik jasności, dodatek do zieleni i błękitu, domieszka kości w nazwie].
static func rest_ink() -> Vector3:
	var d: Dictionary = DB.balance.get_value("ui.bonus_stamp", {})
	return Vector3(float(d.get("rest_light", 1.0)), float(d.get("rest_lift", 0.0)), float(d.get("word_light", 0.0)))


## Żar unoszący się znad odcisku; po pociągnięciu wajchy ciągnie do bębna.
func _draw_sparks() -> void:
	if _t < 0.05 or Settings.reduce_motion:
		return
	var drum_at := Vector2(field_right, 0) + ReelBigShot.WINDOW_C
	for i in 70:
		var life := 1.1 + 1.6 * _h(i * 5 + 1)
		var n := _t / life + _h(i * 5 + 2)
		var u := fposmod(n, 1.0)
		var s := i * 5 + 97 * int(n)
		if _t < u * life:
			continue
		var x := (_h(s + 3) - 0.5) * 1100.0 * SCALE
		var p := _c() + Vector2(x + sin(_t * 1.7 + i) * 26.0 * u, (240.0 - (120.0 + 520.0 * _h(s + 4)) * u) * SCALE)
		p = p.lerp(drum_at, pow(_gone(), 2.0))
		var a := sin(u * PI) * (1.0 - _gone())
		var w := 1.5 + 3.0 * _h(s + 6)
		_sparks.draw_circle(p, w * 2.6, Color(Pal.BLOOD, 0.22 * a), true, -1.0, true)
		_sparks.draw_circle(p, w, Color(Pal.BONE if _h(s + 8) > 0.85 else Pal.ALARM, a), true, -1.0, true)


## Taśma stempla: opadanie, HOLD_S na polu (ostatnia klatka), odlot z odłamkami.
func _draw_slam() -> void:
	var tex := _tape.get(&"bonus_slam") as Texture2D
	if tex == null or _rows.is_empty() or Settings.reduce_motion:
		return
	var last := _rows.size() - 1
	var i := last
	if _t < 0.0:
		i = HIT_F + int(floorf(_t * 60.0))
		if i < 0:  # niewidoczny punkt: tekstura w karcie, zanim stempel wejdzie w kadr
			_slam.draw_texture_rect_region(tex, Rect2(0, 0, 1, 1), Rect2(0, 0, 1, 1), Color(Color.WHITE, 0.0))
			return
	elif _t >= HOLD_S:
		i = HIT_F + int((_t - HOLD_S) * 60.0)
		if i >= last:
			return
	var f: Array = _rows[i]
	var src := Rect2(f[0], f[1], f[2], f[3])
	var k := SCALE if i == last else lerpf(SCALE, AIR_SCALE, minf(absf(i - HIT_F) / AIR_F, 1.0))
	if i == last or i == HIT_F:  # kadr taśmy ucina szczyt gałki – dopełnienie pod klatką
		_slam.draw_circle(_c() + (Vector2(KNOB.x, KNOB.y) - TAPE_CENTER) * k, KNOB.z * k, Pal.SCAB_DARK, true, -1.0, true)
	var at := _c() + (Vector2(float(f[4]), float(f[5])) - TAPE_CENTER) * k
	_slam.draw_texture_rect_region(tex, Rect2(at, src.size * float(f[6]) * k), src)


## Kulminacja: krótki błysk całego ekranu (kość → krew), także na panelu.
func _draw_flash() -> void:
	if _t < 0.0 or _t > 0.26 or Settings.reduce_motion:
		return
	var r := flash.get_global_transform().affine_inverse() * flash.get_viewport_rect().grow(60.0)
	var a := 1.0 - _seg(0.0, 0.05)
	if a > 0.0:
		flash.draw_rect(r, Color(Pal.BONE, 0.24 * a))
	var b := 1.0 - _seg(0.03, 0.26)
	flash.draw_rect(r, Color(Pal.ALARM, 0.20 * b * b))


func _h(i: int) -> float:
	return ReelBigShotParts.hash01(i, 77)
