# AlembicWinFx – wydobycie z Alembiku jak wygrana na automacie (autor 23.12.2026: „efekt hazardowy, mocniejszy akcent,
# nie na cały ekran – ten najbliższy”). Wszystko dzieje się przy jednym naczyniu; siła wg rzadkości wygranej:
# 0 zwykła (Dusze, Kwarc), 1 dobra (Granat), 2 najlepsza (Onyks, Opal).
#   napięcie  TENSE_S – naczynie drży, jego stałe światło narasta, iskry zbiegają się do bańki: najpierw zielone,
#             dopiero pod koniec w barwie wygranej,
#   trafienie – wtedy pada `GameAPI.decide` (wynik był znany wcześniej; pokaz niczego nie losuje): błysk w grubych
#             pikselach, promienie, fala, ikona wyskakuje (×1 → ×2 → ×4/×5 → ×3) i odbija się,
#   liczba    NUM_AT – „×1” wbija się jak na automacie, pod nią nazwa,
#   najlepsza – dłuższy błysk, drugi błysk i fala, deszcz iskier w obrębie wnęki, mocniejszy wstrząs samej komory,
#   przelot   FLY_S – ikona leci do MAGAZYNU, tam błyska tabliczka i przewija się licznik (AlembicStore.arrive).
# Rysunek w siatce 3 px: promienie i fale w SubViewport ×1/3 (Nearest), iskry – kwadraty na siatce. Tylko tokeny.
# Dźwięki automatu przez AudioHub. „Ogranicz ruch”: bez drżenia, błysków, iskier i lotu – ikona, liczba i dźwięk.
class_name AlembicWinFx
extends Control

signal finished

# --- rzadkość (CrystalDef.rarity) od której zaczyna się dobra / najlepsza wygrana ---
const GOOD_RARITY := 3
const BEST_RARITY := 4
# --- czasy (s): [zwykła, dobra, najlepsza] ---
const TENSE_S: Array[float] = [0.34, 0.42, 0.50]
const TURN_AT := 0.55  # od tej części napięcia iskry zdradzają barwę wygranej
const POP: Array[float] = [0.0, 0.035, 0.07, 0.15]  # od trafienia: skale POP_PX
const FLASH_S: Array[float] = [0.05, 0.08, 0.14]
const RAYS_S: Array[float] = [0.36, 0.60, 1.15]
const RING_S := 0.30
const SECOND_AT := 0.34  # drugi błysk i fala (najlepsza)
const BOUNCE_S := 0.46
const NUM_AT: Array[float] = [0.18, 0.22, 0.26]
const SLAM_S: Array[float] = [0.045, 0.09]  # liczba: 96 → 72 → 48 px
const HOLD_S: Array[float] = [0.80, 1.00, 1.60]  # od trafienia do startu lotu
const RAIN_S := 1.35
const FLY_S := 0.38
const TAIL_S := 0.25
const SHAKE_S: Array[float] = [0.16, 0.24, 0.42]
const REDUCED_S := 1.3  # „Ogranicz ruch”: tyle stoi wynik
# --- wygląd ---
const G := 3.0
const VIEW := 160  # bok widoku promieni (px siatki; na ekranie ×3)
const ICON_Y := 72.0  # środek ikony od góry komory
const NUM_Y := 120.0
const NAME_Y := 172.0
const APEX := 66.0  # wyskok ponad miejsce spoczynku
const POP_PX: Array[int] = [1, 2, 4, 3]
const BEST_POP := 5
const INHALE := 0.35  # światło naczynia cofa się…
const SURGE := 1.7  # …i wzbiera aż do trafienia
const TREMBLE: Array[float] = [4.0, 6.0, 9.0]
const SHAKE_PX: Array[float] = [3.0, 6.0, 12.0]
const RAYS: Array[int] = [8, 10, 14]
const RAY_LEN: Array[float] = [44.0, 58.0, 76.0]
const SPARKS: Array[int] = [14, 28, 56]
const SPARK_V: Array[float] = [330.0, 420.0, 540.0]
const SECOND_R := 54.0  # drugi wyrzut iskier rusza spoza ikony – nie zasłania jej
const RAIN := 46
const PULL := 34  # iskier zbiegających się w napięciu
# --- dźwięk (własne wpisy Alembiku w data/audio.json, 23.12.2026; `lead` – ile przed uderzeniem trzeba puścić plik) ---
const SND_TICK := "alembic_bubble"
const TICKS: Array[int] = [4, 5, 6]
const TICK_PITCH := Vector2(0.8, 1.6)
const TICK_DB := Vector2(-4.0, 5.0)
const SND_HIT: Array[String] = ["alembic_win_1", "alembic_win_2", "alembic_win_3"]
const SND_LEAD: Array[float] = [0.20, 0.20, 0.50]
const SND_SLAM: Array[String] = ["stamp_hit", "stamp_hit", "stamp_hit_2"]
const SND_FLY := "alembic_fly"
const FLY_DB: Array[float] = [-6.0, -3.0, 0.0]
const SND_LAND := "alembic_land"

