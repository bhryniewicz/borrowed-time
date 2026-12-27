# Posadzka: miejsca na Maszyny i Gniazda jako licznik (Run.slots_total/used). Miejsca (nested, 27.12.2026): gniazda sali
# z data/rooms.json, jedna Maszyna na gniazdo, kolejnosc = kolejnosc listy, odleglosc = px / floor.neighbor_px w gore.
# Bez drog (phase.paths.enabled false) dawna siatka COLS × ROWS z balance floor:
# Zajmowanie: 1 miejsce; 2 Gniazda = 2 sasiednie w rzedzie; 4 = kwadrat 2×2 (M2 §5; mechaniki/03 §2.6 ROBOCZE).
# Kolejnosc szukania: rzad po rzedzie od lewej (03 §2.4). Pozycje px dla UI: cell_to_px (balance floor.*).
# Limit miejsc: floor.max_slots (nie wiecej niz siatka); +1 miejsce kupione w Sklepie: add_slot (efekt add_floor_slot).
# Limit Gniazd przy budowie tylko przy floor.slots_block (MachineSystem.has_slots_for); siatka zawsze (no_place).
# Instancja: Run.floor_sys. Nie tickuje.
class_name FloorSystem
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const FREE := -1
## Rozmiary Maszyn w Gniazdach (M4) – stale techniczne ksztaltu.
const SIZE_SINGLE := 1
const SIZE_PAIR := 2
const SIZE_SQUARE := 4

## id instancji Maszyny na miejscu albo FREE.
var cells: Array[int] = []
var cols: int = 0
var rows: int = 0
## Miejsca kupione w Sklepie (+1 SLOT) w tym zyciu.
var bought_slots: int = 0
## true = gniazda z data/rooms.json, false = siatka cols × rows.
var nested: bool = false


func _init() -> void:
	cols = int(DB.balance.get_value("floor.cols", 0))
	rows = int(DB.balance.get_value("floor.rows", 0))
	nested = RoomLayout.on()
	reset()


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	pass


func reset() -> void:
	cells.clear()
	cells.resize(RoomLayout.nests().size() if nested else cols * rows)
	cells.fill(FREE)
	bought_slots = 0


func size() -> int:
	return cells.size()


## Limit Gniazd posadzki: min(floor.max_slots, miejsca siatki).
func max_slots() -> int:
	return mini(int(DB.balance.get_value("floor.max_slots", 0)), size())


## +1 Gniazdo ze Sklepu (efekt add_floor_slot). false = posadzka pelna -> nic.
## floor_slot_added {slots_total, source, bought, max, life_time_s}.
func add_slot(source: StringName) -> bool:
	if Run.slots_total >= max_slots():
		return false
	Run.slots_total += 1
	bought_slots += 1
	EventBus.emit(&"floor_slot_added", {"slots_total": Run.slots_total, "source": String(source),
		"bought": bought_slots, "max": max_slots(), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	return true


## Odleglosc miejsc: gniazda – px / floor.neighbor_px w gore; siatka – roznica kolumn + rzedow (sasiad bokiem = 1).
func distance(a: int, b: int) -> int:
	if nested:
		var step := float(DB.balance.get_value("floor.neighbor_px", 0.0))
		return ceili(RoomLayout.nest_pos(a).distance_to(RoomLayout.nest_pos(b)) / maxf(1.0, step))
	@warning_ignore("integer_division")
	return absi(a % cols - b % cols) + absi(a / cols - b / cols)


func free_count() -> int:
	return cells.count(FREE)


## Indeksy miejsc dla Maszyny o slot_size (puste = brak miejsca). at >= 0 – tylko od tego miejsca.
func find_place(slot_size: int, at: int = FREE) -> Array[int]:
	if at >= 0:
		if at >= size():
			return []
		return _place_at(at, slot_size)
	for i in size():
		var idx := _place_at(i, slot_size)
		if not idx.is_empty():
			return idx
	return []


## Gniazdo miesci kazda Maszyne; na siatce liczy sie ksztalt.
func _place_at(i: int, slot_size: int) -> Array[int]:
	if nested:
		if cells[i] != FREE:
			return []
		return [i]
	@warning_ignore("integer_division")
	return _shape(i / cols, i % cols, slot_size)


func occupy(idx: Array[int], inst_id: int) -> void:
	for i in idx:
		cells[i] = inst_id


func release(inst_id: int) -> Array[int]:
	var out: Array[int] = []
	for i in cells.size():
		if cells[i] == inst_id:
			cells[i] = FREE
			out.append(i)
	return out


## Lewy gorny rog miejsca w px Piwnicy (UI): siatka – origin + (kolumna × cell_w, rzad × cell_h); gniazdo to srodek
## podstawy, wiec rog = gniazdo − (pol cell_w, cell_h).
func cell_to_px(i: int) -> Vector2:
	if nested:
		return RoomLayout.nest_pos(i) - Vector2(float(DB.balance.get_value("floor.cell_w_px", 0)) * 0.5,
			float(DB.balance.get_value("floor.cell_h_px", 0)))
	var origin: Array = DB.balance.get_value("floor.origin_px", [0, 0])
	@warning_ignore("integer_division")
	var r: int = i / maxi(1, cols)
	var c: int = i % maxi(1, cols)
	return Vector2(float(origin[0]) + c * float(DB.balance.get_value("floor.cell_w_px", 0)),
		float(origin[1]) + r * float(DB.balance.get_value("floor.cell_h_px", 0)))


func to_json() -> Dictionary:
	var out: Array = []
	for i in cells.size():
		var p := cell_to_px(i)
		var d := {"index": i, "x": p.x, "y": p.y, "machine": cells[i]}
		if nested:
			var base := RoomLayout.nest_pos(i)
			d.merge({"nest": str(RoomLayout.nests()[i]["id"]), "base_x": base.x, "base_y": base.y})
		out.append(d)
	return {"cols": cols, "rows": rows, "cells": out, "free": free_count(),
		"bought_slots": bought_slots, "slot_max": max_slots()}


func _shape(r: int, c: int, slot_size: int) -> Array[int]:
	var idx: Array[int] = []
	match slot_size:
		SIZE_SINGLE:
			idx = [r * cols + c]
		SIZE_PAIR:
			if c + 1 >= cols:
				return []
			idx = [r * cols + c, r * cols + c + 1]
		SIZE_SQUARE:
			if c + 1 >= cols or r + 1 >= rows:
				return []
			idx = [r * cols + c, r * cols + c + 1, (r + 1) * cols + c, (r + 1) * cols + c + 1]
		_:
			return []
	for i in idx:
		if cells[i] != FREE:
			return []
	return idx
