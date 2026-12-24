# ReelBonusPrize – pokaz wygranej wielkiego bębna (ReelBonusDrum) na środku pola gry, po jednym na każdą nagrodę
# (autor 24.12.2026: „animacje na środku ekranu tego, co wygraliśmy – do każdej rzeczy nowa”): symbol wylatuje
# z bębna, ląduje na środku i gra taśmę z three.js (`reel_drum_prize_<nagroda>`, art/v3/three/drum_prize/ – gruby
# piksel, tokeny, Nearest; czasy `hit`/`out`/`hold`/`still` we wpisie manifestu w klatkach):
#   Krew – serce pęka w imadle; Dusze – teczka się otwiera; Czas – zegarek na łańcuchu; najwyższa – Szef;
#   schemat – nóż przybija zwój, arkusz się rozwija, na nim rysuje się Maszyna (`schem_ink_<id>`; bez wielkiego
#   napisu – autor 24.12.2026), potem symbol LECI do zakładki MACHINES (PanelTabs.announce).
# Malowane pokazy (autor 24.12.2026: „mają być malowane, a nie pikselowe”): gdy istnieje wpis `<taśma>_paint`
# (art/v3/three/drum_prize/scenes/, README z kontraktem), gra on zamiast pikselowej taśmy – obraz na całe pole gry,
# filtr liniowy, alfa premultiplied (własne światło, bez BigEventFx). Od `slow` do `out` taśma zwalnia, żeby podpis
# dało się przeczytać (CAPTION_S). Pod każdym pokazem krótki podpis (ikona i liczba albo nazwa schematu):
# ReelBonusPrizeCaption.
# Zasoby: od `pay_s()` żetony lecą ze środka pokazu do licznika (ReelBonusDrum).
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
const PAINT := "reel_drum_prize_%s_paint"
const CELL := 6.0  # px na komórkę taśmy
const FPS := 30.0
## symbol z bębna: lot (s), unoszenie łuku (px), skala od–do (komórka 3 px → 12 px, jak pierwsza klatka taśmy)
const FLY_IN_S := 0.28
const FLY_ARC := 150.0
const FLY_K := Vector2(1.0, 4.0)
const FLASH_S := 0.067  # sylwetka w kości na lądowaniu (zakrywa zamianę symbolu na taśmę)
const PAY_LAG_S := 0.12  # żetony ruszają, gdy przedmiot zapada się w punkt
## środek taśmy: zasoby, schemat (px pola gry; łańcuch zegarka wychodzi z górnej krawędzi ekranu)
const POS := Vector2(700, 440)
const POS_SCHEMATIC := Vector2(700, 384)
## malowana taśma: środek kadru (całe pole gry) i skala symbolu na końcu lotu (dalej ginie w dymie taśmy)
const POS_PAINT := Vector2(700, 540)
const PAINT_FLY_K := 2.2
## malowana plansza (wpis taśmy ma `plate`, opcjonalnie `glow`): nieruchoma ilustracja na całe pole, na niej taśma tylko
## z tym, co się rusza, i światło rosnące od `fill` do `hit` (błysk i spoczynek). Wejście od – do (s pokazu), wyjście od
## `out`, bardzo wolne zbliżenie, bez wstrząsów.
const PLATE_IN := Vector2(0.08, 0.30)
const PLATE_ZOOM := 0.03
const GLOW_FULL := 0.55
const GLOW_FLASH := 0.45
const GLOW_FADE := 2.6
const FLY_FADE_S := 0.10
## podpis: najkrótszy czas od kulminacji do wylotu żetonów, zejście (od – po `pay_s`, czas), górna krawędź tabliczki
const CAPTION_S := 1.5
const CAPTION_OUT := Vector2(0.30, 0.15)
const CAPTION_Y := 850.0
## schemat (s taśmy): rysowanie tuszem, rozbłysk i podpis, postój do, lot do zakładki, przylot
const INK_T := Vector2(0.78, 1.30)
const CAPTION_T := 1.00
const HOLD_TO_S := 2.20
const TAB_FLY_S := 0.50
const TAB_ARC := 220.0
const TAB_K := 1.3
const LAND_HOP_S := 0.2  # podskok ikony po rozbłysku lądowania (inaczej ginie pod nim)
const ARRIVE_ID := &"reel_prize_v2_arrive_schematic"
const ARRIVE_S := 0.40
const LAND_SHAKE := [3.0, 0.12]
const BIG_EXIT_S := 0.2
const INK_ID := "schem_ink_%s"
const INK_OFF := Vector2(-20, 30)
const INK_H := 324.0
const INK_OUT_S := 0.10
const INK_SHADER := preload("res://shaders/schem_ink_reveal.gdshader")
const SIL_SHADER := preload("res://shaders/reel_silhouette.gdshader")
const SCHEMATIC := "schematic"
const JACKPOT := "jackpot"
## wstrząs w kulminacji [px, s]
const SHAKE := {"big_blood": [6.0, 0.22], "big_souls": [4.0, 0.16], "big_sand": [4.0, 0.16], SCHEMATIC: [8.0, 0.24],
	JACKPOT: [11.0, 0.40]}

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
var _painted := false
var _paint: Node2D  # malowana taśma (premultiplied, filtr liniowy)
var _plate := &""  # id planszy i światła malowanego pokazu (&"" – brak)
var _glow := &""
var _still_tex: Dictionary = {}  # id → Texture2D na czas pokazu
var _stay := 0.0  # o ile dłużej gra odcinek `slow`–`out`
var _flash: Node2D  # sylwetka taśmy na lądowaniu
var _ink: Node2D  # Maszyna tuszem na arkuszu
var _ink_mat: ShaderMaterial
var _ink_id := &""
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false
var _p: Dictionary = {}  # pokaz z pick()
var _sym := ""
var _ev: Dictionary = {}  # zdarzenia taśmy (s)
var _len := 0.0  # długość taśmy (s)
var _a := 0.0  # s od startu pokazu
var _active := false
var _skip := false
var _landed := false
var _snd: Dictionary = {}
var _px := SKETCH_PANEL_X


