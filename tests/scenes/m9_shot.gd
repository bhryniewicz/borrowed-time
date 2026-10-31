# Scena do zrzutow M9 (regresja wizualna, nie test GUT): menu glowne (z zapisem / bez), potwierdzenie nowej gry,
# ustawienia, intro (ostrzezenie + plansza, krew pelna/ograniczona), dymek samouczka w Piwnicy i na ekranie 09,
# drzewko perkow w menu, menu pauzy (+ potwierdzenie „zycie przepada”).
# Zapis: user://shot_save_m9.json, ustawienia nie sa zapisywane (zmiany tylko w pamieci).
# Uzycie: godot --path . res://tests/scenes/m9_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 12
extends Node

const MENU := preload("res://scenes/menu/main_menu.tscn")
const INTRO := preload("res://scenes/menu/intro.tscn")
const CELLAR := preload("res://scenes/main/cellar.tscn")

@export var mode: String = "menu_save"
## true = krew ograniczona.
@export var limited: bool = false
@export var locale: String = ""
## Plansza intro (0..3) w trybie intro_slide.
@export var slide: int = 2


func _ready() -> void:
	Settings.blood_full = not limited
	Settings.reduce_motion = true   # dymki od razu w calosci (zrzut po kilku klatkach)
	if not locale.is_empty():
		TranslationServer.set_locale(locale)
	Rng.set_seed(9)
	Save.path = "user://shot_save_m9.json"
	await get_tree().process_frame
	Meta.reset()
	match mode:
		"menu_save", "menu_confirm", "settings", "tree_menu":
			_fake_progress()
			Save.save_game()
			var m := MENU.instantiate()
			add_child(m)
			await get_tree().process_frame
			if mode == "menu_confirm":
				(m.get_node("Menu/New") as Button).pressed.emit()
			elif mode == "settings":
				(m.get_node("Menu/Settings") as Button).pressed.emit()
			elif mode == "tree_menu":
				(m.get_node("Menu/Tree") as Button).pressed.emit()
		"menu_nosave":
			Save.delete_save()
			add_child(MENU.instantiate())
		"intro_warning":
			var i := INTRO.instantiate()
			add_child(i)
			await get_tree().process_frame
			i.call(&"_choose_blood", false)
		"intro_slide":
			var i := INTRO.instantiate()
			add_child(i)
			await get_tree().process_frame
			i.set(&"_blood_choice", 0 if limited else 1)
			i.call(&"show_slide", slide)
		"tutorial_cellar", "pause", "pause_confirm":
			LifeSystem.start_new_life()
			Hourglass.add_sand(240.0, &"shot")
			GambleSystem.set_process(false)
			add_child(CELLAR.instantiate())
			await get_tree().process_frame
			if mode == "tutorial_cellar":
				Events.tutorial_shown.emit(&"first_build", "TUT_FIRST_BUILD")
			else:
				var pm := get_node("Cellar/PauseMenu")
				pm.call(&"open")
				if mode == "pause_confirm":
					(pm.get_node("Root/Panel/Menu") as Button).pressed.emit()
		"tutorial_between":
			_fake_progress()
			LifeSystem.start_new_life()
			add_child(CELLAR.instantiate())
			await get_tree().process_frame
			Hourglass.life_time = 905.0
			Hourglass.spend_sand(Hourglass.sand, &"shot")
			await get_tree().process_frame
			await get_tree().process_frame
			Events.tutorial_shown.emit(&"first_death", "TUT_FIRST_DEATH")


func _fake_progress() -> void:
	Meta.lives = 14
	Meta.scars = 65
	Meta.years = 31
	for id: StringName in [&"spare_sand", &"narrow_neck", &"workshop_key"]:
		Meta.add_perk(id)
