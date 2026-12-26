# ReelBonus – reżyseria maszyny bonusowej w prawym panelu Piwnicy v6 (życzenie autora 16.12.2026: „3 czaszki →
# specjalna maszyna zamiast zwykłej, komunikat na środku, od razu spin”). Logika: ReelSystem (tryb `bonus`,
# zdarzenia `reels_spun.bonus_triggered`, `reels_bonus_spun`, snapshot `reels.mode`). UI tylko czyta i woła
# GameAPI.decide (ta sama wajcha – akcja `pull_lever`, w trybie bonus darmowa).
#
# Przebieg (czasy – ReelBonusTime): trafienie bonusu → skrócony pokaz (ReelPlay.bonus_entry): cień stempla na polu gry
# → UDERZENIE żelaznego stempla (BonusStampEntry) = start PRZEMIANY od ENTRY_MORPH_FROM (ReelBonusMorph: kurtyna krwi
# odsłania ramę bonusową od góry, złoto stygnie, łańcuchy), z wybuchu zostaje odcisk i nazwa bonusu → po przemianie
# wajcha (skórka bonusowa, pulsujące pierścienie gałki) przyjmuje pociągnięcie, gra cicha pętla
# oczekiwania → pociągnięcie: odcisk gaśnie, WIELKI BĘBEN (ReelBonusDrum) kręci się i staje na nagrodzie →
# po ostatnim spinie bonusu POWRÓT (kurtyna od góry zabiera czerwień) do zwykłej maszyny.
# Wielki bęben leży w paśmie `_reel_band` odsłanianym przez tę samą kurtynę co rama bonusowa: krwawe zmywanie zamienia
# maszynę 3×3 w bęben jedną przemianą, powrót zabiera go tak samo (decyzja autora 24.12.2026; dawniej 3 wysokie bębny).
# Reszta panelu (autor 24.12.2026): na czas bonusu zostają bęben z wajchą, zegar i przycisk menu. Liczniki i zakładki
# zasłania zwykły mur (ReelBonusLower) w tym samym paśmie kurtyny, a po jej przejściu są ukryte (`visible` –
# nieklikalne); wracają pod kurtyną powrotu. Licznik nagrody albo ikona MASZYN stają na murze tylko na chwilę dolotu.
# Pamięć: taśmy przemiany i stempla wczytywane w tle od chwili zdarzenia z czaszkami (wynik znany przed pokazem);
# zwalniane po użyciu (ReelBonusFrames.release).
# Piasek LECI przez cały bonus (decyzja autora 23.12.2026: animacje kosztują czas). `Hourglass.PAUSE_REELS_BONUS_ANIM`
# to tylko znacznik „animacja trwa” (Hourglass.anim_running) od wyzwolenia do końca powrotu: czeka na niego wizyta
# kontrolera, więc zdejmuje go każde wyjście – _to_idle (powrót, koniec życia, nowe życie) i _exit_tree.
# Wczytanie zapisu / wejście w trybie bonus: od razu rama bonusowa + odcisk z nazwą.
# „Ogranicz ruch”: przenikanie ram, odcisku i nazwy, wynik spinu od razu; „Wstrząs ekranu” wyłączony
# – panel nie drży.
# Wygląd (`reels.bonus_skin`, autor 26.12.2026): "volt" – obudowa elektryczna (bonus_volt.gd: łuk schodzi z góry,
# powrót to ta sama przemiana od końca), "old" – opisana wyżej krwawa z kurtyną. Przebieg i logika te same.
class_name ReelBonus
extends Node

enum St { IDLE, PENDING, MORPH, WAIT, SPIN, BACK }

const VOLT_SKIN := preload("res://scripts/ui/j4/bonus_volt.gd")
const LEVER_ROD := &"side_panel_bonus_lever"
const LEVER_KNOB := &"side_panel_bonus_lever_knob"
const FRAME_IDS := [&"side_panel_bonus_top", &"side_panel_bonus_fill", &"side_panel_bonus_bottom"]
const KNOB_GLOW := &"reel_morph_idle_galka"
## taśmy przemiany wejścia (zwalniane po wejściu) i części wspólne z powrotem
const IDS_IN := [&"reel_morph_kurtyna_we"]
const IDS_KEEP := [&"reel_morph_korona", &"reel_morph_idle_medalion"]
const IDS_OUT := [&"reel_morph_kurtyna_wy"]
const MODE_BONUS := "bonus"

