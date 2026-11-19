# MachineSprite na posadzce (system designu, Maszyny; makieta ScreenCellar `.cl-obj`/`.cl-pull`/`.cl-cyc`/`.cl-loot`):
# Maszyna HD 48×48 ×2 (96×96) stojąca środkiem dolnej krawędzi w punkcie bazy. Nad nią: pasek cyklu (60×10,
# MeterCycle, w stanie `active`), `PULL!` (gdy stoi, a ofiary czekają – pole `pull` snapshotu), podpowiedź celu
# przy zaznaczonej ofierze (łup z `preview` akcji `place_victim`: `+N`, `NOTHING HERE`, `50% LIVE`; bez grzechu),
# `+N` po cyklu (LootPop, `ui.loot_pop_s`), obrys `bone` (wolna Maszyna dla zaznaczonej ofiary), puls po 15 s
# bezczynności (`idle_long`, taśma `idle_pulse`). Animacje Animatora z SpriteFrames `<art>`: idle / work
# (+ `_reduced` przy Settings.blood_mode == reduced), klatka wyniku = `hit_frame` (hit-stop tylko wizualny).
# M4: kryształ w gnieździe na bryle (makieta ScreenCellar: ikona ×2 przy prawej krawędzi, 35% wysokości) z błyskiem
# `crystal_glint_<id>` (taśma Animatora, „Ogranicz ruch” → klatka 0).
# M5: Seria – dymek `2/3 · WAITING 0:05` (`victims_count`/`series_size`/`series_wait_left_s`, stan `occupied`),
# odbicie Słoja (`machine_backfired`): taśma
# `backfire`(`_reduced`) + `−0:15` `alarm` (liczba z payloadu); „Ogranicz ruch” – bez taśmy, sam napis.
# M8: plakietka pod Maszyną (krawędź `alarm` – zagrożenie z karty): `STALLED 0:20` (`stalled_s` – Zacięcie, postój
# rodziny) albo `DOOMED` (`doomed` – Rozbiórka po końcu cyklu).
# Z12 (D208, D221): pasek pracy niższy; D239 (14.11): 64×3 (tor `panel`, wypełnienie `flesh`, cień `void`),
# top −8; na planszy bez statystyk (dymek celu
# z szansą i łupem nie jest już pokazywany – te liczby są w panelu szczegółów `MachineDetailPanel`, `odds_line`);
# zaznaczenie Maszyny (klik Maszyny → potem klik ofiary) = obrys jak przy celu; podwójny klik → `double_pressed`.
# Feedback 14.11 (Z14 L3, Q-292): Hartowanie – znacznik w lewym dolnym rogu płyty: po jednym rombie `bone` (obrys
# `ink`) na poziom `machines[].temper`; podpowiedź `TEMPERED · LEVEL n` (pełne liczby w panelu szczegółów).
# v5 (19.11.2026, tools/art/machines_v5.py): wpis `art` z `style: v5` → pixel art 96×96 ×1, bez taśm v3 (`work`,
# `idle_pulse`, `backfire`); praca/wynik/odbicie = efekt MachineFx (wstrząs + błysk), puls bezczynności = miganie
# obrysu. Po `revert` (wpis v3) wszystko jak wcześniej.
# Komponent nic nie liczy – wszystko ze snapshotu i payloadów zdarzeń.
class_name MachineView
extends Control

signal pressed(machine_id: int)
signal double_pressed(machine_id: int)

