# ReelBonusPrize – „ZDOBYTO SCHEMAT!” na środku pola gry: pokaz schematu wylosowanego na wielkim bębnie bonusu
# (ReelBonusDrum). Do 24.12.2026 ogłaszał też Krew, Dusze, Piasek i jackpot – te nagrody pokazuje teraz sam bęben.
# Kontrakt taśm, zaczepy i oś czasu: art/anim_v3/reels_bonus_src/nagroda/README.md (wpisy `reel_prize_v2_*`).
# Czas podaje ReelBonusDrum.advance (update), klik przyspiesza do wyjścia; na końcu żeton LECI do zakładki MACHINES
# (PanelTabs) i błyska w niej.
# Warstwy w Piwnicy wokół panelu: „pod” (przyciemnienie, winieta, światło, karta Maszyny, napis) i „nad” (błysk na
# cały viewport, lot żetonu). „Ogranicz ruch”: bez wbić, wstrząsu, błysku i lotu – karta i napis stoją, zanik.
# v4 schematu (19.12.2026, autor: „napis jak przy Ostatecznej Próbie – wow, dopingowo; fancy font; światło jak przy
# Ostatecznej Próbie”): wzorzec „duże wydarzenie” (BigEventFx) – tytuł „ZDOBYTO SCHEMAT!” krojem komunikatu v6
# uderza w chwili rozwinięcia zwoju (`big_hit`), nazwa Maszyny jako podpis tym samym krojem, za zwojem światło
# (promienie kość/krew, poświata, rozbłysk przy uderzeniu) zamiast taśmy promieni. Zwój bez zmian.
# v5 (19.12.2026, makieta Ostatecznej Próby): światło mocne i BIAŁE (gęste promienie, jasny środek, iskry), zwój
# po rozwinięciu przechylony jak kadr komiksowy (TILT_*), w środku okienko z grafiką schematu (WIN_*; grafika po id
# schematu z data/assets.json – `schem_art_<id>`, na razie rysunek Maszyny `machine_<id>`), bez nazwy Maszyny.
# v6 (20.12.2026, autor: „wybuch jak przy Ostatecznej Próbie, ale biały; napis cały biały, ramka czarno-biała;
# bardziej na środku; schemat w normalnej osi; napis przy papirusie i lśniący; maszyna rysowana na papirusie jak
# wcześniej, nie wklejony obrazek; w vibe papirusów wyboru Ocalonego”): zwój prosto (TILT_* = 0), z białego wybuchu
# (BigEventFx.blast – klatki uderzeniowe + kolce/pierścień/odpryski, zero czerwieni) wyskakuje ze sprężyną
# (SCROLL_POP*);
# zwój i tytuł to jedna kompozycja na środku pola (COMP_DY), tytuł styl `white` (biały, czarno-biała ramka, przelot
# + błyski-gwiazdki) nachodzi na dolną krawędź pergaminu; okienko usunięte – na pergaminie Maszyna rysowana tuszem
# (`schem_ink_<id>`, duża jak postać na papirusie Ocalonego, mnożona w pergamin, rysuje się od podstawy w górę
# z mokrym brzegiem pióra, cień tuszu pod spodem; shaders/schem_ink_reveal); światło skupione (jasny środek,
# promienie różnej długości `big_event_rays_focus`); kratkowa mgiełka taśmy zwoju odfiltrowana przy rysowaniu
# (shaders/scroll_dedither – taśmy animatora bez zmian).
# v7 (21.12.2026, autor wybrał układ C1 makiet Grenze: „C1, przekątna −8° + perspektywa – tylko bardziej na środku”):
# zwój prosto, mniejszy (SCROLL_K), kompozycja zwój + napis wyśrodkowana w polu nad dymkiem demona i rzędem perków
# (COMP_DY); tytuł krojem Grenze Gotisch Black w dwóch wierszach po przekątnej −8° z rosnącymi literami
# (BigEventDiagTitle – „ZDOBYTO” małe nad linią, „SCHEMAT!” wielkie; początek linii DIAG_LINE_OFF względem środka
# zwoju, napis zachodzi na dolne rogi zwoju). Wejście/wyjście bez zmian (biały wybuch, wyskok, tusz, wyjście);
# brak atlasu Grenze → tytuł jak v6 (BigEventFx, styl `white`).
# v8 (22.12.2026, autor: jeden styl druków): zamiast zwoju wypada odcinek KARTY MASZYNY M-nn (`machine_sheet_prize`,
# ten sam papier i pasek co MachineSheet); tusz Maszyny, wybuch, napis i lot żetonu bez zmian. Brak grafiki → zwój.
class_name ReelBonusPrize
extends Node

