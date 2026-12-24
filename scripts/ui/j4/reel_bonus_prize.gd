# ReelBonusPrize – wygrana z bonusu na środku pola gry („KREW! / DUSZE! / PIASEK! / ZDOBYTO SCHEMAT! / JACKPOT!”
# + stempel „TRÓJKA!”), życzenie autora 17.12.2026: „na środku ekranu wygrana z bonusu, epickie animacje jak
# w poprzednich” – ta sama zasada co Wielki Strzał (ReelBigShot): przyciemnienie pola, klatki uderzeniowe na cały
# ekran, wbicie ikony i napisu z hit-stopem i wstrząsem, pętla (promienie, plan / korona cierni), topnienie.
# Kontrakt taśm, zaczepy i oś czasu: art/anim_v3/reels_bonus_src/nagroda/README.md (wpisy `reel_prize_*`).
# Jedno ogłoszenie na spin – najlepsza nagroda (jackpot > schemat > piasek > krew/dusze wg kwoty); „+N” = suma
# zasobu z `total` (schemat – nazwa odblokowanej Maszyny). Miejsce w osi spinu: ReelBonusTime (prize_t0, po
# pokazach na bębnach, przed plakietką sumy); czas podaje ReelBonusReels.advance (update), klik przyspiesza do
# wyjścia. UI nic nie liczy – kwoty z payloadu `reels_bonus_spun`.
# Warstwy w Piwnicy wokół panelu: „pod” (przyciemnienie, promienie, plan, korona, ikona, napis, stempel, liczba –
# Label fontem gry) i „nad” (błysk, klatki uderzeniowe na cały viewport z tłem pod spodem przy aspect=expand).
# „Ogranicz ruch”: bez uderzeń, wbić, wstrząsu, błysku i hit-stopu – kl. 0 pętli, promienie 0,55, liczba od razu,
# wejście/wyjście zanikiem. Taśmy tylko bieżącego języka, wczytywane w tle od wyniku spinu, zwalniane po pokazie.
# v2 (17.12.2026, uwaga autora „obrazki dokładniejsze, mniej pikselowe, ładniejsze animacje”): filtr warstw z manifestu
# (`filter` wpisów – taśmy v2 Animatora to ilustracje `linear`, rozmiar z `display_scale`), winieta schodkowa w
# tokenach + plama światła w kolorze rodzaju za ikoną, chwile hit-stopu/wstrząsu/błysku z `hit_frame` taśm `*_in`,
# liczba 64 px z „pęknięciem” na końcu doliczania, napis zapasowy Labelem `tr()` (gdy brak taśmy napisu), a na wyjściu
# ikona LECI do celu w panelu: schemat → zakładka MACHINES (PanelTabs), piasek → licznik klepsydry (HourglassNiche),
# krew/dusze → liczniki ResourceRowJ4 – pozycje z węzłów, nie na sztywno; w celu błysk i obwódka.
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
const RANK := {"jackpot": 4, "schematic": 3, "sand": 2, "blood": 1, "souls": 1}
const RES_KINDS := ["blood", "souls", "sand"]
const DIM_OUT_S := 0.15
const RM_FADE_S := 0.15
const RM_RAYS_A := 0.55
const SND_PEAK_S := 0.30  # kulminacja plików reel_bonus_win_* (README audio)
const SND_LATE_S := 0.25
const NUM_FONT := 64
const NAME_FONT := 40
const MULT_FONT := 32
const NUM_OUTLINE := 8
const NUM_SHADOW := Vector2i(0, 6)
const MULT_OFF := Vector2(0, 60)
const TAG_HIT_S := 2.0 / 30.0
const FLASH_OUT_S := 0.10
const TITLE_FONT := 64
const TITLE_KEYS := {"blood": "HUD_REEL_PRIZE_TITLE_BLOOD", "souls": "HUD_REEL_PRIZE_TITLE_SOULS",
	"sand": "HUD_REEL_PRIZE_TITLE_SAND", "schematic": "HUD_REEL_PRIZE_TITLE_SCHEMATIC",
	"jackpot": "HUD_REEL_PRIZE_TITLE_JACKPOT"}
