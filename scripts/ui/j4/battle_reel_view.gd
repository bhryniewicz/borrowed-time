# BattleReelView – automat bitewny pętli piętra na zwykłych bębnach (24.12.2026; bez przemiany panelu). W trybie walki
# (`run.battle_reels`, BattleReelSystem.active) podmienia symbole ReelGrid na symbole zaklęć, kręci po zdarzeniu
# `battle_reels_spun`, po zatrzymaniu podświetla trafione linie po krawędzi kamienia (ReelCellShape) i pokazuje pod
# zegarem lampki ładunków z odliczaniem do następnego. Po walce wraca siatka zwykłego automatu.
# Krew, Dusze i czas z zaklęcia są w stanie gry od razu – liczniki pokazują je dopiero, gdy bębny staną (te same
# wstrzymania co w zwykłym automacie: ResourceRowJ4.hold, HourglassNiche.hold_ticks).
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
const SAND: StringName = &"sand"
const CURRENCIES: Array[StringName] = [&"blood", &"souls"]

## Piasek z zaklęcia dolicza jego efekt (spell_fx/_hub.gd woła pay_sand w chwili uderzenia), nie koniec bębnów.
var late_sand := false
var grid: ReelGrid
var res_row: ResourceRowJ4
var niche: HourglassNiche
var gate := Callable()  # (live) → czy wolno już podmienić symbole; BattleSkin pod roletą (pusty – od razu)

var _on := false
var _data := {}
var _poll := 0.0
var _pending: Array = []  # zaklęcia kręcenia w ruchu
var _wins: Array = []  # [{cells, color}] podświetlone linie
var _win_t := 0.0
var _wait := false
var _to_cast := 0  # zaklęcia, których `spell_cast` jeszcze nie przyszło
var _before := {}  # stan liczników w chwili kręcenia
var _held := {}  # wstrzymane: klucz → ile
var _late := 0  # tiki czekające na pay_sand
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
	EventBus.spell_cast.connect(_on_cast)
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
	_to_cast = 0
	_held = {}
	late_sand = false
	_late = 0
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
		_release()
		_show_wins()
	if not _wins.is_empty():
		_win_t += delta
		if _win_t >= WIN_S or grid.busy():
			_wins = []
		queue_redraw()


## Sprawdza tryb w najbliższej klatce, bez czekania na POLL_S.
func resync() -> void:
	_poll = 0.0


## Wejście w tryb i wyjście z niego czekają, aż bębny staną (i zgasną linie) oraz na `gate` (chyba że `force`).
func _sync(force := false) -> void:
	var live := BattleReelSystem.active() and Run.is_alive
	if live:
		_data = Run.battle.to_json()
	var open := force or not gate.is_valid() or bool(gate.call(live))
	if live != _on and open and not grid.busy() and _wins.is_empty():
		_on = live
		if live:
			grid.show_symbols(_data["symbols"], _rest_grid())
		else:
			grid.reset_from_snapshot()
	_lamps.visible = live and _max() > 0  # płatność walutą: koszt na mostku rysuje BattleSkin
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
		_sync(true)
	_wins = []
	_pending = p["spells"]
	grid.spin_to(p["grid"], int(Run.battle.spins))
	_wait = true
	_to_cast = 0 if Settings.reduce_motion else _pending.size()
	_before = {SAND: _amount(SAND)}
	for k: StringName in CURRENCIES:
		_before[k] = _amount(k)
	_poll = 0.0
	queue_redraw()


## Po ostatnim zaklęciu kręcenia: to, co przybyło od pociągnięcia, czeka na bębny.
func _on_cast(_p: Dictionary) -> void:
	if _to_cast <= 0:
		return
	_to_cast -= 1
	if _to_cast > 0:
		return
	for k: StringName in _before:
		_held[k] = maxi(0, _amount(k) - int(_before[k]))
	for k: StringName in CURRENCIES:
		res_row.hold(k, _held[k])
	niche.hold_ticks(_held[SAND])


## ReelGrid kończy pociągnięcie w tej samej chwili (ReelHud zdejmuje wtedy wstrzymania) – tu podskok licznika.
func _release() -> void:
	for k: StringName in _held:
		if int(_held[k]) <= 0:
			continue
		if k == SAND and late_sand:
			_late += int(_held[k])
			niche.hold_ticks(_held[k])  # ReelHud przed chwilą zdjął wstrzymanie
		elif k == SAND:
			niche.release_ticks(_held[k])
		else:
			res_row.release(k, _held[k])
	_held = {}


## Efekt zaklęcia doleciał do zegara – licznik dolicza piasek.
func pay_sand() -> void:
	late_sand = false
	if _late > 0:
		niche.release_ticks(_late)
	_late = 0


static func _amount(k: StringName) -> int:
	return Run.sand_ticks if k == SAND else Run.currency_value(k)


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