var tier := 0
var _slot: AlembicSlot
var _store: AlembicStore
var _collect: Callable  # () -> int: ile dostał gracz; -1 – nie udało się
var _key := ""
var _n := 0
var _cols: Array[Color] = []
var _t := 0.0
var _hit := false
var _over := false
var _fly_t := -1.0
var _landed := false
var _snd := false
var _ticks := 0
var _slammed := false
var _at := Vector2.ZERO  # środek ikony w spoczynku
var _bulb := Vector2.ZERO
var _to := Vector2.ZERO
var _view: SubViewport
var _rays: Control
var _view_rect: TextureRect
var _icon: TextureRect
var _num: Label
var _name: Label
var _front: Control


## Barwy wygranej: jasna, główna, ciemna (tokeny z rysunku ikony).
static func colors(key: String) -> Array[Color]:
	match key:
		"garnet":
			return [Pal.BONE, Pal.ALARM, Pal.BLOOD]
		"onyx":
			return [Pal.BONE, Pal.BLOOD, Pal.ASH_LIGHT]
		"opal":
			return [Pal.BONE, Pal.ALARM, Pal.BONE_SHADE]
		"quartz":
			return [Pal.BONE, Pal.BONE_SHADE, Pal.FLESH]
		"amethyst":  # w palecie UI brak fioletu – barwy oprawy, fiolet niesie sama ikona
			return [Pal.BONE, Pal.BONE_SHADE, Pal.ASH_LIGHT]
	return [Pal.BONE, Pal.GRACE, Pal.GRACE_DARK]


## Siła wygranej 0…2 z rzadkości kryształu; Dusze – zwykła.
static func tier_of(key: String) -> int:
	var d := DB.crystal(StringName(key)) if key != AlembicStore.SOULS else null
	var rarity := int(d.get(&"rarity")) if d != null else 0
	return 2 if rarity >= BEST_RARITY else (1 if rarity >= GOOD_RARITY else 0)


## Deterministyczny „los” (sam wygląd, bez Rng).
static func rnd(i: int, salt: float) -> float:
	var v := sin(float(i) * 12.9898 + salt * 78.233) * 43758.5453
	return v - floorf(v)


## Kwadrat `n`×`n` pikseli siatki.
static func dot(ci: CanvasItem, at: Vector2, n: int, col: Color) -> void:
	ci.draw_rect(Rect2(at.snappedf(G), Vector2(G, G) * float(n)), col)


