# Zrzuty kontrolne samouczka modalnego (Grafik, D240): prawdziwa gra (main.tscn), krok samouczka podany wprost
# oknu (TutorialModal.show_step – ten sam słownik co `EventBus.tutorial_step`). Stany: `tl` (cel w lewym górnym –
# Zsyp), `br` (cel w prawym dolnym – karta PERK TREE), `none` (bez celu – okno na środku), `years` (plakietka Lat
# `n/Próg`), `last` (ostatni krok – ROZUMIEM), `counter` (cel na Ladzie), `scar` (korzeń Drzewa Blizn).
# `--dump-hints` (z01_capture) wypisuje widoczne cele `hint_*`. `intro<n>` (Mechanik, D240 fala 2) – prawdziwy krok n
# wpisu INTRO z data/tutorial.json (tekst i args z danych).
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=tut --state=tl
#   --out=<plik>.png [--wait=2.0] [--dump-hints]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const STEPS := {
	"tl": {"hint_target": "chute", "index": 0, "count": 5,
		"text": "To jest Zsyp. Co kilka sekund spadają nim Potępieni – stają przy pierścieniach i czekają na ciebie."},
	"br": {"hint_target": "cat_perk_tree", "index": 2, "count": 5,
		"text": "Drzewko Maszyny. Tu wydajesz Złom na zębatki – każda zmienia, jak pracują twoje Maszyny."},
	"none": {"hint_target": "", "index": 1, "count": 5,
		"text": "Witaj w mojej piwnicy. Masz piasek, masz Maszyny i masz mnie. Słuchaj uważnie – powtarzać nie będę."},
	"years": {"hint_target": "years", "index": 3, "count": 5,
		"text": "Lata. Zbierasz je z każdym życiem. Gdy dojdziesz do Progu, założę ci Kajdany."},
	"last": {"hint_target": "hourglass", "index": 4, "count": 5,
		"text": "Klepsydra. Gdy piasek się skończy – kończysz się ty. Rozumiesz?"},
	"counter": {"hint_target": "counter_offer", "index": 1, "count": 3,
		"text": "Lada. Wybierasz towar, patrzysz na cenę – zawsze liczbą – i kupujesz. Albo nie."},
	"scar": {"hint_target": "perk_root", "index": 0, "count": 2,
		"text": "Drzewo Blizn. Każda Blizna z tego życia to dłuto. Zacznij od korzenia."},
}

var _state := "tl"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = true  # tekst od razu (zrzut), ramka w klatce 0
	Settings.blood_mode = &"full"
	Settings.tutorial_skip = true  # bez prawdziwych kroków logiki – sonda pokazuje swój krok
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	if _state == "counter":
		Run.earn(&"blood", 260, &"probe")
		GameAPI.decide({"id": &"open_counter", "params": {}})
	elif _state == "scar":  # koniec życia → Drzewo Blizn (ekran między życiami)
		GameAPI.advance(DB.balance.s_to_ticks(400.0))
		Meta.scars = 40
		for i in 6:
			await get_tree().process_frame
		GameAPI.decide({"id": &"open_scar_tree", "params": {}})
	if _state == "years":  # najszerszy przypadek plakietki `lata/Próg`
		Run.years = 100.0
	for i in 8:
		await get_tree().process_frame
	var s: Dictionary = STEPS.get(_state, STEPS["tl"])
	var key := "PROBE_TUT_%s" % _state.to_upper()
	var msgs := Translation.new()
	msgs.locale = TranslationServer.get_locale()
	msgs.add_message(key, String(s["text"]))
	TranslationServer.add_translation(msgs)
	var step := {"flag": "PROBE", "index": s["index"], "count": s["count"], "key": key, "args": {},
		"hint_target": s["hint_target"], "target": ""}
	if _state.begins_with("intro"):  # Mechanik (D240 fala 2): prawdziwy krok INTRO – `--state=intro<n>` (n od 1)
		var e := TutorialSystem.entry_of(&"INTRO")
		var st: Array = TutorialSystem.steps_of(e)
		var i := clampi(int(_state.substr(5)) - 1, 0, st.size() - 1)
		step = {"flag": "INTRO", "index": i, "count": st.size(), "key": str(st[i]["key"]),
			"args": TutorialSystem.text_args(e), "hint_target": str(st[i]["hint_target"]), "target": ""}
	var modal := get_tree().root.find_child("TutorialModal", true, false) as TutorialModal
	if EventBus.has_signal(&"tutorial_step"):  # kontrakt logiki (Mechanik) – ta sama droga co w grze
		EventBus.emit_signal(&"tutorial_step", step)
	elif modal != null:
		modal.show_step(step)