## środek napisu zapasowego i liczby pod nim (px szkicu, jak zaczep T w README nagrody)
const TITLE_POS := Vector2(699, 694)
const NUM_BELOW := 96.0
## skok napisu zapasowego (Label) – skala w kolejnych tikach 30 fps od wejścia; wbicie = TITLE_HIT_I
const TITLE_SLAM := [1.55, 1.22, 0.92, 1.07, 1.02, 0.98, 1.0]
const TITLE_HIT_I := 2
const BUMP_K := [1.12, 1.08, 1.04, 1.0]
const NUM_POP_S := 0.18
const NUM_POP_K := 0.22
## winieta: schodki od krawędzi pola (bez gradientu) – liczba, szerokość (px), dodatkowe krycie przy krawędzi
const VIG_STEPS := 6
const VIG_W := 56.0
const VIG_A := 0.30
## plama światła za ikoną (koła schodkowo, kolor rodzaju)
const SPOT_R := [360.0, 270.0, 190.0]
const SPOT_A := 0.07
## lot ikony do celu w panelu (od chwili `out`): zamach, lot (łuk w górę), błysk w celu
const FLY_S := 0.34
const FLY_WIND := 0.18
const FLY_K_END := 0.22
const FLY_ARC := -220.0
const FLY_TRAIL := 4
const POP_S := 0.16
const LAND_SHAKE := [3.0, 0.12]
## Oś czasu pokazu (s, czas animacji; README „Oś czasu”). shakes: [t, px, s]; holds: [t, s] (hit-stop).
const TL := {
	"normal": {"dim": 0.60, "dim_in": 0.15, "impacts": [0.10], "icon": 0.17, "title": 0.55, "num": 0.87,
		"count": 0.40, "tag": 1.05, "out": 2.55, "end": 3.05, "rays": 0.8, "rays_in": 0.2, "rays_out": 0.3,
		"bumps": [], "holds": [[0.17, 0.08]], "shakes": [[0.17, 8.0, 0.25], [0.62, 5.0, 0.2]],
		"flash": [0.62, 0.25], "tag_shake": [3.0, 0.2], "num_shake": [2.0, 0.15], "bump_shake": [0.0, 0.0]},
	"jackpot": {"dim": 0.70, "dim_in": 0.15, "impacts": [0.15, 0.90], "icon": 0.22, "title": 0.97, "num": 1.30,
		"count": 0.60, "tag": 1.45, "out": 3.95, "end": 4.55, "rays": 1.0, "rays_in": 0.2, "rays_out": 0.4,
		"bumps": [1.90, 2.50, 3.10], "holds": [[1.04, 0.10]], "shakes": [[0.22, 12.0, 0.4], [1.04, 10.0, 0.3]],
		"flash": [1.04, 0.35], "tag_shake": [3.0, 0.2], "num_shake": [2.0, 0.15], "bump_shake": [4.0, 0.15]},
}
## Oś czasu v2 – przedmioty-ilustracje (`reel_prize_v2_*`, nagroda/gen_v2.py `timeline()`): wejście z głębi od t=icon
## (wbicie kl. 7), [schemat: rozwinięcie `open` → pętla `loop`], wyjście w żeton (`out`, 16 kl.), lot żetonu
## `fly` … `arrive` (taśma fly_<r>), przybycie (arrive_<r>, 12 kl.); przyciemnienie gaśnie od `dim_out_at`.
## Napisy, liczba i stempel trójki jak v1.
const TL_V2 := {
	"normal": {"dim": 0.60, "dim_in": 0.15, "impacts": [0.167], "icon": 0.0, "rays_in_at": 0.233, "title": 0.55,
		"num": 0.87, "count": 0.40, "tag": 1.05, "out": 2.55, "fly": 3.083, "fly_s": 0.45, "arrive": 3.533,
		"end": 3.933, "dim_out_at": 3.083, "rays": 0.85, "rays_in": 0.2, "rays_out": 0.3, "bumps": [],
		"holds": [[0.233, 0.08]], "shakes": [[0.233, 8.0, 0.25], [0.62, 5.0, 0.2]], "flash": [0.62, 0.25],
		"tag_shake": [3.0, 0.2], "num_shake": [2.0, 0.15], "bump_shake": [0.0, 0.0]},
	"schematic": {"dim": 0.60, "dim_in": 0.15, "impacts": [0.167], "icon": 0.0, "rays_in_at": 0.233, "open": 0.667,
		"loop": 1.467, "big_hit": 1.067, "title": 0.55, "num": 0.87, "count": 0.40, "tag": 1.05, "out": 2.95, "fly": 3.483,
		"fly_s": 0.5, "arrive": 3.983, "end": 4.383, "dim_out_at": 3.483, "rays": 0.85, "rays_in": 0.2,
		"rays_out": 0.3, "bumps": [], "holds": [[0.233, 0.08]], "shakes": [[0.233, 8.0, 0.25], [0.733, 3.0, 0.12],
		[1.067, 7.0, 0.24]], "flash": [1.067, 0.22], "tag_shake": [3.0, 0.2],
		"num_shake": [2.0, 0.15], "bump_shake": [0.0, 0.0]},
	"jackpot": {"dim": 0.70, "dim_in": 0.15, "impacts": [0.217, 0.90], "icon": 0.05, "rays_in_at": 0.283,
		"title": 0.97, "num": 1.30, "count": 0.60, "tag": 1.45, "out": 3.95, "end": 4.583, "dim_out_at": 4.383,
		"rays": 1.0, "rays_in": 0.2, "rays_out": 0.4, "bumps": [1.90, 2.50, 3.10],
		"holds": [[0.283, 0.06], [1.04, 0.10]], "shakes": [[0.283, 12.0, 0.4], [1.04, 10.0, 0.3]],
		"flash": [1.04, 0.35], "tag_shake": [3.0, 0.2], "num_shake": [2.0, 0.15], "bump_shake": [4.0, 0.15]},
}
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
var res_row: ResourceRowJ4
var niche: HourglassNiche

var _frames := ReelBonusFrames.new()
var _under: Control  # przyciemnienie, winieta, promienie, przedmiot (filtr z taśmy przedmiotu)
var _under_px: Control  # napis, stempel trójki, liczby (piksel – Nearest)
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
var _num: Label
var _mult: Label
var _title: Label  # napis zapasowy (tylko gdy brak taśmy title_*)
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false
var _p: Dictionary = {}  # pokaz z pick() + "text" (nazwy Maszyn)
var _tl: Dictionary = {}
var _ids: Dictionary = {}  # klucz → id wpisu
var _v2 := false  # przedmioty-ilustracje v2 (reel_prize_v2_*)
var _impact_bg: Array[Color] = []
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
	_under_px = _layer(parent, "PrizeUnderPx", _draw_under_px)
	_big_l = _layer(parent, "PrizeBig", func() -> void: pass)
	_fly = _layer(parent, "PrizeFly", _draw_fly)
	_over = _layer(parent, "PrizeOver", _draw_over)
	if host != null:
		for l: Control in [_dim_l, _light_l, _under, _under_px, _big_l]:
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
	_title = _label(TITLE_FONT)
	_num = _label(NUM_FONT)
	_mult = _label(MULT_FONT)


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


