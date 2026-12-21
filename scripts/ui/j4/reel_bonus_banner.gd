# ReelBonusBanner – komunikat wejścia w bonus na środku pola gry: „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN: „FINAL
# TRIAL / PULL THE LEVER”; język wg TranslationServer). v6 „Karta Wyroku” (wybór autora 18.12.2026, wariant A).
# Kontrakt: art/anim_v3/reels_bonus_src/komunikat/README.md, sekcja v6 (punkt C, części, warstwy, krzywe, oś czasu;
# wzorzec ruchu warianty_v6/wariant_a.py). Bez taśm – CZĘŚCI `reel_banner_v6_*` (PNG linear) poruszane kodem co
# klatkę z `t` (s od startu): przesunięcie, skala X/Y, obrót, modulate (tint białych masek), blend add, shadery
# `reel_banner_flash` (błysk sprite'a) i `reel_banner_sweep` (przelot światła po licu napisu); linie pędu i fale
# uderzeń rysowane wielokątami/łukami; cząstki z zapisu analitycznego (deterministyczne, hash – bez RNG).
# Przebieg: karta w łańcuchach spada rewersem, wirując ze smugą → wbija się (pęknięcia, kurz, wstrząs, hit-stop) →
# drży, zza krawędzi przecieka czerwień → łańcuchy pękają (ogniwa lecą) → obrót awersem (czaszka na klepsydrze,
# płonące oczy) → promienie krwi → „PRÓBA” spada z echem konturu, „OSTATECZNA” wjeżdża ze smugą → tabliczka
# „CIĄGNIJ WAJCHĘ” z biegnącymi strzałkami → pętla (promienie, kołysanie karty, oczy, żar, popiół, dym, krople,
# przelot światła) → wyjście: wszystko zapada się w punkt.
# Lokalnie: bez przyciemniania całego ekranu – miękka plama `void-deep` pod kompozycją. Barwy tylko z `Pal`
# (gładkie przejścia/poświaty – decyzja autora dla tego komunikatu). Części (ok. 1,6 MB) wczytywane leniwie
# w start(), zwalniane w hide_now(); brak części → prosty zastępnik (plama + napis fontem).
# Ogranicz ruch: kadr, światło i napis w spoczynku (v7; bez kadru – obraz `static_<lang>`) z przenikaniem RM_BANNER_S,
# wajcha od razu, bez wstrząsu i błysków.
# Wejście z wybuchu (start_blast; autor 19.12.2026: „wybuch co jest na wielkim strzale ma pokazać ostateczną próbę,
# a nie że ona wchodzi z boku”): bez spadania karty i łańcuchów – oś startuje tuż przed odsłonięciem (T_BREAK), przez
# BLAST_HIDE_S kartę zasłaniają klatki uderzeniowe wybuchu 2 (ReelBigShot), potem karta awersem wyskakuje z wybuchu
# na swoim miejscu (skala BLAST_POP0 → 1 ze sprężyną) wśród kolców, przerywanego pierścienia i odprysków (rysowane
# kodem, barwy z `Pal`); pęknięcia ściany rosną od wybuchu. Dalej oś v6 bez zmian (napis, tabliczka, pętla).
class_name ReelBonusBanner
extends Control

const PRE := "reel_banner_v6_"
const FLASH_SHADER := preload("res://shaders/reel_banner_flash.gdshader")
const SWEEP_SHADER := preload("res://shaders/reel_banner_sweep.gdshader")
const SIL_SHADER := preload("res://shaders/reel_silhouette.gdshader")
const DESIGN_FIELD_W := 1401.0  # pole gry przy panelu 519 px (projekt: C = (700, 470))
const CENTER_Y := 470.0
## oś czasu (s od startu, README v6); po T_LAND czas animacji stoi HIT_STOP_S (hit-stop wbicia karty)
const T_FALL := 0.12
const T_LAND := 0.50
const T_BREAK := 0.84
const T_TITLE := 1.10
const T_LOOP := 1.30
const HIT_STOP_S := 0.05
const SWEEP_AT := 1.42  # przelot światła po napisie: od SWEEP_AT co SWEEP_EVERY s, trwa SWEEP_S
const SWEEP_EVERY := 2.0
const SWEEP_S := 0.30
## punkty względem C (README v6): spoczynek karty, start lotu i punkt kontrolny krzywej, napisy, tabliczka
const CARD_OFF := Vector2(7, -95)  # środek wnętrza kadru względem C (v7, makieta; karta v6 była na (0, −174))
const FALL_FROM := Vector2(560, -690)
const FALL_CTRL := Vector2(380, -410)
const SMALL_OFF := Vector2(0, 102)  # v7: napis nachodzi na dół kadru (makieta autora 19.12.2026)
const BIG_OFF := Vector2(0, 217)
const CRACK_OFF := Vector2(0, -60)
const TITLE_ROT := -5.0
const CHAIN_END := Vector2(175, 215)  # końce łańcuchów w układzie karty (± narożniki)
const CHAIN_ROT := 50.9
const LINK_STEP := 28.0 * 0.78
const DRIPS := [Vector3(-150, 0.0, 1.9), Vector3(35, 0.55, 1.6), Vector3(170, 1.1, 2.1)]  # dx, faza, okres
const SPARE_EYES := [Vector2(-25.6, 18.2), Vector2(25.6, 18.2)]
## wejście z wybuchu: karta ukryta przez 2 klatki uderzeniowe, wyskok ze skali BLAST_POP0 w BLAST_POP_S, kolce
## (BLAST_SPIKES, długie/krótkie), pierścień i odpryski przez BLAST_S od T_BREAK
const BLAST_HIDE_S := 2.0 / 30.0
const BLAST_FROM := T_BREAK - BLAST_HIDE_S + HIT_STOP_S  # _t startu (oś z hit-stopem: _tt = T_BREAK − BLAST_HIDE_S)
const BLAST_POP0 := 0.25
const BLAST_POP_S := 0.18
const BLAST_S := 0.50
const BLAST_SPIKES := 16
const BLAST_LEN := Vector2(720, 430)
const BLAST_HW := Vector2(34, 22)
const BLAST_RING := Vector3(180, 740, 0.42)  # promień od, do, spłaszczenie
const BLAST_CHIPS := 36
## v7 „kadr komiksowy” (makieta autora 19.12.2026, układ 1:1): zamiast pionowej karty XIII poziomy kadr – rama
## PANEL_FRAME_ID (stal z makiety, alfa) rozpięta na czworokącie PANEL_QUAD (przechył i perspektywa z makiety), w jej
## prostokąt `inner` (manifest) wpada ilustracja PANEL_ID (dowolny rozmiar, proporcje ok. 1,69:1); bez tabliczki
## „CIĄGNIJ WAJCHĘ”. Brak ilustracji → dawna karta v6. Światło zza kadru (LIGHT_*): gęste promienie, jasny środek,
## wyładowania przy ramie, dym pod napisem.
const PANEL_ID := &"reels_bonus_panel_trial"
const PANEL_FRAME_ID := &"reels_bonus_panel_frame"
## narożniki płótna ramy (LG, PG, PD, LD) w px ekranu względem C – zmierzone w makiecie (homografia ×1,4286)
const PANEL_QUAD: Array[Vector2] = [Vector2(-294.0, -256.5), Vector2(347.4, -336.4), Vector2(314.2, 71.7),
	Vector2(-337.1, 141.8)]
const PANEL_ROT := 0.0  # przechył i perspektywa są w PANEL_QUAD
const PANEL_SKEW := 0.0
const PANEL_GRID := 8  # siatka odwzorowania tekstury na czworokąt (dwuliniowo)
const LIGHT_RAYS := 72
const LIGHT_LEN := Vector2(110, 400)  # długość promienia ponad krawędź kadru (zasięg ≈ 1,3–1,5 kadru)
const LIGHT_DOWN := 0.45  # promienie w dół krótsze – dół ekranu (dymek demona, pasek kart) zostaje ciemny
const LIGHT_BOLTS := 3
## przyciemnienie pola gry pod kartą (autor 19.12.2026: „przygaszony ekran z tyłu, czarne opacity jak przy schemacie”)
## – te same wartości co nagroda bonusu (ReelBonusPrize: `dim` 0,60 `void-deep` na polu gry na lewo od automatu
## + winieta schodkowa VIG_STEPS × VIG_W, alfa VIG_A); wchodzi ze startem komunikatu (wybuch 2), schodzi z jego wyjściem
const FIELD_DIM := 0.60
## zastępnik (brak części): rozmiary fontu
const FB_BIG := 128
const FB_SMALL := 48

var frames: ReelBonusFrames  # zgodność API (v6 nie używa taśm)
## px (lokalnie) prawej krawędzi pola gry – ustawia ReelBonus co klatkę
var field_right := DESIGN_FIELD_W
var lang := "en"

