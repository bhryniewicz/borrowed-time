# Przywołanie Maszyny po zakupie (prośba autora 18.12.2026): z góry pola gry schodzi promień światła w miejsce Maszyny
# i ją „respi”. Barwa wg rodziny pułapki (`family` z payloadu `machine_built`): mech – stal, tesla – niebieski prąd,
# ecto – zieleń, seal – czerwień (colors_for).
# Fazy (s od startu; całość END_S):
#  1. zapowiedź 0…STRIKE_S – na posadzce rysuje się żarzący się znak (kręgi, runy, znak rodziny), rozjarza się sufit
#     nad nim, otoczenie lokalnie przygasa (elipsa z „dziurą” na Maszynę i znak, nie cały ekran). Znak leży NA posadzce
#     (autor 18.12): warstwa FloorView.decal_layer pod Maszynami (Maszyna i jej cień go zasłaniają), rzut
#     perspektywiczny posadzki (bliższa krawędź większa), kreska przerywana na fugach kamienia tła, nie wchodzi
#     na ścianę;
#  2. uderzenie STRIKE_S…IMPACT_S – wąski rdzeń schodzi z góry, w IMPACT_S rozszerza się w kolumnę (rdzeń `bone`,
#     płaszcz w barwie rodziny, smugi spływające w dół, ziarno pyłu), błysk, fala po posadzce, wstrząs ScreenFX (2 px –
#     ustawienie wstrząsu i „Ogranicz ruch” sprawdza ScreenFX), dźwięk `demon_scene` (niski pomruk + dzwon; sam zakup
#     gra już `build` z triggera audio.json);
#  3. materializacja MAT_S…MAT_END_S – grafika MachineView dostaje materiał `summon_dissolve`: sylwetka ze światła
#     zastyga od dołu w ilustrację (próg z szumem, żarząca się krawędź), iskry i żar w górę kolumny, dym po posadzce;
#  4. wygaszenie MAT_END_S…END_S – kolumna zwęża się do nitki i gaśnie od góry, powidok na Maszynie, znak stygnie
#     (`deep`), wypalony ślad (zwęglony kamień wzdłuż kreski, w tym samym rzucie) znika, światło wraca.
# „Ogranicz ruch”: bez promienia, błysku, iskier i wstrząsu – sama Maszyna wyłania się zanikiem z miękkim poblaskiem.
# Logicznie Maszyna stoi od razu (to tylko widok). Gdy uderzy w trakcie (`trap_effect`), efekt przeskakuje do wygaszenia
# (Maszyna od razu cała) – gra się nie blokuje. Przy rozbiórce i nowym życiu efekt znika. Nie gra przy Maszynie
# startowej (`free`), wczytaniu zapisu (brak `machine_built`) ani po śmierci.
# 01.01.2027: gdy jest animacja wbudowania (BUILD_FX, osobny komponent), po zakupie gra ona zamiast promienia.
# Losowość iskier – deterministyczny skrót `_h` (bez randi/randf). Kolory tylko Pal (lerp/alfa). Nic nie liczy.
class_name MachineSummonFx
extends Control

const BEAM_SHADER := preload("res://shaders/summon_beam.gdshader")
const FLOOR_SHADER := preload("res://shaders/summon_floor.gdshader")
const DIM_SHADER := preload("res://shaders/summon_dim.gdshader")
const DISSOLVE_SHADER := preload("res://shaders/summon_dissolve.gdshader")
const SMOKE_SHADER := preload("res://shaders/reel_winfx_smoke.gdshader")