var panel: Control
var reels: ReelGrid
var lever: ReelLever
var reel_hud: Control
var sfx: ReelSfx
var res_row: ResourceRowJ4
var niche: HourglassNiche

var state := St.IDLE
var frames := ReelBonusFrames.new()
var morph := ReelBonusMorph.new()
var banner: BonusStampEntry
var drum: ReelBonusDrum
var lower: ReelBonusLower

var _backdrop: Control
var _edge_light: PanelEdgeLight  # światło z panelu na pole (gładkie; dawniej łuna `poswiata` z ditherem)
var _frame_band: Control
var _frame_inner: Control
var _frame_pieces: Array[TextureRect] = []
var _patches: Control
var _low_band: Control
var _low_lin: Control
var _low_near: Control
var _reel_band: Control
var _lower_band: Control
var _hidden: Array[CanvasItem] = []  # elementy panelu ukryte na czas bonusu
var _top_lin: Control
var _top_near: Control
var _knob_glow: Sprite2D
var _rod_normal: Texture2D
var _knob_normal: Texture2D
var _bonus_skin := false
var _wear := ""  # nałożona skórka: "volt" / "old"
var _marked := false  # znacznik animacji zgłoszony
var _from_shot := false  # wejście ze stemplem (bez „Ogranicz ruch”)
var _fired: Dictionary = {}
var _knob_t := -1.0
var _shake_base := Vector2.ZERO
var _shaking := false
var _loop: AudioStreamPlayer
var _audible: bool = DisplayServer.get_name() != "headless"


## Wpina maszynę bonusową w panel (wołane z SidePanelJ4._make_reels po połączeniu sygnałów bębnów i wajchy).
static func attach(p: Control, g: ReelGrid, lv: ReelLever, hud: Control, fx: ReelSfx, rr: ResourceRowJ4,
		hn: HourglassNiche) -> ReelBonus:
	var b := ReelBonus.new()
	b.panel = p
	b.reels = g
	b.lever = lv
	b.reel_hud = hud
	b.sfx = fx
	b.res_row = rr
	b.niche = hn
	p.add_child(b)
	return b


func _ready() -> void:
	name = "ReelBonus"
	morph.frames = frames
	var crest := panel.get_node_or_null(^"Crest") as PanelCrest
	morph.hood = crest.hood() if crest != null else null
	_build_layers()
	reels.play_finished.connect(_on_normal_finished)
	lever.pulled.connect(_on_pulled)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.reels_bonus_spun.connect(_on_bonus_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: reset_from_snapshot())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _to_idle())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: reset_from_snapshot())
	_loop = AudioStreamPlayer.new()
	_loop.name = "BonusWaitLoop"
	add_child(_loop)
	_initial_sync.call_deferred()


## Pierwsze dopasowanie do snapshotu (odroczone z _ready). Pomijane, gdy panel zdążył już zareagować na zdarzenie
## automatu: wywołanie odroczone może się wykonać w środku przemiany – blokujące dociąganie taśm
## (ResourceLoader.load_threaded_get w ReelBonusFrames.get_sf) opróżnia kolejkę wywołań odroczonych – i wtedy
## skakało od razu do WAIT, gubiąc przemianę i stempel.
func _initial_sync() -> void:
	_raise_layers()
	if state == St.IDLE:
		reset_from_snapshot()


func _exit_tree() -> void:
	_unmark()


## Mur i warstwy wierzchnie nad zakładkami (panel dokłada je po automacie); przycisk menu zostaje na wierzchu.
func _raise_layers() -> void:
	for n: Control in [_lower_band, _top_lin, _top_near, drum.hud, banner.flash]:
		panel.move_child(n, -1)
	for c in panel.get_children():
		if c is HudMenuCorner:
			panel.move_child(c, -1)
			break


# --- elementy panelu poza bonusem ---

func _tabs() -> PanelTabs:
	return panel.call("tabs") as PanelTabs if panel.has_method("tabs") else null


## Kurtyna minęła element (mur go zasłania) – chowa go; `y` – dolna krawędź odsłoniętej ramy bonusowej.
func _hide_passed(y: float) -> void:
	for c: Control in [res_row, _tabs()]:
		if c == null or not c.visible or y < _bottom_of(c):
			continue
		c.visible = false
		_hidden.append(c)


