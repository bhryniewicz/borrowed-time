# ReelBigShot – „WIELKI STRZAŁ!” / „BIG SHOT!” v2: pokaz wielkiej wygranej automatu (tier ≥ 3, zwykły spin).
# Kontrakt, oś czasu i kolejność warstw: art/anim_v3/reels_bonus_src/strzal_v2/README.md („W grze”). Taśmy:
# assets/anim/reels_bigshot2/ (wpisy `reel_bigshot2_*`: anchor, place, display_scale, hit_frame, lang) + efekty
# maszyny i sceny z v1 (assets/anim/reels_bigshot/reels_bigshot.tres, wpisy `reel_bigshot_*` bez `superseded_by`).
#
# Przebieg (s od big_s; ReelPlay: linie od BIG_SHOT_LEAD_S co BIG_LINE_S, finał tw0, koniec end_s = przekazanie):
# zamarcie pól (1 klatka kości) + przyciemnienie pola 55% → zalążek-kropla na środku pola (3 pierścienie) → cisza →
# 2 klatki uderzeniowe na cały ekran → wbicie napisu na środku z promieniami → podpis „N LINIE NARAZ” → uniesienie
# napisu na górę + tabliczka kwoty → linie (snopy, wybuchy pól, krople krwi, kometa do tabliczki, doliczanie) → finał →
# topnienie napisu; gdy wielka wygrana włącza bonus (`bonus_triggered`) – 3 strugi krwi lecą do czaszki w łuku
# panelu, a ich dolot = koniec pociągnięcia = start przemiany maszyny (ReelBonus); przyciemnienie przechodzi wtedy bez
# przerwy w przyciemnienie komunikatu „SĄD CZASZEK” (ReelBonusBanner.dim). Bez bonusu – samo topnienie.
# Warstwy (od dołu): „pod” (Piwnica, pod panelem): przyciemnienie, fala po posadzce, rozpryski krwi,
# zalążek, promienie napisu, tabliczka, napis, podpis, uderzenia napisu i tabliczki, kwota (Label, font gry);
# w panelu: światła ramy, promienie okna, snopy z iglic, wybuchy pól i okna, zamarcie pól; „nad” (Piwnica, nad
# panelem): lecące krople krwi, komety, strugi krwi, błysk ekranu, klatki uderzeniowe (z tłem na cały viewport).
# Wstrząs (cała Piwnica) i błyski kością stonowane względem szkicu. „Ogranicz ruch”: bez zalążka, klatek
# uderzeniowych, wbicia, wstrząsu i błysku – od razu napis statyczny u góry, promienie 0,55, tabliczka z kwotą, podpis;
# na końcu napis gaśnie alfą, bez strug. Taśmy (~70 MB na język) wczytywane w tle od pociągnięcia (wynik jest
# w payloadzie), tylko bieżący język; zwalniane po pokazie.
# UI tylko czyta (payload reels_spun przez ReelGrid.play()); nic nie liczy – kwoty z `wins` / `total`.
# Wejście w bonus (ReelPlay.bonus_entry; autor 19.12.2026: „wybuch 1 i 2 wybuch dla ostatecznej próby”): z pokazu
# zostają tylko dwa uderzenia – zalążek na polu gry (wybuch 1) i klatki uderzeniowe (wybuch 2, rysowane kodem bez
# napisu: w miejscu napisu sylwetka Karty Wyroku) z falą, kroplami i wybuchem okna; w chwili wybuchu 2 kończy się
# pociągnięcie i ReelBonus wyłania z niego kartę „OSTATECZNA PRÓBA” (ReelBonusBanner.start_blast). Bez napisu
# „WIELKI STRZAŁ!”, podpisu, tabliczki z kwotą, linii, komet i strug krwi.
class_name ReelBigShot
extends Node

