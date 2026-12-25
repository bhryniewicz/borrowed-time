# MachineSprite na posadzce (system designu, Maszyny; makieta ScreenCellar `.cl-obj`/`.cl-pull`/`.cl-cyc`/`.cl-loot`):
# Maszyna HD 48×48 ×2 (96×96) stojąca środkiem dolnej krawędzi w punkcie bazy. Nad nią: pasek cyklu (60×10,
# MeterCycle, w stanie `active`), `PULL!` (gdy stoi, a ofiary czekają – pole `pull` snapshotu), podpowiedź celu
# przy zaznaczonej ofierze (łup z `preview` akcji `place_victim`: `+N`, `NOTHING HERE`, `50% LIVE`; bez grzechu),
# `+N` po cyklu (LootPop, `ui.loot_pop_s`), obrys `bone` (wolna Maszyna dla zaznaczonej ofiary), puls po 15 s
# bezczynności (`idle_long`, taśma `idle_pulse`). Animacje Animatora z SpriteFrames `<art>`: idle / work
# (krew zawsze pełna, D270), klatka wyniku = `hit_frame` (hit-stop tylko wizualny). Zabójstwo: `icon_kill` w dymku.
# M4: kryształ w gnieździe na bryle (makieta ScreenCellar: ikona ×2 przy prawej krawędzi, 35% wysokości) z błyskiem
# `crystal_glint_<id>` (taśma Animatora, „Ogranicz ruch” → klatka 0) – ukryty, `SHOW_CRYSTALS_ON_MACHINE`.
# M5: Seria – dymek `2/3 · WAITING 0:05` (`victims_count`/`series_size`/`series_wait_left_s`, stan `occupied`),
# odbicie Słoja (`machine_backfired`): taśma
# `backfire` + `−0:15` `alarm` (liczba z payloadu); „Ogranicz ruch” – bez taśmy, sam napis.
# M8: plakietka pod Maszyną (krawędź `alarm` – zagrożenie z karty): `STALLED 0:20` (`stalled_s` – Zacięcie, postój
# rodziny) albo `DOOMED` (`doomed` – Rozbiórka po końcu cyklu).
# Z12 (D208, D221): pasek pracy niższy; D239 (14.11): 64×3 (tor `panel`, wypełnienie `flesh`, cień `void`),
# top −8; na planszy bez statystyk (dymek celu
# z szansą i łupem nie jest już pokazywany – te liczby są w panelu szczegółów `MachineDetailPanel`, `odds_line`);
# zaznaczenie Maszyny (klik Maszyny → potem klik ofiary) = obrys jak przy celu; podwójny klik → `double_pressed`.
# v6 (19.11.2026, D266, tools/art/machines_v6.py, paczka `borrowed-time-pulapki-i-tla 3`): wpis `style: v6` →
# płótno 128×128 (podstawa (64, 126) pliku na V6_BASE płyty) rysowane ×`floor_scale` z manifestu (autor 19.11: +10%,
# 1,1 → 141 px) z filtrem `floor_filter`; SpriteFrames z wpisu `art`: idle (1 kl.) / work (16 kl., 13 fps, pętla, z
# ofiarą w klatkach); po końcu cyklu `work` dogrywa do ostatniej klatki i wraca do `idle`. Ruch, światło
# i krew są w klatkach – bez wstrząsu/błysku z kodu (dawny MachineFx v5 usunięty), bez hit-stopu i taśmy odbicia
# (sam napis). „Ogranicz ruch” – UiAnim trzyma klatkę 0 `work`. `is_working()` – FloorView ukrywa wtedy ofiarę, która
# doszła do Maszyny (ofiara jest już w taśmie). Puls bezczynności (`idle_long`) = miganie obrysu.
# 25.12.2026 (pętla piętra): życie, zepsucie i przycisk naprawy – MachineHealthView (`health`). Gdy Maszyny nie płacą
# (ResolveSystem.pays), po cyklu zostaje sama ikona zabójstwa, bez liczb.
# 25.12.2026 (pułapki, TrapSystem): w walce stoi na `idle`, a taśmę `work` gra RAZ na uderzenie – rusza tyle przed
# końcem ładowania (`work_left_s`), żeby `hit_frame` wypadł w chwili zdarzenia `trap_effect`; naładowana bez celu
# czeka klatkę przed ciosem, a po STRIKE_HOLD_S wraca do spoczynku. Zdarzenie zawsze ustawia `hit_frame`. Pułapki
# działające stale (`interval_s` 0) grają `work` w pętli, Archiwum Grzechów – raz na zabójstwo.
# Komponent nic nie liczy – wszystko ze snapshotu i payloadów zdarzeń.
class_name MachineView
extends Control