const SCALE := 2
const SIZE := Vector2(96, 96)
const BAR := Vector2(64, 3)  # D239: 64×3 (Z12: 64×6, makieta v4 `.cyc`; pierwotnie 60×10)
const BAR_Y := -8  # D239: 5 px nad bryłą (było .cyc top:-14)
const PULL_Y := -36  # .cl-pull top:-36
const LOOT_Y := -30  # .cl-loot top:-30 (-50 nad paskiem)
const LOOT_Y_BAR := -44  # D239: łup tuż nad cieńszym paskiem (było −50)
const LOOT_Y_BUBBLE := -60  # nad dymkiem PULL! / podpowiedzią celu
const HINT_BELOW_GAP := 6  # dymek celu pod Maszyną (naprzemiennie z sąsiadem)
const LOOT_RISE := 3  # skok w górę całymi pikselami
const OUTLINE_OFF := Vector2(-2, -2)  # obrys 50×50 ×2 przesunięty o −1,−1 px grafiki
const CRYSTAL_RIGHT := -6  # makieta: right:-6, top: 35% wysokości bryły
const CRYSTAL_TOP := 34
const V3_PLATE_PX := 192.0  # bryła Maszyny HD v3 w pliku (192×192 → płyta 96×96)
const TEMPER_AT := Vector2(4, 80)  # lewy dolny róg płyty 96×96
const TEMPER_PIP := 8  # romb 8×8 px ekranu (schodki 2 px), odstęp 2

var machine_id := -1
var machine: Dictionary = {}
var _temper: Control
var _temper_n := 0
var art := &""
var highlighted := false
## Z12: Maszyna zaznaczona (klik Maszyny, potem klik ofiary) – obrys.
var selected := false:
	set(v):
		selected = v
		if _outline != null:
			_outline.visible = highlighted or selected

var _sprite: TextureRect
var _anim := UiAnim.new()
var _outline: TextureRect
var _pulse: TextureRect
var _pulse_anim := UiAnim.new()
var _bar: Meter
var _pull: PanelContainer
var _hint: PanelContainer
## Miejsce dymka celu – ustawia FloorView, gdy dymki sąsiednich Maszyn by się nałożyły (naprzemiennie):
## `below` = pod Maszyną zamiast nad nią, `lift` = dodatkowe podniesienie (px ekranu, parzyste; ostateczność).
var hint_below := false:
	set(v):
		if v != hint_below:
			hint_below = v
			_layout_bubbles()
var hint_lift := 0:
	set(v):
		if v != hint_lift:
			hint_lift = v
			_layout_bubbles()
var _pop: Control
var _pop_t := 0.0
var _hit_t := 0.0
var _mode := &""
var _crystal: TextureRect
var _crystal_anim := UiAnim.new()
var _crystal_id := ""
var _series: PanelContainer
var _series_l: Label
var _back_t := 0.0
var _curse: PanelContainer  # M8: STALLED m:ss / DOOMED
var _curse_l: Label
var _curse_sig := ""
var _v5 := false
var _fx_t := -1.0  # v5: czas od startu efektu MachineFx (<0 = brak)
var _fx_col := Color.WHITE
var _blink_t := 0.0
var _was_active := false


func _ready() -> void:
	TutorialHint.tag(self, "machine")
	TutorialHint.tag(self, "machine_start")  # D250: seria / start Maszyny – cel to sama Maszyna
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_outline = TextureRect.new()
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline.visible = false
	add_child(_outline)
	_pulse = TextureRect.new()
	_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse.visible = false
	add_child(_pulse)
	_pulse_anim.target = _pulse
	add_child(_pulse_anim)
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite)
	_anim.target = _sprite
	add_child(_anim)
	_crystal = TextureRect.new()
	_crystal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crystal.visible = false
	add_child(_crystal)
	_crystal_anim.target = _crystal
	add_child(_crystal_anim)
	_bar = Meter.new()
	_bar.kind = &"cycle"
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = BAR
	_bar.size = BAR
	_bar.position = Vector2(roundf((SIZE.x - BAR.x) * 0.5), BAR_Y)
	_bar.visible = false
	add_child(_bar)
	_pull = _bubble(tr("UI_PULL"))
	_pull.visible = false
	add_child(_pull)
	_hint = UiBits.panel(&"PanelPull")
	_hint.visible = false
	_hint.resized.connect(_layout_bubbles)
	add_child(_hint)
	_series = UiBits.panel(&"PanelPull")
	_series_l = UiBits.label("", &"LabelDark")
	_series.add_child(_series_l)
	_series.visible = false
	_series.resized.connect(_layout_bubbles)
	add_child(_series)
	_pop = UiBits.hbox(4)
	_pop.visible = false
	add_child(_pop)
	_curse = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 2, 8, 2), Pal.ALARM)
	_curse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curse_l = UiBits.label("", &"LabelLabel", Pal.BONE)
	_curse_l.uppercase = true
	_curse.add_child(_curse_l)
	_curse.visible = false
	_curse.resized.connect(func() -> void:
		_curse.position = Vector2(roundf((SIZE.x - _curse.size.x) * 0.5), SIZE.y + 4))
	add_child(_curse)
	_temper = Control.new()
	_temper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_temper.position = TEMPER_AT
	_temper.visible = false
	_temper.draw.connect(_draw_temper)
	add_child(_temper)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_visual(true))