# --- oś czasu (s od big_s; README strzal_v2 „Oś czasu”) ---
## przełącznik pokazu WIELKIEGO STRZAŁU (autor 18.12.2026: „usuńmy animację wielkiego strzału – jest niepotrzebna”):
## false – pokaz, jego dźwięk i przemiana „strugi krwi → czaszka” nie startują; wielka wygrana to linie po kolei
## (ReelWinFx na bębnach, okrzyk ReelWinShout na nadprożu, suma w ReelWinBoard). Kod i taśmy zostają.
const BIG_SHOT_ON := false
## wyjątek (autor 18.12.2026: „powinniśmy ją mieć z powrotem, bo jest wygrany bonus”): spin, który wyzwala bonus
## (`bonus_triggered`), dostaje pełny dawny pokaz – zalążek, wbicie napisu, tabliczka z kwotą, strugi krwi do czaszki
## (start przemiany w ReelBonus) – bez względu na liczbę linii. Inne wygrane – bez pokazu (BIG_SHOT_ON).
const BIG_SHOT_ON_BONUS := true
const DIM_A := 0.55
const DIM_IN_S := 0.2
const FREEZE_S := 1.0 / 30.0
const SEED_AT := 0.20
const BUILDUP_AT := 0.50  # narastanie: pierwsze „tyknięcie” pierścieni zalążka
const BUILDUP_STOP := 1.00  # cisza przed strzałem
const IMPACT_AT := 1.0667
const SLAM_AT := 1.1333
const SUB_AT := 1.30
const LIFT := Vector2(1.50, 1.75)
const PLATE_AT := 1.60
const LOOP_AT := 2.00
const SIL_S := 2.0 / 30.0  # sylwetka podpisu przy wejściu i wyjściu
# --- od startu linii ---
const SPIRE_AT := 0.03
const CELL_AT := 0.05
const CELL_STEP := 0.06
const COMET_AT := 0.25
const COMET_S := 0.25
const COUNT_S := 0.30
const CELL_DROPS := 3
const CELL_SPREAD_S := 0.12
const CELL_JITTER := 25.0
# --- od finału (tw0) ---
const FIN_SPIRES: Array[float] = [0.0, 0.30]
const FIN_WAVE_AT := 0.03
const FIN_DROPS := 55
const FIN_DROPS_S := 0.4
const HANDOFF := 0.70  # topnienie napisu
const RAYS_OUT_S := 0.25
const RAYS_LOOP_OUT_S := 0.30
const DIM_OUT := Vector2(0.85, 1.20)  # bez bonusu: przyciemnienie gaśnie
const STREAM_LAUNCH: Array[float] = [5.0 / 30.0, 6.0 / 30.0, 7.0 / 30.0]  # od przekazania (kl. melt)
const STREAM_FLIGHT := 0.30
const STREAM_TAIL := 40
const STREAM_TAIL_DT := 0.004
const STREAM_LIFT: Array[float] = [32.0, 72.0, 112.0]
const RM_FADE_S := 0.3
const LINGER_MAX_S := 3.0  # po końcu pociągnięcia – najdłużej tyle czekamy na komunikat bonusu
## wejście w bonus: klatki uderzeniowe wybuchu 2 rysowane kodem – kliny od środka karty (liczba, szerokość kątowa
## min/maks, promień startu min/maks), dodatkowy wstrząs
const ENTRY_WEDGES := 30
const ENTRY_WEDGE_W := Vector2(0.025, 0.075)
const ENTRY_WEDGE_R0 := Vector2(150.0, 300.0)
const ENTRY_WEDGE_R1 := 2600.0
const ENTRY_CARD := Vector2(260, 380)  # sylwetka karty, gdy komunikat nie podał prostokąta
# --- błysk, wstrząs (stonowane: szkic 30% / 34%; 9 / 3 / 3 / 12 px), światła ramy, promienie ---
const FLASH_SLAM := [0.14, 0.10]  # [alfa, czas]
const FLASH_FIN := [0.14, 0.10]
const SHAKE_SLAM := [5.0, 0.25]  # [px, czas]
const SHAKE_LINE := [2.0, 0.15]
const SHAKE_FIN := [6.0, 0.50]
const GLOW_SLAM := 0.8
const GLOW_LINE := 0.6
const GLOW_FIN := 1.0
const GLOW_TAU := 0.16
const GLOW_PULSE := [0.28, 0.14, 0.45]  # [średnio, ±, okres s]
const GLOW_RM := 0.5
const RAYS_A := 0.55
const RAYS_IN_S := 0.3
const RAYS_FIN_SPEED := 2.0
const LOGO_RAYS_A := 0.75
const LOGO_RAYS_IN_S := 0.2
const LOGO_RAYS_FPS := Vector2(15, 30)
# --- układ (px ekranu przy panelu od x 1401; pole gry przesuwa się z panelem o połowę) ---
const SKETCH_PANEL_X := 1401.0
const STAGE := Vector2(699, 429)
const TOP := Vector2(699, 180)
const SUB_OFF := Vector2(0, 186)
const AMOUNT_C := Vector2(700.5, 453)
const STREAM_SRC_LP: Array[Vector2] = [Vector2(60, 66), Vector2(152, 50), Vector2(246, 44)]
const STREAM_DST: Array[Vector2] = [Vector2(238, 118), Vector2(259, 138), Vector2(281, 118)]  # px panelu
const WINDOW_C := Vector2(258.5, 405)  # środek okna bębnów (px panelu)
const WINDOW_R := Vector2(130, 150)
const SNAP := 3.0
const POP_WHITE_S := 2.0 / 30.0
const POP_LINE_S := 3.0 / 30.0
const POP_FIN_S := 4.0 / 30.0
const POP_GROW := 16  # podbicie kwoty: +16 px kroju (wielokrotność siatki Silkscreen 8 px), bez skalowania węzła
const AMOUNT_FONTS: Array[int] = [40, 32, 24]
const AMOUNT_ICON := 0.9  # ikona zasobu = wysokość × font
const AMOUNT_OUTLINE := 6
const COMET_LIFT := 150.0
const COMET_HEAD := 21.0
const COMET_TAIL := 9
const COMET_TAIL_DT := 0.012
const COMET_TAIL_MIN := 9.0
const RES_ORDER := ["blood", "souls", "sand"]
const RES_ICON := {"blood": "blood", "souls": "soul", "sand": "hourglass"}

## klucz → id wpisu (`%s` = język)
const ID := {
	"seed": &"reel_bigshot2_seed", "impact": &"reel_bigshot2_impact_%s", "slam": &"reel_bigshot2_slam_%s",
	"loop": &"reel_bigshot2_logo_%s_loop", "bump": &"reel_bigshot2_logo_bump_%s", "melt": &"reel_bigshot2_melt_%s",
	"sub": &"reel_bigshot2_sub_%s", "digits": &"reel_bigshot2_sub_digits", "plate_in": &"reel_bigshot2_plate_in",
	"plate_loop": &"reel_bigshot2_plate_loop", "lrays": &"reel_bigshot2_rays_logo", "head": &"reel_bigshot2_stream_head",
	"splash": &"reel_bigshot2_stream_splash", "hit": &"reel_bigshot2_banner_hit",
	"logo_static": &"reel_bigshot2_logo_%s_static", "lrays_static": &"reel_bigshot2_rays_logo_static",
	"plate": &"reel_bigshot2_plate",
	"spire": &"reel_bigshot_spire_sheaf", "window": &"reel_bigshot_window_burst", "cell": &"reel_bigshot_cell_burst",
	"rays": &"reel_bigshot_rays_loop", "wave": &"reel_bigshot_floor_wave",
	"drop": &"reel_bigshot_blood_drop", "splat": &"reel_bigshot_blood_splat",
	"glow": &"reel_bigshot_frame_glow",
}
const STATIC_KEYS := ["logo_static", "lrays_static", "plate"]
## taśmy wejścia – można zwolnić po wbiciu napisu
const INTRO_KEYS := ["seed", "impact", "slam"]

var grid: ReelGrid
var sfx: ReelSfx
## panel (rodzic) – warstwy „pod” / „nad” trafiają do jego rodzica (Piwnica)
var panel: Control
## maszyna bonusowa – jej komunikat przejmuje przyciemnienie (może być null)
var bonus: ReelBonus