signal pressed(machine_id: int)
signal double_pressed(machine_id: int)

const SCALE := 2
const SIZE := Vector2(96, 96)
const BAR := Vector2(64, 3)  # D239: 64×3 (Z12: 64×6, makieta v4 `.cyc`; pierwotnie 60×10)
const BAR_Y := -8  # D239: 5 px nad bryłą (było .cyc top:-14)
const BAR_GAP := 5  # v6: odstęp paska od góry bryły
const PULL_Y := -36  # .cl-pull top:-36
const LOOT_Y := -30  # .cl-loot top:-30 (-50 nad paskiem)
const LOOT_Y_BAR := -44  # D239: łup tuż nad cieńszym paskiem (było −50)
const LOOT_Y_BUBBLE := -60  # nad dymkiem PULL! / podpowiedzią celu
const HINT_BELOW_GAP := 6  # dymek celu pod Maszyną (naprzemiennie z sąsiadem)
const LOOT_RISE := 3  # skok w górę całymi pikselami
const OUTLINE_OFF := Vector2(-2, -2)  # obrys 50×50 ×2 przesunięty o −1,−1 px grafiki
## Autor 23.12.2026: włożonego kryształu nie widać na Maszynie (posadzka i spis MASZYNY, MachineSlot) – tylko w panelu,
## gdzie się go wkłada. `true` przywraca kamień z błyskiem.
const SHOW_CRYSTALS_ON_MACHINE := false
const CRYSTAL_RIGHT := -6  # makieta: right:-6, top: 35% wysokości bryły
const CRYSTAL_TOP := 34
const V3_PLATE_PX := 192.0  # bryła Maszyny HD v3 w pliku (192×192 → płyta 96×96)
const V6_BASE := Vector2(48, 94)  # v6: punkt płyty 96×96, na którym stoi podstawa płótna (2 px nad krawędzią)
const V6_FOOT := Vector2(64, 126)  # v6: podstawa w płótnie 128×128 (paczka: środek dołu, y ≈ 125–127)
const V6_FRAME := 128.0  # v6: płótno pliku (obrys ma margines (rozmiar − płótno) / 2)
const IDLE_BLINK_S := 0.5  # puls bezczynności v6: obrys miga co tyle (zamiast taśmy idle_pulse v3)
## Sprzątanie ekranu (autor 19.12.2026: „pułapki bez statusów waiting itd.”): bez napisów stanu nad/pod Maszyną –
## `PULL!`, Seria `2/3 · WAITING 0:05`, `STALLED m:ss` / `DOOMED` – i bez migania obrysu po bezczynności.
## Zostają: bryła, animacje, obrys celu/zaznaczenia, łup `+N` i odbicie `−m:ss`.
const SHOW_STATUS := false
## Pasek cyklu pracy (`progress` w stanie `active`) – też stan „pracuje”, ukryty razem ze statusami.
const SHOW_CYCLE_BAR := false
const STRIKE_HOLD_S := 0.4  # tyle pułapka czeka przed ciosem, gdy nie ma celu
const ON_KILL: StringName = &"stacking_buff"  # Archiwum: działa przy zabójstwie, nie co czas

var machine_id := -1
var machine: Dictionary = {}
var art := &""
var highlighted := false
## Z12: Maszyna zaznaczona (klik Maszyny, potem klik ofiary) – obrys.
var selected := false:
	set(v):
		selected = v
		if _outline != null:
			_outline.visible = highlighted or selected

