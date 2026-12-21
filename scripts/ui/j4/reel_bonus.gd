# ReelBonus – reżyseria maszyny bonusowej w prawym panelu Piwnicy v6 (życzenie autora 16.12.2026: „3 czaszki →
# specjalna maszyna zamiast zwykłej, komunikat na środku, od razu spin”). Logika: ReelSystem (tryb `bonus`,
# zdarzenia `reels_spun.bonus_triggered`, `reels_bonus_spun`, snapshot `reels.mode`). UI tylko czyta i woła
# GameAPI.decide (ta sama wajcha – akcja `pull_lever`, w trybie bonus darmowa).
#
# Przebieg (czasy – ReelBonusTime): trafienie bonusu → dwa uderzenia (ReelBigShot, ReelPlay.bonus_entry): zalążek na
# polu gry (wybuch 1) → klatki uderzeniowe (wybuch 2) = start PRZEMIANY od ENTRY_MORPH_FROM i Karta Wyroku wyłania się
# z wybuchu na środku pola (ReelBonusBanner.start_blast; przyciemnienie pola przechodzi w przyciemnienie
# komunikatu); wyzwolenie linią `triggers.sym_line` – zwykły pokaz wygranej (ReelGrid/ReelHud) → PRZEMIANA od 0
# (ReelBonusMorph: oczy czaszek, żary do łuku, szczeliny, kurtyna krwi odsłania ramę bonusową od góry, złoto stygnie,
# łańcuchy, błysk medalionu) → w 1,3 s przemiany wchodzi KOMUNIKAT (ReelBonusBanner) na środku pola gry → od
# klatki 60 komunikatu wajcha (skórka bonusowa, pulsujące pierścienie gałki) przyjmuje pociągnięcie, gra cicha pętla
# oczekiwania → pociągnięcie: komunikat wychodzi, bębny bonusowe (ReelBonusReels) kręcą się i pokazują nagrody →
# po ostatnim spinie bonusu POWRÓT (kurtyna od góry zabiera czerwień) do zwykłej maszyny.
# Pamięć: taśmy przemiany i komunikatu wczytywane w tle od chwili zdarzenia z czaszkami (wynik znany przed pokazem),
# taśmy nagród – od chwili wyniku spinu bonusowego; zwalniane po użyciu (ReelBonusFrames.release).
# Piasek: tryb bonus pauzuje logika (ReelSystem → Hourglass.PAUSE_REELS_BONUS); UI trzyma własną pauzę animacji
# (`Hourglass.PAUSE_REELS_BONUS_ANIM`) od wyzwolenia do końca powrotu – czytanie komunikatu i pokaz nagród po ostatnim
# spinie nie kosztują życia. Wczytanie zapisu / wejście w trybie bonus: od razu rama bonusowa + komunikat w pętli.
# „Ogranicz ruch”: przenikanie ram, komunikat ze statycznych obrazów, wynik spinu od razu; „Wstrząs ekranu” wyłączony
# – panel nie drży.
class_name ReelBonus
extends Node

enum St { IDLE, PENDING, MORPH, WAIT, SPIN, BACK }

const PAUSE_REASON: StringName = &"reels_bonus_anim"  # = Hourglass.PAUSE_REELS_BONUS_ANIM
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
var banner: ReelBonusBanner
var breels: ReelBonusReels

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
var _top_lin: Control
var _top_near: Control
var _top_add: Control
var _knob_glow: Sprite2D
var _rod_normal: Texture2D
var _knob_normal: Texture2D
var _bonus_skin := false
var _paused := false
var _from_shot := false  # wejście z Wielkiego Strzału (strugi krwi zamiast oczu czaszek i żarów)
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
## skakało od razu do WAIT, gubiąc przemianę i Kartę Wyroku z wybuchu 2.
func _initial_sync() -> void:
	if state == St.IDLE:
		reset_from_snapshot()