var _t := -1.0  # s od startu (−1 – ukryty)
var _out_t := -1.0  # s od startu wyjścia (−1 – brak)
var _impact_snd := false
var _blast := false  # wejście z wybuchu (start_blast)
var _crack := 0  # wariant pęknięć (0…2), zmienia się z każdym wejściem
var _root: Control
var _dim_layer: Control
var _panel_tex: Texture2D  # ilustracja kadru (null – karta v6)
var _panel_ds := 1.0
var _frame_tex: Texture2D
var _frame_inner := Rect2(0, 0, 1, 1)  # prostokąt wnętrza w UV płótna ramy
var _layers: Array[CanvasItem] = []
var _card: Node2D
var _title: Node2D
var _card_mat: ShaderMaterial
var _title_mat: ShaderMaterial
var _sweep_mat: ShaderMaterial
var _tex: Dictionary = {}  # klucz części → Texture2D (null – brak)
var _font: Font
var _parts: Array[Dictionary] = []
var _links: Array[Dictionary] = []
var _rs := 11
## układ planszy (TrialTitle): kadr (czworokąt płótna ramy względem C, środek wnętrza), zaczepy napisów, kąt napisów,
## słowa z atlasu Grenze (null – części v6 Inter)
var _layout := "inter"
var _quad: Array[Vector2] = PANEL_QUAD.duplicate()
var _card_off := CARD_OFF
var _frame_k := 1.0
var _big_off := BIG_OFF
var _small_off := SMALL_OFF
var _trot := TITLE_ROT
var _big_w: TrialTitle.Word
var _small_w: TrialTitle.Word
var _fx_layout := "inter"
var _echo_l: CanvasItem
var _sil: ShaderMaterial

## Przełącznik układu planszy Próby (TrialTitle.IDS): domyślnie „inter” – plansza dzisiejsza; sondy ustawiają
## `--trial-layout=<id>` przed startem komunikatu.
static var layout_id := "inter"

static var _entries := 0


func _init() -> void:
	name = "BonusBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	_dim_layer = Control.new()  # przyciemnienie pola gry jak przy nagrodzie „ZDOBYTO SCHEMAT!” – bez wstrząsu
	_dim_layer.name = "FieldDim"
	_dim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim_layer.size = size
	_dim_layer.draw.connect(_draw_field_dim)
	add_child(_dim_layer)
	_root = Control.new()
	_root.name = "Cartouche"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.size = size
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # części v6: filter linear
	add_child(_root)
	_card_mat = _shader(FLASH_SHADER)
	_title_mat = _shader(FLASH_SHADER)
	_sweep_mat = _shader(SWEEP_SHADER)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sil := _shader(SIL_SHADER)
	_sil = _shader(SIL_SHADER)
	_layer(_root, "Back", _draw_back)
	_layer(_root, "GlowBack", _draw_glow_back, add)
	_layer(_root, "Cracks", _draw_cracks)
	_layer(_root, "GlowCracks", _draw_glow_cracks, add)
	_layer(_root, "CardGhosts", _draw_card_ghosts, sil)
	_card = _node(_root, "Card", _draw_card, _card_mat)
	_node(_card, "CardGlow", _draw_card_glow, add)
	_node(_card, "Chains", _draw_chains)
	_layer(_root, "Links", _draw_links)
	_layer(_root, "Echo", _draw_echo)
	_echo_l = _layers[_layers.size() - 1]
	_title = _node(_root, "Title", _draw_title, _title_mat)
	_node(_title, "Face", _draw_face, _sweep_mat)
	_layer(_root, "SmallGhosts", _draw_small_ghosts, sil)
	_layer(_root, "Front", _draw_front)
	_layer(_root, "GlowFront", _draw_glow_front, add)
	_build_fx()