func _label(font: int) -> Label:
	var l := UiBits.label("", &"LabelTitle", Pal.BONE_SHADE)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", font)
	l.add_theme_constant_override(&"outline_size", NUM_OUTLINE)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID)
	l.add_theme_constant_override(&"shadow_offset_x", NUM_SHADOW.x)
	l.add_theme_constant_override(&"shadow_offset_y", NUM_SHADOW.y)
	l.visible = false
	_under_px.add_child(l)
	return l


# --- wybór i długość (statyczne – ReelBonusTime) ---

## Najlepsza nagroda spinu: {kind, sym, res, value, ids, triple, mult}; {} – brak nagrody do ogłoszenia.
static func pick(p: Dictionary) -> Dictionary:
	var tot: Dictionary = p.get("total", {})
	var jack := bool(p.get("jackpot", false))
	var best := {}
	var best_rank := -1
	var best_amt := -1.0
	for pr: Variant in p.get("prizes", []):
		var d := pr as Dictionary
		var res := str(d.get("res", ""))
		var kind := ""
		if jack:
			kind = "jackpot"
		elif res == "schematic" and not (d.get("ids", []) as Array).is_empty():
			kind = "schematic"
		elif RES_KINDS.has(res):
			kind = res
		else:
			continue
		var rank := int(RANK[kind])
		var amt := float(d.get("amount", 0.0))
		if rank > best_rank or (rank == best_rank and amt > best_amt):
			best_rank = rank
			best_amt = amt
			best = {"kind": kind, "sym": str(d.get("sym", "")), "res": res, "mult": float(d.get("mult", 1.0))}
	if best.is_empty():
		return {}
	var r := str(best["res"])
	best["value"] = float((tot.get("schematics", []) as Array).size()) if best["kind"] == "schematic" \
		else float(tot.get(r, 0.0))
	best["ids"] = (tot.get("schematics", []) as Array).duplicate()
	best["triple"] = bool(p.get("triple", false)) or jack
	return best


static func _tl_of(pr: Dictionary) -> Dictionary:
	var k := str(pr.get("kind", ""))
	if is_v2(k):
		return TL_V2[k if k == "jackpot" or k == "schematic" else "normal"]
	return TL["jackpot" if k == "jackpot" else "normal"]


## Czy są taśmy v2 (przedmioty-ilustracje) dla rodzaju nagrody.
static func is_v2(kind: String) -> bool:
	return UiAssets.has(StringName(V2 + "icon_%s_loop" % kind))


## Czas pokazu w osi spinu (s rzeczywiste: oś + hit-stopy + gaśnięcie przyciemnienia).
static func length_s(pr: Dictionary) -> float:
	if pr.is_empty():
		return 0.0
	var tl := _tl_of(pr)
	if Settings.reduce_motion:
		return float(tl["end"])
	return _real(tl, float(tl["end"])) + (0.0 if tl.has("dim_out_at") else DIM_OUT_S)


## Czas animacji → czas rzeczywisty (hit-stopy przed `t` wydłużają oś).
static func _real(tl: Dictionary, t: float) -> float:
	var r := t
	if Settings.reduce_motion:
		return r
	for h: Array in tl["holds"]:
		if t > float(h[0]):
			r += float(h[1])
	return r


# --- przebieg ---

## Wynik spinu znany – wczytanie taśm w tle (tylko bieżący język).
func prepare(pr: Dictionary, names: Dictionary) -> void:
	stop()
	if pr.is_empty():
		return
	_p = pr.duplicate()
	_v2 = is_v2(str(pr["kind"]))
	_tl = _tl_of(pr).duplicate(true)
	var parts: Array[String] = []
	for id: Variant in pr.get("ids", []):
		if names.has(str(id)):
			parts.append(str(names[str(id)]))
	_p["text"] = " · ".join(parts)
	_build_ids(str(pr["kind"]), ReelBonusBanner.lang_now())
	_big_on = _v2 and _tl.has("big_hit") and BigEventFx.available() \
		and UiAssets.has_file(StringName(BigEventFx.ID_GLYPHS % "white"))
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
		var title := tr(str(TITLE_KEYS[str(pr["kind"])]))
		_diag_on = _diag != null and BigEventDiagTitle.available() and _diag.set_text(title)
		_big.set_texts("" if _diag_on else title, "")
		for id: Variant in pr.get("ids", []):
			if _ink_id == &"" and UiAssets.has_file(StringName(INK_ID % str(id))):
				_ink_id = StringName(INK_ID % str(id))
				_machine = StringName(str(id))
	if not _v2:
		_patch_hits()
	_frames.request(_ids.values())


## Chwile uderzeń z taśm: wbicie ikony = `icon` + hit_frame/fps wpisu `icon_in`, wbicie napisu = `title` + hit_frame
## wpisu `title_in` (taśmy v2 mogą mieć inne klatki uderzenia niż szkic). Długość osi się nie zmienia (te same
## hit-stopy), więc ReelBonusTime liczy ją statycznie z TL.
func _patch_hits() -> void:
	var ih := float(_tl["icon"]) + _hit_s("icon_in")
	var th := float(_tl["title"]) + (_hit_s("title_in") if _ids.has("title_in") else TITLE_HIT_I / 30.0)
	var jack := str(_p["kind"]) == "jackpot"
	(_tl["holds"] as Array)[0][0] = th if jack else ih
	var sh: Array = _tl["shakes"]
	sh[0][0] = ih
	sh[1][0] = th
	(_tl["flash"] as Array)[0] = th