const SKETCH_PANEL_X := 1401.0
const DIM_OUT_S := 0.15
const RM_FADE_S := 0.15
const SND_PEAK_S := 0.30  # kulminacja plików reel_bonus_win_* (README audio)
const SND_LATE_S := 0.25
const FLASH_OUT_S := 0.10
const TITLE_KEY := "HUD_REEL_PRIZE_TITLE_SCHEMATIC"
## winieta: schodki od krawędzi pola (bez gradientu) – liczba, szerokość (px), dodatkowe krycie przy krawędzi
const VIG_STEPS := 6
const VIG_W := 56.0
const VIG_A := 0.30
const POP_S := 0.16
const LAND_SHAKE := [3.0, 0.12]
## Oś czasu pokazu (s, czas animacji): karta z wybuchu (`impacts`), rysowanie tuszem `open` → `loop`, uderzenie napisu
## `big_hit`, wyjście w żeton `out`, lot `fly` … `arrive`; przyciemnienie gaśnie od `dim_out_at`.
## shakes: [t, px, s]; holds: [t, s] (hit-stop).
const TL := {"dim": 0.60, "dim_in": 0.15, "impacts": [0.167], "icon": 0.0, "rays_in_at": 0.233, "open": 0.667,
	"loop": 1.467, "big_hit": 1.067, "out": 2.95, "fly": 3.483, "fly_s": 0.5, "arrive": 3.983, "end": 4.383,
	"dim_out_at": 3.483, "holds": [[0.233, 0.08]], "flash": [1.067, 0.22],
	"shakes": [[0.233, 8.0, 0.25], [0.733, 3.0, 0.12], [1.067, 7.0, 0.24], [1.27, 2.0, 0.15]]}
const V2 := "reel_prize_v2_"
## lot żetonu v2: punkt kontrolny krzywej (część drogi w poziomie, uniesienie ponad wyższy z końców)
const V2_CTRL_X := 0.35
const V2_ARC := 220.0
## duże wydarzenie (schemat v5): środek tytułu (px szkicu), jego maks. szerokość, promień światła, wyjście napisów (s)
const BIG_TITLE_W := 640.0
const BIG_LIGHT_R := 820.0
const BIG_EXIT_S := 0.2
## v6: kompozycja zwój + tytuł na środku pola – przesunięcie w dół względem zaczepu taśm (px), tytuł względem
## środka zwoju (nachodzi na dolną krawędź pergaminu)
const COMP_DY := 112.0  # v7: środek zwoju y 430, napis ≥ 40 px nad dwuwierszowym dymkiem demona (było 196 → 514)
const BIG_TITLE_OFF := Vector2(0, 214)
## v7 (C1): skala zwoju, początek linii napisu po przekątnej względem środka zwoju (px; makieta C1: (372, 690) przy
## zwoju w (700, 330) ×0,95)
const SCROLL_K := 0.95
const DIAG_LINE_OFF := Vector2(-328, 360)
## v6: zwój wyskakuje z wybuchu (wybuch = chwila pierwszego uderzenia `impacts[0]`): skala startowa, czas (s)
const SCROLL_POP0 := 0.35
const SCROLL_POP_S := 0.30
## v6: Maszyna tuszem na pergaminie (`schem_ink_<id>`): środek względem środka zwoju, wysokość (px), odsłanianie
## (klatki taśmy rozwinięcia `ink_start` … `ink_end` przy 30 kl./s), cień tuszu (krycie, spłaszczenie), zanik przy
## wyjściu (s)
const INK_ID := "schem_ink_%s"
const INK_OFF := Vector2(0, 14)
const INK_H := 300.0
const INK_SHADOW := Vector2(0.22, 0.16)
const INK_OUT_S := 0.10
## przechył zwoju jak kadr komiksowy (v5, makieta Ostatecznej Próby; autor będzie stroił): kąt (°), ścięcie
## („trochę bokiem”), skrót w poziomie; narasta przy rozwijaniu (s od `open`: od, do), wraca przy wyjściu (s)
const TILT_DEG := 0.0  # v6: prosto (autor 20.12.2026: „schemat jednak w normalnej osi”); było -8
const TILT_SKEW := 0.0  # było -0.10
const TILT_SQUASH := 1.0  # było 0.96
const TILT_IN := Vector2(0.10, 0.55)
const TILT_OUT_S := 0.25
## v8: karta Maszyny zamiast zwoju – grafika, rozmiar, pasek z numerem, zwinięcie w żeton przy wyjściu (s)
const CARD_ID := &"machine_sheet_prize"
const CARD_SIZE := Vector2(540, 400)
const CARD_HEAD := Rect2(32, 40, 478, 16)  # linia pisma paska
const CARD_SHADOW := Vector2(8, 10)
const CARD_OUT_S := 0.30
const INK_SHADER := preload("res://shaders/schem_ink_reveal.gdshader")
const DEDITHER_SHADER := preload("res://shaders/scroll_dedither.gdshader")