## Trwa przywołanie (MachineSummonFx) – bez dymka `PULL!` nad promieniem.
var summoning := false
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
var _v6 := false
var _zoom := 1.0  # v6: `floor_scale` wpisu `art` (tylko Piwnica)
var _lift := 0.0  # v6: o ile pasek cyklu i łup idą wyżej, żeby nie chowały się za powiększoną bryłą (autor 20.11)
var _finishing := 0  # v6: 1 = dograj `work` do ostatniej klatki, 2 = ostatnia klatka widoczna, −1 = już idle
var _blink_t := 0.0
var health: MachineHealthView
var _strike_t := -1.0  # czas taśmy uderzenia; < 0 – nie bije
var _struck := false  # cios tej taśmy już padł
var _held := 0.0
var _fresh := false  # klatka gry, w której padł cios, pokazuje `hit_frame`
var _spent := false  # naładowana, ale bez celu – następna taśma dopiero po zdarzeniu


func _ready() -> void:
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
	health = MachineHealthView.new()
	add_child(health)
	_curse = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 2, 8, 2), Pal.ALARM)
	_curse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curse_l = UiBits.label("", &"LabelLabel", Pal.BONE)
	_curse_l.uppercase = true
	_curse.add_child(_curse_l)
	_curse.visible = false
	_curse.resized.connect(func() -> void:
		_curse.position = Vector2(roundf((SIZE.x - _curse.size.x) * 0.5), SIZE.y + 4))
	add_child(_curse)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_visual(true))
	EventBus.trap_effect.connect(func(p: Dictionary) -> void:
		if int(p.get("machine", -1)) == machine_id:
			strike())
	EventBus.enemy_killed.connect(func(p: Dictionary) -> void:
		if str(machine.get("effect", "")) == ON_KILL and bool(machine.get("working", false)) \
				and str(p.get("cause", "")) != String(TrapSystem.CAUSE_SPELL):
			strike())


func setup(m: Dictionary) -> void:
	machine_id = int(m.get("id", -1))
	var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
	art = def.art_id if def != null else &""
	tooltip_text = tr(def.name_key) if def != null else ""
	var e := UiAssets.entry(art)
	_v6 = UiAssets.is_v6(art)
	_zoom = float(e.get("floor_scale", 1.0)) if _v6 else 1.0
	_lift = 0.0
	if _v6:  # pasek BAR_GAP px nad górą bryły (obrys alfa idle ×_zoom), nie w stałym BAR_Y nad płytą
		var tex := UiAssets.texture(art)
		var top := V6_BASE.y - (V6_FOOT.y - CellarArt.bbox(tex, String(art)).position.y * _art_px()) * _zoom
		_lift = maxf(0.0, roundf(BAR_Y - (top - BAR_GAP - BAR.y)))
	_bar.position.y = BAR_Y - _lift
	_layout_bubbles()
	if _v6:
		_place_v6(_outline, StringName("%s_outline" % art))
		_place_v6(_pulse, StringName("%s_outline" % art))
	else:
		UiAssets.set_sprite(_outline, StringName("%s_outline" % art), SCALE)  # v3 (G5): obrys 200×200 → 100×100
		_outline.position = OUTLINE_OFF
		UiAssets.set_sprite(_pulse, StringName("%s_outline" % art), SCALE)  # kadr 50×50 jak klatka taśmy idle_pulse
		_pulse.position = OUTLINE_OFF
	# v3 (A1/G5): kadr idle_pulse 238×238 przy bryle 192×192 – ×0,5 (119×119), wyśrodkowany na płycie 96×96
	var pf: Texture2D = null if _v6 else CellarArt.frame0(StringName("%s_idle_pulse" % art), &"idle_pulse")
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
	_bar.visible = SHOW_CYCLE_BAR and active
	if active:
		_bar.value = float(m.get("progress", 0.0))
	_pull.visible = SHOW_STATUS and bool(m.get("pull", false)) and not highlighted and not summoning
	var pulsing := SHOW_STATUS and bool(m.get("idle_long", false)) and state == "idle"
	if pulsing != _pulse.visible:
		_pulse.visible = pulsing
		_blink_t = 0.0
		if pulsing and not _v6:
			_pulse_anim.play(StringName("%s_idle_pulse" % art), &"idle_pulse")
	_sync_crystal(str(m.get("crystal", "")) if SHOW_CRYSTALS_ON_MACHINE else "")
	_sync_series(m, state)
	_sync_curse(m)
	var fell := state == String(MachineSystem.BROKEN) and not health.broken
	health.sync(m, _sprite, BAR_Y - _lift + BAR.y + BAR_GAP)
	if fell and _finishing >= 0:
		_finishing = -1  # zepsuta staje od razu, bez dogrywania cyklu
	if _strike_t >= 0.0 and not bool(m.get("working", false)):
		_end_strike()
	elif _strike_due():
		_begin_strike()
	_apply_visual(fell)