func setup(m: Dictionary) -> void:
	machine_id = int(m.get("id", -1))
	var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
	art = def.art_id if def != null else &""
	tooltip_text = tr(def.name_key) if def != null else ""
	_v5 = MachineFx.is_v5(art)
	UiAssets.set_sprite(_outline, StringName("%s_outline" % art), SCALE)  # v3 (G5): obrys 200×200 → 100×100
	_outline.position = OUTLINE_OFF
	UiAssets.set_sprite(_pulse, StringName("%s_outline" % art), SCALE)  # kadr 50×50 jak klatka taśmy idle_pulse
	_pulse.position = OUTLINE_OFF
	# v3 (A1/G5): kadr idle_pulse 238×238 przy bryle 192×192 – ×0,5 (119×119), wyśrodkowany na płycie 96×96
	var pf: Texture2D = null if _v5 else CellarArt.frame0(StringName("%s_idle_pulse" % art), &"idle_pulse")
	if pf != null and pf.get_width() > 64:
		_pulse.custom_minimum_size = (Vector2(pf.get_size()) * SIZE.x / V3_PLATE_PX).round()
		_pulse.size = _pulse.custom_minimum_size
		_pulse.position = ((SIZE - _pulse.size) * 0.5).round()
		UiAssets.linear(_pulse)
	sync(m)


## Stan ze snapshotu (co klatkę z Piwnicy).
func sync(m: Dictionary) -> void:
	machine = m
	var state := str(m.get("state", "idle"))
	var active := state == "active"
	_bar.visible = active
	if active:
		_bar.value = float(m.get("progress", 0.0))
	_pull.visible = bool(m.get("pull", false)) and not highlighted
	var pulsing := bool(m.get("idle_long", false)) and state == "idle"
	if pulsing != _pulse.visible:
		_pulse.visible = pulsing
		_blink_t = 0.0
		if pulsing and not _v5:
			_pulse_anim.play(StringName("%s_idle_pulse" % art), &"idle_pulse")
	if _v5 and active and not _was_active:
		_start_fx()
	_was_active = active
	_sync_crystal(str(m.get("crystal", "")))
	_sync_series(m, state)
	_sync_curse(m)
	_sync_temper(int(m.get("temper", 0)))
	_apply_visual(false)


## Hartowanie (Z14 L3): romby poziomu w rogu płyty; podpowiedź Maszyny z poziomem.
func _sync_temper(n: int) -> void:
	if n == _temper_n:
		return
	_temper_n = n
	_temper.visible = n > 0
	_temper.size = Vector2(n * (TEMPER_PIP + 2), TEMPER_PIP)
	_temper.queue_redraw()
	var def := DB.machine(StringName(str(machine.get("def", "")))) as MachineDef
	var base := tr(def.name_key) if def != null else ""
	tooltip_text = base if n <= 0 else "%s · %s" % [base, tr("UI_TEMPER_TIP_FMT").format({"n": n})]


