# ReelBonusPrize – pokaz wygranej wielkiego bębna (ReelBonusDrum) na środku pola gry: symbol wylatuje z bębna, ląduje
# i gra taśmę nagrody `reel_drum_prize_<nagroda>` (three.js), pod nią opcjonalną łunę `…_glow`, klatka w klatkę. Ten sam
# pokaz złapanego demona gra po linii 3× na automacie przygotowawczym (`from_line`; druki losu: ReelSurvivorChoice).
# Nagrody NIE mają tu własnych gałęzi – wszystko jest we wpisie taśmy w data/assets.json:
#   filter „linear” = gładka taśma (wlatuje jej pierwsza klatka, filtr liniowy); bez niego stara pikselowa (Nearest);
#   events (klatki, 30 kl./s): hit – kulminacja (dźwięk, wstrząs, podpis), out – początek wygaszania (tu skacze klik),
#     still – klatka „Ogranicz ruch”; opcjonalne: caption – wejście podpisu (domyślnie hit), ink / ink_on – rysunek
#     Maszyny tuszem od–do, dowolne inne dla dźwięków i wstrząsów;
#   show (wszystko opcjonalne): fly – lot z bębna w s (0 = taśma rusza od razu), pos – środek w polu gry, accent – token
#     światła, light_r, rays – białe snopy, blast – [token, token2] wybuch i huk w hit, shake – [[zdarzenie, px, s]],
#     win – nagroda, której dźwięk pożycza, cues – [[id z audio.json, zdarzenie | fly | out, przesunięcie s, dB]],
#     fade – gra wygasza taśmę od out do końca (inaczej taśma znika sama), ink – {off, h, smooth}.
# Nagroda bez taśmy: sam symbol z bębna stoi na środku i znika. Całość (lot → zniknięcie podpisu) najwyżej
# `reels.bonus.show_max_s`; żadna klatka nie stoi w miejscu – podpis gaśnie razem z końcem pokazu.
# Nic nie leci na panel – ile wpadło, mówi tylko podpis (autor 30.12.2026).
# Czas podaje ReelBonusDrum.advance (update), klik przeskakuje do wyjścia. Warstwy w Piwnicy wokół panelu: „pod”
# (przyciemnienie, winieta, światło BigEventFx, taśma) i „nad” (lot symbolu). Taśmy ładują się leniwie po
# rzucie i zwalniają po pokazie. „Ogranicz ruch”: jedna nieruchoma klatka i krótki błysk, bez lotów i wstrząsu.
class_name ReelBonusPrize
extends Node