var panel: Control
var sfx: ReelSfx

var _frames := ReelBonusFrames.new()
var _under: Control  # przyciemnienie, winieta, promienie, przedmiot (filtr z taśmy przedmiotu)
var _over: Control
var _fly: Control  # nad panelem: lot ikony do celu i błysk w celu
var _dim_l: Control  # przyciemnienie i winieta (pod światłem dużego wydarzenia)
var _light_l: Control  # światło dużego wydarzenia (BigEventFx.light) – między przyciemnieniem a przedmiotem
var _big_l: Control  # napisy dużego wydarzenia (BigEventFx.text) – nad przedmiotem, pod panelem
var _big := BigEventFx.new()
var _big_on := false
var _diag: BigEventDiagTitle  # v7: tytuł C1 po przekątnej (Grenze)
var _diag_on := false
var _card: Node2D  # v8: karta Maszyny pod tuszem (dziecko _under, bez filtra kratki)
var _card_k := 1.0  # skala przy wyjściu (1 → 0)
var _machine := &""
var _ink: Node2D  # Maszyna tuszem na pergaminie (dziecko _under, liniowo, mnożenie)
var _ink_mat: ShaderMaterial
var _ink_id := &""
var _dedither: ShaderMaterial
var _font: Font
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false
var _p: Dictionary = {}  # pokaz z pick()
var _ids: Dictionary = {}  # klucz → id wpisu
var _a := 0.0  # s od startu pokazu (czas rzeczywisty)
var _active := false
var _skip := false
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
	_under = _layer(parent, "PrizeUnder", _draw_under)
	_big_l = _layer(parent, "PrizeBig", func() -> void: pass)
	_fly = _layer(parent, "PrizeFly", _draw_fly)
	_over = _layer(parent, "PrizeOver", _draw_over)
	if host != null:
		for l: Control in [_dim_l, _light_l, _under, _big_l]:
			host.move_child(l, panel.get_index())
		host.move_child(_fly, panel.get_index() + 1)
		host.move_child(_over, _fly.get_index() + 1)
		_shake_host = host
	_big.attach(_light_l, _big_l)
	_diag = BigEventDiagTitle.new()
	_big_l.add_child(_diag)
	_card = Node2D.new()
	_card.name = "MachineCard"
	_card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_card.visible = false
	_card.draw.connect(_draw_card)
	_under.add_child(_card)
	_ink = Node2D.new()
	_ink.name = "SchematicInk"
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ink.visible = false
	_ink_mat = ShaderMaterial.new()
	_ink_mat.shader = INK_SHADER
	_ink.material = _ink_mat
	_ink.draw.connect(_draw_ink)
	_under.add_child(_ink)
	_dedither = ShaderMaterial.new()
	_dedither.shader = DEDITHER_SHADER
	_font = _over.get_theme_font(&"font", &"LabelLabel")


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

## Pokaz dla payloadu `reels_bonus_spun`: {sym, ids}; {} – nagrodą nie jest schemat.
static func pick(p: Dictionary) -> Dictionary:
	var ids: Array = p.get("ids", [])
	if str(p.get("res", "")) != "schematic" or ids.is_empty():
		return {}
	return {"sym": str(p.get("sym", "")), "ids": ids.duplicate()}


## Czy jest co pokazać (po prepare).
func prepared() -> bool:
	return not _p.is_empty()


## Długość pokazu (s rzeczywiste: oś + hit-stopy).
static func length_s() -> float:
	return float(TL["end"]) if Settings.reduce_motion else _real(float(TL["end"]))


## Czas animacji → czas rzeczywisty (hit-stopy przed `t` wydłużają oś).
static func _real(t: float) -> float:
	var r := t
	if Settings.reduce_motion:
		return r
	for h: Array in TL["holds"]:
		if t > float(h[0]):
			r += float(h[1])
	return r


# --- przebieg ---