func _bottom_of(c: Control) -> float:
	if c is PanelTabs:
		var r := SidePanelSlots.rect("tab_machines")
		return minf(c.position.y + r.end.y, ReelBonusMorph.PANEL_H)
	return c.position.y + c.size.y


## Wszystko wraca (jeszcze pod murem, który zabiera kurtyna powrotu).
func _show_hidden() -> void:
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()


func _step_lower(delta: float) -> void:
	if state != St.BACK:  # licznik nagrody zostaje, aż zabierze go kurtyna powrotu
		lower.show_item(ReelBonusLower.MACHINES if state == St.SPIN and drum.tab_due() else drum.counter_due())
	lower.panel_h = maxf(panel.size.y, ReelBonusLower.DESIGN_H)
	lower.advance(delta)


# --- węzły ---

func _ctl(n: String, parent: Node, filt := CanvasItem.TEXTURE_FILTER_LINEAR) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(1920, 1080)
	c.texture_filter = filt
	parent.add_child(c)
	return c


## Pasmo przycinane w pionie (clip_contents); zawartość w układzie panelu w `inner`.
func _band(n: String, after: Node) -> Array[Control]:
	var band := _ctl(n, panel)
	band.clip_contents = true
	band.visible = false
	panel.move_child(band, after.get_index() + 1)
	var inner := _ctl("Inner", band)
	return [band, inner]


func _build_layers() -> void:
	# scena pod panelem: łuna i stempel (pierwsze dziecko panelu – rama panelu rysuje się nad nimi)
	_backdrop = _ctl("BonusBackdrop", panel)
	panel.move_child(_backdrop, 0)
	_edge_light = PanelEdgeLight.new()
	_edge_light.name = "EdgeLight"
	_backdrop.add_child(_edge_light)
	banner = BonusStampEntry.new()
	banner.sfx = sfx
	_backdrop.add_child(banner)
	# rama bonusowa (nad zwykłą ramą, pod licznikami)
	var bottom := panel.get_node("Bottom")
	var fb := _band("BonusFrame", bottom)
	_frame_band = fb[0]
	_frame_inner = fb[1]
	for id: StringName in FRAME_IDS:
		var r := TextureRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.stretch_mode = TextureRect.STRETCH_TILE if id == &"side_panel_bonus_fill" else TextureRect.STRETCH_KEEP
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_frame_inner.add_child(r)
		_frame_pieces.append(r)
	_patches = _ctl("Patches", _frame_inner)  # grafiki ramy i muru: _wear_skin
	_patches.draw.connect(func() -> void: morph.draw_patches(_patches))
	# nad zwykłymi bębnami, pod ramą bonusową: łuk, oczy, szczeliny
	var lb := _band("BonusLow", reels)
	_low_band = lb[0]
	_low_lin = _ctl("Lin", lb[1])
	_low_lin.draw.connect(func() -> void: morph.draw_low(_low_lin))
	_low_near = _ctl("Near", lb[1], CanvasItem.TEXTURE_FILTER_NEAREST)
	_low_near.draw.connect(func() -> void: morph.draw_low_near(_low_near))
	# wielki bęben
	var rb := _band("BonusReelsBand", _low_band)
	_reel_band = rb[0]
	drum = ReelBonusDrum.new()
	drum.sfx = sfx
	drum.res_row = res_row
	drum.niche = niche
	rb[1].add_child(drum)
	drum.play_finished.connect(_on_bonus_finished)
	var pz := ReelBonusPrize.new()
	pz.panel = panel
	pz.sfx = sfx
	add_child(pz)
	drum.prize = pz
	var wb := _band("BonusLowerBand", _reel_band)  # nad licznikami i zakładkami (_raise_layers)
	_lower_band = wb[0]
	lower = ReelBonusLower.new()
	lower.res_row = res_row
	wb[1].add_child(lower)
	drum.lower = lower
	pz.lower = lower
	# wierzch panelu
	_top_lin = _ctl("BonusTop", panel)
	_top_lin.draw.connect(func() -> void: morph.draw_top(_top_lin, state == St.WAIT or state == St.SPIN))
	_top_near = _ctl("BonusTopNear", panel, CanvasItem.TEXTURE_FILTER_NEAREST)
	_top_near.draw.connect(func() -> void: morph.draw_top_near(_top_near))
	drum.make_hud(panel)
	for n: Control in [_top_lin, _top_near, drum.hud]:
		n.visible = false
	panel.add_child(banner.flash)
	# poświata gałki – dziecko gałki wajchy (jedzie z nią)
	var knob := lever.find_child("Knob", true, false) as Sprite2D
	var rod := lever.find_child("Rod", true, false) as Sprite2D
	if knob != null and rod != null:
		_knob_normal = knob.texture
		_rod_normal = rod.texture
		_knob_glow = Sprite2D.new()
		_knob_glow.name = "BonusGlow"
		_knob_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_knob_glow.visible = false
		knob.add_child(_knob_glow)
	_wear_skin()