func _hit_s(key: String) -> float:
	if not _ids.has(key):
		return 0.0
	var e := UiAssets.entry(_id(key))
	return float(e.get("hit_frame", 0)) / maxf(1.0, float(e.get("fps", 30)))


func _build_ids(k: String, l: String) -> void:
	_ids.clear()
	var want := {
		"impact": "reel_prize_impact_%s" % k, "icon_in": "reel_prize_icon_%s_in" % k,
		"icon_loop": "reel_prize_icon_%s_loop" % k, "icon_out": "reel_prize_icon_%s_out" % k,
		"title_in": "reel_prize_title_%s_in_%s" % [k, l], "title_loop": "reel_prize_title_%s_loop_%s" % [k, l],
		"title_out": "reel_prize_title_%s_out_%s" % [k, l],
		"rays": "reel_prize_rays_souls_loop" if k == "souls" else "reel_prize_rays_red_loop",
	}
	if k == "jackpot":
		want["bump"] = "reel_prize_title_jackpot_bump_%s" % l
		for s in ["in", "loop", "out"]:
			want["ring_" + s] = "reel_prize_ring_jackpot_%s" % s
	if k == "schematic":
		for s in ["in", "loop", "out"]:
			want["plate_" + s] = "reel_prize_plate_schematic_%s" % s
	if bool(_p.get("triple", false)):
		for s in ["in", "loop", "out"]:
			want["tag_" + s] = "reel_prize_tag_triple_%s_%s" % [s, l]
	if _v2:
		_v2_ids(k, want)
	for key: String in want:
		var id := StringName(str(want[key]))
		if UiAssets.has(id):
			_ids[key] = id


## v2: przedmiot, uderzenie, promienie, lot i przybycie z `reel_prize_v2_*` (napisy/stempel zostają z v1); schemat –
## nakładka tuszu pierwszej odblokowanej Maszyny (`ink_<maszyna>_*`, ta sama klatka co pergamin).
func _v2_ids(k: String, want: Dictionary) -> void:
	# przedmiot jest bohaterem: napis v1 (piksel ×6) zastępuje mniejszy Label `tr()` ze skokiem (_update_title)
	for key in ["ring_in", "ring_loop", "ring_out", "plate_in", "plate_loop", "plate_out", "bump", "title_in",
			"title_loop", "title_out"]:
		want.erase(key)
	want["impact"] = V2 + "impact_%s" % k
	for s in ["in", "loop", "out"]:
		want["icon_" + s] = V2 + "icon_%s_%s" % [k, s]
	var tone := "souls" if k == "souls" else ("red" if k == "blood" or k == "jackpot" else "warm")
	want["rays"] = V2 + "rays_%s_loop" % tone
	want["static"] = V2 + "static_%s" % k
	want["fly"] = V2 + "fly_%s" % k
	want["arrive"] = V2 + "arrive_%s" % k
	if k == "schematic":
		want["open"] = V2 + "icon_schematic_open"
		for id: Variant in _p.get("ids", []):
			if UiAssets.has(StringName(V2 + "ink_%s_loop" % str(id))):
				for s in ["open", "loop", "out"]:
					want["ink_" + s] = V2 + "ink_%s_%s" % [str(id), s]
				break


## Chwila pokazu `a` (s rzeczywiste od jego startu; wołane co klatkę z ReelBonusReels.advance).
func update(a: float) -> void:
	if _p.is_empty() or a < 0.0:
		return
	if a >= length_s(_p):
		stop()
		return
	if not _active:
		_begin()
	_a = a
	_sounds()
	_apply_shake()
	_update_labels()
	_dim_l.queue_redraw()
	_under.queue_redraw()
	_under_px.queue_redraw()
	_fly.queue_redraw()
	_over.queue_redraw()


func _begin() -> void:
	_active = true
	_skip = false
	_snd.clear()
	_px = panel.position.x
	for id: Variant in _ids.values():
		_frames.get_sf(StringName(str(id)))
	# filtr warstw z manifestu: taśmy v2 – ilustracje `linear`; szkic – `nearest` (×6)
	_under.texture_filter = _filt("icon_loop")
	_under_px.texture_filter = _filt("title_loop")
	_fly.texture_filter = _filt("fly" if _ids.has("fly") else "icon_loop")
	_over.texture_filter = _filt("impact")
	_impact_bg.clear()
	for i in 2:
		var tex := _frames.frame_n(_id("impact"), i)
		var img := tex.get_image() if tex != null and not Settings.reduce_motion else null
		_impact_bg.append(img.get_pixel(0, 0) if img != null else (Pal.BONE if i == 0 else Pal.VOID_DEEP))
	_under.visible = true
	_under_px.visible = true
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
	for n: CanvasItem in [_under, _under_px, _fly, _over, _num, _mult, _title, _dim_l, _light_l, _big_l, _ink, _card]:
		if n != null:
			n.visible = false
	_big.hide()
	_big_on = false
	if _diag != null:
		_diag.visible = false
	_diag_on = false


## Klik w trakcie pokazu – przeskok do wyjścia (ReelBonusReels przesuwa czas o skip_to()).
func take_skip() -> bool:
	var s := _skip
	_skip = false
	return s and _active


