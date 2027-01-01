# LivingArt: ilustracja z wpisem ui.living_art.pictures dostaje ruch, „Ogranicz ruch” zdejmuje go do zera, mapy są.
extends GutTest

const LIVING := preload("res://scripts/ui/living_art.gd")
const FIELD := preload("res://scripts/ui/encounter/full_field.gd")
const PICTURES := "ui.living_art.pictures"


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = false


func test_every_picture_has_maps_and_moves() -> void:
	var all: Dictionary = DB.balance.get_value(PICTURES)
	assert_gt(all.size(), 0)
	for id: String in all:
		for m: String in LIVING.MAPS:
			assert_true(UiAssets.has_file(StringName("%s_%s" % [all[id]["maps"], m])), id + " " + m)
		var field: Control = FIELD.new(StringName(id), "")
		add_child_autofree(field)
		var pic: TextureRect = field.get_node(^"Background")
		assert_not_null(pic.material)
		var living: Control = pic.get_node(^"LivingArt")
		assert_true(living.visible)
		for part in ["Arm", "Head", "Hand0"]:
			assert_not_null((living.get_node(part) as MeshInstance2D).texture, part)
		Settings.reduce_motion = true
		await wait_process_frames(2)
		assert_null(pic.material, "ogranicz ruch: sam plik")
		assert_false(living.visible, "ogranicz ruch: bez łapy, głowy i dymu")
		Settings.reduce_motion = false


func test_picture_without_entry_stays_still() -> void:
	var field: Control = FIELD.new(&"encounter_wager_bg", "")
	add_child_autofree(field)
	assert_null(field.get_node(^"Background").material)
	assert_null(field.find_child("LivingArt", true, false))