# --- skórka ---

func volt() -> bool:
	return morph.volt != null


## Nakłada skórkę z danych (na początku każdego bonusu – przełącznik działa bez przebudowy panelu).
func _wear_skin() -> void:
	var on := VOLT_SKIN.enabled()
	var want := "volt" if on else "old"
	if _wear == want:
		return
	_wear = want
	morph.volt = VOLT_SKIN.new() if on else null
	if on:
		morph.volt.frames = frames
	var ids: Array = VOLT_SKIN.FRAME_IDS if on else FRAME_IDS
	for i in _frame_pieces.size():
		_frame_pieces[i].texture = UiAssets.texture(ids[i], Vector2i(519, 24))
		UiAssets.apply_filter(_frame_pieces[i], ids[i])
	lower.set_skin(VOLT_SKIN.WALL if on else ReelBonusLower.WALL, on)
	drum.volt = on
	_edge_light.volt = on


func _ids_in() -> Array:
	return VOLT_SKIN.IDS_MORPH if volt() else IDS_IN


func _ids_keep() -> Array:
	return VOLT_SKIN.IDS_KEEP if volt() else IDS_KEEP


func _ids_out() -> Array:
	return VOLT_SKIN.IDS_MORPH if volt() else IDS_OUT


## Dźwięk skórki elektrycznej: [id, od sekundy pliku, dB] z istniejących wpisów data/audio.json.
func _volt_sound(s: Array) -> void:
	if not Settings.reduce_motion:
		sfx.play(str(s[0]), float(s[1]), 1.0, float(s[2]))


# --- stan ---

func _snap_reels() -> Dictionary:
	return (Run.snapshot().get("reels", {}) as Dictionary) if Run.is_alive else {}


## Wczytanie / nowe życie: tryb bonus ze snapshotu → od razu rama bonusowa i odcisk (bez wejścia).
func reset_from_snapshot(force := false) -> void:
	var rs := _snap_reels()
	if str(rs.get("mode", "")) != MODE_BONUS and not force:
		if state != St.IDLE or _marked:
			_to_idle()
		return
	_mark()
	_wear_skin()
	frames.request(_ids_keep())
	for id: StringName in _ids_keep():
		frames.get_sf(id)
	drum.reset(rs)
	lower.reset()
	morph.t_in = -1.0
	morph.t_out = -1.0
	banner.start(BonusStampEntry.SETTLED)
	_fired.clear()
	_enter_wait()


func _on_spun(p: Dictionary) -> void:
	if not bool(p.get("bonus_triggered", false)):
		return
	state = St.PENDING
	_mark()
	_wear_skin()
	frames.request(_ids_in() + _ids_keep())
	banner.request()
	# żary lecą z pól wszystkich trafionych linii (wielka wygrana); oczy zapalają się tylko na polach linii czaszek
	var skull := str(DB.balance.get_value("reels.bonus.triggers.sym_line", ""))
	if skull == "":
		skull = "skull"  # id symbolu czaszki (oczy na polach)
	morph.skull_pts.clear()
	morph.ember_pts.clear()
	_from_shot = ReelBigShot._wants(p) and not Settings.reduce_motion
	if _from_shot:
		return  # przemiana od uderzenia stempla (koniec skróconego pokazu – ReelPlay.bonus_entry)
	for w: Variant in p.get("wins", []):
		var d := w as Dictionary
		if int(d.get("line", -1)) < 0:
			continue
		for c: Variant in d.get("cells", []):
			var pt := reels.cell_center(int(c))
			if not morph.ember_pts.has(pt):
				morph.ember_pts.append(pt)
			if str(d.get("sym", "")) == skull and not morph.skull_pts.has(pt):
				morph.skull_pts.append(pt)