func _draw_temper() -> void:
	for i in _temper_n:
		var o := Vector2(i * (TEMPER_PIP + 2), 0)
		# romb schodkami: obrys `ink`, wnętrze `bone`
		_temper.draw_rect(Rect2(o + Vector2(2, 0), Vector2(4, 8)), Pal.INK)
		_temper.draw_rect(Rect2(o + Vector2(0, 2), Vector2(8, 4)), Pal.INK)
		_temper.draw_rect(Rect2(o + Vector2(2, 2), Vector2(4, 4)), Pal.BONE)
		_temper.draw_rect(Rect2(o + Vector2(3, 1), Vector2(2, 6)), Pal.BONE)
		_temper.draw_rect(Rect2(o + Vector2(1, 3), Vector2(6, 2)), Pal.BONE)


## M8: `DOOMED` (Rozbiórka czeka na koniec cyklu) albo `STALLED m:ss` (postój z karty) – ze snapshotu.
func _sync_curse(m: Dictionary) -> void:
	var stall := float(m.get("stalled_s", 0.0))
	var text := ""
	if bool(m.get("doomed", false)):
		text = tr("UI_MACHINE_DOOMED")
	elif stall > 0.0:
		text = tr("UI_MACHINE_STALLED_FMT").format({"t": RoomBits.mmss(stall)})
	if text == _curse_sig:
		return
	_curse_sig = text
	_curse.visible = text != ""
	_curse_l.text = text


## Seria czeka na komplet: `2/3 · WAITING 0:05` (tylko `occupied` przy series_size > 1).
func _sync_series(m: Dictionary, state: String) -> void:
	var size_n := int(m.get("series_size", 1))
	var on := size_n > 1 and state == "occupied"
	if on:
		_series_l.text = tr("UI_SERIES_WAIT_FMT").format({"n": int(m.get("victims_count", 0)), "size": size_n,
			"t": RoomBits.mmss(float(m.get("series_wait_left_s", 0.0)))})
	if on != _series.visible:
		_series.visible = on
		_layout_bubbles()


## Odbicie Słoja Krwi: taśma `backfire` (z `_reduced`) i `−m:ss` `alarm` nad Maszyną.
func show_backfire(removed_s: float) -> void:
	UiBits.clear(_pop)
	var l := UiBits.label("-%s" % RoomBits.mmss(removed_s), &"LabelTitle", Pal.ALARM)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	_pop.add_child(UiBits.icon(&"ui_hourglass_small", 1))
	_pop.add_child(l)
	_pop.reset_size()
	_pop.visible = true
	_pop_t = float(DB.balance.get_value("ui.loot_pop_s", 0.0))
	_place_pop(0)
	if _v5:
		_start_fx(Pal.ALARM)
		return
	if Settings.reduce_motion:
		return
	var anim := &"backfire" if Settings.blood_mode == &"full" else &"backfire_reduced"
	if _anim.play(StringName("%s_%s" % [art, anim]), anim):
		# czas pokazu taśmy w UI (suma duration klatek / fps z SpriteFrames; dawniej klatki / 4 fps – przy 8 kl. v3
		# 2,0 s zamiast 0,8 s). Logika gry nie czeka na ten czas.
		_back_t = CellarArt.anim_seconds(StringName("%s_%s" % [art, anim]), anim)


## Kryształ w gnieździe: sprite `crystal_<id>_32` (×2) + błysk `crystal_glint_<id>`; brak → ukryty.
func _sync_crystal(id: String) -> void:
	if id == _crystal_id:
		return
	_crystal_id = id
	_crystal.visible = id != ""
	if id == "":
		_crystal_anim.stop()
		return
	var cdef := DB.crystal(StringName(id))
	var art_id: StringName = cdef.get(&"icon_id") if cdef != null else StringName("crystal_%s_32" % id)
	UiAssets.set_sprite(_crystal, art_id, SCALE)
	_crystal.position = Vector2(SIZE.x - CRYSTAL_RIGHT - _crystal.size.x, CRYSTAL_TOP)
	UiAssets.show_art(_crystal, _crystal_anim, StringName("crystal_glint_%s" % id), SCALE,
		Vector2i(_crystal.size / SCALE))
	UiAssets.apply_filter(_crystal, StringName("crystal_glint_%s" % id))  # v3: klatki liniowo


