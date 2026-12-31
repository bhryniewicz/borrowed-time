# ReelLever – wajcha automatu w prawym panelu Piwnicy v6 (decyzja autora 16.12.2026). Drążek
# (`side_panel_v6_lever`) i gałka (`side_panel_v6_lever_knob`) to wycinki z ramy (art/v3/gen_side_panel_v6.py) – w
# spoczynku pokrywają się 1:1 z miejscem, z którego je wycięto. Pozycje i oś z side-panel-slots.json (`lever_rod`,
# `lever_knob`, `lever_knob_c`, `lever_pivot`, obszar klikania `lever`).
#
# v3 (makieta automatu zatwierdzona 16.12.2026): czasy z ReelPlay – w dół LEVER_DOWN_S (ease in-out), na dole
# LEVER_HOLD_S, powrót sprężysty LEVER_UP_S (gasnące drganie jak w makiecie, chwilowo ponad spoczynek). Klik od razu
# gra `reel_spin` (od SND_PREROLL_S – zgrane: zapadka w czasie ruchu, „klang” w chwili decyzji, stopy kolumn).
# Koszt pociągnięcia w dymku i pod obudową wajchy (układ C w SidePanelJ4 zostawia sam dymek; available_actions:
# ikona monety + liczba dla `cost.blood`, klepsydra + m:ss dla `cost.sand_s`); brak monet albo czasu →
# gałka i koszt wygaszone, podpowiedź z powodem i kosztem.
#
# Pociągnięcie „do widza” (poprawka Reżysera 16.12: panel stoi przy prawej krawędzi ekranu, obrót w płaszczyźnie
# wyrzuciłby gałkę poza 1920 px): drążek skaluje się w osi własnej względem osi `lever_pivot` od 1 przez 0 do PULL_SY
# (ramię przechodzi przez widza w dół), gałka jedzie po końcu drążka bez spłaszczania i rośnie, gdy jest bliżej widza.
# Ruch: w dół PULL_S (ease-out), chwila na dole HOLD_S, powrót sprężysty RETURN_S (overshoot). Najechanie: gałka
# jaśnieje i drga. Klik (obszar `lever`) albo Spacja: akcja `pull_lever` dostępna i bębny stoją → animacja, a na dole
# `GameAPI.decide`; inaczej krótkie szarpnięcie i nic. „Ogranicz ruch”: bez animacji (decyzja od razu).
# Zepsuty bęben (`BrokenDrum.spoils_next_pull()`): na wajsze czerwony X – to kręcenie nic nie da;
# znika, gdy ono się skończy.
# W walce wygląd bierze BattleLever (`ui.battle_panel.lever`); klik, akcja i czasy zostają tutaj. Bez dymka
# (29.12.2026).
class_name ReelLever
extends Control

## Wajcha doszła do dołu i wysłała decyzję `pull_lever`.
signal pulled
## wajcha ruszyła (przed decyzją) – SidePanelJ4 kończy wtedy przerwany pokaz wygranej (ReelGrid.skip_play)
signal pull_started
## próba pociągnięcia odrzucona, choć bębny stoją (nie stać)
signal denied

const BrokenDrum := preload("res://scripts/systems/encounters/broken_drum.gd")
const ACTION: StringName = &"pull_lever"
const ROD := &"side_panel_v6_lever"
const KNOB := &"side_panel_v6_lever_knob"
const PULL_SY := -0.6
const RETURN_OVER := 0.12  # sprężyna: chwilowo ponad spoczynek (skala osi > 1)
const COST_GAP := 2  # odstęp kosztu pod obszarem wajchy
const COST_ICON := &"ui_hourglass_small"
const STATE_EVERY_S := 0.25
## mnożnik jasności gałki i kosztu, gdy pociągnięcie niedostępne (nie kolor palety)
const OFF_DIM := 0.55  # przyciemnienie niedostępnej (maska Color.WHITE, nie kolor palety)
const KNOB_NEAR := 0.2  # gałka większa o tyle, gdy drążek celuje w widza (skala osi 0)
const DENY_S := 0.25
const DENY_DEG := 4.0
const HOVER_DEG := 1.5
const HOVER_S := 0.2
const DUD := &"form_sign_refuse"
const DUD_PX := Vector2(80, 56)
const DUD_AT := 0.45  # na drążku, pod gałką
const DUD_EDGE := 3.0  # ciemny obrys znaku