func _shader(sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _layer(parent: Node, n: String, fn: Callable, mat: Material = null) -> void:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	c.material = mat
	c.draw.connect(fn.bind(c))
	parent.add_child(c)
	_layers.append(c)


func _node(parent: Node, n: String, fn: Callable, mat: Material = null) -> Node2D:
	var c := Node2D.new()
	c.name = n
	c.material = mat
	c.draw.connect(fn.bind(c))
	parent.add_child(c)
	_layers.append(c)
	return c


static func lang_now() -> String:
	return "pl" if TranslationServer.get_locale().begins_with("pl") else "en"


## Id taśm komunikatu do wczytania w tle przez ReelBonusFrames – v6 nie ma taśm (części ładuje sam baner).
static func anim_ids(_lng: String) -> Array:
	return []


static func loop_ids(_lng: String) -> Array:
	return []


## Klucze części v6 (id = PRE + klucz; `_<lang>` – części z napisem).
static func part_keys(lng: String) -> PackedStringArray:
	var out := PackedStringArray(["card_back", "card_front", "card_eyes", "card_glow", "chain", "link_a", "link_b",
			"shard_0", "shard_1", "shard_2", "shard_3", "chevron", "fx_rays", "fx_glow", "fx_smoke", "p_ember", "p_ash",
			"p_chip", "p_drop", "drip"])
	for i in 3:
		out.append_array(["fx_crack_%d" % i, "fx_crack_glow_%d" % i])
	for b: String in ["title_small", "title_big", "title_echo", "title_face", "plaque", "static"]:
		out.append("%s_%s" % [b, lng])
	return out


func start(at := 0.0) -> void:
	lang = lang_now()
	_t = at
	_out_t = -1.0
	_blast = false
	_impact_snd = at > ReelBonusTime.BANNER_HIT_SND_AT
	_crack = _entries % 3
	_entries += 1
	visible = true
	_load_parts()
	_apply_layout()
	_redraw()


## Układ planszy wg `layout_id` (TrialTitle): kadr prosto/przechylony, słowa z atlasu Grenze albo części v6.
func _apply_layout() -> void:
	_layout = layout_id if TrialTitle.is_glyph(layout_id) and _panel_tex != null else "inter"
	var l: Dictionary = TrialTitle.LAYOUTS.get(_layout, {})
	_quad = PANEL_QUAD.duplicate()
	_card_off = CARD_OFF
	_frame_k = 1.0
	_big_off = BIG_OFF
	_small_off = SMALL_OFF
	_trot = TITLE_ROT
	_big_w = null
	_small_w = null
	_echo_l.material = null
	if not l.is_empty():
		var fr: Variant = l["frame"]
		if fr is Array:  # kadr prosto: płótno ramy 642×402 × k wokół środka; środek wnętrza = środek płótna
			var fc: Vector2 = fr[0]
			_frame_k = float(fr[1])
			var hs := Vector2(321, 201) * _frame_k
			_quad = [fc - hs, fc + Vector2(hs.x, -hs.y), fc + hs, fc + Vector2(-hs.x, hs.y)]
			_card_off = fc
		_big_w = TrialTitle.Word.new()
		_big_w.build(tr("HUD_REEL_BONUS_BANNER_BIG").to_upper(), l["big"])
		_small_w = TrialTitle.Word.new()
		_small_w.build(tr("HUD_REEL_BONUS_BANNER_SMALL").to_upper(), l["small"])
		_big_off = _big_w.anchor
		_small_off = _small_w.anchor
		_trot = 0.0  # kąt w literach
		_echo_l.material = _sil  # echo z warstwy back atlasu – sylwetka
	if _fx_layout != _layout:  # cząstki liczone od kadru i napisów – ten sam los (LCG od początku)
		_fx_layout = _layout
		_parts.clear()
		_links.clear()
		_rs = 11
		_build_fx()


## Wejście z wybuchu 2 Wielkiego Strzału: karta pojawia się na miejscu, z wybuchu (bez spadania z boku).
func start_blast() -> void:
	start(BLAST_FROM)
	_blast = not Settings.reduce_motion


## Czas od startu osi komunikatu (s; −1 – ukryty) – do zgrania dźwięku przy wejściu z wybuchu.
func time() -> float:
	return _t


## Obrys kadru (z ramą) / karty w spoczynku we współrzędnych płótna – sylwetka w klatkach uderzeniowych wybuchu 2
## (ReelBigShot).
func card_quad_canvas() -> PackedVector2Array:
	var xf := get_global_transform_with_canvas() * _rest_xf()
	if _panel_tex != null:
		return PackedVector2Array([xf * _qp(0, 0), xf * _qp(1, 0), xf * _qp(1, 1), xf * _qp(0, 1)])
	var hs := _half_size()
	return PackedVector2Array([xf * Vector2(-hs.x, -hs.y), xf * Vector2(hs.x, -hs.y), xf * hs, xf * Vector2(-hs.x, hs.y)])


## Punkt płótna ramy (u, v ∈ 0…1) w układzie kadru (środek wnętrza = 0) – dwuliniowo na PANEL_QUAD.
func _qp(u: float, v: float) -> Vector2:
	var top := _quad[0].lerp(_quad[1], u)
	var bot := _quad[3].lerp(_quad[2], u)
	return top.lerp(bot, v) - _card_off


## Tekstura rozpięta na fragmencie płótna `r` (UV płótna) siatką PANEL_GRID × PANEL_GRID.
func _draw_quad_tex(ci: CanvasItem, tex: Texture2D, r: Rect2, mod := Color.WHITE) -> void:
	var n := PANEL_GRID
	for i in n:
		for j in n:
			var u0 := r.position.x + r.size.x * float(i) / n
			var u1 := r.position.x + r.size.x * float(i + 1) / n
			var v0 := r.position.y + r.size.y * float(j) / n
			var v1 := r.position.y + r.size.y * float(j + 1) / n
			var tu0 := float(i) / n
			var tu1 := float(i + 1) / n
			var tv0 := float(j) / n
			var tv1 := float(j + 1) / n
			ci.draw_polygon(PackedVector2Array([_qp(u0, v0), _qp(u1, v0), _qp(u1, v1), _qp(u0, v1)]),
					PackedColorArray([mod, mod, mod, mod]),
					PackedVector2Array([Vector2(tu0, tv0), Vector2(tu1, tv0), Vector2(tu1, tv1), Vector2(tu0, tv1)]), tex)


## Połowa rozmiaru ilustracji kadru (albo karty v6) na ekranie.
func _half_size() -> Vector2:
	if _panel_tex != null:
		return _panel_tex.get_size() * _panel_ds * 0.5
	var tex := _tex.get("card_front") as Texture2D
	var ds := float(UiAssets.entry(StringName(PRE + "card_front")).get("display_scale", 1.0))
	return (tex.get_size() * ds if tex != null else Vector2(260, 380)) * 0.5


## Przekształcenie kadru w spoczynku (lokalnie): środek, przechył, perspektywa.
func _rest_xf() -> Transform2D:
	if _panel_tex == null:
		return Transform2D(0.0, center() + _card_off)
	return Transform2D(deg_to_rad(PANEL_ROT), Vector2.ONE, PANEL_SKEW, center() + _card_off)


func leave() -> void:
	if _t >= 0.0 and _out_t < 0.0:
		_out_t = 0.0


func hide_now() -> void:
	_t = -1.0
	_out_t = -1.0
	visible = false
	_tex.clear()  # części idą z pamięci


func active() -> bool:
	return _t >= 0.0


## Wajchę można ciągnąć (wejście tabliczki).
func ready_for_pull() -> bool:
	return _t >= ReelBonusTime.BANNER_READY_S or Settings.reduce_motion


## Siła plamy pod komunikatem (alfa 0…BANNER_DIM); 0 – komunikat nieaktywny. Czyta ją też ReelBigShot: jego
## przyciemnienie pola gaśnie w miarę wchodzenia komunikatu (komunikat przyciemnia tylko lokalnie).
func dim() -> float:
	if _t < 0.0:
		return 0.0
	var rm := Settings.reduce_motion
	var d := clampf(_t / ReelBonusTime.RM_BANNER_S, 0.0, 1.0) if rm else _ocub(_seg(_t, 0.04, 0.32))
	if _out_t >= 0.0:
		d *= 1.0 - (clampf(_out_t / ReelBonusTime.RM_BANNER_S, 0.0, 1.0) if rm else _seg(_out_t, 0.13, 0.58))
	return ReelBonusTime.BANNER_DIM * d


func done_leaving() -> bool:
	if Settings.reduce_motion:
		return _out_t >= ReelBonusTime.RM_BANNER_S
	return _out_t >= ReelBonusTime.BANNER_OUT_S


func advance(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if not _impact_snd and _t >= ReelBonusTime.BANNER_HIT_SND_AT:
		_impact_snd = true
		if not Settings.reduce_motion:
			AudioHub.play(ReelBonusTime.BANNER_HIT_SND)
	if _out_t >= 0.0:
		_out_t += delta
		if done_leaving():
			hide_now()
			return
	_redraw()


## Punkt C (lokalnie): środek pola gry 0..x0 okna (x0 = field_right + przesunięcie węzła), y 470.
func center() -> Vector2:
	var gx := global_position.x
	return Vector2(roundf((field_right + gx) * 0.5 - gx), CENTER_Y)


# --- czas ---

## Czas animacji z hit-stopem po wbiciu karty.
func _tt() -> float:
	return _t if _t < T_LAND else maxf(T_LAND, _t - HIT_STOP_S)


## Postęp wyjścia od `a` do `b` s (0 przed wyjściem).
func _xs(a: float, b: float) -> float:
	return _seg(_out_t, a, b) if _out_t >= 0.0 else 0.0


## Żar, popiół i oczy gasną przy wyjściu.
func _live() -> float:
	return 1.0 - _xs(0.13, 0.48)


## Napisy i tabliczka zapadają się przy wyjściu.
func _ex() -> float:
	return 1.0 - _iback(_xs(0.05, 0.30))


func _anim() -> bool:
	return not Settings.reduce_motion and _tex.get("card_front") != null


func _redraw() -> void:
	if _t < 0.0:
		return
	_root.position = _shake()
	_dim_layer.queue_redraw()
	_place_card()
	_place_title()
	for l in _layers:
		l.queue_redraw()


# --- części ---

func _load_parts() -> void:
	_tex.clear()
	for k in part_keys(lang):
		var e := UiAssets.entry(StringName(PRE + k))
		var f := "res://" + str(e.get("file", "")) if e.has("file") else ""
		_tex[k] = load(f) as Texture2D if f != "" and ResourceLoader.exists(f) else null
	_font = load("res://assets/fonts/silkscreen.tres") as Font
	_panel_tex = UiAssets.texture(PANEL_ID) if UiAssets.has_file(PANEL_ID) else null
	_panel_ds = UiAssets.display_scale(PANEL_ID)
	_frame_tex = UiAssets.texture(PANEL_FRAME_ID) if UiAssets.has_file(PANEL_FRAME_ID) else null
	var fi: Variant = UiAssets.entry(PANEL_FRAME_ID).get("inner", null)
	if _frame_tex != null and fi is Array and (fi as Array).size() == 4:
		var fs := _frame_tex.get_size()
		_frame_inner = Rect2(float(fi[0]) / fs.x, float(fi[1]) / fs.y, (float(fi[2]) - float(fi[0])) / fs.x,
				(float(fi[3]) - float(fi[1])) / fs.y)
	else:
		var m := Vector2(26.0 / 642.0, 26.0 / 402.0)
		_frame_inner = Rect2(m, Vector2.ONE - m * 2.0)
	_card.texture_filter = UiAssets.texture_filter(PANEL_ID) if _panel_tex != null \
		else CanvasItem.TEXTURE_FILTER_PARENT_NODE


func _lk(base: String) -> String:
	return "%s_%s" % [base, lang]


## Rysuje część `key` zaczepem w `at` (skala `sc`, obrót `rot` w stopniach, modulate `mod`).
func _put(ci: CanvasItem, key: String, at: Vector2, sc := Vector2.ONE, rot := 0.0, mod := Color.WHITE) -> void:
	var tex := _tex.get(key) as Texture2D
	if tex == null or mod.a <= 0.0 or sc.x == 0.0 or sc.y == 0.0:
		return
	var e := UiAssets.entry(StringName(PRE + key))
	var ds := float(e.get("display_scale", 1.0))
	var an: Variant = e.get("anchor", null)
	var a := Vector2(float(an[0]), float(an[1])) if an is Array else tex.get_size() * 0.5
	ci.draw_set_transform(at, deg_to_rad(rot), sc * ds)
	ci.draw_texture_rect(tex, Rect2(-a, tex.get_size()), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Miękka poświata `fx_glow` o promieniu `r` (px ekranu) w `at`.
func _glow(ci: CanvasItem, at: Vector2, r: Vector2, col: Color) -> void:
	_put(ci, "fx_glow", at, r / 128.0, 0.0, col)


func _part_size(key: String) -> Vector2:
	var tex := _tex.get(key) as Texture2D
	return tex.get_size() if tex != null else Vector2.ZERO


# --- karta ---

## Stan karty w chwili `t`: {pos, sc, rot, front}; pusty – jeszcze nie widać.
func _card_state(t: float) -> Dictionary:
	if t < T_FALL or (_blast and t < T_BREAK):
		return {}
	var c := center()
	var home := c + _card_off
	if t < T_LAND:
		var u := _seg(t, T_FALL, T_LAND)
		var e := u * (2.0 - u) * 0.45 + u * 0.55
		var pos := (c + FALL_FROM) * (1.0 - e) * (1.0 - e) + (c + FALL_CTRL) * 2.0 * (1.0 - e) * e + home * e * e
		var s0 := 0.55 + 0.45 * e
		return {"pos": pos, "sc": Vector2(s0, s0), "rot": -400.0 * pow(1.0 - e, 1.4), "front": false}
	var pos := home
	var rot := 0.0
	var sp := _spring(t - T_LAND, 3.2, 11.0)
	var sc := Vector2(1.0 + 0.10 * sp, 1.0 - 0.13 * sp)
	pos.y += 10.0 * sp
	if t > T_LAND + 0.08 and t < T_BREAK:
		var u := _seg(t, T_LAND + 0.08, T_BREAK)
		var j := 1.5 + 6.0 * u * u
		pos += Vector2(j * sin(t * 157.0), j * 0.6 * cos(t * 211.0))
		sc *= 1.0 + 0.05 * _ocub(_seg(t, T_BREAK - 0.12, T_BREAK))
	var front := false
	if t >= T_BREAK:
		var phi := PI * (1.0 - _ocub(_seg(t, T_BREAK, T_BREAK + 0.20)))
		var pop := 1.0 + 0.12 * sin(PI * _seg(t, T_BREAK, T_TITLE)) + 0.03 * _spring(t - T_TITLE, 3.0, 9.0)
		sc = Vector2(absf(cos(phi)) * pop, pop)
		rot = -6.0 * sin(phi)
		front = cos(phi) >= 0.0
		if _blast:  # z wybuchu: awersem od razu, wyskok ze sprężyną zamiast obrotu
			var g := lerpf(BLAST_POP0, 1.0, _oback(_seg(t, T_BREAK, T_BREAK + BLAST_POP_S), 1.8))
			sc = Vector2(pop * g, pop * g)
			rot = 0.0
			front = true
	if t > T_LOOP:
		pos.y += 5.0 * sin(TAU * (t - T_LOOP) / 1.5)
	if _out_t >= 0.0:
		var a := _ocub(_xs(0.0, 0.08)) * 0.06
		var k := _iback(_xs(0.08, 0.36))
		sc *= (1.0 + a) * (1.0 - k)
		rot += 25.0 * k
		pos.y += 60.0 * k
	return {"pos": pos, "sc": sc, "rot": rot, "front": front}


func _place_card() -> void:
	var t := _tt()
	var st := _card_state(t) if _anim() else {}
	_card.visible = not st.is_empty()
	if st.is_empty():
		return
	_card.position = st["pos"]
	_card.rotation_degrees = st["rot"] + (PANEL_ROT if _panel_tex != null else 0.0)
	_card.scale = st["sc"]
	_card.skew = PANEL_SKEW if _panel_tex != null else 0.0
	var flash := 0.0
	if t >= T_BREAK:
		flash = 1.0 - _seg(t, T_BREAK, T_BREAK + 0.1)
	elif t >= T_LAND:
		flash = 1.0 - _seg(t, T_LAND, T_LAND + 0.05)
	_card_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	_card_mat.set_shader_parameter(&"amount", flash * 0.9)


func _draw_card(ci: CanvasItem) -> void:
	var st := _card_state(_tt())
	if st.is_empty():
		return
	if _panel_tex != null:
		_draw_panel(ci)
	else:
		_put(ci, "card_front" if st["front"] else "card_back", Vector2.ZERO)


## Kadr komiksowy w układzie kadru (środek = 0): cień, stalowa rama z fazą i narożnikami z nitami, ilustracja,
## pęknięcia szkła. Barwy ramy z `Pal`.
func _draw_panel(ci: CanvasItem) -> void:
	# cień pod kadrem, ilustracja we wnętrzu, rama (alfa) na całym płótnie
	var sh := PackedVector2Array()
	for q: Vector2 in [_qp(0, 0), _qp(1, 0), _qp(1, 1), _qp(0, 1)]:
		sh.append(q + Vector2(12, 14))
	ci.draw_colored_polygon(sh, Color(Pal.INK, 0.5))
	if _frame_tex == null:
		ci.draw_colored_polygon(PackedVector2Array([_qp(0, 0), _qp(1, 0), _qp(1, 1), _qp(0, 1)]), Pal.ASH_LIGHT)
	var ins := _frame_inner.grow(-0.002)
	var pi := Rect2(ins.position, ins.size)
	_draw_quad_tex_sub(ci, _panel_tex, pi)
	if _frame_tex != null:
		_draw_quad_tex(ci, _frame_tex, Rect2(0, 0, 1, 1))


## Ilustracja (cała tekstura) we fragmencie `r` płótna ramy.
func _draw_quad_tex_sub(ci: CanvasItem, tex: Texture2D, r: Rect2) -> void:
	var n := PANEL_GRID
	for i in n:
		for j in n:
			var a := Vector2(float(i) / n, float(j) / n)
			var b := Vector2(float(i + 1) / n, float(j + 1) / n)
			var pa := r.position + r.size * a
			var pb := r.position + r.size * b
			ci.draw_polygon(PackedVector2Array([_qp(pa.x, pa.y), _qp(pb.x, pa.y), _qp(pb.x, pb.y), _qp(pa.x, pb.y)]),
					PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
					PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), tex)


## Czerwień zza krawędzi (napięcie, potem awers) i żar oczu – w układzie karty, addytywnie.
func _draw_card_glow(ci: CanvasItem) -> void:
	var t := _tt()
	var st := _card_state(t)
	if st.is_empty() or _panel_tex != null:
		return
	var live := _live()
	var tens := _seg(t, T_LAND + 0.06, T_BREAK)
	if t > T_LAND and t < T_BREAK:
		_put(ci, "card_glow", Vector2.ZERO, Vector2.ONE, 0.0, Color(Pal.BLOOD, 0.9 * pow(tens, 1.3)))
	if not st["front"]:
		return
	_put(ci, "card_glow", Vector2.ZERO, Vector2.ONE, 0.0,
			Color(Pal.BLOOD, (0.25 + 0.6 * (1.0 - _seg(t, T_BREAK, T_BREAK + 0.5))) * live))
	var pulse := (0.55 + 0.3 * sin(TAU * (t - T_LOOP) / 0.75)) * live
	_put(ci, "card_eyes", Vector2.ZERO, Vector2.ONE, 0.0, Color(Color.WHITE, pulse))
	var eyes: Variant = UiAssets.entry(StringName(PRE + "card_eyes")).get("eyes", SPARE_EYES)
	for e: Variant in eyes:
		var p := Vector2(float(e[0]), float(e[1])) if e is Array else e as Vector2
		_glow(ci, p, Vector2(26, 26), Color(Pal.BLOOD, pulse))


## Łańcuchy na krzyż (dzieci karty – dziedziczą skalę i obrót) do pęknięcia.
func _draw_chains(ci: CanvasItem) -> void:
	var t := _tt()
	if t >= T_BREAK or _blast or _panel_tex != null:
		return
	var tens := _seg(t, T_LAND + 0.06, T_BREAK)
	for i in 2:
		var j := 3.0 * tens * sin(t * 190.0 + float(i * 2 - 1))
		_put(ci, "chain", Vector2(j, 0), Vector2.ONE, CHAIN_ROT if i == 0 else -CHAIN_ROT)


## Smuga spadającej karty: 4 sylwetki `blood` z opóźnieniem (shader sylwetki – kolor z modulate).
func _draw_card_ghosts(ci: CanvasItem) -> void:
	var t := _tt()
	if t >= T_LAND or t < T_FALL or not _anim():
		return
	for k in range(4, 0, -1):
		var st := _card_state(t - 0.012 * k)
		if not st.is_empty():
			_put(ci, "card_back", st["pos"], st["sc"], st["rot"], Color(Pal.BLOOD, 0.42 - 0.08 * k))


## Ogniwa i odłamki po pęknięciu łańcuchów.
func _draw_links(ci: CanvasItem) -> void:
	var t := _tt()
	if t < T_BREAK or t >= T_BREAK + 1.2 or not _anim() or _panel_tex != null:
		return
	var u := t - T_BREAK
	var c := center()
	var a := 1.0 - _seg(u, 0.5, 1.0)
	for l in _links:
		var p := c + (l["p"] as Vector2) + (l["v"] as Vector2) * u * 0.85 + Vector2(0, 0.5 * 2200.0 * u * u)
		_put(ci, l["key"], p, Vector2.ONE, float(l["r0"]) + float(l["vr"]) * u, Color(Color.WHITE, a))


# --- napis ---

func _place_title() -> void:
	var t := _tt()
	_title.visible = t >= T_TITLE - 0.11 and _anim()
	if not _title.visible:
		return
	var u := _seg(t, T_TITLE - 0.11, T_TITLE)
	var s0 := 2.7 - 1.7 * _icub(u)
	var sp := _spring(t - T_TITLE, 3.0, 10.0)
	_title.position = center() + _big_off
	_title.rotation_degrees = _trot
	_title.scale = Vector2(s0 * (1.0 + 0.07 * sp), s0 * (1.0 - 0.11 * sp)) * _ex()
	# przed uderzeniem: ciemna sylwetka pędząca w kamerę; w chwili uderzenia krótki błysk kości
	if t < T_TITLE:
		_title.modulate.a = minf(1.0, u * 4.0)
		_title_mat.set_shader_parameter(&"flash_color", Pal.SCAB_DARK)
		_title_mat.set_shader_parameter(&"amount", 0.75 * (1.0 - u * 0.5))
	else:
		_title.modulate.a = 1.0
		_title_mat.set_shader_parameter(&"flash_color", Pal.BONE)
		_title_mat.set_shader_parameter(&"amount", 0.9 * (1.0 - _seg(t, T_TITLE, T_TITLE + 0.07)))
	var sz := _big_w.size if _big_w != null else _part_size(_lk("title_face"))
	var su := _seg(fposmod(t - SWEEP_AT, SWEEP_EVERY), 0.0, SWEEP_S) if t >= SWEEP_AT else 0.0
	var span := sz.x * 0.5 + sz.y * 0.45 * 0.5 + sz.x * 0.12
	_sweep_mat.set_shader_parameter(&"sweep_x", lerpf(-span, span, su))
	_sweep_mat.set_shader_parameter(&"sweep_w", sz.x * 0.12)
	_sweep_mat.set_shader_parameter(&"slope", 0.45)
	_sweep_mat.set_shader_parameter(&"k", 0.85 * _live() if su > 0.0 and su < 1.0 else 0.0)


func _draw_title(ci: CanvasItem) -> void:
	_word(ci, "title_big", Vector2.ZERO, Vector2.ONE, Color.WHITE)


func _draw_face(ci: CanvasItem) -> void:
	_word(ci, "title_face", Vector2.ZERO, Vector2.ONE, Pal.BONE)


## Napis: część v6 `key` (title_big / title_small / title_echo / title_face) albo słowo z atlasu Grenze (TrialTitle) –
## echo i `sil` (smuga – warstwa z shaderem sylwetki) = warstwa back, lico = warstwa face; zaczep w `at`, skala `sc`.
func _word(ci: CanvasItem, key: String, at: Vector2, sc: Vector2, mod: Color, sil := false) -> void:
	var w := _small_w if key == "title_small" else _big_w
	if w == null:
		_put(ci, _lk(key), at, sc, _trot, mod)
		return
	var ly: Array = [0, 1, 2]
	if key == "title_echo" or sil:
		ly = [0]
	elif key == "title_face":
		ly = [2]
	w.draw(ci, at, sc, mod, ly)


## Echo konturu po uderzeniu „PRÓBY” (biała maska w barwie krwi).
func _draw_echo(ci: CanvasItem) -> void:
	var t := _tt()
	if t < T_TITLE or not _anim():
		return
	var v := _seg(t, T_TITLE, T_TITLE + 0.34)
	if v >= 1.0:
		return
	for k: float in [0.0, 0.5]:
		var vv := clampf(v * 1.4 - k * 0.4, 0.0, 1.0)
		var s0 := 1.0 + 0.32 * _ocub(vv)
		_word(ci, "title_echo", center() + _big_off, Vector2(s0, s0), Color(Pal.BLOOD, 0.55 * (1.0 - vv)))


## Przesunięcie startowe „OSTATECZNEJ” (px): wjazd z lewej; z wybuchu – na miejscu (tylko rozciągnięcie i smuga).
func _small_slide() -> float:
	return 0.0 if _blast else -280.0


## Smuga wjeżdżającej „OSTATECZNEJ” (sylwetki krwi).
func _draw_small_ghosts(ci: CanvasItem) -> void:
	var t := _tt()
	var ex := _ex()
	if t < T_TITLE or ex <= 0.0 or not _anim():
		return
	for k in range(3, 0, -1):
		var uk := _oquint(_seg(t - 0.014 * k, T_TITLE + 0.04, T_TITLE + 0.2))
		if uk > 0.0 and uk < 0.98:
			var p := center() + _small_off + Vector2(_small_slide() * (1.0 - uk), 0)
			_word(ci, "title_small", p, Vector2(ex, ex), Color(Pal.BLOOD, 0.35 - 0.08 * k), true)


# --- warstwy ---

## Przyciemnienie pola gry (0…field_right) i winieta schodkowa – jak przy nagrodzie schematu (ReelBonusPrize).
func _draw_field_dim() -> void:
	var k := dim() / ReelBonusTime.BANNER_DIM
	if _t < 0.0 or k <= 0.0:
		return
	var inv := _dim_layer.get_global_transform_with_canvas().affine_inverse()
	var sr := inv * _dim_layer.get_viewport_rect()
	var field := Rect2(sr.position, Vector2(field_right - sr.position.x, sr.size.y))
	_dim_layer.draw_rect(field, Color(Pal.VOID_DEEP, FIELD_DIM * k))
	var w := ReelBonusPrize.VIG_W
	for i in ReelBonusPrize.VIG_STEPS:
		var a := ReelBonusPrize.VIG_A * k * (1.0 - float(i) / float(ReelBonusPrize.VIG_STEPS))
		var r := field.grow(-w * float(i))
		_dim_layer.draw_rect(Rect2(r.position, Vector2(r.size.x, w)), Color(Pal.VOID_DEEP, a))
		_dim_layer.draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), Color(Pal.VOID_DEEP, a))
		_dim_layer.draw_rect(Rect2(r.position.x, r.position.y + w, w, r.size.y - 2.0 * w), Color(Pal.VOID_DEEP, a))
		_dim_layer.draw_rect(Rect2(r.end.x - w, r.position.y + w, w, r.size.y - 2.0 * w), Color(Pal.VOID_DEEP, a))