const SKETCH_PANEL_X := 1401.0
const DIM := 0.60
const DIM_IN_S := 0.15
const DIM_OUT_S := 0.20
const RM_S := 1.1
const RM_FADE_S := 0.15
const SND_PEAK_S := 0.30  # kulminacja plików reel_bonus_win_* (README audio)
const SND_LATE_S := 0.25
## winieta: schodki od krawędzi pola (bez gradientu) – liczba, szerokość (px), dodatkowe krycie przy krawędzi
const VIG_STEPS := 6
const VIG_W := 56.0
const VIG_A := 0.30
const TAPE := "reel_drum_prize_%s"
const CELL := 3.0  # px na komórkę taśmy (domyślnie; właściwe: `scale` wpisu taśmy)
const FPS := 30.0
## nagroda bez taśmy: sam symbol z bębna; zdarzenia w s jak we wpisie taśmy, długość znikania
const STILL_EV := {"hit": 0.12, "out": 1.3, "still": 0.0}
const STILL_OUT_S := 0.14
## symbol z bębna: lot (s), unoszenie łuku (px), skala od–do (komórka 3 px → 12 px, jak pierwsza klatka taśmy)
const FLY_IN_S := 0.28  # domyślnie; `show.fly`
const FLY_ARC := 150.0
const FLY_K := Vector2(1.0, 4.0)
const FLY_TAPE_K := Vector2(0.18, 1.0)  # gładka taśma leci sama (pierwsza klatka)
const FLASH_S := 0.067  # sylwetka w kości na lądowaniu (zakrywa zamianę symbolu na taśmę)
const POS := Vector2(700, 440)  # środek taśmy (px pola gry) – domyślnie
## podpis: najkrótszy czas od wejścia do zniknięcia, zejście, górna krawędź
const CAPTION_S := 1.1
const CAPTION_OUT_S := 0.2
const CAPTION_Y := 850.0
const BIG_EXIT_S := 0.2
const INK_ID := "schem_ink_%s"
const INK_H := 324.0
const INK_SHADER := preload("res://shaders/schem_ink_reveal.gdshader")
const SIL_SHADER := preload("res://shaders/reel_silhouette.gdshader")
const SCHEMATIC := "schematic"
const SURVIVOR := "survivor"
## światło pokazu: gładka taśma pod taśmą nagrody (gdy jest w manifeście), klatka w klatkę z nią
const GLOW := "%s_glow"
const MAX_KEY := "reels.bonus.show_max_s"
## domyślne pola `show`
const SOUNDS := [["alembic_land", "out", 0.0, -4.0]]
const SOUND_FLY := ["alembic_fly", "fly", 0.0, 0.0]  # wylot z bębna – każda nagroda
const SHAKE := [["hit", 4.0, 0.16]]

var panel: Control
var sfx: ReelSfx
## środek wylosowanego pola w układzie panelu – stąd wylatuje symbol
var drum_at := Vector2.ZERO

var _frames := ReelBonusFrames.new()
var _dim_l: Control  # przyciemnienie i winieta (pod światłem)
var _light_l: Control  # światło i wybuch (BigEventFx)
var _under: Control  # taśma
var _big_l: Control  # nad taśmą (warstwa tytułu BigEventFx – tu pusta)
var _fly: Control  # nad panelem: loty symbolu
var _big := BigEventFx.new()
var _caption: ReelBonusPrizeCaption
var _flash: Node2D  # sylwetka taśmy na lądowaniu
var _glow: Node2D  # światło pod taśmą (GLOW)
var _ink: Node2D  # Maszyna tuszem na arkuszu
var _ink_mat := ShaderMaterial.new()
var _ink_id := &""
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false
var _p: Dictionary = {}  # pokaz z pick()
var _sym := ""
var _ev: Dictionary = {}  # zdarzenia taśmy (s)
var _show: Dictionary = {}  # pole `show` wpisu taśmy
var _fly_s := FLY_IN_S
var _len := 0.0  # długość taśmy (s)
var _a := 0.0  # s od startu pokazu
var _active := false
var _skip := false
var _landed := false
var _snd: Dictionary = {}
var _px := SKETCH_PANEL_X


func _init() -> void:
	name = "ReelBonusPrize"
	_ink_mat.shader = INK_SHADER


func _ready() -> void:
	_attach.call_deferred()


func _attach() -> void:
	var host := panel.get_parent() as Control
	var parent := host if host != null else panel
	_dim_l = _layer(parent, "PrizeDim", _draw_dim)
	_light_l = _layer(parent, "PrizeLight", func() -> void: pass)
	_under = _layer(parent, "PrizeUnder", _draw_tape.bind(false))
	_big_l = _layer(parent, "PrizeBig", func() -> void: pass)
	_fly = _layer(parent, "PrizeFly", _draw_fly)
	if host != null:
		for l: Control in [_dim_l, _light_l, _under, _big_l]:
			host.move_child(l, panel.get_index())
		host.move_child(_fly, panel.get_index() + 1)
		_shake_host = host
	_big.attach(_light_l, _big_l)
	_ink = _node("SchematicInk", _ink_mat, _draw_ink)
	var sil := ShaderMaterial.new()
	sil.shader = SIL_SHADER
	_flash = _node("Flash", sil, _draw_tape.bind(true))
	_glow = _node("Glow", null, _draw_glow)
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.show_behind_parent = true
	_caption = ReelBonusPrizeCaption.new()
	_caption.size = ReelGrid.LAYER_SIZE
	parent.add_child(_caption)
	if host != null:
		host.move_child(_caption, panel.get_index())


