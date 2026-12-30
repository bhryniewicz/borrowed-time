# Skrzynia z rurami po lewej stronie automatu (ReelLeftPipes): spoczynek → pętla przy kręceniu → raz przy wygranej,
# „Ogranicz ruch” zatrzymuje na klatce 0, nie zasłania części czynnych i leży pod nimi.
extends GutTest

const PIPES := preload("res://scripts/ui/j4/reel_left_pipes.gd")
const GRID: Array[String] = ["scrap", "blood", "soul", "hourglass", "skull", "wanted", "soul", "scrap", "blood"]
const WIN_GRID: Array[String] = ["scrap", "blood", "soul", "skull", "skull", "skull", "soul", "scrap", "blood"]

var _panel: SidePanelJ4
var _pipes: PIPES


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	_pipes = _panel.find_child("LeftPipes", true, false) as PIPES
	_panel.reels().set_process(false)


func after_each() -> void:
	Settings.reduce_motion = false


func _spin(win: bool) -> void:
	var wins := [{"sym": "skull", "line": 1, "cells": [3, 4, 5], "res": "blood", "amount": 6.0, "grade": 1}] if win else []
	_panel.reels()._on_spun({"grid": WIN_GRID if win else GRID, "wins": wins, "tier": 1 if win else 0, "spin_n": 1,
		"mode": "normal", "total": {"blood": 6.0} if win else {}})


## Krok wspólny bębnów i skrzyni; zwraca widziane taśmy.
func _run(s: float) -> Array[StringName]:
	var seen: Array[StringName] = []
	for i in roundi(s * 60.0):
		_panel.reels()._process(1.0 / 60.0)
		_pipes._process(1.0 / 60.0)
		if seen.is_empty() or seen[-1] != _pipes.anim():
			seen.append(_pipes.anim())
	return seen


func test_loops_while_reels_run_then_rests() -> void:
	assert_eq(_pipes.anim(), PIPES.REST)
	_spin(false)
	assert_eq(_pipes.anim(), PIPES.SPIN)
	assert_eq(_run(4.0), [PIPES.SPIN, PIPES.REST] as Array[StringName])
	assert_eq(_pipes.frame(), 0)


func test_win_plays_once() -> void:
	_spin(true)
	assert_eq(_run(5.0), [PIPES.SPIN, PIPES.WIN, PIPES.REST] as Array[StringName])


func test_reduce_motion_stays_at_rest() -> void:
	Settings.reduce_motion = true
	_spin(true)
	assert_eq(_run(4.0), [PIPES.REST] as Array[StringName])


func test_lies_under_and_beside_active_parts() -> void:
	assert_eq(_pipes.get_parent().name, &"Frame", "pod ramą bonusową, bitewną, bębnami i licznikiem")
	assert_eq(_pipes.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for id: StringName in [PIPES.REST, PIPES.SPIN, PIPES.WIN]:
		var img := UiAssets.texture(id).get_image()
		var n := int(UiAssets.entry(id)["frames"])
		for zone: Rect2i in [Rect2i(156, 610, 206, 64), Rect2i(106, 690, 310, 136), Rect2i(418, 376, 101, 226)]:
			var r := Rect2i(zone.position - Vector2i(_pipes.position), zone.size) \
				.intersection(Rect2i(Vector2i.ZERO, Vector2i(_pipes.size)))
			for f in n:
				if r.has_area():
					var part := img.get_region(Rect2i(r.position + Vector2i(int(_pipes.size.x) * f, 0), r.size))
					assert_true(part.is_invisible(), "%s kl. %d zasłania %s" % [id, f, zone])