## M8: `DOOMED` (Rozbiórka czeka na koniec cyklu) albo `STALLED m:ss` (postój z karty) – ze snapshotu.
func _sync_curse(m: Dictionary) -> void:
	var stall := float(m.get("stalled_s", 0.0))
	var text := ""
	if not SHOW_STATUS:
		pass
	elif bool(m.get("doomed", false)):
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
	var on := SHOW_STATUS and size_n > 1 and state == "occupied"
	if on:
		_series_l.text = tr("UI_SERIES_WAIT_FMT").format({"n": int(m.get("victims_count", 0)), "size": size_n,
			"t": RoomBits.mmss(float(m.get("series_wait_left_s", 0.0)))})
	if on != _series.visible:
		_series.visible = on
		_layout_bubbles()


## Odbicie Słoja Krwi: taśma `backfire` i `−m:ss` `alarm` nad Maszyną.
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
	if Settings.reduce_motion or _v6:  # v6: brak taśmy odbicia – sam napis
		return
	var anim := &"backfire"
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
	_pull.visible = SHOW_STATUS and bool(machine.get("pull", false)) and not highlighted and not summoning


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


## Linia szansy i łupu z `preview` akcji place_victim (F9 – liczby z systemu, nic tu nie liczymy): szansa Próby /
## Słoja + modyfikatory pomocnika i Szczególnego, premia Serii, łup, DOUBLE. Z12: panel szczegółów.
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
	for part: Control in [row, loot]:
		if part == null or (part is HBoxContainer and part.get_child_count() == 0):
			if part != null:
				part.free()
			continue
		col.add_child(part)
	return col


## `+N` nad Maszyną po cyklu (payload `machine_cycle_finished.outcomes`); `+0` z ⊘ przy złej walucie.
## Zabójstwo (`died`, D270): czaszka `icon_kill` (30×30, jak ikony walut) przed krwią i `+N` – zamiast plamy.
func show_loot(outcomes: Array) -> void:
	UiBits.clear(_pop)
	var pays := ResolveSystem.pays()
	for o: Dictionary in outcomes:
		var died := str(o.get("outcome", "")) == "died"
		var cur := "blood" if died else "souls"
		var n := int(o.get(cur, 0))
		if died:
			_pop.add_child(UiBits.icon(&"icon_kill"))
		if not pays:
			continue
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
	if _v6:  # v6: wynik widać w taśmie pracy – bez zamrożenia klatki
		return
	var work := &"work"
	if not _anim.is_playing(work):
		_anim.play(StringName("%s_work" % art), work)
	_anim.show_frame(_anim.hit_frame())
	_anim.paused = true
	_hit_t = 0.0 if Settings.reduce_motion else float(DB.balance.get_value("ui.hit_stop_s", 0.0))
	if _hit_t <= 0.0:
		_anim.paused = false
		_apply_visual(true)


## Pułapka uderzyła (`trap_effect`): od tej chwili leci druga część taśmy, od `hit_frame`.
func strike() -> void:
	_spent = false
	if Settings.reduce_motion or not _is_trap():
		return
	if _strike_t < 0.0:
		_begin_strike()
	_struck = true
	_strike_t = _hit_s()
	_step_strike(0.0)
	_fresh = true


func _is_trap() -> bool:
	return str(machine.get("effect", "")) != ""