## Plama pod komunikatem, dym, linie pędu, promienie.
func _draw_back(ci: CanvasItem) -> void:
	var c := center()
	var dk := dim() / ReelBonusTime.BANNER_DIM
	if dk > 0.0:  # lokalna winieta `void-deep` (bez przyciemniania całego ekranu)
		_glow(ci, c + Vector2(0, -10), Vector2(700, 560), Color(Pal.VOID_DEEP, 0.75 * dk))
		_glow(ci, c + Vector2(0, -10), Vector2(520, 420), Color(Pal.VOID_DEEP, 0.6 * dk))
	if Settings.reduce_motion or not _anim():
		_draw_static(ci, c)
		return
	var t := _tt()
	var cc := c + _card_off
	_smoke(ci, c, Vector2(1120, 760), Color(Pal.SCAB_DEEP, 0.85 * dk), Vector2(40, -26))
	_smoke(ci, c + Vector2(0, 50), Vector2(960, 600), Color(Pal.VOID_DEEP, 0.7 * dk), Vector2(-30, -12))
	if _panel_tex != null:  # czerwony dym pod napisem (v7)
		var sk := dk * _seg(t, T_BREAK, T_BREAK + 0.3) * _live()
		_glow(ci, c + _big_off + Vector2(0, 20), Vector2(620, 220), Color(Pal.SCAB, 0.7 * sk))
		_smoke(ci, c + _big_off + Vector2(0, 30), Vector2(1000, 380), Color(Pal.BLOOD, 0.95 * sk), Vector2(-36, -10))
		_smoke(ci, c + _big_off + Vector2(-60, 80), Vector2(820, 280), Color(Pal.BLOOD, 0.8 * sk), Vector2(28, -8))
		_smoke(ci, c + _small_off + Vector2(80, 0), Vector2(760, 260), Color(Pal.SCAB, 0.8 * sk), Vector2(-20, -14))
	var k1 := 0.55 * (_seg(t, 0.08, 0.2) - _seg(t, 0.42, 0.52))
	_speed_lines(ci, cc, t, 46, Vector2(330, 900), Color(Pal.BONE_SHADE, k1), 1, Vector2(1, 3))
	var k2 := 0.8 * (_seg(t, T_BREAK, T_BREAK + 0.02) - _seg(t, T_BREAK + 0.12, T_BREAK + 0.3))
	_speed_lines(ci, cc, t, 40, Vector2(300, 760), Color(Pal.BLOOD, k2), 2, Vector2(2, 5))
	var rk := _rays_k(t)
	if rk > 0.0:
		_glow(ci, cc, Vector2(420, 420) * rk, Color(Pal.SCAB, 0.55))
		if _panel_tex == null:  # v7: promienie rysuje _draw_light
			_put(ci, "fx_rays", cc, Vector2(rk, rk), 14.0 * t)
	_draw_blast(ci, cc, t)