## Ustawia rodzic: bębny kręcą się / trwa pokaz (wajcha zablokowana).
var busy := false
## Dźwięki automatu (ustawia rodzic).
var sfx: ReelSfx
## Dźwięk pociągnięcia ("" – zwykły `reel_spin`); ustawia ReelBonus w trybie bonus.
var spin_sound := ""
## Koszt pod obudową schowany (ReelBonus: maszyna bonusowa, do końca powrotu).
var hide_cost := false

var _arm: Node2D
var _rod: Sprite2D
var _knob: Sprite2D
var _pivot := Vector2.ZERO  # w układzie wajchy
var _v := Vector2.ZERO  # pivot → środek gałki
var _base_rot := 0.0
var _anim := 0  # 0 spoczynek, 1 w dół, 2 dół, 3 powrót
var _t := 0.0
var _deny_t := -1.0
var _hover_t := -1.0
var _cost: HBoxContainer
var _cost_l: Label
var _cost_icon: TextureRect
var _cost_coins := false
var _state_t := 0.0
var _enabled := true
var _battle: BattleLever
var _dud: Control  # X zepsutego bębna
var _dud_spin := false  # to kręcenie jest niewypałem


func _init() -> void:
	name = "Lever"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	var area := SidePanelSlots.rect("lever")
	position = area.position
	size = area.size
	tooltip_text = tr("HUD_LEVER_TIP")
	_pivot = SidePanelSlots.rect("lever_pivot").position - area.position
	var kc := SidePanelSlots.rect("lever_knob_c").position - area.position
	_v = kc - _pivot
	_base_rot = atan2(_v.x, -_v.y)
	_arm = Node2D.new()
	_arm.name = "Arm"
	_arm.position = _pivot
	_arm.rotation = _base_rot
	add_child(_arm)
	var inner := Node2D.new()
	inner.rotation = -_base_rot
	_arm.add_child(inner)
	_rod = Sprite2D.new()
	_rod.name = "Rod"
	_rod.centered = false
	_rod.texture = UiAssets.texture(ROD)
	UiAssets.apply_filter(_rod, ROD)
	_rod.position = SidePanelSlots.rect("lever_rod").position - area.position - _pivot
	inner.add_child(_rod)
	_knob = Sprite2D.new()
	_knob.name = "Knob"
	_knob.centered = false
	_knob.texture = UiAssets.texture(KNOB)
	UiAssets.apply_filter(_knob, KNOB)
	_knob.offset = SidePanelSlots.rect("lever_knob").position - area.position - kc
	add_child(_knob)
	# najechanie: tylko drgnięcie drążka (HOVER_DEG) – bez rozjaśniania gałki poza paletę (17.12.2026)
	mouse_entered.connect(func() -> void: _hover_t = 0.0)
	_make_cost()
	_battle = BattleLever.attach(self)
	_make_dud()
	_pose(1.0, 0.0)
	_refresh_state()


## Koszt pod obudową: ikona paliwa + liczba (BT Elite 24 bone, cień ink) – cena zawsze widoczna.
func _make_cost() -> void:
	_cost = UiBits.hbox(4)
	_cost.name = "Cost"
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_icon = UiBits.icon(COST_ICON, 2)
	_cost.add_child(_cost_icon)
	_cost_l = UiBits.label("", &"LabelTitle", Pal.BONE_SHADE)
	_cost_l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_cost_l.add_theme_constant_override(&"shadow_offset_x", 2)
	_cost_l.add_theme_constant_override(&"shadow_offset_y", 2)
	_cost.add_child(_cost_l)
	add_child(_cost)


