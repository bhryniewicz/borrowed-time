extends GutTest
# Q-228: testy nie zaleza od stanu user:// dewelopera. tests/run.gd podmienia sciezki Save i Settings na testowe –
# prawdziwe user://save.json, user://run.json, user://settings.cfg nie sa czytane, nadpisywane ani kasowane.


func test_save_paths_are_test_paths() -> void:
	assert_ne(Save.path, Save.SAVE_PATH, "Save.path w testach nie wskazuje prawdziwego save.json")
	assert_ne(Save.run_path, Save.RUN_PATH, "Save.run_path w testach nie wskazuje prawdziwego run.json")
	assert_false(Save.enabled, "Save domyslnie wylaczony w testach")


func test_settings_path_is_test_path() -> void:
	assert_ne(Settings.path, Settings.PATH, "Settings.path w testach nie wskazuje prawdziwego settings.cfg")
	assert_false(Settings.persist, "Settings nie zapisuje w testach")


func test_enabled_save_does_not_see_player_run() -> void:
	# Nawet po wlaczeniu Save (jak test_scar_tree_system) has_run() czyta tylko testowy run.json – zapisane zycie
	# gracza w user://run.json nie blokuje buy_perk (run_in_progress).
	var old := Save.enabled
	if FileAccess.file_exists(Save.run_path):
		DirAccess.remove_absolute(Save.run_path)
	Save.enabled = true
	Save.run_path = Save.run_path  # setter czysci pamiec podreczna read_run()
	assert_false(Save.has_run())
	Save.enabled = old
	Save.run_path = Save.run_path