## Wybuch, z którego wyskakuje karta (start_blast): kolce `blood`/`bone` z obrysem `ink`, przerywany pierścień
## `blood`, odpryski `ink`/`scab` – od T_BREAK przez BLAST_S.
func _draw_blast(ci: CanvasItem, cc: Vector2, t: float) -> void:
	var b := t - T_BREAK
	if not _blast or b < 0.0 or b > BLAST_S:
		return
	var g := _ocub(_seg(b, 0.0, 0.07))
	var k := 1.0 - _seg(b, 0.10, BLAST_S)
	var drift := 1.0 + 0.3 * _ocub(_seg(b, 0.0, BLAST_S))
	for i in BLAST_SPIKES:
		var ang := (float(i) + 0.6 * _hf(i * 13 + 5)) / BLAST_SPIKES * TAU
		var lg := i % 2 == 0
		var ln := (BLAST_LEN.x if lg else BLAST_LEN.y) * (0.75 + 0.5 * _hf(i * 13 + 6)) * g * drift
		var hw := (BLAST_HW.x if lg else BLAST_HW.y) * k
		if hw <= 0.5 or ln <= 1.0:
			continue
		var d := Vector2.from_angle(ang)
		var n := d.orthogonal()
		var base := cc + d * 70.0 * g
		var tip := base + d * ln
		ci.draw_colored_polygon(PackedVector2Array([base - n * (hw + 6.0), tip + d * 12.0, base + n * (hw + 6.0)]),
				Color(Pal.INK, k))
		ci.draw_colored_polygon(PackedVector2Array([base - n * hw, tip, base + n * hw]),
				Color(Pal.BONE if i % 3 == 1 else Pal.BLOOD, k))
	var u := _ocub(_seg(b, 0.0, 0.40))
	if u < 1.0:
		var r := BLAST_RING.x + (BLAST_RING.y - BLAST_RING.x) * u
		ci.draw_set_transform(cc, 0.0, Vector2(1.0, BLAST_RING.z))
		for j in 28:
			var a0 := float(j) / 28.0 * TAU
			ci.draw_arc(Vector2.ZERO, r, a0, a0 + 0.6 * TAU / 28.0, 6, Color(Pal.BLOOD, 0.9 * (1.0 - u)),
					8.0 * (1.0 - u) + 2.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fly := _ocub(_seg(b, 0.0, 0.45))
	var fa := 1.0 - _seg(b, 0.2, BLAST_S)
	for j in BLAST_CHIPS:
		var d := Vector2.from_angle(_hf(j * 17 + 3) * TAU)
		var r := (160.0 + 820.0 * _hf(j * 17 + 4)) * fly
		var ln := 16.0 + 22.0 * _hf(j * 17 + 5)
		ci.draw_line(cc + d * r, cc + d * (r + ln), Color(Pal.INK if j % 2 else Pal.SCAB, fa), 4.0)


## Światło zza kadru v7 (warstwa addytywna): gęste promienie `alarm`/`blood` obracające się powoli, jasny środek,
## wyładowania przy krawędziach ramy (co 3 klatki nowe). `k` – siła (wejście/wyjście promieni).
func _draw_light(ci: CanvasItem, cc: Vector2, t: float, k: float) -> void:
	var puls := 0.92 + 0.08 * sin(t * 5.3)
	_glow(ci, cc, Vector2(980, 700) * k, Color(Pal.BLOOD, 0.5))
	_glow(ci, cc, Vector2(760, 520) * k, Color(Pal.ALARM, 0.6 * puls))
	_glow(ci, cc, Vector2(520, 360) * k, Color(Pal.ALARM, 0.75 * puls))
	_glow(ci, cc, Vector2(400, 260) * k, Color(Pal.ALARM, 0.6 * puls))
	_glow(ci, cc, Vector2(330, 210) * k, Color(Pal.BONE, 0.55 * puls))
	var spin := t * 0.05
	for i in LIGHT_RAYS:
		var a := (float(i) + 0.8 * _hf(i * 7 + 1)) / LIGHT_RAYS * TAU + spin * (1.0 if i % 2 else -0.7)
		var r := _hf(i * 7 + 2)
		# zasięg ponad krawędź kadru (elipsa opisana na kadrze), w dół krócej
		var ex := LIGHT_LEN.x + (LIGHT_LEN.y - LIGHT_LEN.x) * r * r
		if sin(a) > 0.0:
			ex *= lerpf(1.0, LIGHT_DOWN, sin(a))
		var ln := (_frame_k / sqrt(pow(cos(a) / 340.0, 2.0) + pow(sin(a) / 205.0, 2.0)) + ex) * k
		var w := lerpf(0.012, 0.075, pow(_hf(i * 7 + 3), 2.0))
		var fl := 0.7 + 0.3 * sin(t * (2.0 + 4.0 * _hf(i * 7 + 4)) + float(i))
		var hot := i % 5 == 0
		var col := Color(Pal.BONE if hot else Pal.ALARM, (0.55 if hot else 0.85) * fl)
		var r0 := 150.0
		ci.draw_polygon(PackedVector2Array([cc + Vector2.from_angle(a - w * 0.4) * r0,
				cc + Vector2.from_angle(a - w) * ln, cc + Vector2.from_angle(a + w) * ln,
				cc + Vector2.from_angle(a + w * 0.4) * r0]),
				PackedColorArray([col, Color(col, 0.0), Color(col, 0.0), col]))
	# wyładowania: 2–3 czerwone błyskawice przy prawej (i górnej) krawędzi ramy, krótko migające
	var xf := _rest_xf()
	var fr := int(t * 15.0)
	for bi in LIGHT_BOLTS:
		var hb := fr * 131 + bi * 17
		if _hf(hb) < 0.25:
			continue
		var sx := 1.0 if bi != 2 else -1.0  # dwie przy prawej krawędzi, jedna przy lewej
		var v := 0.15 + 0.7 * _hf(hb + 1)
		var p := xf * _qp(1.0 if sx > 0.0 else 0.0, v)
		var dir := Vector2(sx, (_hf(hb + 2) - 0.5) * 1.4).normalized()
		var pts := PackedVector2Array([p])
		for j in 6:
			p += dir * (12.0 + 14.0 * _hf(hb + 20 + j)) + dir.orthogonal() * (_hf(hb + 3 + j) - 0.5) * 36.0
			pts.append(p)
		ci.draw_polyline(pts, Color(Pal.ALARM, k), 5.0)
		ci.draw_polyline(pts, Color(Pal.ALARM, k), 2.5)
		ci.draw_polyline(pts, Color(Pal.BONE, 0.5 * k), 1.0)


func _rays_k(t: float) -> float:
	return _oback(_seg(t, T_BREAK + 0.02, T_BREAK + 0.30), 1.1) * (1.0 - _icub(_xs(0.05, 0.35)))


## Poświaty za kartą: blask promieni (pętla), czerwone światło przeciekające w napięciu.
func _draw_glow_back(ci: CanvasItem) -> void:
	if not _anim():
		return
	var t := _tt()
	var cc := center() + _card_off
	var rk := _rays_k(t)
	if rk > 0.0:
		_glow(ci, cc, Vector2(260, 260) * rk, Color(Pal.BLOOD, 0.35 + 0.1 * sin(t * 4.2)))
		if _panel_tex != null:
			_draw_light(ci, cc, t, rk)
	var tens := 0.0 if _blast else _seg(t, T_LAND + 0.06, T_BREAK)
	if tens > 0.0 and t < T_BREAK + 0.1:
		var r := 260.0 + 120.0 * tens
		_glow(ci, cc, Vector2(r, r), Color(Pal.BLOOD, 0.65 * pow(tens, 1.5) * (1.0 - _seg(t, T_BREAK, T_BREAK + 0.1))))


## Pęknięcia ekranu (rosną od środka) i fale uderzeń.
func _draw_cracks(ci: CanvasItem) -> void:
	if not _anim():
		return
	var t := _tt()
	var c := center()
	var g := _oquint(_seg(t, _crack_t(), _crack_t() + 0.08))
	var a := 1.0 - _seg(t, 1.6, 2.2)
	if g > 0.0 and a > 0.0:
		var s0 := 0.15 + 0.85 * g
		_put(ci, "fx_crack_%d" % _crack, c + CRACK_OFF, Vector2(s0, s0), 0.0, Color(Color.WHITE, a))
	var cc := c + _card_off
	var rings := [[T_LAND, Pal.FLESH_DARK, 150.0, 460.0, 22.0, cc, 1.0], [T_BREAK, Pal.BLOOD, 160.0, 620.0, 34.0, cc, 1.0],
			[T_TITLE, Pal.SCAB, 120.0, 520.0, 18.0, c + _big_off, 0.45]]
	for r: Array in rings:
		if _blast and float(r[0]) == T_LAND:
			continue  # z wybuchu – bez fali wbicia karty
		var u := _seg(t, float(r[0]), float(r[0]) + 0.34)
		if u > 0.0 and u < 1.0:
			var rad := float(r[2]) + (float(r[3]) - float(r[2])) * _ocub(u)
			var col := Color(r[1] as Color, 0.9 * (1.0 - u))
			ci.draw_set_transform(r[5], 0.0, Vector2(1.0, float(r[6])))
			ci.draw_arc(Vector2.ZERO, rad, 0.0, TAU, 128, col, float(r[4]) * (1.0 - u) + 2.0, true)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Chwila pęknięć ściany: wbicie karty albo (z wybuchu) odsłonięcie.
func _crack_t() -> float:
	return T_BREAK if _blast else T_LAND


## Żar w pęknięciach (napięcie) i poświata krwi pod napisem.
func _draw_glow_cracks(ci: CanvasItem) -> void:
	if not _anim():
		return
	var t := _tt()
	var c := center()
	var g := _oquint(_seg(t, _crack_t(), _crack_t() + 0.08))
	var tens := _seg(t, T_LAND + 0.06, T_BREAK)
	var a := 0.4 * tens * (1.0 - _seg(t, T_BREAK, T_BREAK + 0.3))
	if g > 0.0 and a > 0.0:
		var s0 := 0.15 + 0.85 * g
		_put(ci, "fx_crack_glow_%d" % _crack, c + CRACK_OFF, Vector2(s0, s0), 0.0, Color(Pal.BLOOD, a))
	var ex := _ex()
	if t >= T_TITLE and ex > 0.0:
		var sz := _big_w.size if _big_w != null else _part_size(_lk("title_big"))
		_glow(ci, c + _big_off, sz * Vector2(0.55, 0.4) * ex, Color(Pal.BLOOD, 0.35 * _live()))


## „OSTATECZNA”, krople z liter, tabliczka ze strzałkami, cząstki.
func _draw_front(ci: CanvasItem) -> void:
	var c := center()
	if Settings.reduce_motion:
		return
	if not _anim():
		_draw_fallback(ci, c)
		return
	var t := _tt()
	var ex := _ex()
	if t >= T_TITLE and ex > 0.0:
		var us := _oquint(_seg(t, T_TITLE + 0.04, T_TITLE + 0.2))
		var p := c + _small_off + Vector2(_small_slide() * (1.0 - us), 0)
		var sc := Vector2(ex * (1.0 + 0.25 * (1.0 - us)), ex * (1.0 - 0.15 * (1.0 - us)))
		_word(ci, "title_small", p, sc, Color(Color.WHITE, us))
		if t > T_TITLE + 0.3 and _out_t < 0.0:
			for d: Vector3 in DRIPS:
				var uu := fposmod((t - T_TITLE - 0.3) / d.z + d.y, 1.0)
				var dp := c + _big_off + Vector2(d.x, 62.0 + d.x * 0.087)
				if _big_w != null:  # pod literą na linii bazowej (łuk / przekątna)
					dp = c + _big_off + _big_w.base_at(d.x * _big_w.size.x / 594.0) + Vector2(0, 4)
				_drip(ci, dp, uu)
	_draw_particles(ci, t, false)


func _draw_glow_front(ci: CanvasItem) -> void:
	if not _anim():
		return
	var t := _tt()
	var c := center()
	_draw_particles(ci, t, true)
	# rozbłysk odsłonięcia – stonowany: R 340 (≈ 25 % pola), pełny przez 2 klatki, gaśnie 0,1 s
	if t >= T_BREAK:
		var k := 0.45 * (1.0 - _seg(t, T_BREAK + 0.034, T_BREAK + 0.134))
		if k > 0.0:
			_glow(ci, c + _card_off, Vector2(340, 340), Color(Pal.BONE, k))
	if _out_t >= 0.28:  # zapadnięcie w punkt
		_glow(ci, c, Vector2(340, 340), Color(Pal.BONE_SHADE, 0.25 * (1.0 - _xs(0.28, 0.42))))


## Sopel krwi z krawędzi napisu: rośnie (0…0,7), odrywa się kropla i spada (0,7…1).
func _drip(ci: CanvasItem, at: Vector2, u: float) -> void:
	if u < 0.7:
		_put(ci, "drip", at, Vector2(1.0, 0.15 + 0.85 * pow(u / 0.7, 1.6)))
		return
	var g := (u - 0.7) / 0.3
	_put(ci, "drip", at, Vector2(1.0, 0.15 + 0.2 * (1.0 - g)))
	var fall := Vector2(0, 40.0 + 260.0 * g * g)
	_put(ci, "p_drop", at + fall, Vector2(1.0, 1.0 + 0.6 * g), 0.0, Color(Color.WHITE, 1.0 - 0.8 * g))


## Dym: kłąb `fx_smoke` rozciągnięty na kompozycję, dryf modulo ±60 px – dwie kopie przesunięte o pół okresu
## z przenikaniem (bez skoku przy zawinięciu).
func _smoke(ci: CanvasItem, at: Vector2, sz: Vector2, col: Color, speed: Vector2) -> void:
	if col.a <= 0.0:
		return
	var per := 120.0 / speed.length()
	for h in 2:
		var ph := fposmod(_t / per + 0.5 * h, 1.0)
		var off := speed.normalized() * (ph * 120.0 - 60.0)
		_put(ci, "fx_smoke", at + off, sz / 256.0, 0.0, Color(col, col.a * sin(PI * ph)))


## Linie pędu (anime): wąskie kliny zbiegające do `at`, losowane co 2 klatki (30/s).
func _speed_lines(ci: CanvasItem, at: Vector2, t: float, n: int, rr: Vector2, col: Color, seed: int,
		ww: Vector2) -> void:
	if col.a <= 0.0:
		return
	var fr := int(t * 30.0)
	for i in n:
		var b := seed * 100003 + fr * 1009 + i * 31
		var a := _hf(b) * TAU
		var r0 := rr.x * (1.0 + 0.4 * _hf(b + 1))
		var r1 := rr.y * (0.8 + 0.2 * _hf(b + 2))
		var w := lerpf(ww.x, ww.y, _hf(b + 3))
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(a) * r0,
				at + Vector2.from_angle(a - w / r1) * r1, at + Vector2.from_angle(a + w / r1) * r1]), col)


