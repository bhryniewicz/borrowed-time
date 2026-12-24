# BattleReelView – automat bitewny pętli piętra na zwykłych bębnach (24.12.2026; bez przemiany panelu). W trybie walki
# (`run.battle_reels`, BattleReelSystem.active) podmienia symbole ReelGrid na symbole zaklęć, kręci po zdarzeniu
# `battle_reels_spun`, po zatrzymaniu podświetla trafione linie po krawędzi kamienia (ReelCellShape) i pokazuje pod
# zegarem lampki ładunków z odliczaniem do następnego. Po walce wraca siatka zwykłego automatu.
# Wajcha sama woła `battle_pull` (ReelLever._action). Tylko czyta stan i zdarzenia; poza trybem walki nic nie rysuje.
class_name BattleReelView
extends Control

const LAMP_OFF: StringName = &"panel_lamp_off"
const LAMP_ON: StringName = &"panel_lamp_red_on"
const LAMP := 32.0  # plik lampki z marginesem na poświatę
const LAMP_STEP := 24.0
const LAMP_DY := 16.0  # środek rzędu pod dolną krawędzią zegara
const TEXT_GAP := 6.0
const TIP_H := 26.0
const WIN_S := 1.6  # podświetlenie trafionych linii po zatrzymaniu
const BLINK_S := 0.12
const DIM := 0.45  # przyciemnienie nietrafionych pól
const POLL_S := 0.1

var grid: ReelGrid

var _on := false
var _data := {}
var _poll := 0.0
var _pending: Array = []  # zaklęcia kręcenia w ruchu
var _wins: Array = []  # [{cells, color}] podświetlone linie
var _win_t := 0.0
var _wait := false
var _lamps: Control
var _left: Label


func _init() -> void:
	name = "BattleReels"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE


func _ready() -> void:
	var clock := SidePanelSlots.rect("timer")
	_lamps = Control.new()
	_lamps.name = "Charges"
	_lamps.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamps.size = Vector2(clock.size.x, TIP_H)
	_lamps.position = Vector2(clock.position.x, clock.end.y + LAMP_DY - TIP_H * 0.5).round()
	_lamps.visible = false
	_lamps.draw.connect(_draw_lamps)
	add_child(_lamps)
	_left = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_left.name = "NextCharge"
	_lamps.add_child(_left)
	EventBus.battle_reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _reset())


## Trafione linie świecą (sonda, testy).
func winning() -> bool:
	return not _wins.is_empty()


func charges() -> int:
	return int(_data.get("charges", 0)) if _on else 0


func _reset() -> void:
	_on = false
	_wait = false
	_pending = []
	_wins = []
	_data = {}
	_lamps.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if not _on and not BattleReelSystem.active():
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync()
	if _wait and not grid.busy():
		_wait = false
		_show_wins()
	if not _wins.is_empty():
		_win_t += delta
		if _win_t >= WIN_S or grid.busy():
			_wins = []
		queue_redraw()


## Wejście w tryb i wyjście z niego czekają, aż bębny staną (i zgasną linie).
func _sync() -> void:
	var live := BattleReelSystem.active() and Run.is_alive
	if live:
		_data = Run.battle.to_json()
	if live != _on and not grid.busy() and _wins.is_empty():
		_on = live
		if live:
			grid.show_symbols(_data["symbols"], _rest_grid())
		else:
			grid.reset_from_snapshot()
	_lamps.visible = live
	if live:
		var wait_s := float(_data["next_charge_s"])
		_left.text = str(ceili(wait_s)) if wait_s > 0.0 else ""
		_left.reset_size()
		_left.position = Vector2(_first_x() + LAMP_STEP * (_max() - 1) + LAMP * 0.5 + TEXT_GAP,
			(TIP_H - _left.size.y) * 0.5).round()
		_lamps.tooltip_text = tr("UI_PHASE_CHARGES_FMT").format({"n": int(_data["charges"]), "of": _max()})
		_lamps.queue_redraw()


## Ostatnie kręcenie albo – przed pierwszym – układ bez trzech jednakowych w linii (przy 5 symbolach).
func _rest_grid() -> Array:
	var g: Array = _data["grid"]
	var syms: Array = _data["symbols"]
	if not g.is_empty() or syms.is_empty():
		return g
	var out: Array = []
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		out.append(syms[(i % ReelGrid.COLS + 2 * (i / ReelGrid.COLS)) % syms.size()])
	return out


func _on_spun(p: Dictionary) -> void:
	if grid.busy():
		grid.skip_play()
	if not _on:
		_poll = 0.0
		_sync()
	_wins = []
	_pending = p["spells"]
	grid.spin_to(p["grid"], int(Run.battle.spins))
	_wait = true
	_poll = 0.0
	queue_redraw()


func _show_wins() -> void:
	var lines := ReelSystem.line_defs()
	for s: Dictionary in _pending:
		for l: int in s["lines"]:
			var cells: Array = lines[l]
			_wins.append({"cells": cells, "color": grid.accent(grid.symbol_at(int(cells[0])))})
	_pending = []
	_win_t = 0.0
	queue_redraw()


func _draw() -> void:
	if _wins.is_empty():
		return
	var hit := {}
	for w: Dictionary in _wins:
		for c: int in w["cells"]:
			hit[c] = w["color"]
	var bright := Settings.reduce_motion or int(_win_t / BLINK_S) % 2 == 0
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		if not hit.has(i):
			ReelCellShape.draw(self, i, ReelCellShape.Part.FILL, Color(Pal.VOID_DEEP, DIM))
			continue
		ReelCellShape.light(self, i, hit[i])
		ReelCellShape.frame(self, i, Pal.BONE if bright else Pal.BONE_SHADE)


func _max() -> int:
	return int(_data.get("charges_max", 0))


## Środek pierwszej lampki (układ `_lamps`) – rząd wyśrodkowany pod zegarem.
func _first_x() -> float:
	return (_lamps.size.x - LAMP_STEP * (_max() - 1)) * 0.5


func _draw_lamps() -> void:
	for i in _max():
		var c := Vector2(_first_x() + LAMP_STEP * i, TIP_H * 0.5)
		var tex := UiAssets.texture(LAMP_ON if i < int(_data["charges"]) else LAMP_OFF)
		_lamps.draw_texture_rect(tex, Rect2(c - Vector2.ONE * LAMP * 0.5, Vector2.ONE * LAMP), false)