func _init() -> void:
	name = "ReelBonusPrize"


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
	_ink_mat = ShaderMaterial.new()
	_ink_mat.shader = INK_SHADER
	_ink_mat.set_shader_parameter(&"cells", INK_H / 4.0)
	_ink = _node("SchematicInk", _ink_mat, _draw_ink)
	var sil := ShaderMaterial.new()
	sil.shader = SIL_SHADER
	_flash = _node("Flash", sil, _draw_tape.bind(true))
	var premul := CanvasItemMaterial.new()
	premul.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_paint = _node("Painted", premul, _draw_paint)
	_paint.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_caption = ReelBonusPrizeCaption.new()
	_caption.size = ReelGrid.LAYER_SIZE
	parent.add_child(_caption)
	if host != null:
		host.move_child(_caption, panel.get_index())


func _node(n: String, mat: Material, f: Callable) -> Node2D:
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
	if str(p.get("res", "")) == SCHEMATIC and ids.is_empty() or not UiAssets.has_file(StringName(TAPE % sym)):
		return {}
	return {"sym": sym, "ids": ids.duplicate(), "spun": p}


## Czy jest co pokazać (po prepare).
func prepared() -> bool:
	return not _p.is_empty()


## Długość pokazu (s).
func length_s() -> float:
	if Settings.reduce_motion:
		return RM_S
	if _sym == SCHEMATIC:
		return _arrive_s() + ARRIVE_S
	return maxf(FLY_IN_S + _len + _stay, pay_s() + CAPTION_OUT.x + CAPTION_OUT.y)


## Chwila, od której żetony lecą ze środka pokazu do licznika (schemat ma własny lot).
func pay_s() -> float:
	return RM_S if Settings.reduce_motion or _sym == SCHEMATIC else skip_to() + PAY_LAG_S


## Klik w trakcie pokazu – przeskok do wyjścia (ReelBonusDrum przesuwa czas o skip_to()).
func skip_to() -> float:
	return FLY_IN_S + (HOLD_TO_S if _sym == SCHEMATIC else float(_ev.get("out", 0.0)) + _stay)


func _arrive_s() -> float:
	return FLY_IN_S + HOLD_TO_S + _len - float(_ev.get("out", 0.0)) + TAB_FLY_S