func _node(n: String, mat: ShaderMaterial, f: Callable) -> Node2D:
	var c := Node2D.new()
	c.name = n
	c.material = mat
	c.visible = false
	c.draw.connect(f)
	_under.add_child(c)
	return c


func _layer(parent: Control, n: String, f: Callable) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.visible = false
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.draw.connect(f)
	parent.add_child(l)
	return l


# --- wybór i długość ---

## Pole, na którym stanął bęben, płaci nagrodę zastępczą (nie było schematu do zdobycia).
static func is_fallback(p: Dictionary) -> bool:
	var fields: Array = p.get("fields", [])
	var i := int(p.get("field", -1))
	return i >= 0 and i < fields.size() and bool((fields[i] as Dictionary).get("fallback", false))


## Pokaz payloadu `reels_bonus_spun`: {sym, ids, spun} – nagroda zastępcza schematu gra zasób, który wypłaca;
## {} – nie ma czego pokazać.
static func pick(p: Dictionary) -> Dictionary:
	var ids: Array = p.get("ids", [])
	var sym := ReelBonusDrum.sym_of(p.merged({"fallback": is_fallback(p)}, true))
	if str(p.get("res", "")) == SCHEMATIC and ids.is_empty() or not UiAssets.has_file(icon_id(sym)):
		return {}
	return {"sym": sym, "ids": ids.duplicate(), "spun": p}


## Payload z nagrodą, która naprawdę wpłynęła: złapany demon bez wolnej opcji zamienia się w Dusze (podpis).
static func paid(p: Dictionary) -> Dictionary:
	var n := (p.get("survivor_routed", []) as Array).count(ReelSystem.ROUTE_SOULS)
	return p if n == 0 else p.merged({"res": "souls", "amount": n * ReelSystem.survivor_souls_value()}, true)


## Pokaz złapanego demona z payloadu `reels_spun`: jeden na pociągnięcie, także przy kilku liniach; `cell` – pole
## bębnów, z którego wylatuje. {} – nie ma takiej linii.
static func from_line(p: Dictionary) -> Dictionary:
	var won := (p.get("wins", []) as Array).filter(func(w: Dictionary) -> bool: return str(w.get("res", "")) == SURVIVOR)
	if won.is_empty():
		return {}
	var n := 0
	for w: Dictionary in won:
		n += int(w.get("amount", 0))
	var cells: Array = won[0].get("cells", [])
	var spun := {"res": SURVIVOR, "amount": n, "survivor_routed": p.get("survivor_routed", [])}
	return {"sym": SURVIVOR, "ids": [], "spun": paid(spun), "cell": int(cells[cells.size() / 2]) if cells else 0}


## Czy jest co pokazać (po prepare).
func prepared() -> bool:
	return not _p.is_empty()


## Długość pokazu (s): taśma, a przy krótkiej – tyle, żeby dało się przeczytać podpis; nigdy ponad limit.
func length_s() -> float:
	if Settings.reduce_motion:
		return RM_S
	return minf(float(DB.balance.get_value(MAX_KEY, 3.0)), maxf(_fly_s + _len, _caption_s() + CAPTION_S))


## Klik gdziekolwiek, Enter albo Spacja w trakcie pokazu – przeskok do wyjścia (ReelBonusDrum przesuwa czas
## o skip_to()).
func skip_to() -> float:
	return _fly_s + float(_ev.get("out", 0.0))


## Wejście podpisu (s pokazu).
func _caption_s() -> float:
	return _fly_s + float(_ev.get("caption", _ev.get("hit", 0.0)))