## Wynik rzutu znany – wczytanie taśm w tle.
func prepare(pr: Dictionary) -> void:
	stop()
	if pr.is_empty():
		return
	_p = pr.duplicate()
	_build_ids()
	_big_on = BigEventFx.available() and UiAssets.has_file(StringName(BigEventFx.ID_GLYPHS % "white"))
	_ink_id = &""
	if _big_on:
		# v5/v6: bez nazwy Maszyny – rysunek na zwoju mówi, co zdobyto (autor 19.12.2026)
		_big.max_w.x = BIG_TITLE_W
		_big.rot = TILT_DEG
		_big.title_style = "white"
		_big.accents = {"echo": Pal.BONE, "approach": Pal.INK, "ghost": Pal.BONE_SHADE}
		_big.sweep_every = 1.3
		_big.sweep_k = 1.0
		_big.glints = true
		_big.dense_id = BigEventFx.ID_FOCUS
		_big.rays_dense = Vector3(1.0, 4.0, 1.0)
		_big.rays_wide = Vector3(0.35, -3.0, 0.75)
		_big.light_a = Vector3(0.45, 1.0, 0.18)
		_big.core_k = 0.52
		_big.halo_k = 0.85
		var title := tr(TITLE_KEY)
		_diag_on = _diag != null and BigEventDiagTitle.available() and _diag.set_text(title)
		_big.set_texts("" if _diag_on else title, "")
		for id: Variant in pr["ids"]:
			if _ink_id == &"" and UiAssets.has_file(StringName(INK_ID % str(id))):
				_ink_id = StringName(INK_ID % str(id))
				_machine = StringName(str(id))
	_frames.request(_ids.values())


func _hit_s(key: String) -> float:
	if not _ids.has(key):
		return 0.0
	var e := UiAssets.entry(_id(key))
	return float(e.get("hit_frame", 0)) / maxf(1.0, float(e.get("fps", 30)))


## Przedmiot, lot i przybycie z `reel_prize_v2_*`; nakładka tuszu pierwszej odblokowanej Maszyny
## (`ink_<maszyna>_*`, ta sama klatka co pergamin) – na wypadek braku rysunku `schem_ink_<id>`.
func _build_ids() -> void:
	_ids.clear()
	var want := {"static": V2 + "static_schematic", "fly": V2 + "fly_schematic", "arrive": V2 + "arrive_schematic"}
	for s in ["in", "loop", "out", "open"]:
		want["icon_" + s if s != "open" else s] = V2 + "icon_schematic_%s" % s
	for id: Variant in _p["ids"]:
		if UiAssets.has(StringName(V2 + "ink_%s_loop" % str(id))):
			for s in ["open", "loop", "out"]:
				want["ink_" + s] = V2 + "ink_%s_%s" % [str(id), s]
			break
	for key: String in want:
		var id := StringName(str(want[key]))
		if UiAssets.has(id):
			_ids[key] = id


## Chwila pokazu `a` (s rzeczywiste od jego startu; wołane co klatkę z ReelBonusDrum.advance).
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
	_update_big(_t())
	_dim_l.queue_redraw()
	_under.queue_redraw()
	_fly.queue_redraw()
	_over.queue_redraw()


func _begin() -> void:
	_active = true
	_skip = false
	_snd.clear()
	_px = panel.position.x
	for id: Variant in _ids.values():
		_frames.get_sf(StringName(str(id)))
	_under.texture_filter = _filt("icon_loop")
	_fly.texture_filter = _filt("fly")
	_under.visible = true
	_fly.visible = true
	_over.visible = true
	_dim_l.visible = true
	_light_l.visible = _big_on
	_big_l.visible = _big_on
	_under.material = _dedither if _big_on else null
	if _big_on:
		_big.light_at = _pos("icon_loop")
		_big.light_r = BIG_LIGHT_R
		_big.title_at = _pos("icon_loop") + BIG_TITLE_OFF
		_diag.title_at = _pos("icon_loop") + DIAG_LINE_OFF + _diag.anchor_offset
		if _diag_on:
			_big.title_at = _diag.title_at
		_big.blast_at = _pos("icon_loop")
		_big.field = _screen_rect(_big.impact)


func stop() -> void:
	_active = false
	_skip = false
	_p = {}
	_frames.release_all()
	if _shaking and _shake_host != null:
		_shake_host.position = _shake_base
		_shaking = false
	for n: CanvasItem in [_under, _fly, _over, _dim_l, _light_l, _big_l, _ink, _card]:
		if n != null:
			n.visible = false
	_big.hide()
	_big_on = false
	if _diag != null:
		_diag.visible = false
	_diag_on = false


## Klik w trakcie pokazu – przeskok do wyjścia (ReelBonusDrum przesuwa czas o skip_to()).
func take_skip() -> bool:
	var s := _skip
	_skip = false
	return s and _active


## Czas rzeczywisty wyjścia (od startu pokazu).
func skip_to() -> float:
	return _real(float(TL["out"]))


func _input(e: InputEvent) -> void:
	if _active and e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and _a < skip_to() - 0.05:
		_skip = true


# --- czas ---

## Czas animacji w chwili rzeczywistej `_a` (hit-stop zatrzymuje klatki).
func _t() -> float:
	var t := _a
	if Settings.reduce_motion:
		return t
	for h: Array in TL["holds"]:
		var h0 := float(h[0])
		if _a > h0:
			t -= minf(_a - h0, float(h[1]))
	return t