func setup(slot: AlembicSlot, store: AlembicStore, res: String, collect: Callable) -> void:
	name = "WinFx"
	_slot = slot
	_store = store
	_collect = collect
	_key = AlembicStore.key_of(res)
	tier = tier_of(_key)
	_cols = colors(_key)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_at = _slot.position + Vector2(roundf(_slot.size.x * 0.5), ICON_Y)
	_bulb = _slot.bulb()
	if not Settings.reduce_motion:
		_view = SubViewport.new()
		_view.size = Vector2i(VIEW, VIEW)
		_view.transparent_bg = true
		_view.disable_3d = true
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_rays = Control.new()
		_rays.size = Vector2(VIEW, VIEW)
		_rays.draw.connect(_draw_rays)
		_view.add_child(_rays)
		add_child(_view)
		_view_rect = LevelPaper.art(_view.get_texture(), Rect2(_at - Vector2.ONE * VIEW * G * 0.5, Vector2.ONE * VIEW * G))
		_view_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_view_rect)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_front)
	add_child(_front)  # pod ikoną i liczbą – iskry ich nie zasłaniają
	_icon = LevelPaper.art(UiAssets.texture(AlembicStore.icon_id(_key)), Rect2(_at, Vector2.ZERO))
	_icon.texture_filter = AlembicStore.icon_filter(_key)
	_icon.visible = false
	add_child(_icon)
	_num = _text(&"LabelPlaque", Pal.BONE)
	_name = _text(&"LabelTitle", _cols[0])
	if Settings.reduce_motion:
		_play_hit_sound()
		_strike()


func _text(variation: StringName, col: Color) -> Label:
	var l := UiBits.label("", variation, col)
	l.uppercase = true
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.visible = false
	add_child(l)
	return l


func _process(delta: float) -> void:
	if _over:
		return
	_t += delta
	if Settings.reduce_motion and _view == null:
		if _t >= REDUCED_S:
			_land()
			_finish()
		return
	var tense := TENSE_S[tier]
	if not _snd and _t >= tense - SND_LEAD[tier]:
		_play_hit_sound()
	if not _hit:
		_step_tense(_t / tense)
		if _t >= tense:
			_strike()
	if _hit and not _over:
		_step_win(_t - tense)
	_rays.queue_redraw()
	_front.queue_redraw()


func _play_hit_sound() -> void:
	_snd = true
	AudioHub.play(SND_HIT[tier])


# --- napięcie -------------------------------------------------------------------------------------------------------

func _step_tense(k: float) -> void:
	# stałe światło gotowej kolby najpierw się cofa, potem wzbiera
	_slot.surge(lerpf(1.0, INHALE, k / 0.35) if k < 0.35 else lerpf(INHALE, SURGE, (k - 0.35) / 0.65))
	var amp := TREMBLE[tier] * k
	var j := int(_t * 40.0)
	_slot.jolt(Vector2((rnd(j, 1.0) - 0.5) * 2.0 * amp, (rnd(j, 2.0) - 0.5) * amp).snappedf(G))
	while _ticks < TICKS[tier] and k >= 1.0 - pow(1.0 - float(_ticks) / TICKS[tier], 1.5):  # tyknięcia coraz gęstsze
		var u := float(_ticks) / float(TICKS[tier] - 1)
		AudioHub.play(SND_TICK, {"pitch": lerpf(TICK_PITCH.x, TICK_PITCH.y, u), "volume_db": lerpf(TICK_DB.x, TICK_DB.y, u)})
		_ticks += 1


# --- trafienie ------------------------------------------------------------------------------------------------------

func _strike() -> void:
	_hit = true
	_n = int(_collect.call())
	_slot.jolt(Vector2.ZERO)
	_slot.surge(1.0)
	if _n < 0:
		_finish()
		return
	_store.hold(_key, _n)
	_slot.drained(true)
	_num.text = ("+%s" if _key == AlembicStore.SOULS else "×%s") % UiBits.short_num(_n)
	_name.text = AlembicStore.name_of(_key)
	_place(_name, 24, NAME_Y)
	_icon.visible = true
	if Settings.reduce_motion:
		_set_icon(_at, 3)
		_place(_num, 48, NUM_Y)


func _place(l: Label, px: int, y: float) -> void:
	l.add_theme_font_size_override(&"font_size", px)
	l.visible = true
	l.size = Vector2.ZERO
	l.reset_size()
	l.position = (Vector2(_at.x - l.size.x * 0.5, _slot.position.y + y + 24.0 - l.size.y * 0.5)).round()