const BUILD_FX := "res://scripts/ui/machine_build_fx.gd"
const BUILD_MAX_S := 4.0  # Maszyna nie może zostać ukryta, gdyby `finished` nie przyszło
const STRIKE_S := 0.25  # koniec zapowiedzi – rdzeń rusza z góry
const IMPACT_S := 0.33  # rdzeń dotyka posadzki
const OPEN_S := 0.45  # kolumna na pełnej szerokości
const MAT_S := 0.40
const MAT_END_S := 1.10
const THREAD_S := 1.35  # kolumna zwężona do nitki
const CUT_END_S := 1.60  # nitka zgasła od góry
const END_S := 1.80
const WAIT_MAX_S := 0.6  # najdłużej czekamy na koniec przejścia zakładki (krata zasłania pole)
const RM_FADE_S := 0.35  # Ogranicz ruch: zanik Maszyny
const RM_END_S := 0.9
const SHAKE_PX := 2
const SND_IMPACT := "demon_scene"

const BEAM_MIN_W := 420.0  # szerokość prostokąta kolumny (px świata); ×BEAM_K szerokości grafiki Maszyny
const BEAM_K := 3.4
## Znak na posadzce – rzut perspektywiczny (zmierzony z płyt tła `cellar_floor_v4`: płyty przy ścianie ~1/4 węższe niż
## przy dolnej krawędzi, skrót głębi ~0,4): promień w osi X (px świata), horyzont nad środkiem znaku (px), skrót głębi
## w środku. Styk ściany z posadzką w tle – wiersz FLOOR_TOP_BG pliku planszy v2 (plik 2×, więc 170 px kadru).
const FLOOR_R := 190.0
const FLOOR_HORIZON := 750.0
const FLOOR_ASPECT := 0.44
const FLOOR_TOP_BG := 340.0
const DIM_SIZE := Vector2(980, 0)  # wysokość = od góry pola do posadzki + DIM_BELOW
const DIM_BELOW := 260.0
const DIM_MAX := 0.7
const SMOKE_SIZE := Vector2(620, 200)
const SMOKE_LOW_SIZE := Vector2(760, 150)  # drugi pas dymu – płasko przy posadzce
const SPARKS := 110  # iskry w górę kolumny (strumień)
const BURST := 34  # iskry rozprysku w uderzeniu
const MOTES := 40  # pył w kolumnie

## znak na posadzce (uniform `sign_kind` shadera summon_floor)
const SIGN_PENTAGRAM := 0  # odwrócony – wierzchołek ku graczowi (autor 18.12)
const SIGN_WREATH := 1  # cierniowy wieniec z krzyżem
const SIGN_SCALES := 2  # waga: belka przez środek, szale na trójkątach z przodu
const SIGN_RINGS := 3  # trzy pierścienie

var machine_id := -1
var family := &"mech"
var reduced := false
var _view: MachineView
var _art: TextureRect
var _mat: ShaderMaterial
var _t := 0.0
var _wait := 0.0
var _started := false
var _shook := false
var _base := Vector2.ZERO  # punkt bazy Maszyny (środek dolnej krawędzi) w układzie efektu
var _art_rect := Rect2()  # grafika Maszyny w układzie efektu
var _top := 0.0  # górna krawędź pola gry w układzie efektu
var _beam: ColorRect
var _floor: ColorRect
var _dim: ColorRect
var _smoke: ColorRect
var _smoke_low: ColorRect
var _under: Control  # w warstwie znaków posadzki (FloorView.decal_layer) – pod Maszynami; usuwany z efektem
var _sparks: _Sparks
var _mantle := Pal.ALARM
var _deep := Pal.SCAB
var _core := Pal.BONE