## Środek przedmiotu w układzie `ci` (start żetonów).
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
	_painted = UiAssets.has_file(StringName(PAINT % _sym))
	_ev.clear()
	var e := UiAssets.entry(_tape())
	_plate = StringName(str(e.get("plate", "")))
	_glow = StringName(str(e.get("glow", "")))
	for id: StringName in [_plate, _glow]:
		if id != &"" and UiAssets.has_file(id):
			ResourceLoader.load_threaded_request(_file_of(id))
	for k: String in e.get("events", {}):
		_ev[k] = float(e["events"][k]) / FPS
	_len = float(e.get("frames", 1)) / FPS
	_stay = 0.0 if _sym == SCHEMATIC else maxf(0.0,
		CAPTION_S - PAY_LAG_S - (float(_ev.get("out", 0.0)) - float(_ev.get("hit", 0.0))))
	_ink_id = &""
	_setup_light()
	_frames.request([_tape()] + ([ARRIVE_ID] if _sym == SCHEMATIC else []))


static func _file_of(id: StringName) -> String:
	return "res://" + str(UiAssets.entry(id).get("file", ""))


## Plansza / światło – ładowane po rzucie w tle, zwalniane w stop().
func _still(id: StringName) -> Texture2D:
	if id == &"" or not UiAssets.has_file(id):
		return null
	if not _still_tex.has(id):
		var p := _file_of(id)
		var busy := ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		_still_tex[id] = ResourceLoader.load_threaded_get(p) if busy else load(p)
	return _still_tex[id] as Texture2D


## Barwa nagrody (światło, pasy tabliczki podpisu).
func _accent() -> Color:
	return {"big_blood": Pal.BLOOD, "big_souls": Pal.GRACE_DARK, "big_sand": Pal.FLESH_DARK,
		SCHEMATIC: Pal.BONE_SHADE, JACKPOT: Pal.ALARM}.get(_sym, Pal.BONE_SHADE)


func _tape() -> StringName:
	return StringName((PAINT if _painted else TAPE) % _sym)


## Chwila taśmy (s) dla czasu pokazu `t`: odcinek `slow`–`out` rozciągnięty o `_stay`.
func _tape_t(t: float) -> float:
	var out := float(_ev["out"])
	var slow := minf(float(_ev.get("slow", out)), out - 1.0 / FPS)
	if t <= slow:
		return t
	return slow + (t - slow) * (out - slow) / (out - slow + _stay) if t < out + _stay else t - _stay


## Światło i wybuch wzorca „duże wydarzenie” w barwie nagrody; schemat – białe (bez czerwieni).
func _setup_light() -> void:
	_big.rot = 0.0
	_big.dense_id = BigEventFx.ID_FOCUS
	_big.core_k = 0.52
	_big.halo_k = 0.85
	var main: Color = _accent()
	var hot: Color = Pal.BONE if _sym == SCHEMATIC else main
	_big.light_colors = {"halo": main, "rays": main, "dense": hot, "core": hot, "spark": main, "title": main}
	_big.rays_dense = Vector3(1.0, 4.0, 1.0) if _sym == SCHEMATIC else Vector3(0.0, 0.0, 1.0)
	_big.rays_wide = Vector3(0.35, -3.0, 0.75) if _sym == SCHEMATIC else Vector3(0.0, 0.0, 1.0)
	_big.light_a = Vector3(0.45, 1.0, 0.18) if _sym == SCHEMATIC else Vector3(0.40, 0.30, 0.0)
	_big.blast_colors = {"spike": Pal.BONE, "spike2": Pal.BONE_SHADE, "outline": Pal.INK, "ring": Pal.BONE,
		"chip": Pal.ASH_LIGHT, "chip2": Pal.INK, "bg0": Pal.BONE, "bg1": Pal.VOID_DEEP, "lines0": Pal.INK,
		"lines1": Pal.BONE, "core": Pal.BONE}
	if _sym == JACKPOT:
		_big.blast_colors.merge({"spike": Pal.ALARM, "spike2": Pal.BLOOD, "ring": Pal.ALARM, "chip": Pal.BLOOD,
			"lines1": Pal.ALARM}, true)
	_big.title_style = "white"
	_big.accents = {"echo": Pal.BONE, "approach": Pal.INK, "ghost": Pal.BONE_SHADE}
	_big.sweep_every = 1.3
	_big.sweep_k = 1.0
	_big.glints = true
	_big.set_texts("", "")
	if _sym != SCHEMATIC:
		return
	for id: Variant in _p["ids"]:  # rysunek mówi, KTÓRY schemat zdobyto
		if _ink_id == &"" and UiAssets.has_file(StringName(INK_ID % str(id))):
			_ink_id = StringName(INK_ID % str(id))