## Ikona w skali całkowitej (`k` px ekranu na piksel rysunku).
func _set_icon(c: Vector2, k: int) -> void:
	var native := (28.0 if _key == AlembicStore.SOULS else 32.0) * float(k)
	_icon.size = Vector2(native, native)
	_icon.position = (c - _icon.size * 0.5).round()


func _step_win(t: float) -> void:
	# wstrząs samej komory
	var amp := SHAKE_PX[tier] * maxf(0.0, 1.0 - t / SHAKE_S[tier])
	_slot.jolt(Vector2(sin(t * 91.0), cos(t * 73.0) * 0.6).snappedf(0.01) * amp if amp >= G else Vector2.ZERO)
	_slot.flare(maxf(0.0, 1.0 - t / 0.5) * 0.7)
	if t < HOLD_S[tier]:
		var i := 0
		for a in POP.size():
			if t >= POP[a]:
				i = a
		var k: int = BEST_POP if tier == 2 and i == 2 else POP_PX[i]
		_set_icon(Vector2(_at.x, snappedf(_hop(t), G)), k)
		_step_number(t)
		return
	_num.visible = false
	_name.visible = false
	if _fly_t < 0.0:
		_to = _store.target(_key) - get_global_rect().position
		AudioHub.play(SND_FLY, {"volume_db": FLY_DB[tier]})
	_fly_t = t - HOLD_S[tier]
	if _fly_t < FLY_S:
		_set_icon(_path(_fly_t / FLY_S).snappedf(G), 3)
	else:
		_land()
		if _fly_t >= FLY_S + TAIL_S:
			_finish()


## Wysokość ikony: z bańki w górę ponad miejsce, spada i odbija się dwa razy.
func _hop(t: float) -> float:
	var up := 0.12
	if t < up:
		var k := 1.0 - pow(1.0 - t / up, 2.0)
		return lerpf(_bulb.y, _at.y - APEX, k)
	if t < 0.24:
		return _at.y - APEX * (1.0 - pow((t - up) / 0.12, 2.0))
	if t < BOUNCE_S:
		var a := 0.24 if t < 0.37 else 0.37
		var b := 0.37 if t < 0.37 else BOUNCE_S
		var h := 21.0 if t < 0.37 else 9.0
		var u := (t - a) / (b - a)
		return _at.y - h * 4.0 * u * (1.0 - u)
	return _at.y


func _step_number(t: float) -> void:
	var n := t - NUM_AT[tier]
	if n < 0.0:
		_name.visible = false
		return
	if not _slammed:
		_slammed = true
		AudioHub.play(SND_SLAM[tier])
	_place(_num, 96 if n < SLAM_S[0] else (72 if n < SLAM_S[1] else 48), NUM_Y)
	_num.add_theme_color_override(&"font_color", _cols[1] if n >= SLAM_S[0] and n < SLAM_S[1] else Pal.BONE)
	_name.visible = n >= SLAM_S[1]


## Łuk do tabliczki magazynu: najpierw w górę, potem coraz szybciej do celu.
func _path(u: float) -> Vector2:
	var k := u * u * (1.6 - 0.6 * u)
	var mid := Vector2(lerpf(_at.x, _to.x, 0.25), minf(_at.y, _to.y) + absf(_at.y - _to.y) * 0.15)
	return _at.lerp(mid, k).lerp(mid.lerp(_to, k), k)


func _land() -> void:
	if _landed or _n < 0:
		return
	_landed = true
	_icon.visible = false
	_num.visible = false
	_name.visible = false
	AudioHub.play(SND_LAND)
	_store.arrive(_key, _n, tier)


func _finish() -> void:
	_over = true
	_slot.jolt(Vector2.ZERO)
	_slot.flare(0.0)
	_slot.drained(false)
	finished.emit()


## Ekran znika w trakcie: magazyn dostaje swoje od razu.
func _exit_tree() -> void:
	if _hit and not _over and _n >= 0 and not _landed and is_instance_valid(_store):
		_store.arrive(_key, _n, 0)


# --- rysunek --------------------------------------------------------------------------------------------------------