## Środek przedmiotu w układzie `ci`.
func center_in(ci: CanvasItem) -> Vector2:
	return ci.get_global_transform().affine_inverse() * (_under.get_global_transform() * _pos())


# --- przebieg ---

## Wynik rzutu znany – wczytanie taśm w tle.
func prepare(pr: Dictionary) -> void:
	stop()
	if pr.is_empty():
		return
	_p = pr.duplicate()
	_sym = str(pr["sym"])
	_ev.clear()
	var e := UiAssets.entry(_tape())
	for k: String in e.get("events", {}):
		_ev[k] = float(e["events"][k]) / FPS
	_len = float(e.get("frames", 1)) / FPS
	if not _taped():
		_ev = STILL_EV.duplicate()
		_len = float(_ev["out"]) + STILL_OUT_S
	_show = show_of(_sym)
	_fly_s = float(_show.get("fly", FLY_IN_S))
	_ink_id = &""
	_setup_light()
	_frames.request([_tape(), _glow_id()])


## Barwa nagrody (światło).
func _accent() -> Color:
	return _token(_show["accent"]) if _show.has("accent") else UiAssets.token_color(icon_id(_sym))


static func _token(n: String) -> Color:
	return Pal.get(StringName(n.to_upper().replace("-", "_")))


func _tape() -> StringName:
	return tape_of(_sym)


func _taped() -> bool:
	return UiAssets.has_file(_tape())


## Symbol pola bębna w bieżącej skórce waluty.
static func icon_id(sym: String) -> StringName:
	return CurrencySkin.icon(StringName(ReelBonusDrum.ICON_ID % sym))


func _glow_id() -> StringName:
	return StringName(GLOW % _tape())


## Gładka taśma (`filter: linear`) – bez komórek pikseli.
func _smooth() -> bool:
	return _taped() and str(UiAssets.entry(_tape()).get("filter", "")) == "linear"


## Taśma pokazu nagrody w bieżącej skórce waluty (Krew → monety: `reel_drum_prize_big_coin`).
static func tape_of(sym: String) -> StringName:
	return StringName(TAPE % String(icon_id(sym)).trim_prefix(ReelBonusDrum.ICON_ID % ""))


## Pole `show` wpisu taśmy nagrody `sym` (brak – same domyślne).
static func show_of(sym: String) -> Dictionary:
	return UiAssets.entry(tape_of(sym)).get("show", {})


## Światło i wybuch wzorca „duże wydarzenie” w barwie nagrody; `rays` – białe snopy.
func _setup_light() -> void:
	_big.rot = 0.0
	_big.dense_id = BigEventFx.ID_FOCUS
	_big.core_k = 0.52
	_big.halo_k = 0.85
	var main: Color = _accent()
	var rays := bool(_show.get("rays", false))
	var hot: Color = Pal.BONE if rays else main
	_big.light_colors = {"halo": main, "rays": main, "dense": hot, "core": hot, "spark": main, "title": main}
	_big.rays_dense = Vector3(1.0, 4.0, 1.0) if rays else Vector3(0.0, 0.0, 1.0)
	_big.rays_wide = Vector3(0.35, -3.0, 0.75) if rays else Vector3(0.0, 0.0, 1.0)
	_big.light_a = Vector3(0.45, 1.0, 0.18) if rays else Vector3(0.40, 0.30, 0.0)
	_big.blast_colors = {"spike": Pal.BONE, "spike2": Pal.BONE_SHADE, "outline": Pal.INK, "ring": Pal.BONE,
		"chip": Pal.ASH_LIGHT, "chip2": Pal.INK, "bg0": Pal.BONE, "bg1": Pal.VOID_DEEP, "lines0": Pal.INK,
		"lines1": Pal.BONE, "core": Pal.BONE}
	var blast: Array = _show.get("blast", [])
	if not blast.is_empty():
		var c0 := _token(blast[0])
		var c1 := _token(blast[1])
		_big.blast_colors.merge({"spike": c0, "spike2": c1, "ring": c0, "chip": c1, "lines1": c0}, true)
	_big.title_style = "white"
	_big.accents = {"echo": Pal.BONE, "approach": Pal.INK, "ghost": Pal.BONE_SHADE}
	_big.sweep_every = 1.3
	_big.sweep_k = 1.0
	_big.glints = true
	_big.set_texts("", "")
	if not _ev.has("ink"):
		return
	for id: Variant in _p["ids"]:  # rysunek mówi, KTÓRY schemat zdobyto
		if _ink_id == &"" and UiAssets.has_file(StringName(INK_ID % str(id))):
			_ink_id = StringName(INK_ID % str(id))
			# kreska 1 px z karty schematu – bez przeliczania na komórki, ostre piksele (filtr: _update_ink)
			_ink_mat.set_shader_parameter(&"cells", 0.0 if _ink_fine() or _ink_smooth() else INK_H / 4.0)