## Czas rzeczywisty wyjścia (od startu pokazu).
func skip_to() -> float:
	return _real(_tl, float(_tl["out"])) if not _tl.is_empty() else 0.0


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
	for h: Array in _tl["holds"]:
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
	var end := float(_tl["end"])
	return clampf(minf(_a / RM_FADE_S, (end - _a) / RM_FADE_S), 0.0, 1.0)


# --- dźwięk, wstrząs ---

func _sounds() -> void:
	if sfx == null:
		return
	var jack := str(_p["kind"]) == "jackpot"
	var win := "reel_bonus_win_%s" % ("jackpot" if jack else str(_p["sym"]))
	if Settings.reduce_motion:
		_cue(&"win", 0.0, func(a: float) -> void: sfx.play(win, SND_PEAK_S + a))
		return
	var imp := float((_tl["impacts"] as Array)[0])
	var lead := SND_PEAK_S - (float(_tl["icon"]) - imp)
	_cue(&"win", _real(_tl, imp), func(a: float) -> void: sfx.play(win, maxf(0.0, lead) + a))
	if jack:
		var slam := float(_tl["title"]) + 2.0 / 30.0
		_cue(&"huk", _real(_tl, slam), func(a: float) -> void: sfx.play("reel_big_shot", a))


func _cue(key: StringName, at: float, f: Callable) -> void:
	if _snd.has(key) or _a < at:
		return
	_snd[key] = true
	if _a - at < SND_LATE_S:
		f.call(_a - at)


func _shakes() -> Array:
	var out: Array = (_tl["shakes"] as Array).duplicate()
	var ns: Array = _tl["num_shake"]
	out.append([float(_tl["num"]) + float(_tl["count"]), ns[0], ns[1]])
	if bool(_p.get("triple", false)):
		var ts: Array = _tl["tag_shake"]
		out.append([float(_tl["tag"]) + TAG_HIT_S, ts[0], ts[1]])
	var bs: Array = _tl["bump_shake"]
	for b: Variant in _tl["bumps"]:
		out.append([float(b), bs[0], bs[1]])
	if _fly_on():
		out.append([float(_tl["out"]) + FLY_S, LAND_SHAKE[0], LAND_SHAKE[1]])
	elif _v2 and _ids.has("arrive"):
		out.append([float(_tl["arrive"]) + _hit_s("arrive"), LAND_SHAKE[0], LAND_SHAKE[1]])
	return out


func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	if Settings.screen_shake and not Settings.reduce_motion:
		var f := int(_a * 30.0)
		for s: Array in _shakes():
			var t0 := _real(_tl, float(s[0]))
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


# --- liczba „+N” / nazwa Maszyny, mnożnik trójki ---

func _update_labels() -> void:
	var rm := Settings.reduce_motion
	var t := _t()
	var out := float(_tl["out"])
	var al := _fade() if rm else clampf(1.0 - (t - out) / RM_FADE_S, 0.0, 1.0)
	var k := str(_p["kind"])
	var accent := _accent()
	var name_text := str(_p.get("text", ""))
	_update_big(t)
	_update_title(t, al, accent)
	var n0 := float(_tl["num"])
	var cnt := float(_tl["count"])
	var u := 1.0 if rm else clampf((t - n0) / cnt, 0.0, 1.0)
	_num.visible = (rm or t >= n0) and al > 0.0 and not _big_on
	if _num.visible:
		if k == "schematic" and name_text != "":
			_num.text = name_text
			_num.add_theme_font_size_override(&"font_size", NAME_FONT)
		else:
			var v := float(_p["value"]) * (1.0 - (1.0 - u) * (1.0 - u))
			var s := Hourglass.format_seconds(roundi(v)) if str(_p["res"]) == "sand" and k != "jackpot" \
				else UiBits.short_num(roundi(v))
			_num.text = tr("HUD_REEL_PRIZE_AMOUNT_FMT").format({"n": s})
			_num.add_theme_font_size_override(&"font_size", NUM_FONT)
		_num.add_theme_color_override(&"font_shadow_color", accent)
		_place(_num, _num_center())
		# „pęknięcie” liczby na końcu doliczania (skala całą chwilą, potem 1,0)
		var pa := t - (n0 + cnt)
		var pk := 1.0
		if not rm and pa >= 0.0 and pa < NUM_POP_S:
			pk = 1.0 + NUM_POP_K * (1.0 - pa / NUM_POP_S)
		elif not rm and t < n0 + 2.0 / 30.0:
			pk = 1.3
		_num.pivot_offset = _num.size * 0.5
		_num.scale = Vector2.ONE * pk
		_num.modulate.a = al
	var tag_hit := float(_tl["tag"]) + TAG_HIT_S
	_mult.visible = bool(_p.get("triple", false)) and float(_p.get("mult", 1.0)) > 1.0 and (rm or t >= tag_hit) \
		and al > 0.0 and _ids.has("tag_loop")
	if _mult.visible:
		_mult.text = tr("HUD_REEL_PRIZE_MULT_FMT").format({"n": str(roundi(float(_p["mult"])))})
		_mult.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
		_place(_mult, _pos("tag_loop") + MULT_OFF)
		_mult.modulate.a = al


func _accent() -> Color:
	var k := str(_p.get("kind", ""))
	return Pal.GRACE_DARK if k == "souls" else (Pal.FLESH_DARK if k == "sand" else Pal.SCAB)