func _exit_tree() -> void:
	if _paused:
		Hourglass.pop_pause(PAUSE_REASON)
		_paused = false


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
	# scena pod panelem: łuna i komunikat (pierwsze dziecko panelu – rama panelu rysuje się nad nimi)
	_backdrop = _ctl("BonusBackdrop", panel)
	panel.move_child(_backdrop, 0)
	_edge_light = PanelEdgeLight.new()
	_edge_light.name = "EdgeLight"
	_backdrop.add_child(_edge_light)
	banner = ReelBonusBanner.new()
	banner.frames = frames
	banner.visible = false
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
		r.texture = UiAssets.texture(id, Vector2i(519, 24))
		UiAssets.apply_filter(r, id)
		_frame_inner.add_child(r)
		_frame_pieces.append(r)
	_patches = _ctl("Patches", _frame_inner)
	_patches.draw.connect(func() -> void: morph.draw_patches(_patches))
	# nad zwykłymi bębnami, pod ramą bonusową: łuk, oczy, szczeliny
	var lb := _band("BonusLow", reels)
	_low_band = lb[0]
	_low_lin = _ctl("Lin", lb[1])
	_low_lin.draw.connect(func() -> void: morph.draw_low(_low_lin))
	_low_near = _ctl("Near", lb[1], CanvasItem.TEXTURE_FILTER_NEAREST)
	_low_near.draw.connect(func() -> void: morph.draw_low_near(_low_near))
	# bębny bonusowe
	var rb := _band("BonusReelsBand", _low_band)
	_reel_band = rb[0]
	breels = ReelBonusReels.new()
	breels.frames = frames
	breels.sfx = sfx
	breels.res_row = res_row
	breels.niche = niche
	rb[1].add_child(breels)
	breels.play_finished.connect(_on_bonus_finished)
	var pz := ReelBonusPrize.new()
	pz.panel = panel
	pz.sfx = sfx
	pz.res_row = res_row
	pz.niche = niche
	add_child(pz)
	breels.prize = pz
	# wierzch panelu
	_top_lin = _ctl("BonusTop", panel)
	_top_lin.draw.connect(func() -> void: morph.draw_top(_top_lin, state == St.WAIT or state == St.SPIN))
	_top_near = _ctl("BonusTopNear", panel, CanvasItem.TEXTURE_FILTER_NEAREST)
	_top_near.draw.connect(func() -> void: morph.draw_top_near(_top_near))
	_top_add = _ctl("BonusFlash", panel)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_top_add.material = add
	_top_add.draw.connect(func() -> void: morph.draw_flash(_top_add, panel.size.x))
	breels.make_hud(panel)
	for n: Control in [_top_lin, _top_near, _top_add, breels.hud]:
		n.visible = false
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


# --- stan ---

func _snap_reels() -> Dictionary:
	return (Run.snapshot().get("reels", {}) as Dictionary) if Run.is_alive else {}


## Wczytanie / nowe życie: tryb bonus ze snapshotu → od razu rama bonusowa i komunikat w pętli (bez wejścia).
func reset_from_snapshot(force := false) -> void:
	var rs := _snap_reels()
	if str(rs.get("mode", "")) != MODE_BONUS and not force:
		if state != St.IDLE and state != St.PENDING:
			_to_idle()
		return
	_paused = Hourglass.is_paused_by(PAUSE_REASON)  # zapis życia tej pauzy nie trzyma – bez podwójnej / brakującej
	_push_pause()
	var lng := ReelBonusBanner.lang_now()
	frames.request(IDS_KEEP + ReelBonusBanner.anim_ids(lng) + [ReelBonusReels.IDLE_ID])
	for id: StringName in IDS_KEEP + ReelBonusBanner.anim_ids(lng) + ReelBonusBanner.loop_ids(lng):
		frames.get_sf(id)
	breels.reset(rs)
	morph.t_in = -1.0
	morph.t_out = -1.0
	banner.start(ReelBonusTime.BANNER_READY_S + 2.0)
	_fired.clear()
	_fired[&"banner"] = true
	_enter_wait()


func _on_spun(p: Dictionary) -> void:
	if not bool(p.get("bonus_triggered", false)):
		return
	state = St.PENDING
	_push_pause()
	var lng := ReelBonusBanner.lang_now()
	frames.request(IDS_IN + IDS_KEEP + ReelBonusBanner.anim_ids(lng) + [ReelBonusReels.IDLE_ID])
	# żary lecą z pól wszystkich trafionych linii (wielka wygrana); oczy zapalają się tylko na polach linii czaszek
	var skull := str(DB.balance.get_value("reels.bonus.triggers.sym_line", ""))
	if skull == "":
		skull = "skull"  # id symbolu czaszki (oczy na łuku)
	morph.skull_pts.clear()
	morph.ember_pts.clear()
	_from_shot = ReelBigShot._wants(p) and not Settings.reduce_motion
	if _from_shot:
		return  # przemiana od wybuchu 2 (koniec skróconego pokazu Wielkiego Strzału – ReelPlay.bonus_entry)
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
	for id: StringName in IDS_IN + IDS_KEEP:
		frames.get_sf(id)
	breels.reset(_snap_reels())
	morph.t_in = ReelBonusTime.ENTRY_MORPH_FROM if _from_shot else 0.0
	morph.t_out = -1.0
	_fired.clear()
	_show_layers(true)
	if _from_shot:
		# wejście z wybuchu 2 (ReelBigShot): karta wyłania się z wybuchu na miejscu; dźwięki przemiany i komunikatu
		# od miejsc plików zgodnych z ich osiami (kulminacje bez zmian względem obrazu)
		banner.start_blast()
		_fired[&"morph"] = true
		_fired[&"banner"] = true
		sfx.play("reel_bonus_morph", maxf(0.0, morph.t_in - ReelBonusTime.SND_MORPH_AT))
		sfx.play("reel_bonus_banner", maxf(0.0, banner.time() - ReelBonusTime.BANNER_SND_AT))
	elif not Settings.reduce_motion:
		sfx.play("reel_bonus_trigger", ReelBonusTime.SND_TRIGGER_FROM)
	_from_shot = false