## Zegar pokazu: następna chwila po `a` (klik – od razu do wyjścia). Prowadzą go ReelBonusDrum i ReelSurvivorChoice.
func step(a: float, delta: float) -> float:
	a += delta
	if take_skip():
		a = maxf(a, skip_to())
	update(a)
	return a


## Chwila pokazu `a` (s od jego startu).
func update(a: float) -> void:
	if _p.is_empty() or a < 0.0:
		return
	if a >= length_s():
		stop()
		return
	if not _active:
		_begin()
	_a = a
	_sounds()
	_apply_shake()
	_update_big()
	_update_ink()
	_update_caption()
	_flash.visible = not Settings.reduce_motion and _fly_s > 0.0 and _t() >= 0.0 and _t() < FLASH_S
	_flash.queue_redraw()
	for l: CanvasItem in [_dim_l, _under, _fly, _glow]:
		l.queue_redraw()


func _begin() -> void:
	_active = true
	_landed = false
	_skip = false
	_snd.clear()
	_px = panel.position.x
	_frames.get_sf(_tape())
	for l: Control in [_dim_l, _light_l, _under, _big_l, _fly]:
		l.visible = true
	for l: Control in [_under, _fly]:
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _smooth() else CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.visible = UiAssets.has_file(_glow_id())
	if _glow.visible:
		_frames.get_sf(_glow_id())
	var c := _pos()
	_caption.set_prize(_p.get("spun", {}))
	_caption.at = Vector2(c.x, CAPTION_Y)
	_big.light_at = c
	_big.blast_at = c
	_big.light_r = float(_show.get("light_r", 600.0))
	_big.field = _screen_rect(_big.impact)


func stop() -> void:
	_active = false
	_skip = false
	_p = {}
	_frames.release_all()
	if _shaking and _shake_host != null:
		_shake_host.position = _shake_base
		_shaking = false
	for n: CanvasItem in [_dim_l, _light_l, _under, _big_l, _fly, _ink, _flash, _caption, _glow]:
		if n != null:
			n.visible = false
	_big.hide()


func take_skip() -> bool:
	var s := _skip
	_skip = false
	return s and _active


func _input(e: InputEvent) -> void:
	var key := e.is_action_pressed(&"ui_accept")
	if _active and not Settings.reduce_motion and _a < skip_to() - 0.05 \
			and (key or (e is InputEventMouseButton and e.is_pressed())):
		_skip = true
		if key:
			get_viewport().set_input_as_handled()  # Spacja nie rusza wajchy


# --- czas ---

## Czas od lądowania symbolu na środku (s); < 0 – jeszcze leci.
func _t() -> float:
	return _a - _fly_s


## Klatka taśmy (-1 – brak).
func _frame_i() -> int:
	if Settings.reduce_motion:
		return roundi(float(_ev.get("still", 0.0)) * FPS)
	var t := _t()
	return floori(t * FPS + 0.001) if t >= 0.0 and t < _len else -1


