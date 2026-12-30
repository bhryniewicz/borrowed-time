extends GutTest
# Symbole bez taśm animatora (Zawory, List gończy, sterta Zaworów; 30.12.2026): stoją nieruchomo,
# a spin, pokaz wygranej i wielki bęben dochodzą do końca.

const STEP := 1.0 / 60.0
const LIMIT := 2000
const GRID_IDS: Array[String] = ["scrap", "wanted"]
const DRUM_IDS: Array[String] = ["big_scrap"]

var _panel: SidePanelJ4


func before_each() -> void:
	Save.enabled = false
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	await get_tree().process_frame


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_symbols_have_files_and_accents() -> void:
	for id in GRID_IDS:
		assert_eq(UiAssets.texture(StringName("reel_sym_%s" % id)).get_size(), Vector2(84, 84), id)
	for id in DRUM_IDS:
		assert_eq(UiAssets.texture(StringName("reel_drum_%s" % id)).get_size(), Vector2(129, 93), id)


func test_grid_plays_a_win_of_a_symbol_without_tapes() -> void:
	var grid := _panel.find_child("Reels", true, false) as ReelGrid
	for id in GRID_IDS:
		var g: Array = ["blood", "soul", "skull", id, id, id, "soul", "skull", "blood"]
		EventBus.reels_spun.emit({"grid": g, "wins": [{"sym": id, "line": 1, "cells": [3, 4, 5], "res": "scrap",
			"amount": 2.0, "grade": 2, "wild_cells": []}], "tier": 1, "spin_n": 1, "mode": "normal",
			"total": {"scrap": 2.0}, "lines": [1], "bonus_triggered": false})
		assert_true(grid.busy(), id)
		for i in LIMIT:
			if not grid.busy():
				break
			_step(_panel)
		assert_false(grid.busy(), "%s: pokaz skończony" % id)
		assert_eq(grid.symbol_at(4), id)


func _step(n: Node) -> void:
	if n.has_method(&"_process"):
		n.call(&"_process", STEP)
	for c in n.get_children():
		_step(c)


func test_drum_lands_on_a_field_without_a_tape() -> void:
	var d := (_panel.find_child("ReelBonus", true, false) as ReelBonus).drum
	for id in DRUM_IDS:
		var fields: Array = []
		for k in 9:
			fields.append({"sym": "big_souls", "res": "souls", "amount": 40})
		fields[8] = {"sym": id, "res": "scrap", "amount": 10}
		d.start({"fields": fields, "field": 8, "res": "scrap", "amount": 10, "ids": []})
		var n := 0
		while d.busy() and n < LIMIT:
			d.advance(STEP)
			n += 1
		assert_lt(n, LIMIT, id)
		assert_eq(ReelBonusDrum.sym_of(d._slots[d.face()]), id, "bęben stoi na polu nagrody (każde pole ma ściankę)")
		assert_true(is_equal_approx(d.turn(), roundf(d.turn())), id)
	assert_true(ReelBonusDrum.is_rare({"sym": "jackpot", "res": "blood"}))