## Duże wydarzenie (schemat v4): tytuł uderza w `big_hit`, światło od `rays_in_at`, wyjście od `out`.
func _update_big(t: float) -> void:
	if not _big_on:
		return
	if Settings.reduce_motion:
		_big.update(1000.0, 1000.0, 0.0, _fade())
		if _diag_on:
			_diag.update(1000.0, 0.0, _fade())
		return
	var out := float(_tl["out"])
	var ex := (t - out) / BIG_EXIT_S if t >= out else 0.0
	_big.update(t - float(_tl["big_hit"]), t - _rays_t0(), ex)
	if _diag_on:
		_diag.update(t - float(_tl["big_hit"]), ex)
	_big.update_blast(t - _blast_t())


## v6: chwila białego wybuchu (pierwsze uderzenie osi) – z niego wyskakuje zwój.
func _blast_t() -> float:
	return float((_tl["impacts"] as Array)[0])


## Napis zapasowy (Label, `tr()`): tylko gdy brak taśmy `title_*` – skok TITLE_SLAM, na wyjściu opada i gaśnie.
func _update_title(t: float, al: float, accent: Color) -> void:
	var t0 := float(_tl["title"])
	_title.visible = not _ids.has("title_loop") and (Settings.reduce_motion or t >= t0) and al > 0.0 and not _big_on
	if not _title.visible:
		return
	_title.text = tr(str(TITLE_KEYS.get(str(_p["kind"]), "HUD_REEL_PRIZE_TITLE_BLOOD")))
	_title.add_theme_color_override(&"font_shadow_color", accent)
	var c := _field(TITLE_POS)
	var k := 1.0
	if not Settings.reduce_motion:
		var i := int((t - t0) * 30.0)
		k = float(TITLE_SLAM[mini(i, TITLE_SLAM.size() - 1)])
		for b: Variant in _tl["bumps"]:  # jackpot: pulsy pod dźwięk
			var bi := int((t - float(b)) * 30.0)
			if bi >= 0 and bi < BUMP_K.size():
				k = float(BUMP_K[bi])
		var out := float(_tl["out"])
		if t >= out:
			c.y += 40.0 * clampf((t - out) / RM_FADE_S, 0.0, 1.0)
	_place(_title, c)
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * k
	_title.modulate.a = al


func _num_center() -> Vector2:
	var nc: Variant = UiAssets.entry(_id("title_loop")).get("number_center", null)
	if nc is Array and (nc as Array).size() == 2:
		return _field(Vector2(float(nc[0]), float(nc[1])))
	if not _ids.has("title_loop"):
		return _field(TITLE_POS + Vector2(0, NUM_BELOW))
	return _pos("title_loop") + Vector2(0, 130)


func _place(l: Label, c: Vector2) -> void:
	l.reset_size()
	l.position = (c - l.size * 0.5).round()


# --- rysowanie ---

func _dim() -> float:
	var dim := float(_tl["dim"])
	if Settings.reduce_motion:
		return dim * _fade()
	var off_r := _real(_tl, float(_tl.get("dim_out_at", _tl["end"])))
	return dim * minf(1.0, _a / float(_tl["dim_in"])) * clampf(1.0 - (_a - off_r) / DIM_OUT_S, 0.0, 1.0)


func _blit(ci: CanvasItem, key: String, tex: Texture2D, al := 1.0) -> void:
	if tex == null or al <= 0.0:
		return
	ReelBonusFrames.draw(ci, _id(key), tex, _pos(key), 1.0, false, Color(Color.WHITE, al))


## Wejście → pętla → wyjście jednej warstwy (`<base>_in/_loop/_out`) w czasie animacji `t`.
func _seq(ci: CanvasItem, base: String, t0: float, t: float, al := 1.0) -> void:
	if not _ids.has(base + "_loop") or t < t0:
		return
	var out := float(_tl["out"])
	if t >= out:
		if _ids.has(base + "_out"):
			_blit(ci, base + "_out", _frames.frame(_id(base + "_out"), t - out, false, true), al)
		return
	var a := t - t0
	var len_in := _frames.length(_id(base + "_in")) if _ids.has(base + "_in") else 0.0
	if a < len_in:
		_blit(ci, base + "_in", _frames.frame(_id(base + "_in"), a), al)
	else:
		_blit(ci, base + "_loop", _frames.frame(_id(base + "_loop"), a - len_in, true), al)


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
	var t0 := float(_tl["icon"])
	if t < t0:
		return
	# v6: do końca klatek uderzeniowych wybuchu zwoju nie widać – wyskakuje z wybuchu
	if _big_on and t < _blast_t() + 2.0 * BigEventFx.BLAST_FRAME_S:
		return
	var tape_ink := _ids.has("ink_loop") and _ink_id == &""  # taśmy tuszu animatora – gdy brak rysunku schem_ink
	var out := float(_tl["out"])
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
	var open0 := float(_tl.get("open", t0 + len_in))
	var loop0 := float(_tl.get("loop", t0 + len_in))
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
	var out := float(_tl["out"])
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
	var f := _num.get_theme_font(&"font", &"LabelLabel")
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
	var o := float(_tl.get("open", 0.0))
	var u := clampf((t - o - TILT_IN.x) / (TILT_IN.y - TILT_IN.x), 0.0, 1.0)
	var back := clampf((t - float(_tl["out"])) / TILT_OUT_S, 0.0, 1.0)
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
	var o := float(_tl.get("open", 0.0))
	var t0 := o + float(ev.get("ink_start", 10)) / 30.0
	var t1 := o + float(ev.get("ink_end", 21)) / 30.0
	var out := float(_tl["out"])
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