## Widok ×1/3: błysk, promienie, fala (wielokąty bez wygładzania = grube piksele).
func _draw_rays() -> void:
	if not _hit:
		return
	var t := _t - TENSE_S[tier]
	var c := Vector2(VIEW, VIEW) * 0.5
	_draw_fan(c, t)
	_draw_ring(c, t)
	_draw_flash(c, t)
	if tier == 2:
		_draw_ring(c, t - SECOND_AT)
		_draw_flash(c, t - SECOND_AT)


## Trójkąt (draw_primitive – bez triangulacji, zwyrodniały nic nie psuje).
func _tri(a: Vector2, b: Vector2, d: Vector2, col: Color) -> void:
	_rays.draw_primitive(PackedVector2Array([a, b, d]), PackedColorArray([col]), PackedVector2Array())


## Promienie nierównej długości: ciemne, główne, jasne – coraz krótsze i węższe; gasną od środka.
func _draw_fan(c: Vector2, t: float) -> void:
	var u := t / RAYS_S[tier]
	if u < 0.0 or u >= 1.0:
		return
	var grow := 1.0 - pow(1.0 - minf(1.0, u * 5.0), 2.0)
	var thin := 1.0 - u * u
	var turn := floorf(t * 15.0) * 0.04
	for layer in 3:
		var frac := 1.0 - 0.24 * float(layer)
		for i in RAYS[tier]:
			var a := TAU * (float(i) + 0.7 * (rnd(i, 51.0) - 0.5)) / RAYS[tier] + turn + 0.3
			var len_px := RAY_LEN[tier] * grow * frac * (0.55 + 0.45 * rnd(i, 52.0))
			var wide := (0.10 + 0.10 * rnd(i, 53.0)) * thin * (1.0 - 0.25 * float(layer))
			var inner := RAY_LEN[tier] * maxf(0.0, u - 0.3) * 1.2
			if len_px - inner < 3.0:
				continue
			var mid := maxf(inner, len_px * 0.45)
			var l := c + Vector2.from_angle(a - wide) * mid
			var r := c + Vector2.from_angle(a + wide) * mid
			_tri(c + Vector2.from_angle(a) * len_px, l, r, _cols[2 - layer])
			_tri(c + Vector2.from_angle(a) * inner, l, r, _cols[2 - layer])


## Fala uderzeniowa: poszarpane odłamki pierścienia rozbiegają się i kruszeją.
func _draw_ring(c: Vector2, t: float) -> void:
	if t < 0.0 or t >= RING_S:
		return
	var u := t / RING_S
	var r := lerpf(14.0, RAY_LEN[tier], 1.0 - pow(1.0 - u, 2.0))
	var n := 14 + tier * 6
	for i in n:
		if rnd(i, 61.0) < u * 0.6:
			continue
		var a := TAU * float(i) / n
		var half := TAU / n * (0.42 - 0.3 * u)
		var rr := r * (0.92 + 0.16 * rnd(i, 62.0))
		var w := maxf(1.0, roundf(6.0 * (1.0 - u)))
		_rays.draw_line(c + Vector2.from_angle(a - half) * rr, c + Vector2.from_angle(a + half) * rr,
			_cols[0] if u < 0.25 else (_cols[1] if u < 0.65 else _cols[2]), w)


## Błysk: poszarpana gwiazda – najpierw jasna, potem w barwie wygranej.
func _draw_flash(c: Vector2, t: float) -> void:
	var len_s := FLASH_S[tier]
	if t < 0.0 or t >= len_s * 2.0:
		return
	if t < len_s:
		_star(c, RAY_LEN[tier] * 1.0, 1.0, _cols[1])
		_star(c, RAY_LEN[tier] * 0.82, 1.0, Pal.BONE)
	else:
		_star(c, RAY_LEN[tier] * 0.62, 2.0, _cols[1])
		_star(c, RAY_LEN[tier] * 0.36, 2.0, Pal.BONE)