## Chwila pokazu `a` (s od jego startu; wołane co klatkę z ReelBonusDrum.advance).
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
	_land()
	_apply_shake()
	_update_big()
	_update_ink()
	_update_caption()
	_flash.visible = not _painted and not Settings.reduce_motion and _t() >= 0.0 and _t() < FLASH_S
	_paint.visible = _painted
	_paint.queue_redraw()
	_flash.queue_redraw()
	for l: Control in [_dim_l, _under, _fly]:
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
	_light_l.visible = not _painted or _sym == SCHEMATIC
	var c := _pos()
	_caption.set_prize(_p.get("spun", {}), _accent())
	_caption.at = Vector2(c.x, CAPTION_Y)
	_big.light_at = c
	_big.blast_at = c
	_big.light_r = 820.0 if _sym == SCHEMATIC else (760.0 if _sym == JACKPOT else 600.0)
	_big.field = _screen_rect(_big.impact)


func stop() -> void:
	_active = false
	_skip = false
	_p = {}
	_frames.release_all()
	_still_tex.clear()
	if _shaking and _shake_host != null:
		_shake_host.position = _shake_base
		_shaking = false
	for n: CanvasItem in [_dim_l, _light_l, _under, _big_l, _fly, _ink, _flash, _paint, _caption]:
		if n != null:
			n.visible = false
	_big.hide()


func take_skip() -> bool:
	var s := _skip
	_skip = false
	return s and _active


func _input(e: InputEvent) -> void:
	if _active and not Settings.reduce_motion and e is InputEventMouseButton \
			and (e as InputEventMouseButton).pressed and _a < skip_to() - 0.05:
		_skip = true


# --- czas ---

## Czas od lądowania symbolu na środku (s); < 0 – jeszcze leci.
func _t() -> float:
	return _a - FLY_IN_S


## Klatka taśmy (-1 – brak): schemat stoi na `hold`, póki rysuje się tusz i widać podpis.
func _frame_i() -> int:
	if Settings.reduce_motion:
		return roundi(float(_ev.get("still", 0.0)) * FPS)
	var t := _t()
	if t >= 0.0 and _sym != SCHEMATIC:
		t = _tape_t(t)
	if t < 0.0 or t >= _len + (HOLD_TO_S - float(_ev["out"]) if _sym == SCHEMATIC else 0.0):
		return -1
	if _sym == SCHEMATIC and t > float(_ev["hold"]):
		t = float(_ev["hold"]) if t < HOLD_TO_S else t - HOLD_TO_S + float(_ev["out"])
	return floori(t * FPS + 0.001)


func _pos() -> Vector2:
	return (POS_SCHEMATIC if _sym == SCHEMATIC else POS) + Vector2(roundf((_px - SKETCH_PANEL_X) * 0.5), 0)


func _fade() -> float:
	return clampf(minf(_a / RM_FADE_S, (RM_S - _a) / RM_FADE_S), 0.0, 1.0)


# --- dźwięk, wstrząs, światło ---

## Dźwięk nagrody trafia kulminacją pliku w kulminację taśmy; nóż i Szef – dodatkowo huk.
func _sounds() -> void:
	if sfx == null:
		return
	var win := "reel_bonus_win_%s" % _sym
	if Settings.reduce_motion:
		_cue(&"win", 0.0, func(a: float) -> void: sfx.play(win, SND_PEAK_S + a))
		return
	var hit := FLY_IN_S + float(_ev["hit"])
	_cue(&"win", hit - SND_PEAK_S, func(a: float) -> void: sfx.play(win, a))
	if _sym in [SCHEMATIC, JACKPOT]:
		_cue(&"hit", hit - ReelBonusTime.BANNER_HIT_SND_AT * 0.5,
			func(a: float) -> void: sfx.play(ReelBonusTime.BANNER_HIT_SND, ReelBonusTime.BANNER_HIT_SND_AT * 0.5 + a))


func _cue(key: StringName, at: float, f: Callable) -> void:
	if _snd.has(key) or _a < at:
		return
	_snd[key] = true
	if _a - at < SND_LATE_S:
		f.call(_a - at)


## Żeton wpadł do zakładki MASZYNY – jej ikona reaguje.
func _land() -> void:
	if _landed or _sym != SCHEMATIC or Settings.reduce_motion or not panel.has_method("tabs"):
		return
	if _a < _arrive_s() + LAND_HOP_S:
		return
	_landed = true
	var tabs: PanelTabs = panel.call("tabs")
	if tabs != null:
		tabs.announce(&"machines")