## Podświetlenie celu dla zaznaczonej ofiary; `preview` = pole `preview` akcji place_victim (puste = brak celu).
## Z12: tylko obrys – liczby (szansa, łup) są w panelu szczegółów, nie na planszy.
func set_target(preview: Dictionary) -> void:
	highlighted = not preview.is_empty()
	_outline.visible = highlighted or selected
	_hint.visible = false
	_pull.visible = bool(machine.get("pull", false)) and not highlighted


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


## Linia szansy i łupu z `preview` akcji place_victim (F9 – liczby z systemu, nic tu nie liczymy): szansa Próby /
## Słoja + modyfikatory pomocnika i Szczególnego, premia Serii, łup, DOUBLE, TROPHY, SURVIVOR. Z12: panel szczegółów.
static func odds_line(preview: Dictionary, machine: Dictionary) -> Control:
	var col := UiBits.hbox(4)
	var row := UiBits.hbox(4)
	var loot := UiBits.hbox(4)
	var fam := str(preview.get("family", ""))
	if bool(preview.get("nothing", false)):
		var cur := "souls" if fam == "penance" else "blood"
		row.add_child(UiBits.currency_icon(cur, true))
		row.add_child(UiBits.label(_tr("UI_NOTHING_HERE"), &"LabelDark"))
	elif preview.has("p_backfire"):  # Słój Krwi: przeżycie / śmierć / odbicie (liczby z preview – F9)
		row.add_child(UiBits.label(_tr("UI_JAR_ODDS_FMT").format({
			"p": roundi(float(preview.get("p_survive", 0.0)) * 100.0),
			"d": roundi(float(preview.get("p_die", 0.0)) * 100.0),
			"b": roundi(float(preview["p_backfire"]) * 100.0)}), &"LabelDark"))
	elif fam == "trial":
		row.add_child(UiBits.label(_tr("UI_TRIAL_ODDS_FMT").format(
			{"p": roundi(float(preview.get("p_survive", 0.0)) * 100.0)}), &"LabelDark"))
	var hpts := int(machine.get("helper_pts", 0))  # M6 (D16, D91): pomocnik przy Próbie – `+10` + ikona klasy
	if fam == "trial" and hpts != 0:  # `p_survive` ma już punkty pomocnika (API §4.1) – tu tylko skąd
		var cls := StringName(str(machine.get("helper_class", "")))
		var hl := UiBits.label("%+d" % hpts, &"LabelDark", Pal.SCAB)
		hl.tooltip_text = _tr("UI_HELPER_PTS_FMT").format({"pts": "%+d" % hpts, "name": SurvivorBits.class_name_text(cls)})
		row.add_child(hl)
		row.add_child(SurvivorBits.class_icon(cls, 1))
	var vpts := int(preview.get("victim_pts", 0))  # M7: Szczególny w Próbie `−15` + znak zawodu (dane ofiary)
	if fam == "trial" and vpts != 0:
		var vl := UiBits.label("%+d" % vpts, &"LabelDark", Pal.SCAB)
		vl.tooltip_text = _tr("UI_VICTIM_PTS_FMT").format({"pts": "%+d" % vpts})
		row.add_child(vl)
		var sicon := StringName("icon_special_%s" % str(preview.get("victim_special", "")))
		if UiAssets.has(sicon):
			row.add_child(UiBits.icon(sicon, 1))
	if float(preview.get("series_bonus_pct", 0.0)) > 0.0:  # Kołowrót: ułamek z ResolveSystem → procent
		row.add_child(UiBits.label("+%d%%" % roundi(float(preview["series_bonus_pct"]) * 100.0), &"LabelDark",
			Pal.SCAB))
	for cur in ["blood", "souls"]:
		if not bool(preview.get("nothing", false)) and preview.has(cur):
			loot.add_child(UiBits.currency_icon(cur))
			loot.add_child(UiBits.label("+%d" % int(preview[cur]), &"LabelDark"))
	var dbl := float(preview.get("double_chance", 0.0))  # M10: DOUBLE (F9) – `×2 3%`
	if dbl > 0.0 and not bool(preview.get("nothing", false)):
		loot.add_child(UiBits.label(_tr("UI_CHANCE_DOUBLE_FMT").format({"p": TextFmt.fmt(dbl * 100.0, "num")}),
			&"LabelDark", Pal.SCAB))
	var tro := float(preview.get("trophy_chance", 0.0))  # M10: TROPHY % – ikona Trofeum + procent
	if tro > 0.0 and fam != "penance":
		loot.add_child(UiBits.icon(&"icon_trophy", 1))
		loot.add_child(UiBits.label("%s%%" % TextFmt.fmt(tro * 100.0, "num"), &"LabelDark"))
	var sur := float(preview.get("survivor_chance", 0.0))  # M10: SURVIVOR % (Pokuta/Próba)
	if sur > 0.0 and fam == "penance":
		loot.add_child(UiBits.label(_tr("UI_CHANCE_SURVIVOR_FMT").format({"p": TextFmt.fmt(sur * 100.0, "num")}),
			&"LabelDark"))
	for part: Control in [row, loot]:
		if part == null or (part is HBoxContainer and part.get_child_count() == 0):
			if part != null:
				part.free()
			continue
		col.add_child(part)
	return col


