# MachineSprite na posadzce: pułapka stojąca środkiem dolnej krawędzi płyty 96×96 w punkcie bazy.
# v6 (19.11.2026, D266): wpis `style: v6` → płótno 128×128 (podstawa (64, 126) pliku na V6_BASE płyty) rysowane
# ×`floor_scale` z manifestu z filtrem `floor_filter`; SpriteFrames z wpisu `art`: idle / work. Ruch i światło są
# w klatkach. „Ogranicz ruch” – UiAnim trzyma klatkę 0.
# 25.12.2026 (pułapki, TrapSystem): w walce stoi na `idle`, a taśmę `work` gra RAZ na uderzenie – rusza tyle przed
# końcem ładowania (`work_left_s`), żeby `hit_frame` wypadł w chwili zdarzenia `trap_effect`; naładowana bez celu
# czeka klatkę przed ciosem, a po STRIKE_HOLD_S wraca do spoczynku. Zdarzenie zawsze ustawia `hit_frame`. Pułapki
# działające stale (`interval_s` 0) grają `work` w pętli (po walce dogrywają do ostatniej klatki), Archiwum Grzechów –
# raz na zabójstwo.
# Nad Maszyną: życie, zepsucie i przycisk naprawy – MachineHealthView (`health`). Klik – zaznaczenie (obrys), podwójny
# klik – `double_pressed` (PANEL MASZYNY).
# Wyłączona ciosem stwora (`disabled_s`, 27.12.2026) stoi na bieżącej klatce i gaśnie, spowolniona (`slow_pct`) rusza
# się wolniej; znak i liczba – StateTag. `aided` – złoty obrys: obejmie ją wspierająca Maszyna, której szukamy gniazda.
# M4: kryształ w gnieździe z błyskiem `crystal_glint_<id>` – ukryty, `SHOW_CRYSTALS_ON_MACHINE`.
# M8: plakietka pod Maszyną `STALLED 0:20` / `DOOMED` i pasek ładowania – ukryte (SHOW_STATUS, SHOW_CYCLE_BAR).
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
const OUTLINE_OFF := Vector2(-2, -2)  # obrys 50×50 ×2 przesunięty o −1,−1 px grafiki
## Autor 23.12.2026: włożonego kryształu nie widać na Maszynie (posadzka i spis MASZYNY, MachineSlot) – tylko w panelu,
## gdzie się go wkłada. `true` przywraca kamień z błyskiem.
const SHOW_CRYSTALS_ON_MACHINE := false
const CRYSTAL_RIGHT := -6  # makieta: right:-6, top: 35% wysokości bryły
const CRYSTAL_TOP := 34
const V6_BASE := Vector2(48, 94)  # v6: punkt płyty 96×96, na którym stoi podstawa płótna (2 px nad krawędzią)
const V6_FOOT := Vector2(64, 126)  # v6: podstawa w płótnie 128×128 (paczka: środek dołu, y ≈ 125–127)
const V6_FRAME := 128.0  # v6: płótno pliku (obrys ma margines (rozmiar − płótno) / 2)
## Sprzątanie ekranu (autor 19.12.2026: „pułapki bez statusów waiting itd.”): bez napisów `STALLED m:ss` / `DOOMED`
## pod Maszyną i bez paska ładowania (`progress`). `true` przywraca.
const SHOW_STATUS := false
const SHOW_CYCLE_BAR := false
const STRIKE_HOLD_S := 0.4  # tyle pułapka czeka przed ciosem, gdy nie ma celu
const DAMAGE_FX := preload("res://scripts/ui/machine_damage_fx.gd")
const ABILITY_METER := preload("res://scripts/ui/trap_abilities/_meter.gd")
const STATE_TAG := preload("res://scripts/ui/machine_state_tag.gd")
const ON_KILL: StringName = &"stacking_buff"  # Archiwum: działa przy zabójstwie, nie co czas

var machine_id := -1
var machine: Dictionary = {}
var art := &""
## Zaznaczona Maszyna – obrys.
var selected := false:
	set(v):
		selected = v
		_show_outline()
## W zasięgu wspierającej, którą gracz właśnie stawia (place_mode.gd).
var aided := false:
	set(v):
		if v != aided:
			aided = v
			_show_outline()