func _id(key: String) -> StringName:
	return _ids.get(key, &"") as StringName


func _filt(key: String) -> CanvasItem.TextureFilter:
	var f := UiAssets.texture_filter(_id(key)) if _ids.has(key) else CanvasItem.TEXTURE_FILTER_NEAREST
	return CanvasItem.TEXTURE_FILTER_NEAREST if f == CanvasItem.TEXTURE_FILTER_PARENT_NODE else f


func _pos(key: String) -> Vector2:
	var pos: Variant = (UiAssets.entry(_id(key)).get("place", {}) as Dictionary).get("pos", [0, 0])
	var a: Array = pos if pos is Array else [0, 0]
	return _field(Vector2(float(a[0]), float(a[1]) + (COMP_DY if _big_on else 0.0)))


func _field(v: Vector2) -> Vector2:
	return Vector2(v.x + (_px - SKETCH_PANEL_X) * 0.5, v.y)


func _fade() -> float:
	var end := float(TL["end"])
	return clampf(minf(_a / RM_FADE_S, (end - _a) / RM_FADE_S), 0.0, 1.0)


# --- dźwięk, wstrząs ---

func _sounds() -> void:
	if sfx == null:
		return
	var win := "reel_bonus_win_%s" % str(_p["sym"])
	if Settings.reduce_motion:
		_cue(&"win", 0.0, func(a: float) -> void: sfx.play(win, SND_PEAK_S + a))
		return
	var imp := float((TL["impacts"] as Array)[0])
	var lead := SND_PEAK_S - (float(TL["icon"]) - imp)
	_cue(&"win", _real(imp), func(a: float) -> void: sfx.play(win, maxf(0.0, lead) + a))


func _cue(key: StringName, at: float, f: Callable) -> void:
	if _snd.has(key) or _a < at:
		return
	_snd[key] = true
	if _a - at < SND_LATE_S:
		f.call(_a - at)


func _shakes() -> Array:
	var out: Array = (TL["shakes"] as Array).duplicate()
	if _ids.has("arrive"):
		out.append([float(TL["arrive"]) + _hit_s("arrive"), LAND_SHAKE[0], LAND_SHAKE[1]])
	return out


func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	if Settings.screen_shake and not Settings.reduce_motion:
		var f := int(_a * 30.0)
		for s: Array in _shakes():
			var t0 := _real(float(s[0]))
			var d := _a - t0
			if d < 0.0 or d >= float(s[2]):
				continue
			var ang := ReelBigShotParts.hash01(f, int(t0 * 100.0)) * TAU
			off += Vector2(cos(ang), sin(ang)) * float(s[1]) * (1.0 - d / float(s[2]))
	off = off.round()
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = _shake_host.position
	if _shaking:
		_shake_host.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false


# --- napis i światło ---

## Duże wydarzenie (schemat v4): tytuł uderza w `big_hit`, światło od `rays_in_at`, wyjście od `out`.
func _update_big(t: float) -> void:
	if not _big_on:
		return
	if Settings.reduce_motion:
		_big.update(1000.0, 1000.0, 0.0, _fade())
		if _diag_on:
			_diag.update(1000.0, 0.0, _fade())
		return
	var out := float(TL["out"])
	var ex := (t - out) / BIG_EXIT_S if t >= out else 0.0
	_big.update(t - float(TL["big_hit"]), t - _rays_t0(), ex)
	if _diag_on:
		_diag.update(t - float(TL["big_hit"]), ex)
	_big.update_blast(t - _blast_t())


## v6: chwila białego wybuchu (pierwsze uderzenie osi) – z niego wyskakuje zwój.
func _blast_t() -> float:
	return float((TL["impacts"] as Array)[0])


# --- rysowanie ---

func _dim() -> float:
	var dim := float(TL["dim"])
	if Settings.reduce_motion:
		return dim * _fade()
	var off_r := _real(float(TL.get("dim_out_at", TL["end"])))
	return dim * minf(1.0, _a / float(TL["dim_in"])) * clampf(1.0 - (_a - off_r) / DIM_OUT_S, 0.0, 1.0)


func _blit(ci: CanvasItem, key: String, tex: Texture2D, al := 1.0) -> void:
	if tex == null or al <= 0.0:
		return
	ReelBonusFrames.draw(ci, _id(key), tex, _pos(key), 1.0, false, Color(Color.WHITE, al))