var _under: Control
var _over: Control
var _pfx: Control
var _pglow: Control
var _amount: HBoxContainer
var _amount_key := ""
var _frames := ReelBonusFrames.new()
var _static: Dictionary = {}  # klucz → Texture2D („Ogranicz ruch”)
var _impact_bg: Array[Color] = []
var _parts := ReelBigShotParts.new()
var _look: Dictionary = {}
var _play: ReelPlay
var _active := false
var _t := 0.0
var _linger := 0.0
var _follow := false  # wielka wygrana włącza bonus – strugi i przekazanie przyciemnienia
var _entry := false  # wejście w bonus: tylko wybuch 1 (zalążek) i wybuch 2 (klatki uderzeniowe), bez napisu i kwot
var _intro_freed := false
var _snd: Dictionary = {}
var _px := SKETCH_PANEL_X
var _imp: Array[Vector3] = []  # (t, px, czas)
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false
var _lang := "en"


func _init() -> void:
	name = "ReelBigShot"


func _ready() -> void:
	if panel == null:
		panel = get_parent() as Control
	_pglow = _layer(panel, "BigShotGlow", _draw_pglow)
	_pfx = _layer(panel, "BigShotFx", _draw_pfx)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _stop())
	_attach_host.call_deferred()


## Warstwy „pod” i „nad” w Piwnicy wokół panelu (bez rodzica – w samym panelu).
func _attach_host() -> void:
	var host := panel.get_parent() as Control
	_under = _layer(host if host != null else panel, "BigShotUnder", _draw_under)
	_over = _layer(host if host != null else panel, "BigShotOver", _draw_over)
	if host != null:
		host.move_child(_under, panel.get_index())
		host.move_child(_over, panel.get_index() + 1)
		_shake_host = host
	_amount = HBoxContainer.new()
	_amount.name = "Amount"
	_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_amount.alignment = BoxContainer.ALIGNMENT_CENTER
	_amount.add_theme_constant_override(&"separation", 6)
	_amount.visible = false
	_under.add_child(_amount)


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


# --- taśmy ---

static func _wants(p: Dictionary) -> bool:
	if str(p.get("mode", "normal")) == "bonus":
		return false
	if BIG_SHOT_ON_BONUS and bool(p.get("bonus_triggered", false)):
		return true  # wejście w bonus – zawsze pełny pokaz (jak przed 18.12.2026)
	if not BIG_SHOT_ON:
		return false  # pokaz wyłączony z widoku (autor 18.12.2026) – wielka wygrana = linie po kolei
	if ReelWinFx.WIN_FX_V2 and ReelWinFx.line_count(p) < ReelWinFx.FULLSCREEN_MIN_LINES:
		return false  # wygrane v2: 2 linie – mocny wariant pola wygranych (ReelWinBoard), bez pełnego ekranu
	return int(p.get("tier", 0)) >= 3 and str(p.get("mode", "normal")) != "bonus"


func _id(key: String) -> StringName:
	var s := String(ID[key])
	return StringName(s % _lang) if s.contains("%s") else StringName(s)


func _ids(keys: Array) -> Array:
	return keys.map(func(k: String) -> StringName: return _id(k))


## Wczytanie w tle od chwili pociągnięcia (wynik jest już w payloadzie).
func _on_spun(p: Dictionary) -> void:
	if not _wants(p):
		return
	_stop()
	_request()


func _request() -> void:
	_lang = "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	if Settings.reduce_motion:
		_frames.request(_ids(["glow", "rays"]))
	else:
		_frames.request(_ids(ID.keys().filter(func(k: String) -> bool: return not STATIC_KEYS.has(k))))


func _load_frames() -> void:
	for k: String in ID:
		if STATIC_KEYS.has(k):
			if Settings.reduce_motion:
				_static[k] = UiAssets.texture(_id(k)) if UiAssets.has_file(_id(k)) else null
		elif not Settings.reduce_motion or ["glow", "rays"].has(k):
			_frames.get_sf(_id(k))
	for k: String in ["drop", "splat"]:
		var arr: Array = []
		for i in _frames.count(_id(k)):
			arr.append(_frames.frame_n(_id(k), i))
		_look[k] = arr
		_look[k + "_anchor"] = _anchor(_id(k))
		_look[k + "_scale"] = UiAssets.display_scale(_id(k))
	_look["drop_col"] = Pal.BLOOD
	# tło klatek uderzeniowych (pas poza taśmą przy szerszym oknie) – kolor z rogu klatki, nie wpisany w kod
	_impact_bg.clear()
	for i in 2:
		var tex := _frames.frame_n(_id("impact"), i)
		var img := tex.get_image() if tex != null else null
		_impact_bg.append(img.get_pixel(0, 0) if img != null else (Pal.BONE if i == 0 else Pal.VOID_DEEP))


func _anchor(id: StringName) -> Vector2:
	var a: Array = UiAssets.entry(id).get("anchor", [0, 0])
	return Vector2(float(a[0]), float(a[1])) if a.size() == 2 else Vector2.ZERO


func _fps(key: String) -> float:
	return maxf(1.0, float(UiAssets.entry(_id(key)).get("fps", 30)))


## Chwila startu taśmy, której `hit_frame` ma wypaść w `hit`.
func _start_for_hit(key: String, hit: float) -> float:
	var hf: Variant = UiAssets.entry(_id(key)).get("hit_frame", 0)
	return hit - (float(hf) if hf != null else 0.0) / _fps(key)


## Miejsce z manifestu (`place.pos`; lista – i-ty punkt).
func _place(key: String, i := 0) -> Vector2:
	var pos: Variant = (UiAssets.entry(_id(key)).get("place", {}) as Dictionary).get("pos", [0, 0])
	var a: Array = pos if pos is Array else [0, 0]
	if not a.is_empty() and a[0] is Array:
		a = a[mini(i, a.size() - 1)]
	return Vector2(float(a[0]), float(a[1]))


# --- start / koniec ---

func _process(delta: float) -> void:
	var p := grid.play() if grid != null else null
	if _active and p != _play:
		if p == null and _lingers():  # po pociągnięciu: krople dogasają, strugi dolatują, przyciemnienie trwa
			_t += delta
			_linger += delta
			_tick()
			return
		_stop()
	if p == null or not p.big_shot:
		return
	var t := grid.play_time() - p.big_s
	if not _active:
		if t < 0.0:
			return
		_begin(p)
	_t = t
	_tick()


func _tick() -> void:
	_sounds()
	if not _intro_freed and _t > LOOP_AT:
		_intro_freed = true
		_frames.release(_ids(INTRO_KEYS))
	_update_amount()
	_apply_shake()
	for l: Control in [_under, _over, _pfx, _pglow]:
		l.queue_redraw()