func _pos() -> Vector2:
	var at: Array = _show.get("pos", [POS.x, POS.y])
	return Vector2(at[0], at[1]) + Vector2(roundf((_px - SKETCH_PANEL_X) * 0.5), 0)


## Krycie przedmiotu: wejście i zejście „Ogranicz ruch”, a w pełnym pokazie zanik od `out` (`show.fade`).
func _fade() -> float:
	if not Settings.reduce_motion:
		var d := maxf(0.01, _len - float(_ev["out"]))
		return clampf(1.0 - (_a - skip_to()) / d, 0.0, 1.0) if bool(_show.get("fade", false)) else 1.0
	return clampf(minf(_a / RM_FADE_S, (RM_S - _a) / RM_FADE_S), 0.0, 1.0)


# --- dźwięk, wstrząs, światło ---

## Id dźwięku wygranej nagrody `sym` (bez zestawu – ReelSfx.entry).
static func win_snd(sym: String) -> String:
	return "reel_bonus_win_%s" % show_of(sym).get("win", sym)


## Dźwięki pokazu poza kulminacją (bez zestawu – ReelSfx.entry): wspólne wejście i własne nagrody (`show.cues`).
static func cues(sym: String) -> Array:
	return [SOUND_FLY] + (show_of(sym).get("cues", SOUNDS) as Array)


## Dźwięk nagrody trafia kulminacją pliku w kulminację taśmy; `blast` – dodatkowo huk; wokół niego `cues`.
func _sounds() -> void:
	if sfx == null:
		return
	var win := win_snd(_sym)
	if Settings.reduce_motion:
		_cue(&"win", 0.0, func(a: float) -> void: sfx.play(win, SND_PEAK_S + a))
		return
	var hit := _fly_s + float(_ev["hit"])
	_cue(&"win", hit - SND_PEAK_S, func(a: float) -> void: sfx.play(win, a))
	if _show.has("blast"):
		_cue(&"hit", hit - ReelBonusTime.BANNER_HIT_SND_AT * 0.5,
			func(a: float) -> void: sfx.play(ReelBonusTime.BANNER_HIT_SND, ReelBonusTime.BANNER_HIT_SND_AT * 0.5 + a))
	var list := cues(_sym)
	for i in list.size():
		var c: Array = list[i]
		var at := 0.0 if c[1] == "fly" else (skip_to() if c[1] == "out" else _fly_s + float(_ev[c[1]]))
		_cue(StringName("cue%d" % i), maxf(0.0, at + float(c[2])), func(a: float) -> void:
			sfx.play(str(c[0]), a, 1.0, float(c[3])))


func _cue(key: StringName, at: float, f: Callable) -> void:
	if _snd.has(key) or _a < at:
		return
	_snd[key] = true
	if _a - at < SND_LATE_S:
		f.call(_a - at)


func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	if Settings.screen_shake and not Settings.reduce_motion:
		var list := [[_fly_s, 4.0, 0.12]] if _fly_s > 0.0 else []
		for e: Array in _show.get("shake", SHAKE):
			list.append([_fly_s + float(_ev[e[0]]), e[1], e[2]])
		var f := int(_a * 30.0)
		for s: Array in list:
			var d := _a - float(s[0])
			if d < 0.0 or d >= float(s[2]):
				continue
			var ang := ReelBigShotParts.hash01(f, int(float(s[0]) * 100.0)) * TAU
			off += Vector2(cos(ang), sin(ang)) * float(s[1]) * (1.0 - d / float(s[2]))
	off = off.round()
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = _shake_host.position
	if _shaking:
		_shake_host.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false


## Podpis: od kulminacji (albo zdarzenia `caption`) do końca pokazu – gaśnie, gdy taśma już się wygasza.
func _update_caption() -> void:
	if Settings.reduce_motion:
		_caption.update(0.0, 0.0, _fade())
		return
	_caption.update(_a - _caption_s(), (_a - length_s() + CAPTION_OUT_S) / CAPTION_OUT_S)