## v2: przedmiot – wejście z głębi → [schemat: rozwinięcie + tusz Maszyny tą samą klatką] → pętla → wyjście w żeton.
## v6 (duże wydarzenie): zwój wyskakuje z białego wybuchu (skala SCROLL_POP0 → 1 ze sprężyną), Maszyna tuszem – _ink.
func _draw_item_v2(t: float) -> void:
	var xf := _pop_xf(t) * _tilt_xf(_tilt_k(t)) * _scroll_xf()
	_under.draw_set_transform_matrix(xf)
	_draw_item_v2_frames(t)
	_under.draw_set_transform_matrix(Transform2D.IDENTITY)
	_update_card(t, xf)
	_update_ink(t, xf)


func _draw_item_v2_frames(t: float) -> void:
	var t0 := float(TL["icon"])
	if t < t0:
		return
	# v6: do końca klatek uderzeniowych wybuchu zwoju nie widać – wyskakuje z wybuchu
	if _big_on and t < _blast_t() + 2.0 * BigEventFx.BLAST_FRAME_S:
		return
	var tape_ink := _ids.has("ink_loop") and _ink_id == &""  # taśmy tuszu animatora – gdy brak rysunku schem_ink
	var out := float(TL["out"])
	if _card_on() and t < out + CARD_OUT_S:  # v8: do zwinięcia karty taśm zwoju nie widać
		return
	if t >= out:
		var i := _frames.index_at(_id("icon_out"), t - out, false, true)
		if i >= 0:
			_blit(_under, "icon_out", _frames.frame_n(_id("icon_out"), i))
			if tape_ink and _ids.has("ink_out"):
				_blit(_under, "ink_out", _frames.frame_n(_id("ink_out"), i))
		return
	var len_in := _frames.length(_id("icon_in"))
	var open0 := float(TL.get("open", t0 + len_in))
	var loop0 := float(TL.get("loop", t0 + len_in))
	if t < t0 + len_in or (t < open0 and not _ids.has("open")):
		_blit(_under, "icon_in", _frames.frame(_id("icon_in"), t - t0))
	elif _ids.has("open") and t < loop0:
		var i := _frames.index_at(_id("open"), t - open0)
		_blit(_under, "open", _frames.frame_n(_id("open"), i))
		if tape_ink and _ids.has("ink_open"):
			_blit(_under, "ink_open", _frames.frame_n(_id("ink_open"), i))
	else:
		_blit(_under, "icon_loop", _frames.frame(_id("icon_loop"), t - loop0, true))
		if tape_ink:
			_blit(_under, "ink_loop", _frames.frame_n(_id("ink_loop"), 0))


## v8: karta Maszyny – od wybuchu do wyjścia; na wyjściu zwija się do środka i oddaje miejsce taśmie żetonu.
func _card_on() -> bool:
	return _big_on and _ink_id != &"" and UiAssets.has_file(CARD_ID)


func _update_card(t: float, xf: Transform2D) -> void:
	if _card == null:
		return
	var rm := Settings.reduce_motion
	var out := float(TL["out"])
	var from := _blast_t() + 2.0 * BigEventFx.BLAST_FRAME_S
	_card.visible = _card_on() and (rm or (t >= from and t < out + CARD_OUT_S))
	if not _card.visible:
		return
	var u := 0.0 if rm else clampf((t - out) / CARD_OUT_S, 0.0, 1.0)
	_card_k = 1.0 - u * u * 0.8
	_card.modulate.a = _fade() if rm else 1.0 - u * u * u
	_card.transform = xf
	_card.queue_redraw()


func _draw_card() -> void:
	var tex := UiAssets.texture(CARD_ID, Vector2i(CARD_SIZE))
	_card.draw_set_transform(_pos("icon_loop"), 0.0, Vector2.ONE * _card_k)
	var at := -CARD_SIZE * 0.5
	_card.draw_texture_rect(tex, Rect2(at + CARD_SHADOW, CARD_SIZE), false, Color(Pal.VOID_DEEP, 0.6))
	_card.draw_texture_rect(tex, Rect2(at, CARD_SIZE), false)
	var f := _font
	var no := tr("UI_MSHEET_NO_FMT").format({"n": "%02d" % MachinesScreen.number_of(_machine)}).to_upper()
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT], [no, HORIZONTAL_ALIGNMENT_RIGHT]]:
		_card.draw_string(f, at + CARD_HEAD.position, h[0], h[1], CARD_HEAD.size.x, 16, Pal.BONE)