func _lingers() -> bool:
	if _linger > LINGER_MAX_S:
		return false
	return _t < _parts.end_s() or _t < _streams_end() or _dim() > 0.0 or (_entry and _t < SLAM_AT)


func _begin(p: ReelPlay) -> void:
	_play = p
	_active = true
	_t = 0.0
	_linger = 0.0
	_snd.clear()
	_intro_freed = false
	_follow = bool(p.payload.get("bonus_triggered", false)) and not Settings.reduce_motion
	_entry = p.bonus_entry
	_px = panel.position.x
	_request()  # bez wczytania od pociągnięcia (np. wczytanie w trakcie) – dociąga synchronicznie
	_load_frames()
	_build(p)
	for l: Control in [_under, _over, _pfx, _pglow]:
		l.visible = true


func _stop() -> void:
	_active = false
	_play = null
	_parts.clear(0)
	_imp.clear()
	_look.clear()
	_static.clear()
	_frames.release(_ids(ID.keys()))  # odbiera też wątki w toku
	if _shaking:
		_shake_host.position = _shake_base
		_shaking = false
	for l: Control in [_under, _over, _pfx, _pglow]:
		if l != null:
			l.visible = false
	if _amount != null:
		_amount.visible = false


## Dźwięk: narastanie (początek reel_bonus_trigger – trzy tyknięcia pod pierścienie zalążka), cisza przed strzałem,
## huk reel_big_shot (0,0 s pliku) we wbiciu napisu. Bez „Ogranicz ruch” – tylko huk.
func _sounds() -> void:
	if sfx == null:
		return
	var rm := Settings.reduce_motion
	if not rm:
		_cue(&"build", BUILDUP_AT, func(a: float) -> void: sfx.play("reel_bonus_trigger", a))
		_cue(&"hush", BUILDUP_STOP, func(_a: float) -> void: sfx.stop("reel_bonus_trigger"))
	# wejście w bonus: huk w wybuchu 2 (klatki uderzeniowe), nie we wbiciu napisu
	_cue(&"huk", 0.0 if rm else (IMPACT_AT if _entry else SLAM_AT), func(a: float) -> void: sfx.play("reel_big_shot", a))


func _cue(key: StringName, at: float, f: Callable) -> void:
	if _snd.has(key) or _t < at:
		return
	_snd[key] = true
	if _t - at < 0.25:  # spóźnione o więcej (np. wczytanie) – bez dźwięku
		f.call(_t - at)


## Cząstki i wstrząsy całego pokazu (czasy z osi ReelPlay; „los” – hasz numeru pociągnięcia).
func _build(p: ReelPlay) -> void:
	var rm := Settings.reduce_motion
	_parts.clear(int(p.payload.get("spin_n", 0)))
	_parts.ox = _px - SKETCH_PANEL_X
	_imp.clear()
	var fin := _fin()
	if rm:
		return
	if not _entry:
		_imp.append(Vector3(SLAM_AT, SHAKE_SLAM[0], SHAKE_SLAM[1]))
	for sh in ([] if _entry else p.shows):
		var l0 := _l0(sh)
		var cells: Array = sh["cells"]
		for j in cells.size():
			var tc := l0 + CELL_AT + CELL_STEP * j
			var c := _cell_screen(int(cells[j]))
			for i in CELL_DROPS:
				var jit := Vector2(_hh(i, j * 7 + 1), _hh(i, j * 7 + 2)) * 2.0 - Vector2.ONE
				_parts.spawn(c + jit * CELL_JITTER, tc + CELL_SPREAD_S * float(i) / CELL_DROPS)
		_imp.append(Vector3(l0 + CELL_AT + 0.03, SHAKE_LINE[0], SHAKE_LINE[1]))
		_imp.append(Vector3(_arrive(sh), SHAKE_LINE[0], SHAKE_LINE[1]))
	_imp.append(Vector3(fin, SHAKE_FIN[0], SHAKE_FIN[1]))
	for i in FIN_DROPS:
		var u := float(i) / FIN_DROPS
		_parts.spawn(_win_point(i + 500), fin + FIN_DROPS_S * u * u)


func _win_point(i: int) -> Vector2:
	var j := Vector2(_hh(i, 31), _hh(i, 32)) * 2.0 - Vector2.ONE
	return Vector2(_px, 0) + WINDOW_C + j * WINDOW_R


func _hh(a: int, b: int) -> float:
	return ReelBigShotParts.hash01(a + int(_play.payload.get("spin_n", 0)) * 131, b)


func _cell_screen(i: int) -> Vector2:
	return Vector2(_px, 0) + grid.cell_center(i)


func _l0(sh: Dictionary) -> float:
	return float(sh["t0"]) - _play.big_s


## Dolot komety linii do tabliczki (s od big_s).
func _arrive(sh: Dictionary) -> float:
	return _l0(sh) + COMET_AT + COMET_S


func _fin() -> float:
	return _play.tw0 - _play.big_s


func _handoff() -> float:
	return _fin() + HANDOFF


## Przesunięcie pola gry względem szkicu (panel nie przy x 1401 – np. inne proporcje okna).
func _field(v: Vector2) -> Vector2:
	return Vector2(v.x + (_px - SKETCH_PANEL_X) * 0.5, v.y)


## Środek napisu: wbicie na środku pola, potem uniesienie na górę (do siatki 3 px).
func _logo_c() -> Vector2:
	if Settings.reduce_motion:
		return _field(TOP)
	var q := clampf((_t - LIFT.x) / (LIFT.y - LIFT.x), 0.0, 1.0)
	q = q * q * (3.0 - 2.0 * q)
	return _field(Vector2(STAGE.x, roundf(lerpf(STAGE.y, TOP.y, q) / SNAP) * SNAP))


func _lines() -> int:
	var n := 0
	for sh in _play.shows:
		if int(sh["line"]) >= 0:
			n += 1
	return n


# --- wstrząs (cała Piwnica) ---

