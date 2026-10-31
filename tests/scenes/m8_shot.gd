# Scena do zrzutow M8 (regresja wizualna, nie test GUT): zakladka POMIESZCZENIA (zamkniete / otwarte), Kaplica –
# Pokoj Ofiary przed i po oddaniu (krew pelna vs ograniczona – AC M8), Sala Prob, Archiwum (Kronika za kluczem),
# plakietki kar w HUD, ekran 09 ze stanem KEY_OWNED i odnoga „Okaleczony zysk”.
# Klucze przez Meta.add_key (jak karta UnlockKey). Zapis: user://shot_save_m8.json (nie rusza zapisu gracza).
# Uzycie: godot --path . res://tests/scenes/m8_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 10
extends Node

@export var mode: String = "rooms_locked"
## true = krew ograniczona.
@export var limited: bool = false
@export var locale: String = ""

var _blood_before: bool = true


func _ready() -> void:
	_blood_before = Settings.blood_full
	Settings.blood_full = not limited
	if not locale.is_empty():
		TranslationServer.set_locale(locale)
	Rng.set_seed(8)
	Save.path = "user://shot_save_m8.json"
	await get_tree().process_frame
	Meta.reset()
	LifeSystem.start_new_life()
	Hourglass.add_sand(240.0, &"shot")
	GambleSystem.set_process(false)
	await get_tree().process_frame
	match mode:
		"rooms_locked":
			_tab_rooms()
		"rooms_open":
			_all_keys()
			SacrificeSystem.sacrifice(&"finger")
			_tab_rooms()
		"chapel_before":
			Meta.add_key(&"chapel")
			_chapel()
		"chapel_after":
			Meta.add_key(&"chapel")
			_chapel()
			SacrificeSystem.sacrifice(&"finger")
			SacrificeSystem.sacrifice(&"eye")
		"trial_room":
			Meta.add_key(&"trial_room")
			# Fixture Proby z SIN MATCH przezycia – wyroznienie komorki w tablicy.
			DB.register(&"traps", load("res://tests/fixtures/trap_test_trial_survival.tres"))
			_build(0, &"scale_1")
			for i in 2:
				VictimSystem.spawn_victim()
			if Run.queue.size() > 0:
				Run.queue[0]["sin"] = &"gluttony"
			Events.queue_changed.emit()
			(get_node("Cellar/TrialRoom") as TrialRoomPanel).show_panel()
		"archive_locked":
			(get_node("Cellar/Side/Tabs/Envelopes") as Button).button_pressed = true
			await get_tree().process_frame
			await get_tree().process_frame
			get_node("Cellar").set(&"_offer_scroll", 999)
			get_node("Cellar").call(&"_apply_offer_scroll")
		"archive_open":
			Meta.add_key(&"archive")
			var cards := ChroniclePanel.sorted_cards()
			for i in range(0, cards.size(), 3):
				Meta.record_card(cards[i].id)
			_tab_rooms()
			(get_node("Cellar").call(&"_enter_room", Rooms.ARCHIVE))
		"envelopes_hand":
			Run.hand.append_array([&"pact_three_verdicts", &"victim_wrathful", &"pact_blood_oath"])
			Events.hand_changed.emit()
			(get_node("Cellar/Side/Tabs/Envelopes") as Button).button_pressed = true
		"wounds":
			Meta.add_key(&"chapel")
			for id: StringName in [&"finger", &"ear", &"eye", &"hand"]:
				SacrificeSystem.sacrifice(id)
			_tab_rooms()
		"between_extras":
			for id: StringName in [&"spare_sand", &"narrow_neck", &"workshop_key"]:
				Meta.add_perk(id)
			Meta.add_key(&"workshop")
			Meta.add_key(&"archive")   # z karty – archive_key = KEY_OWNED
			Meta.scars = 90
			Meta.years = 20
			Meta.lives = 4
			LifeSystem.start_new_life()
			Hourglass.life_time = 300.0
			Hourglass.spend_sand(Hourglass.sand, &"shot")
			await get_tree().process_frame
			get_node("Cellar/BetweenLives").call(&"_select", &"maimed_profit")
	Save.delete_save()


func _tab_rooms() -> void:
	(get_node("Cellar/Side/Rooms") as Button).button_pressed = true


func _all_keys() -> void:
	for k in Rooms.ROOMS:
		Meta.add_key(k)


func _chapel() -> void:
	(get_node("Cellar/Chapel") as ChapelPanel).show_panel()


func _build(nest_id: int, schematic_id: StringName) -> void:
	var need: Dictionary = DB.schematic(schematic_id).parts
	for part_id: StringName in need:
		Run.add_parts(part_id, int(need[part_id]))
	TrapSystem.request_build(nest_id, schematic_id)


func _exit_tree() -> void:
	Settings.blood_full = _blood_before
	GambleSystem.set_process(true)
	SacrificeSystem.close_room()