func _star(c: Vector2, r: float, salt: float, col: Color) -> void:
	var n := 11 + tier * 2
	for i in n:
		var a := TAU * float(i) / n + salt
		var half := PI / n
		var tip := c + Vector2.from_angle(a + (rnd(i, salt) - 0.5) * half) * r * (0.6 + 0.4 * rnd(i, salt + 9.0))
		var l := c + Vector2.from_angle(a - half) * r * 0.46
		var d := c + Vector2.from_angle(a + half) * r * 0.46
		_tri(tip, l, d, col)
		_tri(c, l, d, col)


func _draw_front() -> void:
	if not _hit:
		_draw_pull(_t / TENSE_S[tier])
		return
	var t := _t - TENSE_S[tier]
	_draw_sparks(t, 0.0)
	if tier == 2:
		_draw_sparks(t - SECOND_AT, 20.0)
		_draw_rain(t)
	if _fly_t >= 0.0 and _fly_t < FLY_S + 0.12:
		_draw_trail()


## Napięcie: iskry zbiegają się do bańki, w środku rośnie jasny krzyż.
func _draw_pull(k: float) -> void:
	var tell := k >= TURN_AT
	for i in PULL:
		var born := rnd(i, 11.0) * 0.8
		var u := (k - born) / 0.35
		if u < 0.0 or u >= 1.0:
			continue
		var a := TAU * rnd(i, 12.0)
		var r := (1.0 - u * u) * (75.0 + 75.0 * rnd(i, 13.0))
		var col := _cols[i % 3] if tell else (Pal.GRACE if i % 2 == 0 else Pal.BONE)
		dot(_front, _bulb + Vector2(cos(a), sin(a) * 0.9) * r, 3 if u > 0.6 else 2, col)
	var n := int(k * float(4 + tier * 2))
	for i in n:
		var col := Pal.BONE if i < n / 2.0 else (_cols[1] if tell else Pal.GRACE)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			dot(_front, _bulb + d * G * float(i), 1, col)


func _draw_sparks(t: float, salt: float) -> void:
	if t < 0.0 or t > 0.9:
		return
	for i in SPARKS[tier]:
		var life := 0.35 + 0.5 * rnd(i, 21.0 + salt)
		if t >= life:
			continue
		var a := -PI * 0.5 + (rnd(i, 22.0 + salt) - 0.5) * TAU * 0.86
		var v := SPARK_V[tier] * (0.35 + 0.65 * rnd(i, 23.0 + salt))
		var far := v * t * (1.0 - 0.45 * t) + (0.0 if salt == 0.0 else SECOND_R)
		var p := _at + Vector2(cos(a), sin(a)) * far + Vector2(0, 760.0 * t * t)
		var u := t / life
		var n := 4 if u < 0.2 and i % 3 == 0 else (3 if u < 0.4 else (2 if u < 0.75 else 1))
		dot(_front, p, n, _cols[0] if u < 0.3 else _cols[1 + i % 2])


## Najlepsza wygrana: deszcz iskier tylko w obrębie naczynia.
func _draw_rain(t: float) -> void:
	var r := Rect2(_slot.position, _slot.size).grow(-12.0)
	for i in RAIN:
		var born := 0.15 + rnd(i, 31.0) * (RAIN_S - 0.5)
		var u := t - born
		if u < 0.0 or t > RAIN_S + 0.2:
			continue
		var y := r.position.y + 140.0 * u + 700.0 * u * u
		if y > r.end.y:
			continue
		var x := r.position.x + rnd(i, 32.0) * r.size.x
		var col := _cols[i % 3] if int(t * 15.0 + float(i)) % 4 != 0 else Pal.BONE
		dot(_front, Vector2(x, y), 2 + i % 2, col)
		dot(_front, Vector2(x, y - G * 4.0), 1 + i % 2, _cols[2])


func _draw_trail() -> void:
	for i in 14 + tier * 6:
		var u := _fly_t / FLY_S - float(i) * 0.03
		if u <= 0.0 or u >= 1.0:
			continue
		var j := Vector2(rnd(i, 41.0) - 0.5, rnd(i, 42.0) - 0.5) * (12.0 + 5.0 * float(i))
		dot(_front, _path(u) + j, 4 if i < 4 else (3 if i < 9 else 2), _cols[i % 3])
