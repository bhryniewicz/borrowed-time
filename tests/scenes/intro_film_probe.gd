# Film startu gry na czystym zapisie: boot.tscn → plansza studia → menu → „Nowe zlecenie” → druk szkolenia (NIE) →
# wybór postaci → start → poziom → Sala. Klika prawdziwe przyciski (kroki i kursor z new_game_path_probe.gd).
# Użycie: HOME=<pusty katalog> … res://tests/scenes/intro_film_probe.tscn --write-movie X.avi --fixed-fps 30
#   -- --locale=pl [--play=<s w sali>] [--shots=<katalog>]
extends "res://tests/scenes/new_game_path_probe.gd"

const ASK := preload("res://scripts/ui/tutorial/ask_form.gd")


func _move() -> void:
	# Plansza studia wyłącza się w sondach; zapis ustawień i tak zostaje wyłączony (Settings.persist).
	Settings.test_process = false
	super()
	_cursor.visible = false


func _run() -> void:
	var menu := await _wait_for(MainMenuScreen, 20.0) as MainMenuScreen
	if menu == null:
		return _stop("brak menu")
	while menu._intro:
		await _wait(0.02)
	_log("menu gotowe")
	_cursor.visible = true
	await _wait(1.8)
	await _shot("1_menu")
	await _press(menu._buttons.get_node_or_null(^"NewLife") as Control)
	_log("klik NOWE ZLECENIE")
	var cs: CharacterSelectScreen = null
	var t := 0.0
	while cs == null and t < 10.0:
		var ask := _find(ASK) as ASK
		if ask != null:
			_log("druk szkolenia")
			await _wait(2.2)
			await _shot("2_szkolenie")
			if is_instance_valid(ask):  # druk z poprzedniego kliku właśnie znika
				await _press(ask.choices[1])
				_log("klik NIE")
			await _wait(0.5)
		cs = _find(CharacterSelectScreen) as CharacterSelectScreen
		await _wait(0.1)
		t += 0.1
	if cs == null:
		return _stop("brak wyboru postaci")
	_log("wybór postaci")
	await _wait(3.5)
	await _shot("3_postac")
	await _press(cs.get_node(^"BeginLife") as Control)
	_log("klik start")
	await _wait(1.8)
	await _shot("4_poziom")
	if is_instance_valid(cs) and cs.has_node(^"LevelModal"):  # jeden otwarty poziom – już ruszyło
		await _press(cs.get_node(^"LevelModal/Plate/Confirm") as Control)
	_log("klik potwierdzenia poziomu")
	t = 0.0
	while not Run.is_alive and t < 8.0:
		await _wait(0.05)
		t += 0.05
	if not Run.is_alive:
		return _stop("życie nie ruszyło")
	_log("życie ruszyło")
	await _wait(_play_s)
	await _shot("5_sala")
	_log("KONIEC")
	get_tree().quit()


func _stop(why: String) -> void:
	_fail(why)
	get_tree().quit(1)