## „Ogranicz ruch”: obraz spoczynku w C, przenikanie.
func _draw_static(ci: CanvasItem, c: Vector2) -> void:
	if not Settings.reduce_motion:
		return
	var a := clampf(_t / ReelBonusTime.RM_BANNER_S, 0.0, 1.0)
	if _out_t >= 0.0:
		a *= 1.0 - clampf(_out_t / ReelBonusTime.RM_BANNER_S, 0.0, 1.0)
	if _panel_tex != null and _tex.get(_lk("title_big")) != null:  # v7: kadr, światło i napis w spoczynku
		ci.modulate.a = a
		_draw_light(ci, c + _card_off, T_LOOP + 0.5, 1.0)
		ci.draw_set_transform_matrix(_rest_xf())
		_draw_panel(ci)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		_word(ci, "title_small", c + _small_off, Vector2.ONE, Color.WHITE)
		_word(ci, "title_big", c + _big_off, Vector2.ONE, Color.WHITE)
	elif _tex.get(_lk("static")) != null:
		_put(ci, _lk("static"), c, Vector2.ONE, 0.0, Color(Color.WHITE, a))
	else:
		_draw_fallback(ci, c, a)


## Zastępnik bez części: napis fontem (przenikanie).
func _draw_fallback(ci: CanvasItem, c: Vector2, alpha := -1.0) -> void:
	if _font == null:
		return
	var a := alpha if alpha >= 0.0 else clampf(_t / 0.3, 0.0, 1.0) * (1.0 - _xs(0.0, 0.3))
	_text(ci, c + _small_off, tr("HUD_REEL_BONUS_BANNER_SMALL"), FB_SMALL, Color(Pal.BONE_SHADE, a))
	_text(ci, c + _big_off, tr("HUD_REEL_BONUS_BANNER_BIG"), FB_BIG, Color(Pal.BONE, a))