## Wygląd rodziny: {mantle – płaszcz kolumny, deep – poświata/stygnięcie, core – rdzeń i iskry, edge – krawędź
## zastygania i powidok, light – sylwetka ze światła, sign – znak}. Nieznana rodzina – jak mech.
## Zieleń i prąd bez rozbielania w kość (addytywnie płaszcz `grace` wychodził miętowo).
static func colors_for(fam: StringName) -> Dictionary:
	match fam:
		&"tesla":
			return {"mantle": Pal.VOLT, "deep": Pal.VOLT_DARK, "core": Pal.VOLT.lerp(Pal.BONE, 0.5), "edge": Pal.VOLT,
				"light": Pal.VOLT.lerp(Pal.BONE, 0.4), "sign": SIGN_RINGS}
		&"ecto":
			return {"mantle": Pal.GRACE_DARK, "deep": Pal.GRACE_DARK.lerp(Pal.VOID, 0.4), "core": Pal.GRACE,
				"edge": Pal.GRACE, "light": Pal.GRACE.lerp(Pal.BONE, 0.3), "sign": SIGN_WREATH}
		&"seal":
			return {"mantle": Pal.ALARM, "deep": Pal.SCAB, "core": Pal.BONE, "edge": Pal.ALARM, "light": Pal.BONE,
				"sign": SIGN_PENTAGRAM}
	return {"mantle": Pal.STEEL_DARK, "deep": Pal.STEEL_DARK.lerp(Pal.VOID, 0.4), "core": Pal.STEEL,
		"edge": Pal.STEEL, "light": Pal.STEEL.lerp(Pal.BONE, 0.3), "sign": SIGN_SCALES}


## Słuchacz zdarzeń dla Piwnicy: warstwa efektów w świecie (nad ścianą i chodzącymi), Maszyny z FloorView.
static func attach(world: Control, floor_view: FloorView) -> Control:
	var h := _Host.new()
	h.floor_view = floor_view
	world.add_child(h)
	return h


## Start dla widoku Maszyny `v` (już w drzewie). `top_global` – y górnej krawędzi pola gry w ekranie.
func start(v: MachineView, fam: StringName, top_global: float) -> void:
	_view = v
	machine_id = v.machine_id
	family = fam
	reduced = Settings.reduce_motion
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := colors_for(fam)
	_mantle = c["mantle"]
	_deep = c["deep"]
	_core = c["core"]
	_art = v.art_node()
	_mat = ShaderMaterial.new()
	_mat.shader = DISSOLVE_SHADER
	_mat.set_shader_parameter(&"light", c["light"])
	_mat.set_shader_parameter(&"edge", c["edge"])
	_mat.set_shader_parameter(&"progress", 1.0 if reduced else 0.0)
	_mat.set_shader_parameter(&"sil", 0.0)
	_mat.set_shader_parameter(&"fade", 0.0 if reduced else 1.0)
	_art.material = _mat
	var inv := get_global_transform().affine_inverse()
	var vg := v.get_global_transform()
	_base = inv * (vg * Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y - 2.0))
	# bryła = prostokąt alfy tekstury (bez pustego marginesu płótna) w układzie grafiki i efektu
	var tex := UiAssets.texture(v.art)
	var body := Rect2(Vector2.ZERO, _art.size)
	if tex != null and tex.get_width() > 0:
		var bb := CellarArt.bbox(tex, String(v.art))
		var k := _art.size / Vector2(tex.get_size())
		body = Rect2(bb.position * k, bb.size * k)
	_mat.set_shader_parameter(&"body_y", Vector2(body.position.y, body.end.y))
	var ag := _art.get_global_transform()
	_art_rect = Rect2(inv * (ag * body.position), (inv.basis_xform(ag.basis_xform(body.size))).abs())
	_top = (inv * Vector2(0, top_global)).y - 8.0
	if reduced:
		return
	_dim = _rect(DIM_SHADER)
	_smoke_low = _rect(SMOKE_SHADER)
	_smoke = _rect(SMOKE_SHADER)
	_beam = _rect(BEAM_SHADER)
	_sparks = _Sparks.new(self)
	add_child(_sparks)
	var bw := maxf(BEAM_MIN_W, _art_rect.size.x * BEAM_K)
	_beam.position = Vector2(_base.x - bw * 0.5, _top)
	_beam.size = Vector2(bw, _base.y - _top + 6.0)
	_params(_beam, {&"aspect": _beam.size.y / _beam.size.x, &"px_w": bw, &"head": 0.0, &"power": 0.0,
		&"body_top": (_art_rect.position.y + 6.0 - _top) / _beam.size.y})
	_floor = _floor_sign(v)
	var fr := Rect2(_floor.position, _floor.size)  # _under ma ten sam układ co efekt
	_dim.size = Vector2(DIM_SIZE.x, _base.y - _top + DIM_BELOW)
	_dim.position = Vector2(_base.x - DIM_SIZE.x * 0.5, _top)
	var ds := _dim.size
	_params(_dim, {&"shade": Pal.VOID_DEEP, &"scorch": 0.0,
		&"hole_at": (_art_rect.get_center() - _dim.position) / ds,
		&"hole_r": _art_rect.size * 0.55 / ds,
		&"sign_at": (fr.get_center() - _dim.position) / ds, &"sign_r": fr.size * 0.5 / ds})
	# dym podświetlony kolumną (barwa rodzaju przygaszona do ciemności): kłąb u stóp kolumny i płaski pas po posadzce
	_smoke.size = SMOKE_SIZE
	_smoke.position = _base - Vector2(SMOKE_SIZE.x * 0.5, SMOKE_SIZE.y * 0.62)
	_params(_smoke, {&"c_a": _mantle.lerp(Pal.VOID, 0.55), &"c_b": _deep.lerp(Pal.VOID_DEEP, 0.55), &"amount": 0.0,
		&"rise": 0.05, &"scale": 3.0, &"seed": float(machine_id % 17)})
	_smoke_low.size = SMOKE_LOW_SIZE
	_smoke_low.position = _base - Vector2(SMOKE_LOW_SIZE.x * 0.5, SMOKE_LOW_SIZE.y * 0.45)
	_params(_smoke_low, {&"c_a": _mantle.lerp(Pal.VOID, 0.65), &"c_b": _deep.lerp(Pal.VOID_DEEP, 0.7),
		&"amount": 0.0, &"rise": 0.015, &"scale": 2.4, &"seed": float(machine_id % 17) + 5.3})
	_params(_beam, {&"mantle": _mantle, &"deep": _deep, &"core": _core})
	_params(_floor, {&"mantle": _mantle, &"deep": _deep, &"core": _core,
		&"sign_kind": int(c["sign"])})
	_apply()