## Ładowanie dobiega końca, a na sali ktoś stoi: taśma rusza tak, żeby zdążyć na cios.
func _strike_due() -> bool:
	if _strike_t >= 0.0 or not _is_trap() or not bool(machine.get("working", false)) or Settings.reduce_motion:
		return false
	if float(machine.get("interval_s", 0.0)) <= 0.0 or float(machine.get("work_total_s", 0.0)) <= 0.0:
		return false
	var left := float(machine.get("work_left_s", 0.0)) / maxf(float(machine.get("speed", 1.0)), 0.01)
	if left > _hit_s() / _strike_pace():
		_spent = false
		return false
	return not _spent and not Run.chute.waiting().is_empty()


func _begin_strike() -> void:
	if not _anim.play(art, &"work"):
		return
	_anim.paused = true  # klatki prowadzi _step_strike
	_mode = &"strike"
	_finishing = 0
	_strike_t = 0.0
	_held = 0.0
	_struck = false


func _end_strike() -> void:
	_strike_t = -1.0
	_anim.paused = false
	_apply_visual(true)


func _hit_s() -> float:
	return float(_anim_hit()) / _work_fps()


func _anim_hit() -> int:
	return int(UiAssets.entry(art).get("hit_frame", 0))


func _work_fps() -> float:
	return maxf(float(UiAssets.entry(art).get("fps", 1.0)), 1.0)


## Pułapka bijąca częściej, niż trwa taśma, gra ją szybciej.
func _strike_pace() -> float:
	var every := float(machine.get("interval_s", 0.0)) / maxf(float(machine.get("speed", 1.0)), 0.01)
	return maxf(1.0, CellarArt.anim_seconds(art, &"work") / every) if every > 0.0 else 1.0


func _step_strike(delta: float) -> void:
	_strike_t += delta * _strike_pace() * _anim.speed_scale
	var i := int(_strike_t * _work_fps() + 0.001)
	if not _struck and i >= _anim_hit():
		i = maxi(0, _anim_hit() - 1)
		_held += delta
		if _held > STRIKE_HOLD_S:
			_spent = true
			_end_strike()
			return
	if i >= _anim.frame_count():
		_end_strike()
		return
	_anim.show_frame(i)


## Bryła z kierunkiem (`turns` we wpisie, rysunek patrzy w prawo) odwraca się do celu; `x` w układzie rodzica.
func aim(x: float) -> void:
	if not bool(UiAssets.entry(art).get("turns", false)):
		return
	var left := x < position.x + V6_BASE.x
	_sprite.flip_h = left
	_outline.flip_h = left


## Punkt pliku Maszyny (px płótna) w układzie rodzica: `muzzle` wpisu – skąd wychodzi efekt; brak – środek bryły.
func muzzle_point() -> Vector2:
	var e := UiAssets.entry(art)
	var foot := V6_FOOT / _art_px()
	var at: Array = e.get("muzzle", [foot.x, foot.y * 0.5])
	var off := (Vector2(float(at[0]), float(at[1])) - foot) * _art_px() * _zoom
	return position + V6_BASE + (off * Vector2(-1, 1) if _sprite.flip_h else off)


## Prostokąt dymka celu w układzie rodzica dla danego miejsca; pusty, gdy dymek ukryty.
func hint_rect_at(below: bool, lift := 0) -> Rect2:
	if _hint == null or not _hint.visible:
		return Rect2()
	var x := roundf((SIZE.x - _hint.size.x) * 0.5)
	var y := SIZE.y + HINT_BELOW_GAP if below else PULL_Y - maxf(0.0, _hint.size.y - 30.0) - lift
	return Rect2(position + Vector2(x, y), _hint.size)


## Grafika Maszyny (MachineSummonFx kładzie na niej na chwilę materiał przywołania).
func art_node() -> TextureRect:
	return _sprite


## Punkt bazy (środek dolnej krawędzi) w układzie rodzica.
func base_point() -> Vector2:
	return position + Vector2(SIZE.x * 0.5, SIZE.y)


## v6: Maszyna gra taśmę `work` (z ofiarą w klatkach; także dogrywanie po końcu cyklu i klatka 0 przy „Ogranicz
## ruch”) – FloorView nie pokazuje wtedy ofiary, która doszła do tej Maszyny.
func is_working() -> bool:
	return _v6 and String(_mode).begins_with("work")