func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	if Settings.screen_shake and not Settings.reduce_motion and _plate == &"":
		var list := [[FLY_IN_S, 4.0, 0.12], [FLY_IN_S + float(_ev["hit"])] + (SHAKE[_sym] as Array)]
		if _sym == SCHEMATIC:
			list.append([_arrive_s()] + LAND_SHAKE)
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


## Podpis: od kulminacji (schemat – gdy rysuje się tusz) do chwili po wylocie żetonów albo symbolu.
func _update_caption() -> void:
	if Settings.reduce_motion:
		_caption.update(0.0, 0.0, _fade())
		return
	var from := FLY_IN_S + (CAPTION_T if _sym == SCHEMATIC else float(_ev["hit"]))
	var off := (skip_to() if _sym == SCHEMATIC else pay_s()) + CAPTION_OUT.x
	_caption.update(_a - from, (_a - off) / CAPTION_OUT.y)


## Światło od lądowania, rozbłysk w kulminacji (schemat – z wejściem podpisu), wybuch: nóż schematu i Szef.
func _update_big() -> void:
	if _painted and _sym != SCHEMATIC:
		return
	if Settings.reduce_motion:
		var glow := 1.0 if _sym == SCHEMATIC else 0.5 + 0.5 * clampf(1.0 - _a / 0.4, 0.0, 1.0)
		_big.update(1000.0, 1000.0, 0.0, _fade() * glow)
		return
	var t := _t()
	var out := skip_to() - FLY_IN_S
	var ex := (t - out) / BIG_EXIT_S if t >= out else 0.0
	var hit := CAPTION_T if _sym == SCHEMATIC else float(_ev["hit"])
	_big.update(t - hit, t, ex)
	if _sym in [SCHEMATIC, JACKPOT]:
		_big.update_blast(t - float(_ev["hit"]))


# --- rysowanie ---

## Przyciemnienie pola gry i winieta.
func _draw_dim() -> void:
	if not _active:
		return
	var k := _fade()
	if not Settings.reduce_motion:
		var off := _arrive_s() - TAB_FLY_S if _sym == SCHEMATIC else pay_s()
		k = minf(1.0, _a / DIM_IN_S) * clampf(1.0 - (_a - off) / DIM_OUT_S, 0.0, 1.0)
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
	if _painted:
		return
	var i := _frame_i() if _active else -1
	var tex := _frames.frame_n(_tape(), i) if i >= 0 else null
	if tex == null:
		return
	var sz := tex.get_size() * CELL
	var ci: CanvasItem = _flash if sil else _under
	var col := Pal.BONE if sil else Color(Color.WHITE, _fade() if Settings.reduce_motion else 1.0)
	ci.draw_texture_rect(tex, Rect2((_pos() - sz * 0.5).round(), sz), false, col)


## Klatka malowanej taśmy na całym polu gry; przygaszenie = barwa razem z alfą (premultiplied).
func _draw_paint() -> void:
	if _active and _plate != &"":
		_draw_plate()
		return
	var i := _frame_i() if _active and _painted else -1
	var tex := _frames.frame_n(_tape(), i) if i >= 0 else null
	if tex == null:
		return
	var k := _fade() if Settings.reduce_motion else 1.0
	var at := POS_PAINT + Vector2(roundf((_px - SKETCH_PANEL_X) * 0.5), 0)
	ReelBonusFrames.draw(_paint, _tape(), tex, at, 1.0, false, Color(k, k, k, k))