## Światło od lądowania, rozbłysk z wejściem podpisu, wybuch (`blast`) w kulminacji.
func _update_big() -> void:
	if Settings.reduce_motion:
		var glow := 1.0 if _show.has("rays") else 0.5 + 0.5 * clampf(1.0 - _a / 0.4, 0.0, 1.0)
		_big.update(1000.0, 1000.0, 0.0, _fade() * glow)
		return
	var t := _t()
	var out := float(_ev["out"])
	var ex := (t - out) / BIG_EXIT_S if t >= out else 0.0
	_big.update(_a - _caption_s(), t, ex)
	if _show.has("blast"):
		_big.update_blast(t - float(_ev["hit"]))


# --- rysowanie ---

## Przyciemnienie pola gry i winieta.
func _draw_dim() -> void:
	if not _active:
		return
	var k := _fade()
	if not Settings.reduce_motion:
		k = minf(1.0, _a / DIM_IN_S) * clampf((length_s() - _a) / DIM_OUT_S, 0.0, 1.0)
	if k > 0.0:
		_dim_l.draw_rect(Rect2(-_dim_l.size.x, -_dim_l.size.y, _px + _dim_l.size.x, _dim_l.size.y * 3.0),
			Color(Pal.VOID_DEEP, DIM * k))
		_draw_vignette(k)


## Winieta schodkowa (pierścienie od krawędzi pola, bez gradientu). `k` – postęp przyciemnienia 0…1.
func _draw_vignette(k: float) -> void:
	var ci := _dim_l
	var sr := _screen_rect(ci)
	var field := Rect2(sr.position, Vector2(_px - sr.position.x, sr.size.y))
	for i in VIG_STEPS:
		var a := VIG_A * k * (1.0 - float(i) / float(VIG_STEPS))
		var r := field.grow(-VIG_W * float(i))
		var w := VIG_W
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, w)), Color(Pal.VOID_DEEP, a))
		ci.draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), Color(Pal.VOID_DEEP, a))
		ci.draw_rect(Rect2(r.position.x, r.position.y + w, w, r.size.y - 2.0 * w), Color(Pal.VOID_DEEP, a))
		ci.draw_rect(Rect2(r.end.x - w, r.position.y + w, w, r.size.y - 2.0 * w), Color(Pal.VOID_DEEP, a))


## Klatka taśmy na środku pola; `sil` – sylwetka w kości na lądowaniu.
func _draw_tape(sil: bool) -> void:
	var i := _frame_i() if _active else -1
	if i >= 0 and not _taped():
		_draw_still(sil)
		return
	var tex := _frames.frame_n(_tape(), i) if i >= 0 else null
	if tex == null:
		return
	var sz := tex.get_size() * float(UiAssets.entry(_tape()).get("scale", CELL))
	var ci: CanvasItem = _flash if sil else _under
	var col := Pal.BONE if sil else Color(Color.WHITE, _fade())
	ci.draw_texture_rect(tex, Rect2((_pos() - sz * 0.5).round(), sz), false, col)


## Nagroda bez taśmy: symbol z bębna w skali lądowania, po `out` ściąga się w punkt.
func _draw_still(sil: bool) -> void:
	var ci: CanvasItem = _flash if sil else _under
	var tex := UiAssets.texture(icon_id(_sym))
	var gone := 0.0 if Settings.reduce_motion else clampf((_t() - float(_ev["out"])) / STILL_OUT_S, 0.0, 1.0)
	var sz := tex.get_size() * FLY_K.y * (1.0 - gone * gone)
	ci.draw_texture_rect(tex, Rect2((_pos() - sz * 0.5).round(), sz), false,
		Pal.BONE if sil else Color(Color.WHITE, _fade()))