## v6: ile jednostek płótna 128 ma piksel pliku (`display_scale` – pułapki z arkuszy 25.12.2026 mają gęstsze płótno).
func _art_px() -> float:
	return float(UiAssets.entry(art).get("display_scale", 1.0))


## v6: grafika `id` (płótno 128×128 albo obrys z marginesem) ×_zoom, podstawa płótna na V6_BASE, filtr `floor_filter`.
func _place_v6(r: TextureRect, id: StringName) -> void:
	UiAssets.set_sprite(r, id)
	var ts := Vector2(r.texture.get_size()) * _art_px()
	var pad := (ts - Vector2(V6_FRAME, V6_FRAME)) * 0.5
	r.custom_minimum_size = (ts * _zoom).round()
	r.size = r.custom_minimum_size
	r.position = (V6_BASE - (V6_FOOT + pad) * _zoom).round()
	var f := String(UiAssets.entry(art).get("floor_filter", ""))
	if f == "linear":
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	elif f == "nearest":
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process_blink(delta: float) -> void:
	if _pulse.visible:
		_blink_t += delta
		_pulse.self_modulate.a = 1.0 if Settings.reduce_motion \
			or int(_blink_t / IDLE_BLINK_S) % 2 == 0 else 0.0


func _process(delta: float) -> void:
	if _strike_t >= 0.0:
		if Settings.reduce_motion:
			_end_strike()
		elif not _fresh:
			_step_strike(delta)
		_fresh = false
	if _v6:
		_process_blink(delta)
		if _finishing > 0:
			var last := _anim.frame_count() - 1
			if str(machine.get("state", "idle")) == "active" and not _is_trap():  # nowy cykl przed dograniem – praca trwa
				_finishing = 0
			elif _finishing == 1 and _anim.frame() >= last:
				_finishing = 2
			elif _finishing == 2 and _anim.frame() < last:  # ostatnia klatka pokazana – powrót do spoczynku
				_finishing = -1
				_apply_visual(true)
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
	var barred := _bar.visible or health.bar_visible()
	var y := (LOOT_Y_BUBBLE if _pull.visible or _hint.visible else (LOOT_Y_BAR if barred else LOOT_Y)) - _lift
	_pop.position = Vector2(roundf((SIZE.x - _pop.size.x) * 0.5), y - rise - _pop.size.y * 0.5)


## Animacja wg stanu: active → `work`, inaczej `idle` albo sprite statyczny.
func _apply_visual(force: bool) -> void:
	if _hit_t > 0.0 or _back_t > 0.0 or _strike_t >= 0.0:
		return
	var active := str(machine.get("state", "idle")) == "active"
	if _is_trap():  # stałe działanie = praca w pętli; reszta stoi i bije przez strike()
		active = bool(machine.get("working", false)) and float(machine.get("interval_s", 0.0)) <= 0.0 \
			and str(machine["effect"]) != ON_KILL
	var anim: StringName = (&"work" if active else &"idle")
	# v6: koniec cyklu – `work` gra dalej do ostatniej klatki, potem `_process` wraca do `idle` (_finishing = −1)
	if _v6 and not active and _mode.begins_with("work") and _finishing >= 0 and not Settings.reduce_motion \
			and _anim.frame_count() > 1:
		if _finishing == 0:
			_finishing = 1
		return
	var mode := StringName("%s:%s" % [anim, art])
	if mode == _mode and not force:
		return
	_mode = mode
	if _v6:  # v6: płótno 128×128 ×floor_scale, taśmy z SpriteFrames wpisu `art`
		_finishing = 0
		_place_v6(_sprite, art)
		if not _anim.play(art, anim):
			_anim.stop()
		return
	UiAssets.set_sprite(_sprite, art, SCALE)
	_sprite.custom_minimum_size = SIZE  # v3 (G5): płyta zawsze 96×96 na ekranie (klatki v3 192×192 ×0,5)
	_sprite.size = SIZE
	_sprite.position = Vector2.ZERO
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
			p.position = Vector2(roundf((SIZE.x - p.size.x) * 0.5), PULL_Y - _lift - maxf(0.0, p.size.y - 30.0))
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