## Plansza: ilustracja, na niej klatka taśmy i światło; wszystko w jednym, bardzo wolnym zbliżeniu.
func _draw_plate() -> void:
	var rm := Settings.reduce_motion
	var t := float(_ev["still"]) if rm else _t()
	var k := _fade()
	var zoom := 1.0
	if not rm:
		var end := _len + _stay
		k = clampf((_a - PLATE_IN.x) / (PLATE_IN.y - PLATE_IN.x), 0.0, 1.0) \
			* clampf((end - t) / maxf(0.01, end - float(_ev["out"]) - _stay), 0.0, 1.0)
		zoom += PLATE_ZOOM * clampf(t / end, 0.0, 1.0)
	if k <= 0.0:
		return
	var at := POS_PAINT + Vector2(roundf((_px - SKETCH_PANEL_X) * 0.5), 0)
	var c := Color(k, k, k, k)
	ReelBonusFrames.draw(_paint, _plate, _still(_plate), at, zoom, false, c)
	var i := _frame_i()
	ReelBonusFrames.draw(_paint, _tape(), _frames.frame_n(_tape(), i) if i >= 0 else null, at, zoom, false, c)
	var hit := float(_ev["hit"])
	var fill := float(_ev.get("fill", 0.0))
	var g := GLOW_FULL * smoothstep(fill, hit, t) + (GLOW_FLASH * exp((hit - t) * GLOW_FADE) if t >= hit else 0.0)
	ReelBonusFrames.draw(_paint, _glow, _still(_glow), at, zoom, false, c * g)


## Maszyna tuszem na arkuszu: rysuje się od podstawy, przy zwijaniu gaśnie.
func _update_ink() -> void:
	var rm := Settings.reduce_motion
	var t := _t()
	_ink.visible = _ink_id != &"" and _sym == SCHEMATIC and (rm or (t >= INK_T.x and t < HOLD_TO_S + INK_OUT_S))
	if not _ink.visible:
		return
	_ink_mat.set_shader_parameter(&"reveal", 1.0 if rm else BigEventFx.seg(t, INK_T.x, INK_T.y))
	_ink.modulate.a = _fade() if rm else clampf(1.0 - (t - HOLD_TO_S) / INK_OUT_S, 0.0, 1.0)
	_ink.queue_redraw()


func _draw_ink() -> void:
	var tex := UiAssets.texture(_ink_id)
	if tex == null:
		return
	var sz := tex.get_size() * (INK_H / maxf(1.0, tex.get_size().y))
	_ink.draw_texture_rect(tex, Rect2((_pos() + INK_OFF - sz * 0.5).round(), sz), false)


func _screen_rect(n: CanvasItem) -> Rect2:
	var vr := n.get_viewport_rect()
	var inv := n.get_global_transform_with_canvas().affine_inverse()
	return (inv * vr).grow(32.0)


# --- loty symbolu ---

## Cel lotu schematu w układzie warstwy `_fly`: zakładka MACHINES; brak węzła → środek panelu.
func _target() -> Vector2:
	var tabs: PanelTabs = panel.call("tabs") if panel.has_method("tabs") else null
	var b := tabs.button(&"machines") as PanelTabButton if tabs != null else null
	var g := panel.get_global_rect().get_center()
	if b != null:
		g = b.get_global_transform() * b.icon_center()
	return _fly.get_global_transform().affine_inverse() * g


## Symbol z bębna na środek pola (na początku) i – przy schemacie – ze środka do zakładki MACHINES (na końcu).
func _draw_fly() -> void:
	if not _active or Settings.reduce_motion:
		return
	var mid := center_in(_fly)
	if _a < FLY_IN_S:
		var from := _fly.get_global_transform().affine_inverse() * (panel.get_global_transform() * drum_at)
		var k1 := PAINT_FLY_K if _painted else FLY_K.y
		_fly.modulate.a = clampf((FLY_IN_S - _a) / FLY_FADE_S, 0.0, 1.0) if _plate != &"" else 1.0
		_draw_symbol(from, mid, FLY_ARC, func(u: float) -> float: return lerpf(FLY_K.x, k1, u * u), _a / FLY_IN_S)
		return
	var ar := _arrive_s()
	if _sym != SCHEMATIC or _a < ar - TAB_FLY_S:
		return
	var to := _target()
	if _a < ar:
		var u := (_a - ar + TAB_FLY_S) / TAB_FLY_S
		_draw_symbol(mid, to, TAB_ARC, func(_u: float) -> float: return TAB_K, u * u * (1.8 - 0.8 * u))
		return
	_frames.get_sf(ARRIVE_ID)
	ReelBonusFrames.draw(_fly, ARRIVE_ID, _frames.frame(ARRIVE_ID, _a - ar, false, true), to)


## Symbol pola po łuku `a` → `b` ze smugą sylwetek; `scale_at(u)` – skala na drodze.
func _draw_symbol(a: Vector2, b: Vector2, arc: float, scale_at: Callable, u: float) -> void:
	var tex := UiAssets.texture(StringName(ReelBonusDrum.ICON_ID % _sym))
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