func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	if Settings.screen_shake and not Settings.reduce_motion:
		var f := int(_t * 30.0)
		for im in _imp:
			var a := _t - im.x
			if a < 0.0 or a >= im.z:
				continue
			var k := im.y * (1.0 - a / im.z)
			var ang := ReelBigShotParts.hash01(f, int(im.x * 100.0)) * TAU
			off += Vector2(cos(ang), sin(ang)) * k
	off = off.round()
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = _shake_host.position
	if _shaking:
		_shake_host.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false


# --- tabliczka kwoty ---

## Kwoty w chwili _t: każda linia dolicza się po dolocie komety, w finale suma z payloadu.
func _values() -> Dictionary:
	var out := {}
	var rm := Settings.reduce_motion
	var fin := _t >= _fin() or rm
	for res: String in RES_ORDER:
		if _play.total_of(res) <= 0.0:
			continue
		var v := 0.0
		var started := fin
		for sh in _play.shows:
			if str(sh["res"]) != res:
				continue
			var a := _t - _arrive(sh)
			if a >= 0.0:
				started = true
				var u := clampf(a / COUNT_S, 0.0, 1.0)
				v += float(sh["amount"]) * (1.0 - (1.0 - u) * (1.0 - u))
		if fin:
			v = _play.total_of(res)
		if started:
			out[res] = v
	return out


## Ostatni „hit” tabliczki (dolot komety albo finał) i czas trwania powiększenia.
func _last_pop() -> Vector2:
	var best := Vector2(-1.0, 0.0)
	for sh in _play.shows:
		var a := _arrive(sh)
		if _t >= a and a > best.x:
			best = Vector2(a, POP_LINE_S)
	if _t >= _fin():
		best = Vector2(_fin(), POP_FIN_S)
	return best


func _plate_on() -> bool:
	return _t >= PLATE_AT and _t < _handoff()


func _update_amount() -> void:
	if _amount == null:
		return
	if _entry:
		_amount.visible = false
		return
	var vals := _values()
	var rm := Settings.reduce_motion
	if vals.is_empty() or not _plate_on() and not (rm and _t < _handoff() + RM_FADE_S):
		_amount.visible = false
		return
	var texts: Array[String] = []
	for res: String in RES_ORDER:
		if vals.has(res):
			var v := float(vals[res])
			var s := Hourglass.format_seconds(roundi(v)) if res == "sand" else UiBits.short_num(floori(v))
			texts.append(tr("HUD_REEL_BIGSHOT_AMOUNT_FMT").format({"n": s}))
	var font := AMOUNT_FONTS[clampi(texts.size() - 1, 0, AMOUNT_FONTS.size() - 1)]
	var key := "%d|%s" % [font, "|".join(vals.keys())]
	if key != _amount_key:
		_rebuild_amount(vals.keys(), font)
		_amount_key = key
	var labels := _amount.get_children().filter(func(n: Node) -> bool: return n is Label)
	for i in mini(labels.size(), texts.size()):
		(labels[i] as Label).text = texts[i]
	var pop := _last_pop()
	var a := _t - pop.x
	var white := not rm and pop.x >= 0.0 and a < POP_WHITE_S
	for l: Label in labels:
		l.add_theme_color_override(&"font_outline_color", Pal.BLOOD if white else Pal.SCAB)
		l.add_theme_color_override(&"font_color", Pal.BONE if white else Pal.BONE_SHADE)
	var big := not rm and pop.x >= 0.0 and a < pop.y
	for l: Label in labels:
		l.add_theme_font_size_override(&"font_size", font + (POP_GROW if big else 0))
	_amount.reset_size()
	_amount.position = (_field(AMOUNT_C) - _amount.size * 0.5).round()
	_amount.modulate.a = _rm_fade() if rm else 1.0
	_amount.visible = true


func _rebuild_amount(keys: Array, font: int) -> void:
	for n in _amount.get_children():
		_amount.remove_child(n)
		n.queue_free()
	for res: Variant in keys:
		var l := UiBits.label("", &"LabelTitle", Pal.BONE_SHADE)
		l.add_theme_font_size_override(&"font_size", font)
		l.add_theme_constant_override(&"outline_size", AMOUNT_OUTLINE)
		l.add_theme_color_override(&"font_shadow_color", Pal.INK)
		l.add_theme_constant_override(&"shadow_offset_x", 3)
		l.add_theme_constant_override(&"shadow_offset_y", 3)
		_amount.add_child(l)
		var ic := TextureRect.new()
		ic.texture = grid.sym_texture(str(RES_ICON.get(str(res), "blood")))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2.ONE * roundf(font * AMOUNT_ICON)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # symbole bębnów to ilustracje (filter: linear)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_amount.add_child(ic)


# --- rysowanie ---

## Klatka taśmy `key` w chwili `a` od jej startu (pętla – modulo); null przed startem / po końcu.
func _frame(key: String, a: float, loop := false, speed := 1.0) -> Texture2D:
	if a < 0.0:
		return null
	var id := _id(key)
	if speed != 1.0:
		var n := _frames.count(id)
		if n == 0:
			return null
		var i := int(a * _fps(key) * speed)
		return _frames.frame_n(id, posmod(i, n)) if loop or i < n else null
	return _frames.frame(id, a, loop, true)


func _blit(ci: CanvasItem, key: String, tex: Texture2D, at: Vector2, flip := false, alpha := 1.0) -> void:
	if tex == null or alpha <= 0.0:
		return
	var sc := UiAssets.display_scale(_id(key))
	var anc := _anchor(_id(key)) * sc
	var sz := tex.get_size() * sc
	if flip:
		ci.draw_texture_rect(tex, Rect2((at + Vector2(anc.x - sz.x, -anc.y)).round(), Vector2(-sz.x, sz.y)), false,
			Color(Color.WHITE, alpha))
	else:
		ci.draw_texture_rect(tex, Rect2((at - anc).round(), sz), false, Color(Color.WHITE, alpha))


## Alfa wygaszania przy „Ogranicz ruch” (napis gaśnie po przekazaniu).
func _rm_fade() -> float:
	return clampf(1.0 - (_t - _handoff()) / RM_FADE_S, 0.0, 1.0)