func _enter_wait() -> void:
	state = St.WAIT
	_show_layers(true)
	_set_skin(true)
	reels.visible = false
	reel_hud.visible = false
	_frame_band.clip_contents = false
	_reel_band.clip_contents = false
	_knob_t = 0.0 if _knob_t < 0.0 else _knob_t
	frames.release(IDS_IN)


func _on_pulled() -> void:
	if state != St.IDLE and state != St.PENDING:
		lever.busy = true


func _on_bonus_spun(p: Dictionary) -> void:
	if state == St.IDLE or state == St.PENDING:
		reset_from_snapshot(true)  # spin bez wejścia (np. wajcha w tej samej klatce co wczytanie) – rama od razu
	frames.request(ReelBonusReels.strip_ids(p) + IDS_OUT)
	for id: Variant in ReelBonusReels.strip_ids(p):
		frames.get_sf(StringName(str(id)))
	state = St.SPIN
	lever.busy = true
	banner.leave()
	_knob_t = -1.0
	_stop_loop()
	breels.start(p)


func _on_bonus_finished() -> void:
	frames.release(ReelBonusReels.strip_ids(breels_payload()))
	if str(_snap_reels().get("mode", "")) == MODE_BONUS:
		_enter_wait()  # kolejny darmowy spin (reels.bonus.spins > 1)
		return
	state = St.BACK
	frames.get_sf(&"reel_morph_kurtyna_wy")
	morph.t_out = 0.0
	_fired.clear()
	reels.visible = true
	reel_hud.visible = true
	_frame_band.clip_contents = true
	_reel_band.clip_contents = true


func breels_payload() -> Dictionary:
	var lb: Variant = _snap_reels().get("last_bonus", {})
	return lb if lb is Dictionary else {}


func _to_idle() -> void:
	state = St.IDLE
	if _edge_light != null:
		_edge_light.boost = 0.0
	morph.t_in = -1.0
	morph.t_out = -1.0
	banner.hide_now()
	breels.prize.stop()
	_stop_loop()
	_show_layers(false)
	_set_skin(false)
	reels.visible = true
	reel_hud.visible = true
	_knob_t = -1.0
	if _knob_glow != null:
		_knob_glow.visible = false
	lever.busy = reels.busy()
	_apply_shake(Vector2.ZERO)
	_pop_pause()
	frames.release_all()


func _show_layers(on: bool) -> void:
	lever.hide_cost = on
	for n: Control in [_frame_band, _low_band, _reel_band, _top_lin, _top_near, _top_add, breels.hud]:
		n.visible = on
	_frame_band.clip_contents = true
	_reel_band.clip_contents = true


func _push_pause() -> void:
	if not _paused and Run.is_alive:
		Hourglass.push_pause(PAUSE_REASON)
		_paused = true


func _pop_pause() -> void:
	if _paused:
		Hourglass.pop_pause(PAUSE_REASON)
		_paused = false


func _set_skin(bonus: bool) -> void:
	if bonus == _bonus_skin or _knob_normal == null:
		return
	_bonus_skin = bonus
	var knob := lever.find_child("Knob", true, false) as Sprite2D
	var rod := lever.find_child("Rod", true, false) as Sprite2D
	knob.texture = UiAssets.texture(LEVER_KNOB) if bonus else _knob_normal
	rod.texture = UiAssets.texture(LEVER_ROD) if bonus else _rod_normal
	lever.spin_sound = "reel_bonus_spin" if bonus else ""


