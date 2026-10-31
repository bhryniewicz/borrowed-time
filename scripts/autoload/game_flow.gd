# Przeplyw gry (M9): menu -> intro -> zycie <-> Miedzy zyciami -> menu. Specyfikacja: docs/mechaniki/game_flow.md.
# Logika nie zna scen: UI zmienia scene na Events.flow_state_changed(state) i wola tu metody-intencje.
extends Node

const STATE_MENU := &"menu"
const STATE_INTRO := &"intro"
const STATE_LIFE := &"life"
const STATE_BETWEEN := &"between_lives"
## Scena menu glownego (Grafik). Uruchomienie innej sceny (np. Piwnicy z edytora) = od razu KONTYNUUJ.
const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
## Powod pauzy piasku przy otwartym menu pauzy (Q-065).
const PAUSE_MENU_REASON := &"menu"

var _state: StringName = STATE_MENU
var _pause_menu_open := false


func _ready() -> void:
	Events.life_started.connect(_set_state.bind(STATE_LIFE))
	Events.life_settled.connect(_on_life_settled)
	Events.life_started.connect(close_pause_menu)
	Events.life_ended.connect(close_pause_menu)
	Events.life_abandoned.connect(close_pause_menu)
	if not Save.is_running_tests():
		_boot.call_deferred()


# --- API ---

func state() -> StringName:
	return _state


## Trwa zycie (piasek moze plynac).
func is_in_life() -> bool:
	return _state == STATE_LIFE and not Hourglass.is_life_over()


## Jest zapis gry (KONTYNUUJ aktywne).
func has_save() -> bool:
	return FileAccess.file_exists(Save.path)


## NOWA GRA przy istniejacym zapisie wymaga potwierdzenia (UI: okno MENU_CONFIRM_NEW_*).
func new_game_needs_confirm() -> bool:
	return has_save()


## Intencja NOWA GRA (po potwierdzeniu): kasuje zapis i Meta (takze obejrzane samouczki); ustawienia zostaja.
## Przechodzi do intro.
func new_game() -> void:
	close_pause_menu()
	if not Hourglass.is_life_over():
		LifeSystem.abandon_life()
	Save.delete_save()
	Save.read_only = false
	Meta.reset()
	Events.meta_loaded.emit()
	_set_state(STATE_INTRO)


## Wybor krwi na ekranie ostrzezenia intro (zapisany w Settings).
func choose_blood(full: bool) -> void:
	Settings.set_value(&"blood_full", full)


## Koniec intro (ostatnia plansza): wybor krwi + start pierwszego zycia.
func finish_intro(blood_full: bool) -> void:
	choose_blood(blood_full)
	_start_life()


## Pominiecie intro (po ostrzezeniu albo w trakcie plansz): wybor krwi bez zmian, start zycia.
func skip_intro() -> void:
	_start_life()


## Intencja KONTYNUUJ: wczytuje zapis i zaczyna nowe zycie (bez darmowego piasku – zycie zawsze od start_sand).
func continue_game() -> bool:
	if not Hourglass.is_life_over():
		return false
	if has_save():
		Save.load_game()
	_start_life()
	return true


## Intencja menu pauzy (Esc w Piwnicy): pauza &"menu" + pause_menu_toggled(true).
## false, gdy zycie nie trwa (menu, intro, miedzy zyciami). Juz otwarte -> true bez drugiej pauzy.
func open_pause_menu() -> bool:
	if _pause_menu_open:
		return true
	if not is_in_life():
		return false
	_pause_menu_open = true
	Hourglass.push_pause(PAUSE_MENU_REASON)
	Events.pause_menu_toggled.emit(true)
	return true


## Intencja zamkniecia menu pauzy (WROC / Esc). Zdejmuje pauze &"menu"; zamkniete -> nic.
## Wolane tez samo przy quit_to_menu, new_game, quit_game i na life_started / life_ended / life_abandoned.
func close_pause_menu() -> void:
	if not _pause_menu_open:
		return
	_pause_menu_open = false
	if Hourglass.has_pause(PAUSE_MENU_REASON):
		Hourglass.pop_pause(PAUSE_MENU_REASON)
	Events.pause_menu_toggled.emit(false)


func is_pause_menu_open() -> bool:
	return _pause_menu_open


## Intencja „do menu": w trakcie zycia zycie przepada bez Blizn (P-057). Meta zapisana.
func quit_to_menu() -> void:
	close_pause_menu()
	LifeSystem.abandon_life()
	Save.save_game()
	_set_state(STATE_MENU)


## Intencja WYJSCIE: zapis i zamkniecie gry.
func quit_game() -> void:
	close_pause_menu()
	if not Hourglass.is_life_over():
		LifeSystem.abandon_life()
	Save.save_game()
	get_tree().quit()


# --- Wewnetrzne ---

func _boot() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == MENU_SCENE:
		_set_state(STATE_MENU, true)
	else:
		continue_game()


func _start_life() -> void:
	LifeSystem.start_new_life()


func _on_life_settled(_summary: Dictionary) -> void:
	_set_state(STATE_BETWEEN)


func _set_state(s: StringName, force := false) -> void:
	if s == _state and not force:
		return
	_state = s
	Events.flow_state_changed.emit(s)