## Przyciemnienie pola gry (alfa). Z bonusem trwa po pokazie i gaśnie w miarę wchodzenia komunikatu (komunikat
## sam przejmuje przyciemnienie – ReelBonusBanner.dim).
func _dim() -> float:
	if not _active:
		return 0.0
	var a := DIM_A * (1.0 if Settings.reduce_motion else minf(1.0, _t / DIM_IN_S))
	if _follow and bonus != null and bonus.state != ReelBonus.St.IDLE:
		var bd := bonus.banner.dim() if bonus.banner != null else 0.0
		return minf(a, DIM_A * (1.0 - clampf(bd / ReelBonusTime.BANNER_DIM, 0.0, 1.0)))
	if Settings.reduce_motion:
		return a * _rm_fade()
	var fin := _fin()
	return a * clampf(1.0 - (_t - fin - DIM_OUT.x) / (DIM_OUT.y - DIM_OUT.x), 0.0, 1.0)


func _draw_under() -> void:
	if not _active:
		return
	var rm := Settings.reduce_motion
	var dim := _dim()
	if dim > 0.0:
		_under.draw_rect(Rect2(-_under.size.x, -_under.size.y, _px + _under.size.x, _under.size.y * 3.0),
			Color(Pal.VOID_DEEP, dim))
	if not rm:
		var wa := _t - (_fin() + FIN_WAVE_AT)
		_blit(_under, "wave", _frame("wave", wa), _place("wave") + Vector2(_px - SKETCH_PANEL_X, 0))
	_parts.draw(_under, _t, false, _look)
	if rm:
		if not _entry:
			_draw_static()
		return
	_blit(_under, "seed", _frame("seed", _t - SEED_AT), _field(STAGE))
	if _entry:
		return  # wejście w bonus: po zalążku od razu wybuch 2 i karta (ReelBonusBanner)
	var lc := _logo_c()
	_draw_logo_rays(lc)
	_draw_plate()
	_draw_logo(lc)
	_draw_sub(lc)
	for h in _hits():
		_blit(_under, "bump", _frame("bump", _t - _start_for_hit("bump", h)), lc)
		_blit(_under, "hit", _frame("hit", _t - _start_for_hit("hit", h)), _field(_place("hit")))


## „Ogranicz ruch”: napis, promienie, tabliczka i podpis od razu u góry; po przekazaniu gasną alfą.
func _draw_static() -> void:
	var al := _rm_fade()
	if al <= 0.0:
		return
	var lc := _field(TOP)
	_blit(_under, "lrays_static", _static.get("lrays_static") as Texture2D, lc, false, RAYS_A * al)
	_blit(_under, "plate", _static.get("plate") as Texture2D, _field(_place("plate")), false, al)
	var logo := _static.get("logo_static") as Texture2D
	if logo == null:  # brak grafiki – sam napis fontem gry
		var f := _under.get_theme_font(&"font", &"LabelTitle")
		_under.draw_string(f if f != null else ThemeDB.fallback_font, lc + Vector2(-600, 20), tr("HUD_REEL_BIGSHOT"),
			HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 64, Color(Pal.BONE_SHADE, al))
	_blit(_under, "logo_static", logo, lc, false, al)


func _draw_logo_rays(lc: Vector2) -> void:
	if _t < SLAM_AT:
		return
	var fin := _fin()
	var ho := _handoff()
	var al := LOGO_RAYS_A * minf(1.0, (_t - SLAM_AT) / LOGO_RAYS_IN_S) if _t < fin else 1.0
	al *= clampf(1.0 - (_t - ho) / RAYS_OUT_S, 0.0, 1.0)
	var ph := (minf(_t, fin) - SLAM_AT) * LOGO_RAYS_FPS.x + maxf(0.0, _t - fin) * LOGO_RAYS_FPS.y
	var n := _frames.count(_id("lrays"))
	if n > 0:
		_blit(_under, "lrays", _frames.frame_n(_id("lrays"), int(ph) % n), lc, false, al)


func _draw_plate() -> void:
	var at := _field(_place("plate_in"))
	var ho := _handoff()
	if _t >= PLATE_AT and _t < ho:
		var a := _t - PLATE_AT
		var len_in := _frames.length(_id("plate_in"))
		var tex := _frames.frame(_id("plate_in"), a) if a < len_in \
			else _frames.frame(_id("plate_loop"), a - len_in, true)
		_blit(_under, "plate_in", tex, at)
	elif _t >= ho:
		var k := _frames.count(_id("plate_in")) - 1 - int((_t - ho) * _fps("plate_in"))
		if k >= 0:
			_blit(_under, "plate_in", _frames.frame_n(_id("plate_in"), k), at)


func _draw_logo(lc: Vector2) -> void:
	if _t < SLAM_AT:
		return
	if _frames.count(_id("loop")) == 0:  # brak taśm – sam napis fontem gry
		var f := _under.get_theme_font(&"font", &"LabelTitle")
		_under.draw_string(f if f != null else ThemeDB.fallback_font, lc + Vector2(-600, 20), tr("HUD_REEL_BIGSHOT"),
			HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 64, Pal.BONE_SHADE)
		return
	var ho := _handoff()
	if _t < LOOP_AT and _frames.count(_id("slam")) > 0:
		_blit(_under, "slam", _frame("slam", _t - SLAM_AT), lc)
	elif _t < ho:
		_blit(_under, "loop", _frames.frame(_id("loop"), _t - LOOP_AT, true), lc)
	else:
		_blit(_under, "melt", _frame("melt", _t - ho), lc)


## Podpis „N LINIE NARAZ” (2 klatki sylwetki przy wejściu i wyjściu); przy scatterze bez podpisu.
func _draw_sub(lc: Vector2) -> void:
	var n := _lines()
	var ho := _handoff()
	if n < 2 or _t < SUB_AT or _t >= ho + SIL_S:
		return
	var at := lc + SUB_OFF
	var sil := _t < SUB_AT + SIL_S or _t >= ho
	_blit(_under, "sub", _frames.frame_n(_id("sub"), 0 if sil else 1), at)
	if sil:
		return
	var dg := _frames.frame_n(_id("digits"), clampi(n - 2, 0, 3))
	if dg == null:
		return
	var pl: Dictionary = (UiAssets.entry(_id("digits")).get("place", {}) as Dictionary).get("pos_lp", {})
	var lp: Array = pl.get(_lang, [0, 0])
	var sc := UiAssets.display_scale(_id("sub"))
	var corner := at - _anchor(_id("sub")) * sc + Vector2(float(lp[0]), float(lp[1])) * sc
	_under.draw_texture_rect(dg, Rect2(corner.round(), dg.get_size() * UiAssets.display_scale(_id("digits"))), false)


