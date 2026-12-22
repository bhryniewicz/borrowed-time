# Sonda ekranu podsumowania życia (Grafik, 22.12.2026 – druk raportu): LifeSummaryScreen stawiany wprost z danymi
# przykładowymi (jak payload `life_settled`), bez rozgrywki. Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/life_summary_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 40 -- \
#   [--locale=pl] [--motion=reduced] [--rows=N] [--won=1] [--best=1] [--next-style=1|2|3] [--done=1] [--quit=<s>]
#   [--center=1]
#   --rows – ile wierszy premii (1..5, domyślnie 5); --won=1 – po wygranej (pieczątka); --best=1 – rekord czasu
#   --next-style – wariant przycisku „dalej”; --done=1 – od razu gotowy ekran; --quit – wyjście po s sekundach
#   --center=1 – wariant do porównania: druk na środku ekranu (tylko w sondzie)
#   --buttons=1 – zamiast ekranu plansza 3 wariantów przycisku × 3 stany
extends Node

const SCREEN := preload("res://scenes/screens/life_summary/life_summary.tscn")
const ROWS := [
	{"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": 14, "k": 1.0}, "scars": 14},
	{"id": "first_survivor", "label_key": "SCARS_BONUS_FIRST_SURVIVOR", "args": {}, "scars": 2},
	{"id": "no_wrong_currency", "label_key": "SCARS_BONUS_NO_WRONG_CURRENCY", "args": {}, "scars": 2},
	{"id": "three_machines", "label_key": "SCARS_BONUS_THREE_MACHINES", "args": {}, "scars": 3},
	{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 1},
]


func _ready() -> void:
	var n := ROWS.size()
	var best := false
	var done := false
	var won := false
	var center := false
	var quit_s := 0.0
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--rows="):
			n = clampi(int(v), 1, ROWS.size())
		elif a == "--won=1":
			won = true
		elif a == "--best=1":
			best = true
		elif a.begins_with("--next-style="):
			NextButton.style = int(v)
		elif a == "--buttons=1":
			_buttons_sheet.call_deferred()
			return
		elif a == "--done=1":
			done = true
		elif a == "--center=1":
			center = true
		elif a.begins_with("--quit="):
			quit_s = float(v)
	Settings.persist = false
	Save.enabled = false
	var rows := ROWS.slice(0, n)
	var total := 0
	for r: Dictionary in rows:
		total += int(r["scars"])
	var s := SCREEN.instantiate() as LifeSummaryScreen
	s.setup({"reason": "level_closed" if won else "sand_out", "won": won, "new_best_time": best, "circle": 1,
		"level": 1, "time_s": 872.0, "scar_rows": rows, "scars_total": total, "kills": 128, "spared": 46,
		"survivors": 7, "machines_built": 5})
	add_child(s)
	if center:
		var holder := s.find_child("SheetHolder", true, false) as Control
		holder.position = ((Vector2(1920, 1080) - SummarySheet.SIZE) * 0.5).round()
	if done:
		s.call(&"_finish_all")
	if quit_s > 0.0:
		await get_tree().create_timer(quit_s).timeout
		get_tree().quit()


## Plansza próbek: wiersz = wariant, kolumna = stan.
func _buttons_sheet() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var states := {&"": "SPOCZYNEK", &"hover": "NAJECHANIE", &"pressed": "WCIŚNIĘCIE"}
	for i in states.size():
		var l := UiBits.label(states.values()[i], &"LabelLabel", Pal.FLESH)
		l.position = Vector2(20 + i * 440, 16)
		bg.add_child(l)
		for v in 3:
			var b := NextButton.create(v + 1)
			b.preview_state = states.keys()[i]
			b.position = Vector2(20 + i * 440, 50 + v * 140)
			bg.add_child(b)