## Napis: wejście → pętla (jackpot: pulsy `bump`, po każdym pętla od kl. 0) → topnienie.
func _draw_title(t: float) -> void:
	var t0 := float(_tl["title"])
	var out := float(_tl["out"])
	if t < t0 or t >= out:
		_seq(_under_px, "title", t0, t)
		return
	var len_in := _frames.length(_id("title_in"))
	if t - t0 < len_in:
		_seq(_under_px, "title", t0, t)
		return
	var loop0 := t0 + len_in
	var blen := _frames.length(_id("bump"))
	for b: Variant in _tl["bumps"]:
		var bt := float(b)
		if t >= bt and t < bt + blen:
			_blit(_under_px, "bump", _frames.frame(_id("bump"), t - bt))
			return
		if t >= bt + blen:
			loop0 = bt + blen
	_blit(_under_px, "title_loop", _frames.frame(_id("title_loop"), t - loop0, true))


func _rays_t0() -> float:
	return float(_tl.get("rays_in_at", _tl["icon"]))


func _rays_alpha(t: float) -> float:
	var r0 := _rays_t0()
	if t < r0:
		return 0.0
	var a := float(_tl["rays"]) * minf(1.0, (t - r0) / float(_tl["rays_in"]))
	return a * clampf(1.0 - (t - float(_tl["out"])) / float(_tl["rays_out"]), 0.0, 1.0)


## Przyciemnienie pola gry i winieta (osobna warstwa – pod światłem dużego wydarzenia).
func _draw_dim() -> void:
	if not _active:
		return
	var d := _dim()
	if d > 0.0:
		_dim_l.draw_rect(Rect2(-_dim_l.size.x, -_dim_l.size.y, _px + _dim_l.size.x, _dim_l.size.y * 3.0),
			Color(Pal.VOID_DEEP, d))
		_draw_vignette(d / float(_tl["dim"]))


func _draw_under() -> void:
	if not _active:
		return
	if Settings.reduce_motion:
		_draw_static()
		return
	var t := _t()
	var n := _frames.count(_id("rays")) if not _big_on else 0
	if n > 0:
		var ri := int((t - _rays_t0()) * float(UiAssets.entry(_id("rays")).get("fps", 12)))
		_blit(_under, "rays", _frames.frame_n(_id("rays"), posmod(ri, n)), _rays_alpha(t))
	if _v2:
		_draw_item_v2(t)
		return
	var icon := float(_tl["icon"])
	_seq(_under, "plate", icon, t)
	_seq(_under, "ring", icon, t)
	if t < float(_tl["out"]) or not _fly_on():
		_seq(_under, "icon", icon, t)


func _draw_under_px() -> void:
	if not _active:
		return
	if Settings.reduce_motion:
		var al := _fade()
		for key: String in ["title_loop", "tag_loop"]:
			if _ids.has(key):
				_blit(_under_px, key, _frames.frame_n(_id(key), 0), al)
		return
	var t := _t()
	_draw_title(t)
	if bool(_p.get("triple", false)):
		_seq(_under_px, "tag", float(_tl["tag"]), t)


## Winieta schodkowa (pierścienie od krawędzi pola, bez gradientu) + plama światła w kolorze rodzaju za ikoną.
## `k` – postęp przyciemnienia 0…1.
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
	if not _ids.has("icon_loop") or _big_on:
		return
	var c := _pos("icon_loop")
	var t := _t()
	var sa := SPOT_A * k * clampf(1.0 - (t - float(_tl["out"])) / float(_tl["rays_out"]), 0.0, 1.0)
	if not Settings.reduce_motion:
		sa *= clampf((t - _rays_t0()) / float(_tl["rays_in"]), 0.0, 1.0)
	for r: float in SPOT_R:
		ci.draw_circle(c, r, Color(_accent(), sa))


func _draw_static() -> void:
	var al := _fade()
	if not _big_on:
		_blit(_under, "rays", _frames.frame_n(_id("rays"), 0), RM_RAYS_A * al)
	if _v2:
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
		return
	for key: String in ["plate_loop", "ring_loop", "icon_loop"]:
		if _ids.has(key):
			_blit(_under, key, _frames.frame_n(_id(key), 0), al)


func _draw_over() -> void:
	if not _active or Settings.reduce_motion:
		return
	var t := _t()
	var fl: Array = _tl["flash"]
	var fa := t - float(fl[0])
	if fa >= 0.0 and _a - _real(_tl, float(fl[0])) < FLASH_OUT_S:
		_over.draw_rect(_screen_rect(), Color(Pal.BONE, float(fl[1]) * (1.0 - (_a - _real(_tl, float(fl[0])))
			/ FLASH_OUT_S)))
	for imp: Variant in ([] if _big_on else _tl["impacts"]):  # v6: zamiast taśmy uderzenia – biały wybuch BigEventFx
		var a := t - float(imp)
		if a < 0.0:
			continue
		var i := int(a * 30.0)
		if i > 1:
			continue
		var tex := _frames.frame_n(_id("impact"), i)
		if tex == null:
			continue
		_over.draw_rect(_screen_rect(), _impact_bg[i] if i < _impact_bg.size() else Pal.VOID_DEEP)
		_over.draw_texture_rect(tex, Rect2(Vector2.ZERO, tex.get_size() * UiAssets.display_scale(_id("impact"))),
			false)


func _screen_rect(ci: CanvasItem = null) -> Rect2:
	var n := ci if ci != null else _over
	var vr := n.get_viewport_rect()
	var inv := n.get_global_transform_with_canvas().affine_inverse()
	return (inv * vr).grow(32.0)


# --- lot ikony do celu w panelu ---