func _text(ci: CanvasItem, at: Vector2, txt: String, fs: int, col: Color) -> void:
	var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := at + Vector2(-w * 0.5, fs * 0.36)
	ci.draw_string_outline(_font, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, fs / 8), Color(Pal.BLOOD, col.a))
	ci.draw_string(_font, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# --- cząstki (zapis analityczny: p = p0 + v·t + ½·g·t², gaśnięcie od 55 % życia) ---

func _build_fx() -> void:
	var land := _card_off + Vector2(0, 165)
	_burst(T_LAND, land, 26, &"p_chip", Pal.FLESH_DARK, [520.0, 0.7, 4.0, 1200.0, 190, 350, 0.0, 100.0])
	_burst(T_LAND, land, 30, &"p_ash", Pal.ASH_LIGHT, [300.0, 1.0, 3.0, 120.0, 200, 340, 2.5, 110.0])
	_burst(T_BREAK, _card_off, 70, &"p_ember", Pal.BONE, [900.0, 1.1, 2.6, 300.0, 0, 360, 1.8, 60.0])
	_burst(T_BREAK, _card_off, 46, &"p_drop", Pal.BONE, [1000.0, 1.0, 4.5, 1600.0, 0, 360, 0.6, 50.0])
	var under := _big_off + Vector2(0, 40)
	_burst(T_TITLE, under, 24, &"p_ash", Pal.FLESH_DARK, [420.0, 0.9, 3.5, 150.0, 190, 350, 2.0, 200.0])
	_burst(T_TITLE, _big_off, 24, &"p_drop", Pal.BONE, [700.0, 0.9, 3.5, 1500.0, 200, 340, 0.8, 180.0])
	# pętla: żar unosi się spod napisu (~18/s), popiół opada nad kartą (~9/s) – okresowo, bez końca
	for i in 36:
		var life := _rf(1.2, 2.0)
		_parts.append({"t0": _rf(0.9, 2.9), "per": life + _rf(0.2, 0.6), "p": Vector2(_rf(-330, 330), _rf(90, 310)),
				"v": Vector2(_rf(-15, 15), _rf(-110, -50)), "life": life, "key": &"p_ember",
				"col": Pal.BONE if i % 3 else Pal.BLOOD, "size": _rf(1.4, 2.6), "g": -10.0, "drag": 0.0, "rot": 0.0,
				"vr": 0.0})
	# v7: żar unosi się wokół kadru (~25/s, większy) – iskry jak w makiecie
	for i in 48:
		var life := _rf(1.0, 1.8)
		var ang := _rf(0.0, TAU)
		_parts.append({"t0": _rf(0.85, 2.85), "per": life + _rf(0.1, 0.5),
				"p": _card_off + Vector2(cos(ang) * _rf(260, 420), sin(ang) * _rf(150, 260)),
				"v": Vector2(_rf(-30, 30), _rf(-170, -80)), "life": life, "key": &"p_ember",
				"col": Pal.BONE if i % 4 == 0 else Pal.ALARM, "size": _rf(2.6, 4.6), "g": -20.0, "drag": 0.0,
				"rot": 0.0, "vr": 0.0})
	for i in 20:
		var life := _rf(1.5, 2.4)
		_parts.append({"t0": _rf(0.6, 2.8), "per": life + _rf(0.1, 0.4), "p": Vector2(_rf(-420, 420), _rf(-390, -170)),
				"v": Vector2(_rf(-20, 20), _rf(20, 50)), "life": life, "key": &"p_ash", "col": Pal.ASH_LIGHT,
				"size": _rf(2.0, 3.5), "g": 8.0, "drag": 0.0, "rot": _rf(0, 6), "vr": _rf(-3, 3)})
	# ogniwa (link_a / link_b naprzemiennie) i odłamki po pęknięciu łańcuchów (względem C)
	for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1)]:
		var p0 := _card_off - CHAIN_END * d
		var p1 := _card_off + CHAIN_END * d
		var n := int((p1 - p0).length() / LINK_STEP)
		for i in n + 3:
			var p := p0.lerp(p1, float(i) / n) if i < n else _card_off + Vector2(_rf(-60, 60), _rf(-80, 80))
			var dd := p - _card_off
			var v := dd / (dd.length() + 1.0) * _rf(500, 1100) + Vector2(_rf(-80, 80), -_rf(150, 400))
			var key := ("link_a" if i % 2 == 0 else "link_b") if i < n else "shard_%d" % (i % 4)
			_links.append({"p": p, "v": v, "key": key, "r0": rad_to_deg((p1 - p0).angle()), "vr": _rf(-900, 900)})