var _sprite: TextureRect
var _anim := UiAnim.new()
var _outline: TextureRect
var _bar: Meter
var _mode := &""
var _crystal: TextureRect
var _crystal_anim := UiAnim.new()
var _crystal_id := ""
var _curse: PanelContainer  # M8: STALLED m:ss / DOOMED
var _curse_l: Label
var _curse_sig := ""
var _v6 := false
var _zoom := 1.0  # v6: `floor_scale` wpisu `art` (tylko Piwnica)
var _lift := 0.0  # v6: o ile paski idą wyżej, żeby nie chowały się za powiększoną bryłą (autor 20.11)
var _finishing := 0  # v6: 1 = dograj `work` do ostatniej klatki, 2 = ostatnia klatka widoczna, −1 = już idle
var health: MachineHealthView
var damage_fx := DAMAGE_FX.new()  # osmalenie, dym i łuki uszkodzonej (29.12.2026), za paskiem życia
var _ability := ABILITY_METER.new()  # gotowość umiejętności specjalnej, pod paskiem życia
var state_tag := STATE_TAG.new()
var _strike_t := -1.0  # czas taśmy uderzenia; < 0 – nie bije
var _struck := false  # cios tej taśmy już padł
var _held := 0.0
var _pace := 1.0  # tempo taśm (spowolnienie)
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
	add_child(damage_fx)
	health = MachineHealthView.new()
	add_child(health)
	add_child(_ability)
	add_child(state_tag)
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
	EventBus.machine_repaired.connect(func(p: Dictionary) -> void:
		if int(p.get("machine", -1)) == machine_id:
			damage_fx.repair())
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
	damage_fx.bind(_sprite, machine_id)
	if _v6:  # pasek BAR_GAP px nad górą bryły (obrys alfa idle ×_zoom), nie w stałym BAR_Y nad płytą
		var tex := UiAssets.texture(art)
		var top := V6_BASE.y - (V6_FOOT.y - CellarArt.bbox(tex, String(art)).position.y * _art_px()) * _zoom
		_lift = maxf(0.0, roundf(BAR_Y - (top - BAR_GAP - BAR.y)))
	_bar.position.y = BAR_Y - _lift
	if _v6:
		_place_v6(_outline, StringName("%s_outline" % art))
	else:
		UiAssets.set_sprite(_outline, StringName("%s_outline" % art), SCALE)  # v3 (G5): obrys 200×200 → 100×100
		_outline.position = OUTLINE_OFF
	sync(m)


## Stan ze snapshotu (co klatkę z Piwnicy).
func sync(m: Dictionary) -> void:
	machine = m
	var state := str(m.get("state", "idle"))
	var active := state == "active"
	_bar.visible = SHOW_CYCLE_BAR and active
	if active:
		_bar.value = float(m.get("progress", 0.0))
	_sync_crystal(str(m.get("crystal", "")) if SHOW_CRYSTALS_ON_MACHINE else "")
	_sync_curse(m)
	var fell := state == String(MachineSystem.BROKEN) and not health.broken
	set_damage_stage(StringName(str(m.get("damage_stage", MachineHealth.DAMAGE_NONE))))
	health.sync(m, _sprite, BAR_Y - _lift + BAR.y + BAR_GAP)
	_ability.sync(m, health.bar_rect())
	if fell and _finishing >= 0:
		_finishing = -1  # zepsuta staje od razu, bez dogrywania taśmy
	if _strike_t >= 0.0 and not bool(m.get("working", false)):
		_end_strike()
	elif _strike_due():
		_begin_strike()
	_apply_visual(fell)
	_sync_reach(m)


## Skutek ciosu stwora: taśma stoi albo zwalnia.
func _sync_reach(m: Dictionary) -> void:
	state_tag.sync(m, health.bar_rect())
	var off := float(m.get("disabled_s", 0.0)) > 0.0
	if _strike_t < 0.0:
		_anim.paused = off or bool(m.get("broken", false))  # zniszczona stoi
	var pace := 1.0 - float(m.get("slow_pct", 0.0))
	if not is_equal_approx(pace, _pace):  # tylko przy zmianie: tempo ustawia też pokaz zaklęcia
		_pace = pace
		_anim.speed_scale = pace


## Stopień uszkodzenia ze snapshotu (`damage_stage`: none | light | heavy | broken) → nakładka.
func set_damage_stage(stage: StringName) -> void:
	damage_fx.set_level(stage)


func _show_outline() -> void:
	if _outline != null:
		_outline.visible = selected or aided
		_outline.self_modulate = Pal.GOLD if aided else Color.WHITE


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


## Pułapka uderzyła (`trap_effect`): od tej chwili leci druga część taśmy, od `hit_frame`.
func strike() -> void:
	_spent = false
	if Settings.reduce_motion:
		return
	if _strike_t < 0.0:
		_begin_strike()
	_struck = true
	_strike_t = _hit_s()
	_step_strike(0.0)
	_fresh = true


## Ładowanie dobiega końca, a na sali ktoś stoi: taśma rusza tak, żeby zdążyć na cios.
func _strike_due() -> bool:
	if _strike_t >= 0.0 or not bool(machine.get("working", false)) or Settings.reduce_motion:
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


## Grafika Maszyny (MachineSummonFx kładzie na niej na chwilę materiał przywołania).
func art_node() -> TextureRect:
	return _sprite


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


func _process(delta: float) -> void:
	health.shake = damage_fx.tremble()
	if _strike_t >= 0.0:
		if Settings.reduce_motion:
			_end_strike()
		elif not _fresh:
			_step_strike(delta)
		_fresh = false
	if _finishing > 0:
		var last := _anim.frame_count() - 1
		if _finishing == 1 and _anim.frame() >= last:
			_finishing = 2
		elif _finishing == 2 and _anim.frame() < last:  # ostatnia klatka pokazana – powrót do spoczynku
			_finishing = -1
			_apply_visual(true)

## Animacja: stałe działanie – `work` w pętli, reszta stoi na `idle` i bije przez strike().
func _apply_visual(force: bool) -> void:
	if _strike_t >= 0.0:
		return
	var active := bool(machine.get("working", false)) and float(machine.get("interval_s", 0.0)) <= 0.0 \
		and str(machine.get("effect", "")) != ON_KILL
	var anim: StringName = (&"work" if active else &"idle")
	# v6: koniec działania – `work` gra dalej do ostatniej klatki, potem `_process` wraca do `idle` (_finishing = −1)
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


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (e as InputEventMouseButton).double_click:
			double_pressed.emit(machine_id)  # Z12: panel szczegółów
		else:
			pressed.emit(machine_id)
		accept_event()