## `+N` nad Maszyną po cyklu (payload `machine_cycle_finished.outcomes`); `+0` z ⊘ przy złej walucie.
func show_loot(outcomes: Array) -> void:
	UiBits.clear(_pop)
	for o: Dictionary in outcomes:
		var died := str(o.get("outcome", "")) == "died"
		var cur := "blood" if died else "souls"
		var n := int(o.get(cur, 0))
		_pop.add_child(UiBits.currency_icon(cur, n <= 0))
		var l := UiBits.label("+%d" % n)
		l.add_theme_constant_override(&"shadow_offset_x", 2)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		_pop.add_child(l)
	_pop.reset_size()
	_pop.visible = true
	_pop_t = float(DB.balance.get_value("ui.loot_pop_s", 0.0))
	_place_pop(0)


## Klatka wyniku (`hit_frame`) i hit-stop tylko wizualny (`ui.hit_stop_s`; bez niego przy „Ogranicz ruch”).
func show_hit() -> void:
	if _v5:
		_start_fx()
		return
	var work := &"work_reduced" if Settings.blood_mode != &"full" else &"work"
	if not _anim.is_playing(work):
		_anim.play(StringName("%s_work" % art), work)
	_anim.show_frame(_anim.hit_frame())
	_anim.paused = true
	_hit_t = 0.0 if Settings.reduce_motion else float(DB.balance.get_value("ui.hit_stop_s", 0.0))
	if _hit_t <= 0.0:
		_anim.paused = false
		_apply_visual(true)


## Prostokąt dymka celu w układzie rodzica dla danego miejsca; pusty, gdy dymek ukryty.
func hint_rect_at(below: bool, lift := 0) -> Rect2:
	if _hint == null or not _hint.visible:
		return Rect2()
	var x := roundf((SIZE.x - _hint.size.x) * 0.5)
	var y := SIZE.y + HINT_BELOW_GAP if below else PULL_Y - maxf(0.0, _hint.size.y - 30.0) - lift
	return Rect2(position + Vector2(x, y), _hint.size)


## Punkt bazy (środek dolnej krawędzi) w układzie rodzica.
func base_point() -> Vector2:
	return position + Vector2(SIZE.x * 0.5, SIZE.y)


## v5: wstrząs + błysk MachineFx (kolor rodziny albo `col`).
func _start_fx(col: Variant = null) -> void:
	_fx_col = col if col is Color else MachineFx.flash_color(str(machine.get("family", _family())))
	_fx_t = 0.0


func _family() -> String:
	var def := DB.machine(StringName(str(machine.get("def", "")))) as MachineDef
	return String(def.family) if def != null else ""