## X zepsutego bębna: ten sam znak co na druku, w ciemnym obrysie.
func _make_dud() -> void:
	_dud = Control.new()
	_dud.name = "Dud"
	_dud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dud.visible = false
	add_child(_dud)
	var tex := LevelPaper.scaled(DUD, Vector2i(DUD_PX))
	for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ZERO]:
		var x := LevelPaper.art(tex, Rect2(off * DUD_EDGE - DUD_PX * 0.5, DUD_PX))
		x.self_modulate = Pal.ALARM if off == Vector2.ZERO else Pal.VOID
		_dud.add_child(x)


func _show_dud() -> void:
	_dud_spin = _dud_spin and (busy or _anim != 0)
	_dud.visible = Run.is_alive and (BrokenDrum.spoils_next_pull() or _dud_spin)
	_dud.position = BattleLever.WHEEL_AT - position if _battle.visible else _pivot + _v * DUD_AT


## Ikona kosztu: moneta albo klepsydra (podmiana tylko przy zmianie paliwa).
func _show_fuel(coins: bool) -> void:
	if coins == _cost_coins:
		return
	_cost_coins = coins
	var now := UiBits.currency_icon("blood", false, 1) if coins else UiBits.icon(COST_ICON, 2)
	now.visible = _cost_icon.visible  # układ C chowa koszt pod wajchą (zostaje w dymku)
	_cost.add_child(now)
	_cost.move_child(now, 0)
	_cost.remove_child(_cost_icon)
	_cost_icon.queue_free()
	_cost_icon = now


## Stan akcji: koszt, dostępność (wygaszenie), podpowiedź z powodem.
func _refresh_state() -> void:
	var a := _action()
	var price: Dictionary = a.get("cost", {})
	var coins := int(price.get("blood", 0))
	var cost := float(coins) if coins > 0 else float(price.get("sand_s", 0.0))
	if cost > 0.0:
		_show_fuel(coins > 0)
	_cost_l.text = str(coins) if coins > 0 else Hourglass.format_seconds(ceili(cost))
	_cost.visible = cost > 0.0 and not hide_cost
	_cost.reset_size()
	_cost.position = Vector2(roundf((size.x - _cost.size.x) * 0.5), size.y + COST_GAP)
	_enabled = not a.is_empty() and bool(a.get("enabled", false))
	var mod := Color.WHITE if _enabled or busy else Color.WHITE.darkened(OFF_DIM)
	_cost.modulate = mod
	_knob.self_modulate = mod
	var tip := tr("HUD_LEVER_TIP")
	if cost > 0.0:
		tip = tr("HUD_LEVER_COST_COINS_FMT" if coins > 0 else "HUD_LEVER_COST_FMT").format(
			{"n": coins, "t": _cost_l.text})
	if not a.is_empty() and not bool(a.get("enabled", false)) and not busy:
		tip += "\n" + tr("WHY_%s" % str(a.get("why_disabled", "")).to_upper())
	tooltip_text = "" if BattleReelSystem.active() else tip


## Drążek z gałką schowany, gdy w walce rysuje BattleLever.
func show_classic(on: bool) -> void:
	_arm.visible = on
	_knob.visible = on