## Lot rysowany kodem (v1: klatka pętli ikony leci i maleje); v2 ma własne taśmy żetonu (`fly`, `arrive`).
func _fly_on() -> bool:
	return not Settings.reduce_motion and not _v2 and _ids.has("icon_loop")


## Cel lotu w układzie warstwy `_fly` (z węzłów panelu): schemat → zakładka MACHINES, piasek → licznik klepsydry,
## krew/dusze → liczniki zasobów; brak węzła → środek panelu.
func _target() -> Vector2:
	var g := Vector2.INF
	var res := "schematic" if str(_p["kind"]) == "schematic" else str(_p.get("res", ""))
	match res:
		"schematic":
			var tabs: PanelTabs = panel.call("tabs") if panel.has_method("tabs") else null
			var b: Control = tabs.button(&"machines") if tabs != null else null
			if b != null:
				g = b.get_global_rect().get_center()
		"sand":
			if niche != null:
				g = niche.get_global_transform() * niche.timer_rect.get_center()
		"blood":
			if res_row != null:
				g = res_row.blood_anchor()
		"souls":
			if res_row != null:
				g = res_row.souls_anchor()
	if g == Vector2.INF:
		g = panel.get_global_rect().get_center()
	return _fly.get_global_transform().affine_inverse() * g


## Prostokąt celu (obwódka przy lądowaniu) – tylko zakładka MACHINES; inaczej pusty.
func _target_rect() -> Rect2:
	if str(_p["kind"]) != "schematic" or not panel.has_method("tabs"):
		return Rect2()
	var tabs: PanelTabs = panel.call("tabs")
	var b: Control = tabs.button(&"machines") if tabs != null else null
	if b == null:
		return Rect2()
	var inv := _fly.get_global_transform().affine_inverse()
	var r := b.get_global_rect()
	return Rect2(inv * r.position, r.size)


func _fly_pos(from: Vector2, to: Vector2, e: float) -> Vector2:
	var ctrl := (from + to) * 0.5 + Vector2(0, FLY_ARC)
	return from * (1.0 - e) * (1.0 - e) + ctrl * 2.0 * (1.0 - e) * e + to * e * e


func _draw_fly() -> void:
	if not _active or Settings.reduce_motion:
		return
	if _v2:
		_draw_fly_v2()
		return
	if not _fly_on():
		return
	var t := _t()
	var a := t - float(_tl["out"])
	if a < 0.0:
		return
	var to := _target()
	var from := _pos("icon_loop")
	var len_in := _frames.length(_id("icon_in")) if _ids.has("icon_in") else 0.0
	var tex := _frames.frame(_id("icon_loop"), t - float(_tl["icon"]) - len_in, true)
	if a < FLY_S and tex != null:
		var u := a / FLY_S
		# zamach (ikona rośnie i lekko podskakuje), potem lot łukiem z przyspieszeniem i maleniem
		var w := clampf(u / FLY_WIND, 0.0, 1.0)
		var f := clampf((u - FLY_WIND) / (1.0 - FLY_WIND), 0.0, 1.0)
		var e := f * f
		var k := (1.0 + 0.12 * sin(w * PI)) * lerpf(1.0, FLY_K_END, e)
		var lift := Vector2(0, -24.0 * sin(w * PI * 0.5)) * (1.0 - f)
		for j in range(FLY_TRAIL, 0, -1):
			var fj := clampf(f - 0.07 * float(j), 0.0, 1.0)
			if fj <= 0.0:
				continue
			var ej := fj * fj
			ReelBonusFrames.draw(_fly, _id("icon_loop"), tex, _fly_pos(from, to, ej), lerpf(1.0, FLY_K_END, ej),
				false, Color(_accent(), 0.5 * (1.0 - float(j) / float(FLY_TRAIL + 1))))
		ReelBonusFrames.draw(_fly, _id("icon_loop"), tex, _fly_pos(from, to, e) + lift, k)
		return
	var p := (a - FLY_S) / POP_S
	if p >= 1.0:
		return
	# lądowanie: błysk i pierścień kwadratów w kolorze rodzaju, obwódka celu (zakładka MACHINES)
	var rad := 10.0 + 46.0 * p
	for q in 10:
		var ang := float(q) * TAU / 10.0
		var pos := to + Vector2(cos(ang), sin(ang)) * rad
		var sz := 8.0 * (1.0 - p) + 2.0
		_fly.draw_rect(Rect2(pos - Vector2.ONE * (sz * 0.5 + 2.0), Vector2.ONE * (sz + 4.0)), Pal.INK)
		_fly.draw_rect(Rect2(pos - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), Pal.BONE if p < 0.5 else _accent())
	_fly.draw_circle(to, 26.0 * (1.0 - p), Color(Pal.BONE, 0.6 * (1.0 - p)))
	var tr_rect := _target_rect()
	if tr_rect.size != Vector2.ZERO:
		_fly.draw_rect(tr_rect.grow(4.0 + 6.0 * p), Color(Pal.BONE, 1.0 - p), false, 4.0)


## v2: żeton (taśma `fly`, pętla) po krzywej z miejsca przedmiotu do celu w panelu, potem `arrive` w celu
## (+ obwódka zakładki MACHINES przy schemacie).
func _draw_fly_v2() -> void:
	if not _ids.has("fly") or not _tl.has("fly"):
		return
	var t := _t()
	var f0 := float(_tl["fly"])
	var ar := float(_tl["arrive"])
	if t < f0:
		return
	var to := _target()
	if t < ar:
		var u := (t - f0) / float(_tl["fly_s"])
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