func _hits() -> Array[float]:
	var out: Array[float] = []
	for sh in _play.shows:
		out.append(_arrive(sh))
	out.append(_fin())
	return out


func _draw_pglow() -> void:
	if not _active:
		return
	var a := (0.0 if _entry else GLOW_RM * _rm_fade()) if Settings.reduce_motion else _glow_alpha()
	var tex := _frames.frame_n(_id("glow"), 0)
	if tex != null and a > 0.0:
		_pglow.texture_filter = UiAssets.texture_filter(_id("glow"))
		_blit(_pglow, "glow", tex, _place("glow"), false, minf(1.0, a))


func _glow_alpha() -> float:
	if _entry:  # jeden błysk ramy w wybuchu 2
		return GLOW_FIN * exp(-(_t - _fin()) / GLOW_TAU) if _t >= _fin() else 0.0
	var peaks: Array[Vector2] = [Vector2(SLAM_AT, GLOW_SLAM), Vector2(_fin(), GLOW_FIN)]
	for sh in _play.shows:
		peaks.append(Vector2(_l0(sh) + CELL_AT + 0.03, GLOW_LINE))
	var a := 0.0
	for pk in peaks:
		if _t >= pk.x:
			a = maxf(a, pk.y * exp(-(_t - pk.x) / GLOW_TAU))
	var ho := _handoff()
	if _t >= _fin() and _t < ho:
		a = maxf(a, GLOW_PULSE[0] + GLOW_PULSE[1] * sin(TAU * (_t - _fin()) / GLOW_PULSE[2]))
	return a * clampf(1.0 - (_t - ho) / RAYS_LOOP_OUT_S, 0.0, 1.0)


func _draw_pfx() -> void:
	if not _active:
		return
	var rm := Settings.reduce_motion
	# promienie okna: od wbicia 12 fps do alfy 0,55; w finale alfa 1 i 24 fps; gasną po przekazaniu
	if rm:
		if not _entry:
			_blit(_pfx, "rays", _frames.frame_n(_id("rays"), 0), _place("rays"), false, RAYS_A * _rm_fade())
		return
	if _t >= SLAM_AT and not _entry:
		var fin := _fin()
		var rt := minf(_t, fin) - SLAM_AT + maxf(0.0, _t - fin) * RAYS_FIN_SPEED
		var ra := 1.0 if _t >= fin else RAYS_A * minf(1.0, (_t - SLAM_AT) / RAYS_IN_S)
		ra *= clampf(1.0 - (_t - _handoff()) / RAYS_LOOP_OUT_S, 0.0, 1.0)
		_blit(_pfx, "rays", _frame("rays", rt, true), _place("rays"), false, ra)
	# zamarcie: trafione pola 1 klatkę w kości
	if _t < FREEZE_S:
		for sh in _play.shows:
			for c: Variant in sh["cells"]:
				_pfx.draw_rect(grid.cell_rect(int(c)), Pal.BONE)
	var fin2 := _fin()
	_blit(_pfx, "window", _frame("window", _t - _start_for_hit("window", fin2)), _place("window"))
	if _entry:  # wybuch 2: wybuch okna i jeden snop z iglic
		for side in 2:
			_spire(side, _t - _start_for_hit("spire", fin2))
		return
	for sh in _play.shows:
		var l0 := _l0(sh)
		var cells: Array = sh["cells"]
		for j in cells.size():
			var hit := l0 + CELL_AT + CELL_STEP * j
			_blit(_pfx, "cell", _frame("cell", _t - _start_for_hit("cell", hit)), grid.cell_center(int(cells[j])))
		var k := int(sh["k"]) % 3
		for side in 2:
			if k == 2 or k == side:
				_spire(side, _t - (l0 + SPIRE_AT))
	for h in FIN_SPIRES:
		for side in 2:
			_spire(side, _t - _start_for_hit("spire", fin2 + h))


func _spire(side: int, a: float) -> void:
	_blit(_pfx, "spire", _frame("spire", a), _place("spire", side), side == 1)


func _draw_over() -> void:
	if not _active:
		return
	_parts.draw(_over, _t, true, _look)
	if Settings.reduce_motion:
		return
	if _entry:
		_draw_entry_impact()
		return
	for sh in _play.shows:
		_draw_comet(sh)
	if _follow:
		for j in 3:
			_draw_stream(j)
	var fl := 0.0
	for f: Array in [[SLAM_AT, FLASH_SLAM], [_fin(), FLASH_FIN]]:
		var a := _t - float(f[0])
		var pk: Array = f[1]
		if a >= 0.0 and a < float(pk[1]):
			fl = maxf(fl, float(pk[0]) * (1.0 - a / float(pk[1])))
	if fl > 0.0:
		_over.draw_rect(_screen_rect(), Color(Pal.BONE, fl))
	# klatki uderzeniowe: cały ekran (tło pod taśmą – na cały viewport, gdy okno szersze niż 16:9)
	if _t >= IMPACT_AT and _t < SLAM_AT:
		var i := mini(int((_t - IMPACT_AT) * _fps("impact")), 1)
		var tex := _frames.frame_n(_id("impact"), i)
		if tex != null:
			_over.draw_rect(_screen_rect(), _impact_bg[i] if i < _impact_bg.size() else Pal.VOID_DEEP)
			_over.draw_texture_rect(tex, Rect2(_place("impact"), tex.get_size()
				* UiAssets.display_scale(_id("impact"))), false)


