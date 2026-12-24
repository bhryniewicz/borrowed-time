# Zrzuty kontrolne (main.tscn): raport zlecenia i Kurs udziałów na prawdziwych danych. Stan przez GameAPI, konto w Meta
# tylko w tej scenie, bez zapisu (Save.enabled = false).
# Użycie: godot --path . res://tests/scenes/m3_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 12 -- --state=summary|shares|menu|drawn [--shares=n] [--locale=pl]
#   shares – kurs po raporcie z dorysowaniem linii; drawn – od razu narysowany; menu – kurs otwarty z menu głównego
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "summary"
var _shares := 128


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--shares="):
			_shares = int(a.get_slice("=", 1))
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _state == "drawn"
	Meta.reset()
	ShareTrackSystem.earn(_shares, "probe")
	Meta.lives_played = 11
	CharacterSystem.check_unlocks()
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	if _state == "menu":
		GameAPI.enter_main_menu()
	else:
		GameAPI.start_life({"seed": 3})
		GameAPI.advance(DB.balance.s_to_ticks(60.0))
		Run.life_time_ticks = DB.balance.s_to_ticks(700.0)
		GameAPI.end_life(&"sand_out")
		while StartFlow.unlock_pending():
			GameAPI.decide({"id": "continue_unlock"})
	if _state != "summary":
		GameAPI.decide({"id": "open_share_track"})