## Wybuch cząstek: m = [prędkość, życie, rozmiar, grawitacja, kąt od, kąt do, opór, rozrzut].
func _burst(t0: float, at: Vector2, n: int, key: StringName, col: Color, m: Array) -> void:
	for i in n:
		var a := deg_to_rad(_rf(float(m[4]), float(m[5])))
		var jit := float(m[7])
		_parts.append({"t0": t0 + _rf(0, 0.03), "per": 0.0, "p": at + Vector2(_rf(-jit, jit), _rf(-jit, jit)),
				"v": Vector2.from_angle(a) * float(m[0]) * _rf(0.35, 1.0), "life": float(m[1]) * _rf(0.6, 1.0),
				"key": key, "col": col, "size": float(m[2]) * _rf(0.6, 1.2), "g": float(m[3]), "drag": float(m[6]),
				"rot": _rf(0, 6.28), "vr": _rf(-12, 12)})


## Cząstki: `add` – żar (`p_ember`, warstwa addytywna), inaczej popiół, odłamki, krople.
func _draw_particles(ci: CanvasItem, t: float, add: bool) -> void:
	var c := center()
	var live := _live()
	for p in _parts:
		var key: StringName = p["key"]
		if (key == &"p_ember") != add:
			continue
		if _blast and float(p["per"]) <= 0.0 and float(p["t0"]) < T_BREAK - 0.01:
			continue  # z wybuchu – bez odłamków wbicia karty
		var per: float = p["per"]
		var u := t - float(p["t0"])
		if u < 0.0:
			continue
		if per > 0.0:
			u = fposmod(u, per)
		var life: float = p["life"]
		if u > life:
			continue
		var dr: float = p["drag"]
		var kk := (1.0 - exp(-dr * u)) / dr if dr > 0.0 else u
		var v: Vector2 = p["v"]
		var pos := c + (p["p"] as Vector2) + v * kk + Vector2(0, 0.5 * float(p["g"]) * u * u)
		var fade := (1.0 - _seg(u, life * 0.55, life)) * (live if per > 0.0 else 1.0)
		var sz: float = p["size"]
		var col := Color(p["col"] as Color, fade)
		match key:
			&"p_ember":
				var s0 := sz / 2.6 * (0.5 + 0.5 * fade)
				_put(ci, "p_ember", pos, Vector2(s0, s0), 0.0, col)
			&"p_drop":
				var vel := v * (exp(-dr * u) if dr > 0.0 else 1.0) + Vector2(0, float(p["g"]) * u)
				var s0 := sz / 4.5
				var st := clampf(vel.length() * 0.0012, 1.0, 2.2)
				_put(ci, "p_drop", pos, Vector2(s0, s0 * st), rad_to_deg(vel.angle()) - 90.0, col)
			_:
				var s0 := sz / (3.0 if key == &"p_ash" else 4.0)
				_put(ci, key, pos, Vector2(s0, s0), rad_to_deg(float(p["rot"]) + float(p["vr"]) * u), col)


# --- wstrząs, pomocnicze ---

func _shake() -> Vector2:
	if not Settings.screen_shake or Settings.reduce_motion or not _anim():
		return Vector2.ZERO
	var t := _tt()
	var s := Vector2.ZERO
	if t >= T_TITLE:
		s += Vector2(12.0 * _spring(t - T_TITLE, 9.0, 14.0), 16.0 * _spring(t - T_TITLE + 0.02, 7.0, 14.0))
	for e: Vector2 in [Vector2(T_LAND, 22.0), Vector2(T_BREAK, 12.0)]:
		if t >= e.x and not (_blast and e.x == T_LAND):
			s += Vector2(e.y * 0.6 * _spring(t - e.x, 9.0, 12.0), e.y * _spring(t - e.x + 0.01, 8.0, 12.0))
	return s


## Deterministyczny los kosmetyki (LCG na stanie instancji – bez globalnego RNG).
func _rf(a: float, b: float) -> float:
	_rs = (_rs * 1103515245 + 12345) & 0x7fffffff
	return a + (b - a) * float(_rs) / 2147483647.0


static func _hf(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 78.233) * 43758.5453
	return x - floorf(x)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0) if b > a else (1.0 if t >= a else 0.0)


static func _ocub(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


static func _icub(u: float) -> float:
	return u * u * u


static func _oquint(u: float) -> float:
	return 1.0 - pow(1.0 - u, 5.0)


static func _oback(u: float, s := 1.4) -> float:
	var v := u - 1.0
	return v * v * ((s + 1.0) * v + s) + 1.0


static func _iback(u: float, s := 1.6) -> float:
	return u * u * ((s + 1.0) * u - s)


## Ciężka sprężyna: 0 przed uderzeniem, potem gasnące drgania.
static func _spring(t: float, freq: float, damp: float) -> float:
	if t < 0.0:
		return 0.0
	return exp(-damp * t) * cos(TAU * freq * t)