func _on_normal_finished() -> void:
	if state == St.PENDING:
		_start_morph()


func _start_morph() -> void:
	state = St.MORPH
	lever.busy = true
	for id: StringName in _ids_in() + _ids_keep():
		frames.get_sf(id)
	drum.reset(_snap_reels())
	lower.reset()
	morph.t_in = ReelBonusTime.ENTRY_MORPH_FROM if _from_shot and not volt() else 0.0
	morph.t_out = -1.0
	_fired.clear()
	_show_layers(true)
	if _from_shot:
		# uderzenie stempla; dźwięk przemiany od miejsca pliku zgodnego z jej osią
		banner.start_blast()
	if volt():
		_volt_sound(VOLT_SKIN.SND_CHARGE)
	elif _from_shot:
		_fired[&"morph"] = true
		sfx.play("reel_bonus_morph", maxf(0.0, morph.t_in - ReelBonusTime.SND_MORPH_AT), 1.0,
			BonusStampEntry.MORPH_DB)
	elif not Settings.reduce_motion:
		sfx.play("reel_bonus_trigger", ReelBonusTime.SND_TRIGGER_FROM)
	_from_shot = false


func _enter_wait() -> void:
	state = St.WAIT
	_show_layers(true)
	_hide_passed(INF)
	_set_skin(true)
	reels.visible = false
	reel_hud.visible = false
	_frame_band.clip_contents = false
	_reel_band.clip_contents = false
	_lower_band.clip_contents = false
	_knob_t = 0.0 if _knob_t < 0.0 else _knob_t
	frames.release(_ids_in())


func _on_pulled() -> void:
	if state != St.IDLE and state != St.PENDING:
		lever.busy = true


func _on_bonus_spun(p: Dictionary) -> void:
	if state == St.IDLE or state == St.PENDING:
		reset_from_snapshot(true)  # spin bez wejścia (np. wajcha w tej samej klatce co wczytanie) – rama od razu
	frames.request(_ids_out())
	state = St.SPIN
	lever.busy = true
	banner.leave()
	_knob_t = -1.0
	_stop_loop()
	drum.start(p)


func _on_bonus_finished() -> void:
	if str(_snap_reels().get("mode", "")) == MODE_BONUS:
		_enter_wait()  # kolejny darmowy rzut (reels.bonus.spins > 1)
		return
	state = St.BACK
	for id: StringName in _ids_out():
		frames.get_sf(id)
	morph.t_out = 0.0
	_fired.clear()
	_show_hidden()
	reels.visible = true
	reel_hud.visible = true
	_frame_band.clip_contents = true
	_reel_band.clip_contents = true
	_lower_band.clip_contents = true


func _to_idle() -> void:
	state = St.IDLE
	if _edge_light != null:
		_edge_light.boost = 0.0
	morph.t_in = -1.0
	morph.t_out = -1.0
	banner.hide_now()
	drum.stop()
	_stop_loop()
	_show_layers(false)
	_show_hidden()
	niche.clock_only = false
	_set_crest_fade(1.0)
	_set_skin(false)
	reels.visible = true
	reel_hud.visible = true
	_knob_t = -1.0
	if _knob_glow != null:
		_knob_glow.visible = false
	lever.busy = reels.busy()
	_apply_shake(Vector2.ZERO)
	_unmark()
	frames.release_all()


func _show_layers(on: bool) -> void:
	lever.hide_cost = on
	for n: Control in [_frame_band, _low_band, _reel_band, _lower_band, _top_lin, _top_near, drum.hud]:
		n.visible = on
	_frame_band.clip_contents = true
	_reel_band.clip_contents = true
	_lower_band.clip_contents = true


## Znacznik „animacja bonusu trwa” (piasek leci). Zawsze zgłaszany od nowa: start życia czyści znaczniki Hourglass.
func _mark() -> void:
	if Run.is_alive:
		Hourglass.push_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
		_marked = true


func _unmark() -> void:
	if _marked:
		Hourglass.pop_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
		_marked = false