func _process_v5(delta: float) -> void:
	if _pulse.visible:
		_blink_t += delta
		_pulse.self_modulate.a = 1.0 if Settings.reduce_motion \
			or int(_blink_t / MachineFx.IDLE_BLINK_S) % 2 == 0 else 0.0
	if _fx_t < 0.0:
		return
	_fx_t += delta
	_sprite.position = MachineFx.shake_offset(_fx_t)
	var a := MachineFx.flash_amount(_fx_t)
	_sprite.modulate = Color.WHITE.lerp(Color(_fx_col.r * 2.0, _fx_col.g * 2.0, _fx_col.b * 2.0), a)
	if _fx_t >= maxf(MachineFx.SHAKE_S, MachineFx.FLASH_S):
		_fx_t = -1.0
		_sprite.position = Vector2.ZERO
		_sprite.modulate = Color.WHITE


func _process(delta: float) -> void:
	if _v5:
		_process_v5(delta)
	if _back_t > 0.0:
		_back_t -= delta
		if _back_t <= 0.0:
			_apply_visual(true)
	if _hit_t > 0.0:
		_hit_t -= delta
		if _hit_t <= 0.0:
			_anim.paused = false
			_apply_visual(true)
	if _pop_t > 0.0:
		var total := float(DB.balance.get_value("ui.loot_pop_s", 0.0))
		_pop_t -= delta
		_place_pop(0 if Settings.reduce_motion or _pop_t > total * 0.5 else LOOT_RISE)
		if _pop_t <= 0.0:
			_pop.visible = false


func _place_pop(rise: int) -> void:
	var y := LOOT_Y_BUBBLE if _pull.visible or _hint.visible else (LOOT_Y_BAR if _bar.visible else LOOT_Y)
	_pop.position = Vector2(roundf((SIZE.x - _pop.size.x) * 0.5), y - rise - _pop.size.y * 0.5)


## Animacja wg stanu i trybu krwi: active → `work`(`_reduced`), inaczej `idle`(`_reduced`) albo sprite statyczny.
func _apply_visual(force: bool) -> void:
	if _hit_t > 0.0 or _back_t > 0.0:
		return
	var reduced := Settings.blood_mode != &"full"
	var active := str(machine.get("state", "idle")) == "active"
	var anim: StringName = (&"work" if active else &"idle")
	if reduced:
		anim = StringName("%s_reduced" % anim)
	var mode := StringName("%s:%s" % [anim, art])
	if mode == _mode and not force:
		return
	_mode = mode
	UiAssets.set_sprite(_sprite, StringName("%s_reduced" % art) if reduced else art, SCALE)
	_sprite.custom_minimum_size = SIZE  # v3 (G5): płyta zawsze 96×96 na ekranie (klatki v3 192×192 ×0,5)
	_sprite.size = SIZE
	_sprite.position = Vector2.ZERO
	if _v5:  # v5: bez taśm v3 – sama grafika (Nearest z manifestu)
		_anim.stop()
		UiAssets.apply_filter(_sprite, art)
		return
	if not _anim.play(StringName("%s_work" % art), anim):
		_anim.stop()
	UiAssets.apply_filter(_sprite, StringName("%s_work" % art))


func _bubble(text: String) -> PanelContainer:
	var p := UiBits.panel(&"PanelPull")
	p.add_child(UiBits.label(text, &"LabelDark"))
	p.resized.connect(_layout_bubbles)
	return p


func _layout_bubbles() -> void:
	for p: Control in [_pull, _hint, _series]:
		if p != null:
			p.position = Vector2(roundf((SIZE.x - p.size.x) * 0.5), PULL_Y - maxf(0.0, p.size.y - 30.0))
	if _hint != null and _hint.visible:
		_hint.position = hint_rect_at(hint_below, hint_lift).position - position
	if _series != null and _pull != null and _series.visible and _pull.visible:
		_series.position.y = _pull.position.y + PULL_Y


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (e as InputEventMouseButton).double_click:
			double_pressed.emit(machine_id)  # Z12: panel szczegółów
		else:
			pressed.emit(machine_id)
		accept_event()
