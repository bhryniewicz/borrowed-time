# Sonda ekranu podsumowania życia (Grafik, 21.12.2026 – papirus): LifeSummaryScreen stawiany wprost z danymi
# przykładowymi (jak payload `life_settled`), bez rozgrywki. Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/life_summary_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 40 -- \
#   [--locale=pl] [--motion=reduced] [--rows=N] [--reason=sand_out|game_won|body_gone|abandoned] [--intro=1] \
#   [--done=1] [--quit=<s>]
#   --rows – ile wierszy źródeł (1..6, domyślnie 6); --intro=1 – z animacją śmierci i płonącym Stołem
#   --done=1 – od razu gotowy ekran; --quit – wyjście po s sekundach
extends Node

const SCREEN := preload("res://scenes/screens/life_summary/life_summary.tscn")
const ROWS := [
	{"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": 14, "k": 1.0}, "scars": 14},
	{"id": "years", "label_key": "SCARS_YEARS_FMT", "args": {"y": 37, "k": 0.5}, "scars": 18},
	{"id": "first_survivor", "label_key": "SCARS_BONUS_FIRST_SURVIVOR", "args": {}, "scars": 2},
	{"id": "no_wrong_currency", "label_key": "SCARS_BONUS_NO_WRONG_CURRENCY", "args": {}, "scars": 2},
	{"id": "three_machines", "label_key": "SCARS_BONUS_THREE_MACHINES", "args": {}, "scars": 3},
	{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 1},
]


func _ready() -> void:
	var n := ROWS.size()
	var reason := "sand_out"
	var intro := false
	var done := false
	var quit_s := 0.0
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--rows="):
			n = clampi(int(v), 1, ROWS.size())
		elif a.begins_with("--reason="):
			reason = v
		elif a == "--intro=1":
			intro = true
		elif a == "--done=1":
			done = true
		elif a.begins_with("--quit="):
			quit_s = float(v)
	Settings.persist = false
	Save.enabled = false
	Meta.lives_played = 12
	var rows := ROWS.slice(0, n)
	var total := 0
	for r: Dictionary in rows:
		total += int(r["scars"])
	var before := 34
	Meta.scars = before + total
	var s := SCREEN.instantiate() as LifeSummaryScreen
	s.play_intro = intro
	s.setup({"life": 12, "reason": reason, "new_best": true, "time_s": 872.0, "demon_key": "DEMON_DEATH_4",
		"scar_rows": rows, "scars_total": total, "scars_before": before, "scars_after": before + total,
		"kills": 128, "spared": 46, "survivors": 7, "machines_built": 5})
	add_child(s)
	if done:
		s.call(&"_finish_all")
	if quit_s > 0.0:
		await get_tree().create_timer(quit_s).timeout
		get_tree().quit()