func _set_skin(bonus: bool) -> void:
	if bonus == _bonus_skin or _knob_normal == null:
		return
	_bonus_skin = bonus
	var knob := lever.find_child("Knob", true, false) as Sprite2D
	var rod := lever.find_child("Rod", true, false) as Sprite2D
	knob.texture = UiAssets.texture(VOLT_SKIN.LEVER_KNOB if volt() else LEVER_KNOB) if bonus else _knob_normal
	rod.texture = UiAssets.texture(VOLT_SKIN.LEVER_ROD if volt() else LEVER_ROD) if bonus else _rod_normal
	lever.spin_sound = "reel_drum_spin" if bonus else ""


# --- klatka ---

func _process(delta: float) -> void:
	if state == St.PENDING and _from_shot:
		_charge_banner()
	if state == St.IDLE or state == St.PENDING:
		return
	match state:
		St.MORPH:
			morph.t_in += delta
			if volt():
				if not _fired.has(&"blast") and morph.t_in >= morph.in_s() - VOLT_SKIN.SND_BLAST_PEAK_S:
					_fired[&"blast"] = true
					_volt_sound(VOLT_SKIN.SND_BLAST)
			else:
				_cue(&"morph", ReelBonusTime.SND_MORPH_AT, morph.t_in, "reel_bonus_morph")
			var rm := Settings.reduce_motion  # „Ogranicz ruch”: przenikanie ram, odcisk od razu
			if not banner.active():
				banner.start()
			var lever_y := SidePanelSlots.rect("lever").get_center().y
			if morph.band().y >= lever_y:
				_set_skin(true)
			if morph.t_in >= (ReelBonusTime.RM_FADE_IN_S if rm else morph.in_s()):
				_enter_wait()
		St.WAIT, St.SPIN:
			morph.idle_t += delta
		St.BACK:
			morph.t_out += delta
			if not volt():
				_cue(&"back", ReelBonusTime.SND_BACK_AT, morph.t_out, "reel_bonus_morph_back")
			elif not _fired.has(&"back"):
				_fired[&"back"] = true
				_volt_sound(VOLT_SKIN.SND_BACK)
			var lc := SidePanelSlots.rect("lever").get_center().y
			var b := morph.band()
			if b.x >= lc or b.y < lc or Settings.reduce_motion:
				_set_skin(false)
			if morph.t_out >= (ReelBonusTime.RM_FADE_OUT_S if Settings.reduce_motion else morph.out_s()):
				_to_idle()
				return
	if banner.active():
		banner.advance(delta)
		if state == St.WAIT and banner.ready_for_pull() and not _loop.playing:
			_start_loop()
	if state == St.WAIT:
		lever.busy = not banner.ready_for_pull() and banner.active()
	elif state != St.IDLE:
		lever.busy = true
	drum.set_power(_drum_power())
	drum.advance(delta)
	if state == St.IDLE:
		return
	_step_lower(delta)
	_knob(delta)
	_layout()
	_redraw()


## Światło w bębnie: spod kurtyny wychodzi przygaszony i rozjaśnia się łagodnie razem z łuną (bez błysku).
func _drum_power() -> float:
	if state != St.MORPH or Settings.reduce_motion:
		return 1.0
	if volt():
		return lerpf(0.4, 1.0, smoothstep(0.35, 1.0, morph.t_in / morph.in_s()))
	return lerpf(0.4, 1.0, smoothstep(ReelBonusTime.GLOW_IN.x, ReelBonusTime.GLOW_IN.y, morph.t_in))


## Cień i opadający stempel w czasie skróconego pokazu wygranej (koniec pokazu = uderzenie).
func _charge_banner() -> void:
	var p := reels.play()
	if p == null or not p.bonus_entry:
		return
	_place_banner(panel.global_position.x)
	banner.charge(reels.play_time() - p.end_s)


## Jednorazowy dźwięk w chwili `at` osi `t`.
func _cue(key: StringName, at: float, t: float, snd: String) -> void:
	if _fired.has(key) or t < at:
		return
	_fired[key] = true
	if not Settings.reduce_motion or key != &"morph":
		sfx.play(snd)