# --- klatka ---

func _process(delta: float) -> void:
	if state == St.IDLE or state == St.PENDING:
		return
	match state:
		St.MORPH:
			morph.t_in += delta
			_cue(&"morph", ReelBonusTime.SND_MORPH_AT, morph.t_in, "reel_bonus_morph")
			var rm := Settings.reduce_motion  # „Ogranicz ruch”: przenikanie ram i komunikat od razu
			if morph.t_in >= (0.0 if rm else ReelBonusTime.BANNER_AT) and not banner.active():
				banner.start()
				for id: Variant in ReelBonusBanner.anim_ids(banner.lang):
					frames.get_sf(StringName(str(id)))
			var lever_y := SidePanelSlots.rect("lever").get_center().y
			if morph.band().y >= lever_y:
				_set_skin(true)
			if morph.t_in >= (ReelBonusTime.RM_FADE_IN_S if rm else ReelBonusTime.MORPH_S):
				_enter_wait()
		St.WAIT, St.SPIN:
			morph.idle_t += delta
		St.BACK:
			morph.t_out += delta
			_cue(&"back", ReelBonusTime.SND_BACK_AT, morph.t_out, "reel_bonus_morph_back")
			if morph.band().x >= SidePanelSlots.rect("lever").get_center().y or Settings.reduce_motion:
				_set_skin(false)
			if morph.t_out >= (ReelBonusTime.RM_FADE_OUT_S if Settings.reduce_motion else ReelBonusTime.BACK_S):
				_to_idle()
				return
	if banner.active():
		banner.advance(delta)
		var bt := banner.ready_for_pull()
		_cue(&"banner", ReelBonusTime.BANNER_SND_AT, _banner_time(), "reel_bonus_banner")
		if state == St.WAIT and bt and not _loop.playing:
			_start_loop()
	if state == St.WAIT:
		lever.busy = not banner.ready_for_pull() and banner.active()
	elif state != St.IDLE:
		lever.busy = true
	breels.advance(delta)
	_knob(delta)
	_layout()
	_redraw()


func _banner_time() -> float:
	return morph.t_in - ReelBonusTime.BANNER_AT if state == St.MORPH else 99.0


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
	var on := state == St.WAIT or (state == St.MORPH and morph.t_in >= ReelBonusTime.KNOB_IN_T)
	if on and banner.active() and not banner.ready_for_pull() and state == St.WAIT:
		on = true
	_knob_glow.visible = on
	if not on:
		return
	_knob_t = maxf(_knob_t, 0.0) + delta
	var tex := frames.frame(KNOB_GLOW, 0.0 if Settings.reduce_motion else _knob_t, true)
	if tex == null:
		frames.get_sf(KNOB_GLOW)
		tex = frames.frame(KNOB_GLOW, _knob_t, true)
	_knob_glow.texture = tex
	var t_in := morph.t_in - ReelBonusTime.KNOB_IN_T if state == St.MORPH else ReelBonusTime.KNOB_IN_S
	_knob_glow.modulate.a = clampf(t_in / ReelBonusTime.KNOB_IN_S, 0.0, 1.0)


## Pasma odsłonięcia, drżenie panelu, kotwice sceny (komunikat na środku pola gry).
func _layout() -> void:
	var b := morph.band()
	_set_band(_frame_band, b)
	_set_band(_reel_band, b)
	_set_band(_low_band, Vector2(b.y, 1080.0) if morph.entering() else Vector2(1080, 1080))
	var a := morph.fade()
	_frame_band.modulate.a = a
	_reel_band.modulate.a = a
	for i in _frame_pieces.size():  # jak zwykła rama: góra, pas, dół (SidePanelJ4._place_frame)
		var src := panel.get_node(["Frame", "Fill", "Bottom"][i]) as Control
		_frame_pieces[i].position = src.position
		_frame_pieces[i].size = src.size
		_frame_pieces[i].visible = src.visible
	var sh := morph.shake() + breels.shake()
	_apply_shake(sh)
	_backdrop.position = -sh  # scena nie drży razem z panelem
	var x0 := panel.global_position.x - sh.x
	var vh := panel.get_viewport_rect().size.y
	var dx := roundf((x0 - ReelBonusBanner.DESIGN_FIELD_W) * 0.5)
	banner.global_position = Vector2(dx, roundf((vh - 1080.0) * 0.5))
	banner.field_right = x0 - dx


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
	for c: Control in [_patches, _low_lin, _low_near, _top_lin, _top_near, _top_add]:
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