func _has_point(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(at) or _battle != null and _battle.hits(at)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pull()
		accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed or (e as InputEventKey).echo:
		return
	if (e as InputEventKey).keycode != KEY_SPACE or not is_visible_in_tree() or not Run.is_alive:
		return
	if _action().is_empty():
		return  # nakładka zasłania Piwnicę – Spacja należy do niej
	pull()
	get_viewport().set_input_as_handled()


## Próba pociągnięcia (klik / Spacja / sonda). Zwraca true, gdy wajcha ruszyła.
func pull() -> bool:
	var a := _action()
	if busy or _anim != 0 or a.is_empty() or not bool(a.get("enabled", false)):
		_deny_t = 0.0 if not Settings.reduce_motion else -1.0
		if not busy and _anim == 0:
			AudioHub.play("ui_error")  # nie stać na pociągnięcie (dźwięk v2, 21.12.2026)
			denied.emit()
		_refresh_state()
		return false
	pull_started.emit()
	if sfx != null:
		if spin_sound != "":  # maszyna bonusowa (ReelBonus): cięższy dźwięk, plik od chwili zdarzenia
			sfx.play(spin_sound, ReelBonusTime.SND_SPIN_FROM)
		else:
			sfx.play("reel_spin", ReelPlay.SND_PREROLL_S)
	if Settings.reduce_motion:
		_fire()
		return true
	_anim = 1
	_t = 0.0
	return true


func _fire() -> void:
	var a := _action()
	if not a.is_empty() and bool(a.get("enabled", false)) and not busy:
		_dud_spin = BrokenDrum.spoils_next_pull()
		GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
		pulled.emit()


## Akcja wajchy: zwykłe pociągnięcie, w trybie walki pętli piętra – automat bitewny (24.12.2026).
func _action() -> Dictionary:
	var id := BattleReelSystem.ACTION_PULL if BattleReelSystem.active() else ACTION
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == id:
			return a
	return {}


func _process(delta: float) -> void:
	_state_t -= delta
	if _state_t <= 0.0:
		_state_t = STATE_EVERY_S
		_refresh_state()
	var sy := 1.0
	var rot := 0.0
	match _anim:
		1:
			_t += delta
			var x := clampf(_t / ReelPlay.LEVER_DOWN_S, 0.0, 1.0)
			sy = lerpf(1.0, PULL_SY, x * x * (3.0 - 2.0 * x))
			if x >= 1.0:
				_anim = 2
				_t = 0.0
				_fire()
		2:
			_t += delta
			sy = PULL_SY
			if _t >= ReelPlay.LEVER_HOLD_S:
				_anim = 3
				_t = 0.0
		3:
			_t += delta
			# makieta (common.lever_amount): szybko do góry, gasnące drganie wokół spoczynku
			var x := clampf(_t / ReelPlay.LEVER_UP_S, 0.0, 1.0)
			var a := exp(-5.0 * x) * cos(TAU * 1.25 * x) * (1.0 - pow(x, 4.0))
			sy = lerpf(1.0, PULL_SY, a) if a >= 0.0 else 1.0 - a * RETURN_OVER / 0.3
			if x >= 1.0:
				_anim = 0
				sy = 1.0
	if _deny_t >= 0.0:
		_deny_t += delta
		rot += deg_to_rad(DENY_DEG) * sin(_deny_t / DENY_S * TAU * 2.0) * (1.0 - _deny_t / DENY_S)
		if _deny_t >= DENY_S:
			_deny_t = -1.0
	if _hover_t >= 0.0 and not Settings.reduce_motion:
		_hover_t += delta
		rot += deg_to_rad(HOVER_DEG) * sin(_hover_t / HOVER_S * PI)
		if _hover_t >= HOVER_S:
			_hover_t = -1.0
	_pose(sy, rot)
	var span: float = [1.0, ReelPlay.LEVER_DOWN_S, ReelPlay.LEVER_HOLD_S, ReelPlay.LEVER_UP_S][_anim]
	var shake := sin(_deny_t / DENY_S * TAU * 2.0) * (1.0 - _deny_t / DENY_S) if _deny_t >= 0.0 else 0.0
	_show_dud()
	_battle.pose(delta, _anim, clampf(_t / span, 0.0, 1.0), shake, _enabled or busy or _anim != 0)


## Drążek: skala osi `sy` wzdłuż własnej osi, obrót o `rot`; gałka na końcu drążka, większa bliżej widza.
func _pose(sy: float, rot: float) -> void:
	_arm.rotation = _base_rot + rot
	_arm.scale = Vector2(1.0, sy)
	_knob.position = _pivot + (_v * sy).rotated(rot)
	var k := 1.0 + KNOB_NEAR * (1.0 - minf(1.0, absf(sy)))
	_knob.scale = Vector2(k, k)


## Wajcha w trakcie ruchu (sonda czeka na koniec).
func is_moving() -> bool:
	return _anim != 0