func _knob(delta: float) -> void:
	if _knob_glow == null:
		return
	var id := VOLT_SKIN.KNOB_GLOW if volt() else KNOB_GLOW
	var in_t := morph.in_s() - ReelBonusTime.KNOB_IN_S  # kończy się razem z przemianą
	var on := state == St.WAIT or (state == St.MORPH and morph.t_in >= in_t)
	if on and banner.active() and not banner.ready_for_pull() and state == St.WAIT:
		on = true
	_knob_glow.visible = on
	if not on:
		return
	_knob_t = maxf(_knob_t, 0.0) + delta
	var tex := frames.frame(id, 0.0 if Settings.reduce_motion else _knob_t, true)
	if tex == null:
		frames.get_sf(id)
		tex = frames.frame(id, _knob_t, true)
	_knob_glow.texture = tex
	var t_in := morph.t_in - in_t if state == St.MORPH else ReelBonusTime.KNOB_IN_S
	_knob_glow.modulate.a = clampf(t_in / ReelBonusTime.KNOB_IN_S, 0.0, 1.0)


## Pasma odsłonięcia, drżenie panelu, kotwice sceny (stempel na środku pola gry).
func _layout() -> void:
	morph.panel_h = panel.size.y
	var b := morph.band()
	_set_band(_frame_band, b)
	_set_band(_reel_band, b)
	_set_band(_lower_band, b)
	if state == St.MORPH and not Settings.reduce_motion:
		_hide_passed(b.y)
	var clock := SidePanelSlots.rect("timer").get_center().y
	niche.clock_only = b.x < clock and b.y > clock  # koszt pociągnięcia znika z wajchą zwykłej maszyny
	_set_band(_low_band, Vector2(b.y, 1080.0) if morph.entering() else Vector2(1080, 1080))
	var a := morph.fade()
	_frame_band.modulate.a = a
	_reel_band.modulate.a = a
	_lower_band.modulate.a = a
	_set_crest_fade(1.0 - a if Settings.reduce_motion else 1.0)
	for i in _frame_pieces.size():  # jak zwykła rama: góra, pas, dół (SidePanelJ4._place_frame)
		var src := panel.get_node(["Frame", "Fill", "Bottom"][i]) as Control
		_frame_pieces[i].position = src.position
		_frame_pieces[i].size = src.size
		_frame_pieces[i].visible = src.visible
	var sh := morph.shake() + drum.shake()
	_apply_shake(sh)
	_backdrop.position = -sh  # scena nie drży razem z panelem
	_place_banner(panel.global_position.x - sh.x)


## Projekt wejścia (1401 × 1080) na środku pola gry; `x0` – lewa krawędź panelu bez drżenia.
func _place_banner(x0: float) -> void:
	var vh := panel.get_viewport_rect().size.y
	var dx := roundf((x0 - BonusStampEntry.DESIGN_FIELD_W) * 0.5)
	banner.global_position = Vector2(dx, roundf((vh - 1080.0) * 0.5))
	banner.field_right = x0 - dx


## „Ogranicz ruch”: kaptur mocy klasy przenika razem z ramą (przycina się sam – PanelCrest.open_band).
func _set_crest_fade(a: float) -> void:
	var c := panel.get_node_or_null(^"Crest") as CanvasItem
	if c != null:
		c.modulate.a = a


func _set_band(band: Control, yy: Vector2) -> void:
	band.position = Vector2(0, yy.x)
	band.size = Vector2(maxf(panel.size.x, 1.0), maxf(0.0, yy.y - yy.x))
	(band.get_child(0) as Control).position = Vector2(0, -yy.x)


func _apply_shake(off: Vector2) -> void:
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = panel.position
	if _shaking:
		panel.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false


func _redraw() -> void:
	_edge_light.boost = morph.glow() if state != St.IDLE and state != St.PENDING else 0.0
	for c: Control in [_patches, _low_lin, _low_near, _top_lin, _top_near]:
		c.queue_redraw()


# --- pętla oczekiwania ---

func _start_loop() -> void:
	var snd: Variant = (DB.audio.get("sounds", {}) as Dictionary).get("reel_bonus_wait_loop", null)
	if not snd is Dictionary or not _audible:
		return
	var path := str((snd as Dictionary).get("file", ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	var s := load(path)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		var bytes := 2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / (bytes * (2 if w.stereo else 1))
		s = w
	_loop.stream = s as AudioStream
	_loop.bus = StringName(str((snd as Dictionary).get("bus", "SFX")))
	_loop.volume_db = float((snd as Dictionary).get("volume_db", 0.0))
	_loop.play()


func _stop_loop() -> void:
	if _loop != null:
		_loop.stop()
		_loop.stream = null