## Światło pokazu: ta sama klatka co taśma, środek = środek taśmy.
func _draw_glow() -> void:
	var f := _frame_i() if _active else -1
	var tex := _frames.frame_n(_glow_id(), f) if f >= 0 else null
	if tex == null:
		return
	var sz := tex.get_size() * float(UiAssets.entry(_glow_id())["scale"])
	_glow.draw_texture_rect(tex, Rect2((_pos() - sz * 0.5).round(), sz), false, Color(Color.WHITE, _fade()))


## Maszyna tuszem na arkuszu: rysuje się od podstawy, gaśnie razem z arkuszem.
func _update_ink() -> void:
	var rm := Settings.reduce_motion
	var t := _t()
	_ink.visible = _ink_id != &"" and (rm or (t >= float(_ev["ink"]) and t < _len and _fade() > 0.0))
	if not _ink.visible:
		return
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _ink_smooth() else (
		CanvasItem.TEXTURE_FILTER_NEAREST if _ink_fine() else CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	_ink_mat.set_shader_parameter(&"reveal", 1.0 if rm else BigEventFx.seg(t, float(_ev["ink"]), float(_ev["ink_on"])))
	_ink.modulate.a = _fade()
	_ink.queue_redraw()


func _ink_smooth() -> bool:
	return bool((_show.get("ink", {}) as Dictionary).get("smooth", false))


func _ink_fine() -> bool:
	return not _ink_smooth() and String(UiAssets.entry(_ink_id).get("filter", "")) == "nearest"


func _draw_ink() -> void:
	var tex := UiAssets.texture(_ink_id)
	if tex == null:
		return
	var cfg: Dictionary = _show.get("ink", {})
	var off: Array = cfg.get("off", [0, 0])
	var k := float(cfg.get("h", INK_H)) / maxf(1.0, tex.get_size().y)
	var sz := tex.get_size() * (floorf(k) if _ink_fine() else k)
	_ink.draw_texture_rect(tex, Rect2((_pos() + Vector2(off[0], off[1]) - sz * 0.5).round(), sz), false)


func _screen_rect(n: CanvasItem) -> Rect2:
	var vr := n.get_viewport_rect()
	var inv := n.get_global_transform_with_canvas().affine_inverse()
	return (inv * vr).grow(32.0)


# --- loty symbolu ---

## Symbol z bębna na środek pola.
func _draw_fly() -> void:
	if not _active or Settings.reduce_motion or _a >= _fly_s:
		return
	var mid := center_in(_fly)
	var from := _fly.get_global_transform().affine_inverse() * (panel.get_global_transform() * drum_at)
	var tex := _frames.frame_n(_tape(), 0) if _smooth() else UiAssets.texture(icon_id(_sym))
	var k := FLY_TAPE_K * float(UiAssets.entry(_tape())["scale"]) if _smooth() else FLY_K
	_draw_symbol(tex, from, mid, FLY_ARC, func(u: float) -> float: return lerpf(k.x, k.y, u * u), _a / _fly_s)


## Symbol `tex` po łuku `a` → `b` ze smugą sylwetek; `scale_at(u)` – skala na drodze.
func _draw_symbol(tex: Texture2D, a: Vector2, b: Vector2, arc: float, scale_at: Callable, u: float) -> void:
	if tex == null:
		return
	var ctrl := Vector2((a.x + b.x) * 0.5, minf(a.y, b.y) - arc)
	for j: int in [3, 2, 1, 0]:
		var v := u - 0.07 * j
		if v < 0.0:
			continue
		var p: Vector2 = a * (1.0 - v) * (1.0 - v) + ctrl * 2.0 * (1.0 - v) * v + b * v * v
		var sz: Vector2 = tex.get_size() * float(scale_at.call(v))
		_fly.draw_texture_rect(tex, Rect2((p - sz * 0.5).round(), sz), false,
			Color.WHITE if j == 0 else Color(Pal.BONE_SHADE, 0.34 - 0.09 * j))