## v6: wyskok zwoju z wybuchu – skala wokół środka SCROLL_POP0 → 1 ze sprężyną, od końca klatek uderzeniowych.
func _pop_xf(t: float) -> Transform2D:
	if not _big_on or Settings.reduce_motion:
		return Transform2D.IDENTITY
	var b := t - _blast_t() - 2.0 * BigEventFx.BLAST_FRAME_S
	if b < 0.0 or b >= SCROLL_POP_S:
		return Transform2D.IDENTITY
	var u := BigEventFx.seg(b, 0.0, SCROLL_POP_S)
	var k := SCROLL_POP0 + (1.0 - SCROLL_POP0) * BigEventFx.back_out(u, 1.8)
	var sp := BigEventFx.spring(b, 4.0, 9.0) * (1.0 - u)
	var c := _pos("icon_loop")
	return Transform2D(0.0, c) * Transform2D(0.0, Vector2(k * (1.0 + 0.10 * sp), k * (1.0 - 0.12 * sp)), 0.0,
		Vector2.ZERO) * Transform2D(0.0, -c)


## v7: zwój mniejszy (SCROLL_K) wokół środka – tylko przy dużym wydarzeniu.
func _scroll_xf() -> Transform2D:
	if not _big_on or SCROLL_K == 1.0:
		return Transform2D.IDENTITY
	var c := _pos("icon_loop")
	return Transform2D(0.0, c) * Transform2D(0.0, Vector2.ONE * SCROLL_K, 0.0, Vector2.ZERO) * Transform2D(0.0, -c)


## Przechył zwoju 0…1: narasta przy rozwijaniu, wraca przy wyjściu („Ogranicz ruch” – od razu pełny).
## v6: TILT_DEG/TILT_SKEW = 0 – zwój prosto (mechanizm zostaje do strojenia).
func _tilt_k(t: float) -> float:
	if not _big_on or (TILT_DEG == 0.0 and TILT_SKEW == 0.0 and TILT_SQUASH == 1.0):
		return 0.0
	if Settings.reduce_motion:
		return 1.0
	var o := float(TL.get("open", 0.0))
	var u := clampf((t - o - TILT_IN.x) / (TILT_IN.y - TILT_IN.x), 0.0, 1.0)
	var back := clampf((t - float(TL["out"])) / TILT_OUT_S, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u) * (1.0 - back)


## Przekształcenie zwoju wokół jego środka: obrót, ścięcie i skrót w poziomie (kadr komiksowy „trochę bokiem”).
func _tilt_xf(k: float) -> Transform2D:
	if k <= 0.0:
		return Transform2D.IDENTITY
	var c := _pos("icon_loop")
	var m := Transform2D(deg_to_rad(TILT_DEG * k), Vector2(lerpf(1.0, TILT_SQUASH, k), 1.0), TILT_SKEW * k, Vector2.ZERO)
	return Transform2D(0.0, c) * m * Transform2D(0.0, -c)


## v6: Maszyna tuszem – odsłania się od klatki `ink_start` do `ink_end` taśmy rozwinięcia (rysowanie od podstawy),
## w pętli cała, przy wyjściu gaśnie w INK_OUT_S (zwój zwija się w żeton).
func _update_ink(t: float, xf: Transform2D) -> void:
	if _ink == null:
		return
	var on := _big_on and _ink_id != &""
	var ev: Dictionary = UiAssets.entry(_id("open")).get("events", {})
	var o := float(TL.get("open", 0.0))
	var t0 := o + float(ev.get("ink_start", 10)) / 30.0
	var t1 := o + float(ev.get("ink_end", 21)) / 30.0
	var out := float(TL["out"])
	var rm := Settings.reduce_motion
	_ink.visible = on and (rm or (t >= t0 and t < out + INK_OUT_S))
	if not _ink.visible:
		return
	_ink.transform = xf
	_ink_mat.set_shader_parameter(&"reveal", 1.0 if rm else BigEventFx.seg(t, t0, t1))
	_ink.modulate.a = _fade() if rm else clampf(1.0 - (t - out) / INK_OUT_S, 0.0, 1.0)
	_ink.queue_redraw()


func _draw_ink() -> void:
	var tex := UiAssets.texture(_ink_id)
	if tex == null:
		return
	var ts := tex.get_size()
	var sz := ts * (INK_H / maxf(1.0, ts.y))
	var c := _pos("icon_loop") + INK_OFF
	# cień tuszu pod podstawą (rozmyta plama mnożona – jak postać stojąca na papirusie Ocalonego)
	var g := UiAssets.texture(BigEventFx.ID_GLOW) if UiAssets.has_file(BigEventFx.ID_GLOW) else null
	if g != null:
		var sh := Vector2(sz.x * 0.62, sz.x * INK_SHADOW.y)
		_ink.draw_texture_rect(g, Rect2(c + Vector2(0, sz.y * 0.47) - sh, sh * 2.0), false,
			Color(Pal.INK, INK_SHADOW.x))
	_ink.draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false)


func _rays_t0() -> float:
	return float(TL.get("rays_in_at", TL["icon"]))