func _rect(sh: Shader, parent: Node = null) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Pal.BONE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	(self if parent == null else parent).add_child(r)
	return r


## Znak w rzucie posadzki: prostokąt obejmujący trapez (tył węższy i bliżej środka, przód szerszy), w warstwie znaków
## FloorView pod Maszynami (brak FloorView – w efekcie). Shader rzutuje odwrotnie każdy piksel na posadzkę.
func _floor_sign(v: MachineView) -> ColorRect:
	var fv: FloorView = null
	var n: Node = v.get_parent()
	while n != null and fv == null:
		fv = n as FloorView
		n = n.get_parent()
	_under = self
	if fv != null and fv.decal_layer() != null:
		_under = Control.new()
		_under.name = "SummonSign%d" % machine_id
		_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fv.decal_layer().add_child(_under)
		# ten sam układ co efekt (oba w świecie bez dodatkowej skali)
		_under.position = (fv.decal_layer().get_global_transform().affine_inverse() * get_global_transform()).origin
	var k := FLOOR_R * FLOOR_ASPECT / FLOOR_HORIZON
	var back := (1.0 / (1.0 + k) - 1.0) * FLOOR_HORIZON  # < 0: tylna krawędź nad środkiem
	var front := (1.0 / (1.0 - k) - 1.0) * FLOOR_HORIZON
	var w := FLOOR_R / (1.0 - k)
	var r := _rect(FLOOR_SHADER, _under)
	r.position = _base + Vector2(-w, back) - Vector2(2, 2)
	r.size = Vector2(w * 2.0, front - back) + Vector2(4, 4)
	var top := -1e4
	var params := {&"rect_px": r.size, &"center_px": _base - r.position, &"radius": FLOOR_R,
		&"horizon": FLOOR_HORIZON, &"aspect": FLOOR_ASPECT}
	if fv != null:
		var to_fx := get_global_transform().affine_inverse() * fv.get_global_transform()
		var bg := fv.bg_rect()
		var bg_pos := to_fx * bg.position
		var bg_size := to_fx.basis_xform(bg.size).abs()
		var sc := bg_size.y / maxf(float(fv.bg_texture().get_height()), 1.0) if fv.bg_texture() != null else 1.0
		top = bg_pos.y + FLOOR_TOP_BG * sc - r.position.y
		if fv.bg_texture() != null:
			params.merge({&"bg_tex": fv.bg_texture(), &"bg_off": bg_pos - r.position, &"bg_size": bg_size,
				&"use_bg": 1.0})
	params[&"floor_top"] = top
	_params(r, params)
	return r