## Wybuch 2 wejścia w bonus: 2 klatki uderzeniowe na cały ekran jak w pokazie, ale bez napisu – kliny zbiegają się do
## środka kadru Ostatecznej Próby, w miejscu napisu jego sylwetka (kl. 0: tło `bone`, kliny i kadr `void-deep`;
## kl. 1 – odwrotnie),
## potem krótki błysk `bone`; karta wyłania się z wybuchu w komunikacie (ReelBonusBanner.start_blast).
func _draw_entry_impact() -> void:
	var a := _t - IMPACT_AT
	if a < 0.0:
		return
	if _t >= SLAM_AT:
		var fl := float(FLASH_FIN[0]) * (1.0 - (_t - SLAM_AT) / float(FLASH_FIN[1]))
		if fl > 0.0:
			_over.draw_rect(_screen_rect(), Color(Pal.BONE, fl))
		return
	var i := mini(int(a * _fps("impact")), 1)
	var bg := Pal.BONE if i == 0 else Pal.VOID_DEEP
	var fg := Pal.VOID_DEEP if i == 0 else Pal.BONE
	_over.draw_rect(_screen_rect(), bg)
	var quad := _card_quad()
	var c := (quad[0] + quad[2]) * 0.5
	for k in ENTRY_WEDGES:
		var ang := (float(k) + ReelBigShotParts.hash01(k, 41) * 0.8) / ENTRY_WEDGES * TAU
		var w := lerpf(ENTRY_WEDGE_W.x, ENTRY_WEDGE_W.y, ReelBigShotParts.hash01(k, 42 + i))
		var r0 := lerpf(ENTRY_WEDGE_R0.x, ENTRY_WEDGE_R0.y, ReelBigShotParts.hash01(k, 43 + i))
		_over.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(ang) * r0,
			c + Vector2.from_angle(ang - w) * ENTRY_WEDGE_R1, c + Vector2.from_angle(ang + w) * ENTRY_WEDGE_R1]), fg)
	_over.draw_colored_polygon(quad, fg)


## Obrys kadru Ostatecznej Próby w spoczynku w układzie warstwy „nad” (zastępczo: prostokąt na środku pola gry).
func _card_quad() -> PackedVector2Array:
	if bonus != null and bonus.banner != null:
		return _over.get_global_transform_with_canvas().affine_inverse() * bonus.banner.card_quad_canvas()
	var r := Rect2(_field(STAGE) - ENTRY_CARD * 0.5, ENTRY_CARD)
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Prostokąt całego okna w układzie warstwy (z zapasem na wstrząs).
func _screen_rect() -> Rect2:
	var vr := _over.get_viewport_rect()
	var inv := _over.get_global_transform_with_canvas().affine_inverse()
	return (inv * vr).grow(32.0)


## Kometa linii: łuk Béziera ze środkowego pola linii do tabliczki; głowa z krzyżem, ogon w barwie symbolu.
func _draw_comet(sh: Dictionary) -> void:
	var t0 := _l0(sh) + COMET_AT
	var u := (_t - t0) / COMET_S
	if u < 0.0 or u > 1.0:
		return
	var cells: Array = sh["cells"]
	var a := _cell_screen(int(cells[cells.size() / 2]))
	var b := _field(AMOUNT_C)
	var c := (a + b) * 0.5
	c.y = minf(a.y, b.y) - COMET_LIFT
	var col := grid.accent(str(sh["sym"]))
	for j in range(COMET_TAIL, 0, -1):
		var uj := u - float(j) * COMET_TAIL_DT / COMET_S
		if uj < 0.0:
			continue
		var s := lerpf(COMET_HEAD, COMET_TAIL_MIN, float(j) / COMET_TAIL)
		var q := _bez(a, c, b, uj).round()
		_over.draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), col)
	var h := _bez(a, c, b, u).round()
	var hs := COMET_HEAD
	_over.draw_rect(Rect2(h - Vector2(hs + 2.0, 3.0), Vector2(hs * 2.0 + 4.0, 6.0)), Color(col, 0.8))
	_over.draw_rect(Rect2(h - Vector2(3.0, hs + 2.0), Vector2(6.0, hs * 2.0 + 4.0)), Color(col, 0.8))
	_over.draw_rect(Rect2(h - Vector2(hs, hs) * 0.5, Vector2(hs, hs)), Pal.BONE)


## Struga krwi j: z topniejącego napisu po krzywej Béziera do oczodołu / nosa czaszki w łuku panelu.
func _stream_pts(j: int) -> Array[Vector2]:
	var sc := UiAssets.display_scale(_id("melt"))
	var p0 := _field(TOP) - _anchor(_id("melt")) * sc + STREAM_SRC_LP[j] * sc
	var p2 := Vector2(_px, 0) + STREAM_DST[j]
	var p1 := Vector2((p0.x + p2.x) * 0.5, -STREAM_LIFT[j])
	return [p0, p1, p2]


func _stream_t0(j: int) -> float:
	return _handoff() + STREAM_LAUNCH[j]


func _streams_end() -> float:
	if not _follow:
		return 0.0
	return _stream_t0(2) + STREAM_FLIGHT + _frames.length(_id("splash"))


func _draw_stream(j: int) -> void:
	var t0 := _stream_t0(j)
	if _t < t0:
		return
	var pts := _stream_pts(j)
	var cols: Array[Color] = [Pal.BLOOD, Pal.SCAB, Pal.SCAB_DARK]
	for ps in 2:  # najpierw obrys void, potem krew
		for k in range(STREAM_TAIL, 0, -1):
			var u := (_t - float(k) * STREAM_TAIL_DT - t0) / STREAM_FLIGHT
			if u < 0.0 or u > 1.0:
				continue
			var q := _snap(_bez(pts[0], pts[1], pts[2], pow(u, 1.5)))
			var band := 0 if k <= 11 else (1 if k <= 25 else 2)
			var s := float([21.0, 15.0, 9.0][band]) + (6.0 if ps == 0 else 0.0)
			_over.draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), Pal.VOID if ps == 0 else cols[band])
	var uh := (_t - t0) / STREAM_FLIGHT
	if uh <= 1.0:
		var n := _frames.count(_id("head"))
		if n > 0:
			_blit(_over, "head", _frames.frame_n(_id("head"), int((_t - t0) * _fps("head")) % n),
				_snap(_bez(pts[0], pts[1], pts[2], pow(uh, 1.5))))
	else:
		_blit(_over, "splash", _frame("splash", _t - t0 - STREAM_FLIGHT), pts[2])


static func _snap(v: Vector2) -> Vector2:
	return (v / SNAP).round() * SNAP


static func _bez(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
	var v := 1.0 - u
	return a * v * v + c * 2.0 * v * u + b * u * u