## Przyciemnienie pola gry i winieta (osobna warstwa – pod światłem dużego wydarzenia).
func _draw_dim() -> void:
	if not _active:
		return
	var d := _dim()
	if d > 0.0:
		_dim_l.draw_rect(Rect2(-_dim_l.size.x, -_dim_l.size.y, _px + _dim_l.size.x, _dim_l.size.y * 3.0),
			Color(Pal.VOID_DEEP, d))
		_draw_vignette(d / float(TL["dim"]))


func _draw_under() -> void:
	if not _active:
		return
	if Settings.reduce_motion:
		_draw_static()
		return
	_draw_item_v2(_t())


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


func _draw_static() -> void:
	var al := _fade()
	var xf := _tilt_xf(_tilt_k(0.0)) * _scroll_xf()
	_under.draw_set_transform_matrix(xf)
	if _card_on():
		pass  # v8: karta Maszyny (_update_card) zamiast zwoju
	elif _ids.has("static"):
		_blit(_under, "static", UiAssets.texture(_id("static")), al)
	else:
		_blit(_under, "icon_loop", _frames.frame_n(_id("icon_loop"), 0), al)
	if _ids.has("ink_loop") and _ink_id == &"":
		_blit(_under, "ink_loop", _frames.frame_n(_id("ink_loop"), 0), al)
	_under.draw_set_transform_matrix(Transform2D.IDENTITY)
	_update_card(0.0, xf)
	_update_ink(0.0, xf)


func _draw_over() -> void:
	if not _active or Settings.reduce_motion:
		return
	var t := _t()
	var fl: Array = TL["flash"]
	var fa := t - float(fl[0])
	if fa >= 0.0 and _a - _real(float(fl[0])) < FLASH_OUT_S:
		_over.draw_rect(_screen_rect(), Color(Pal.BONE, float(fl[1]) * (1.0 - (_a - _real(float(fl[0])))
			/ FLASH_OUT_S)))


func _screen_rect(ci: CanvasItem = null) -> Rect2:
	var n := ci if ci != null else _over
	var vr := n.get_viewport_rect()
	var inv := n.get_global_transform_with_canvas().affine_inverse()
	return (inv * vr).grow(32.0)


# --- lot ikony do celu w panelu ---

## Cel lotu w układzie warstwy `_fly`: zakładka MACHINES; brak węzła → środek panelu.
func _target() -> Vector2:
	var tabs: PanelTabs = panel.call("tabs") if panel.has_method("tabs") else null
	var b: Control = tabs.button(&"machines") if tabs != null else null
	var g := b.get_global_rect().get_center() if b != null else panel.get_global_rect().get_center()
	return _fly.get_global_transform().affine_inverse() * g


## Prostokąt celu (obwódka przy lądowaniu) – tylko zakładka MACHINES; inaczej pusty.
func _target_rect() -> Rect2:
	if not panel.has_method("tabs"):
		return Rect2()
	var tabs: PanelTabs = panel.call("tabs")
	var b: Control = tabs.button(&"machines") if tabs != null else null
	if b == null:
		return Rect2()
	var inv := _fly.get_global_transform().affine_inverse()
	var r := b.get_global_rect()
	return Rect2(inv * r.position, r.size)


## Żeton (taśma `fly`, pętla) po krzywej z miejsca karty do celu w panelu, potem `arrive` w celu + obwódka zakładki.
func _draw_fly() -> void:
	if not _active or Settings.reduce_motion or not _ids.has("fly"):
		return
	var t := _t()
	var f0 := float(TL["fly"])
	var ar := float(TL["arrive"])
	if t < f0:
		return
	var to := _target()
	if t < ar:
		var u := (t - f0) / float(TL["fly_s"])
		u = u * u * (3.0 - 2.0 * u) * 0.4 + u * u * 0.6
		var from := _fly.get_global_transform().affine_inverse() * (_under.get_global_transform() * _pos("icon_loop"))
		var ctrl := Vector2(from.x + (to.x - from.x) * V2_CTRL_X, minf(from.y, to.y) - V2_ARC)
		var pos := from * (1.0 - u) * (1.0 - u) + ctrl * 2.0 * (1.0 - u) * u + to * u * u
		ReelBonusFrames.draw(_fly, _id("fly"), _frames.frame(_id("fly"), t - f0, true), pos)
		return
	var tex := _frames.frame(_id("arrive"), t - ar, false, true)
	if tex != null:
		ReelBonusFrames.draw(_fly, _id("arrive"), tex, to)
	var p := (t - ar) / POP_S
	var tr_rect := _target_rect()
	if p < 1.0 and tr_rect.size != Vector2.ZERO:
		_fly.draw_rect(tr_rect.grow(4.0 + 6.0 * p), Color(Pal.BONE, 1.0 - p), false, 4.0)