func _params(r: ColorRect, p: Dictionary) -> void:
	var m := r.material as ShaderMaterial
	for k: StringName in p:
		m.set_shader_parameter(k, p[k])


## Czas efektu (testy, sonda).
func elapsed() -> float:
	return _t


func running() -> bool:
	return _started


## Przeskok do wygaszenia – Maszyna od razu cała (uderzyła w trakcie).
func finish_fast() -> void:
	_started = true
	_t = maxf(_t, (RM_FADE_S if reduced else THREAD_S))


func _process(delta: float) -> void:
	if _view == null or not is_instance_valid(_view) or not is_instance_valid(_art):
		queue_free()
		return
	if not _started:
		var tl := TransitionLayer.instance
		_wait += delta
		if _wait < WAIT_MAX_S and tl != null and is_instance_valid(tl) and tl.active():
			return
		_started = true
	else:
		_t += delta
	if _t >= (RM_END_S if reduced else END_S):
		_end()
		return
	_apply()


func _end() -> void:
	_release()
	queue_free()


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if is_instance_valid(_under) and _under != self:
		_under.queue_free()
	if is_instance_valid(_art) and _art.material == _mat:
		_art.material = null


static func _ramp(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(b - a, 0.0001), 0.0, 1.0)


static func _smooth(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func _apply() -> void:
	var t := _t
	_mat.set_shader_parameter(&"t", t)
	if reduced:
		_mat.set_shader_parameter(&"fade", _smooth(_ramp(t, 0.0, RM_FADE_S)))
		_mat.set_shader_parameter(&"after", 0.8 * (1.0 - _ramp(t, RM_FADE_S * 0.5, RM_END_S)))
		return
	# --- Maszyna: sylwetka ze światła → ilustracja od dołu, powidok
	var prog := _smooth(_ramp(t, MAT_S, MAT_END_S))
	_mat.set_shader_parameter(&"progress", prog)
	_mat.set_shader_parameter(&"sil", _smooth(_ramp(t, IMPACT_S - 0.03, MAT_S + 0.05)))
	var after := 0.75 if t < MAT_END_S else 0.75 * (1.0 - _ramp(t, MAT_END_S, END_S))
	_mat.set_shader_parameter(&"after", after * _ramp(t, MAT_S, MAT_S + 0.1))
	# --- kolumna
	var head := _ramp(t, STRIKE_S, IMPACT_S)
	head = head * head
	var open := _ramp(t, IMPACT_S, OPEN_S)
	var over := sin(open * PI) * 0.22  # nadmiar szerokości w chwili otwarcia
	var close := _smooth(_ramp(t, MAT_END_S, THREAD_S))
	var breathe := 0.04 * sin(t * 9.0)
	var width := lerpf(0.03, 0.36 + over + breathe, _smooth(open))
	width = lerpf(width, 0.025, close)
	# rdzeń: po otwarciu chudnie, żeby sylwetka Maszyny była widoczna w kolumnie
	var core_w := lerpf(0.016, 0.07 + over * 0.15, _smooth(open))
	core_w = lerpf(core_w, 0.022, _smooth(_ramp(t, OPEN_S, 0.7)))
	core_w = lerpf(core_w, 0.008, close)
	var cut := _smooth(_ramp(t, THREAD_S, CUT_END_S))
	var spike := exp(-maxf(t - IMPACT_S, 0.0) * 9.0) * float(t >= IMPACT_S) * 0.7
	var settle := 1.0 - 0.35 * _smooth(_ramp(t, OPEN_S, 0.75))  # przygasa na materializację
	var power := (0.0 if t < STRIKE_S else (1.0 + spike) * settle) * (1.0 - 0.3 * close)
	var ceiling := 0.9 * _ramp(t, 0.0, STRIKE_S) * (1.0 - _ramp(t, MAT_END_S, CUT_END_S)) + spike * 0.6
	var occl := _smooth(_ramp(t, OPEN_S, 0.6)) * (1.0 - _smooth(_ramp(t, MAT_END_S, THREAD_S)))
	_params(_beam, {&"t": t, &"head": head, &"width": width, &"core_w": core_w, &"cut": cut, &"power": power,
		&"ceiling": ceiling, &"occl": occl})
	# --- posadzka: znak, błysk, fala
	var sig := _smooth(_ramp(t, 0.0, 0.18)) * (1.0 - _ramp(t, 1.25, END_S))
	var flash := exp(-maxf(t - IMPACT_S, 0.0) * 10.0) * float(t >= IMPACT_S)
	var sh := _ramp(t, IMPACT_S, IMPACT_S + 0.45)
	var burn := _ramp(t, IMPACT_S, 0.6) * (1.0 - _smooth(_ramp(t, 1.45, END_S)))
	_params(_floor, {&"t": t, &"sigil": sig * (1.0 + flash * 0.8), &"sweep": _smooth(_ramp(t, 0.0, STRIKE_S)),
		&"heat": 1.0 - _ramp(t, MAT_END_S, 1.6), &"flash": flash * 1.3,
		&"shock_r": lerpf(0.12, 1.0, 1.0 - pow(1.0 - sh, 2.0)), &"shock": (1.0 - sh) * float(t >= IMPACT_S),
		&"burn": burn})
	# --- przygaszenie (znak pod nim – jego elipsa przygasa słabiej, póki świeci)
	var dim := DIM_MAX * _smooth(_ramp(t, 0.0, STRIKE_S)) * (1.0 - _smooth(_ramp(t, 1.0, 1.7)))
	var hole := _smooth(_ramp(t, MAT_S, MAT_END_S))
	_params(_dim, {&"dim": dim, &"hole_k": hole, &"sign_k": 0.8 * sig})
	var fume := _smooth(_ramp(t, IMPACT_S, 0.65)) * (1.0 - _smooth(_ramp(t, 1.1, END_S)))
	_params(_smoke, {&"t": t, &"amount": 1.25 * fume})
	_params(_smoke_low, {&"t": t, &"amount": 1.5 * _smooth(_ramp(t, IMPACT_S - 0.05, 0.55)) \
		* (1.0 - _smooth(_ramp(t, 1.2, END_S)))})
	if not _shook and t >= IMPACT_S:
		_shook = true
		if ScreenFX.enabled():
			ScreenFX.shake_now(SHAKE_PX)
		AudioHub.play(SND_IMPACT)
	_sparks.queue_redraw()


## Deterministyczny skrót 0..1 (kosmetyka – bez strumieni Rng gry).
static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


## Iskry, żar i pył – rysowane kodem, addytywnie (miękkie kropki z poświatą).
class _Sparks:
	extends Control

	var _fx: MachineSummonFx

	func _init(fx: MachineSummonFx) -> void:
		_fx = fx
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _draw() -> void:
		var t := _fx._t
		var b := _fx._base
		var ar := _fx._art_rect
		var hot := _fx._core
		var mantle := _fx._mantle
		var deep := _fx._deep
		# strumień iskier w górę kolumny
		for i in SPARKS:
			var born := IMPACT_S + (MAT_END_S + 0.1 - IMPACT_S) * float(i) / float(SPARKS) \
				+ 0.02 * MachineSummonFx._h(i, 1)
			var life := 0.45 + 0.5 * MachineSummonFx._h(i, 2)
			var age := t - born
			if age < 0.0 or age > life:
				continue
			var k := age / life
			var x0 := b.x + (MachineSummonFx._h(i, 3) - 0.5) * ar.size.x * 1.5
			var y0 := b.y - MachineSummonFx._h(i, 4) * ar.size.y * 0.5
			var vy := -(260.0 + 420.0 * MachineSummonFx._h(i, 5))
			var sway := sin(age * (6.0 + 6.0 * MachineSummonFx._h(i, 6)) + float(i)) * 14.0 * k
			var p := Vector2(x0 + sway + (MachineSummonFx._h(i, 7) - 0.5) * 60.0 * age, y0 + vy * age + 160.0 * age * age)
			var c := hot.lerp(mantle, clampf(k * 1.6, 0.0, 1.0)).lerp(deep, clampf(k * 2.0 - 1.0, 0.0, 1.0))
			var a := (1.0 - k) * (1.0 - k)
			var tail := Vector2(0, -vy * 0.035 * (1.0 - k * 0.5))
			_glow_line(p + tail, p, c, a, 1.5 + 2.0 * MachineSummonFx._h(i, 8))
		# rozprysk w uderzeniu – po posadzce na boki, opada
		for i in BURST:
			var age := t - IMPACT_S
			var life := 0.35 + 0.35 * MachineSummonFx._h(i, 11)
			if age < 0.0 or age > life:
				continue
			var k := age / life
			var side := -1.0 if i % 2 == 0 else 1.0
			var v := Vector2(side * (220.0 + 620.0 * MachineSummonFx._h(i, 12)), -(120.0 + 380.0 * MachineSummonFx._h(i, 13)))
			var p := b + Vector2(side * 10.0, -4.0) + v * age + Vector2(0, 1400.0 * age * age)
			var c := hot.lerp(mantle, clampf(k * 1.4, 0.0, 1.0))
			_glow_line(p - v * 0.03, p, c, (1.0 - k), 1.5 + 2.0 * MachineSummonFx._h(i, 14))
		# pył w kolumnie – wolno w górę, migocze
		var beam_on := MachineSummonFx._ramp(t, IMPACT_S, OPEN_S) * (1.0 - MachineSummonFx._ramp(t, MAT_END_S, THREAD_S))
		if beam_on > 0.0:
			var top := _fx._top
			var hgt := b.y - top
			for i in MOTES:
				var bw := maxf(BEAM_MIN_W, ar.size.x * BEAM_K) * 0.22
				var x := b.x + (MachineSummonFx._h(i, 21) - 0.5) * 2.0 * bw
				var y := b.y - fposmod(MachineSummonFx._h(i, 22) * hgt + t * (40.0 + 90.0 * MachineSummonFx._h(i, 23)), hgt)
				var tw := 0.5 + 0.5 * sin(t * (8.0 + 10.0 * MachineSummonFx._h(i, 24)) + float(i) * 1.7)
				var c := hot.lerp(mantle, 0.4)
				c.a = 0.55 * tw * beam_on
				draw_circle(Vector2(x, y), 1.4 + MachineSummonFx._h(i, 25) * 1.2, c, true, -1.0, true)

	func _glow_line(a: Vector2, b: Vector2, c: Color, alpha: float, w: float) -> void:
		var g := c
		g.a = alpha * 0.22
		draw_line(a, b, g, w * 4.0, true)
		g.a = alpha * 0.45
		draw_line(a, b, g, w * 2.0, true)
		var core := _fx._core.lerp(c, 0.4)
		core.a = alpha
		draw_line(a, b, core, w, true)
		draw_circle(b, w * 0.9, core, true, -1.0, true)


## Słuchacz w Piwnicy: `machine_built` (nie darmowa, w życiu) → efekt, gdy FloorView ma już widok tej Maszyny.
class _Host:
	extends Control

	var floor_view: FloorView
	var _pending: Array[Dictionary] = []
	var _fx: Dictionary = {}  # machine id → MachineSummonFx
	var _builds: Dictionary = {}  # machine id → animacja wbudowania (BUILD_FX)
	var build_fx: GDScript = null

	func _ready() -> void:
		name = "SummonFx"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(BUILD_FX):
			build_fx = load(BUILD_FX) as GDScript
		EventBus.machine_built.connect(_on_built)
		EventBus.trap_effect.connect(func(p: Dictionary) -> void: _fast(int(p.get("machine", -1))))
		EventBus.machine_dismantled.connect(func(p: Dictionary) -> void: _drop(int(p.get("machine", -1))))
		EventBus.life_started.connect(func(_p: Dictionary) -> void: _clear())
		EventBus.run_loaded.connect(func(_p: Dictionary) -> void: _clear())

	func _on_built(p: Dictionary) -> void:
		if bool(p.get("free", false)) or not Run.is_alive:
			return
		_pending.append({"id": int(p.get("machine", -1)), "family": StringName(str(p.get("family", "")))})

	func _process(d: float) -> void:
		if _pending.is_empty() or floor_view == null:
			return
		for i in range(_pending.size() - 1, -1, -1):
			var q: Dictionary = _pending[i]
			var v := floor_view.view(int(q["id"]))
			if v == null:
				continue
			if build_fx != null:
				_hide(v)
				q["wait"] = float(q.get("wait", 0.0)) + d
				if not _covered() or float(q["wait"]) >= WAIT_MAX_S:
					_pending.remove_at(i)
					_build(v)
				continue
			_pending.remove_at(i)
			var fx := MachineSummonFx.new()
			add_child(fx)
			fx.start(v, q["family"], get_viewport_rect().position.y)
			_fx[int(q["id"])] = fx

	## Krata zamykanej zakładki jeszcze zasłania salę.
	func _covered() -> bool:
		var tl := TransitionLayer.instance
		return is_instance_valid(tl) and tl.active()

	## Maszyna czeka ukryta – na odsłonięcie sali i na koniec wbudowania.
	func _hide(v: MachineView) -> void:
		if not _builds.has(v.machine_id):
			_builds[v.machine_id] = null
			v.art_node().self_modulate.a = 0.0

	## Wbudowanie: `play(punkt podstawy w układzie warstwy, id definicji)`, Maszyna czeka ukryta do `finished`.
	func _build(v: MachineView) -> void:
		var fx: Node = build_fx.new()
		var mid := v.machine_id
		add_child(fx)
		_builds[mid] = fx
		fx.connect(&"finished", _show.bind(mid), CONNECT_ONE_SHOT)
		get_tree().create_timer(BUILD_MAX_S).timeout.connect(_show.bind(mid))
		var foot := v.get_global_transform() * Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
		fx.call(&"play", get_global_transform().affine_inverse() * foot, StringName(str(v.machine.get("def", ""))))

	func _show(mid: int) -> void:
		if not _builds.has(mid):
			return
		var fx: Variant = _builds[mid]
		_builds.erase(mid)
		if is_instance_valid(fx):
			(fx as Node).queue_free()
		var v := floor_view.view(mid)
		if v != null:
			v.art_node().self_modulate.a = 1.0

	## Efekt dla Maszyny (testy, sonda); null – brak.
	func fx_for(machine_id: int) -> MachineSummonFx:
		var f: Variant = _fx.get(machine_id, null)
		return f as MachineSummonFx if f != null and is_instance_valid(f) else null

	func pending() -> int:
		return _pending.size()

	func _fast(mid: int) -> void:
		_show(mid)
		var f := fx_for(mid)
		if f != null:
			f.finish_fast()
		for i in range(_pending.size() - 1, -1, -1):
			if int(_pending[i]["id"]) == mid:
				_pending.remove_at(i)

	func _drop(mid: int) -> void:
		_show(mid)
		var f := fx_for(mid)
		if f != null:
			f.queue_free()
		_fx.erase(mid)

	func _clear() -> void:
		_pending.clear()
		for mid: int in _builds.keys():
			_show(mid)
		for f: Variant in _fx.values():
			if is_instance_valid(f):
				(f as Node).queue_free()
		_fx.clear()
