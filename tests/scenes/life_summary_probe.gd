# Sonda ekranu podsumowania życia (Grafik, 22.12.2026 – druk raportu): LifeSummaryScreen stawiany wprost z danymi
# przykładowymi (jak payload `life_settled`), bez rozgrywki. Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/life_summary_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 40 -- \
#   [--locale=pl] [--motion=reduced] [--rows=N] [--won=1] [--best=1]
#   [--done=1] [--quit=<s>]
#   [--center=1]
#   --rows – ile wierszy premii (1..5, domyślnie 5); --won=1 – po wygranej (pieczątka); --best=1 – rekord czasu
#   --done=1 – od razu gotowy ekran; --quit – wyjście po s sekundach
#   [--fail-stamp=none|torn|void] – pole pieczątki po przegranej (próbki; gra = none)
#   [--gamble=1 --offer=double|half --pick=take|stake --result=win|lose] – aneks „postaw premię” (propozycja; w grze
#   wyłączony). Bez `--pick` oferta czeka na klik. Stawki i szanse w OFFERS są przykładowe, to nie balans.
#   --center=1 – wariant do porównania: druk na środku ekranu (tylko w sondzie)
extends Node

const SCREEN := preload("res://scenes/screens/life_summary/life_summary.tscn")
const ROWS := [
	{"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": 14, "k": 1.0}, "scars": 14},
	{"id": "first_survivor", "label_key": "SCARS_BONUS_FIRST_SURVIVOR", "args": {}, "scars": 2},
	{"id": "no_wrong_currency", "label_key": "SCARS_BONUS_NO_WRONG_CURRENCY", "args": {}, "scars": 2},
	{"id": "three_machines", "label_key": "SCARS_BONUS_THREE_MACHINES", "args": {}, "scars": 3},
	{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 1},
]
## Przykładowe zestawy: szansa [%], mnożnik premii
const OFFERS := {"double": {"chance": 50, "mult": 2.0}, "half": {"chance": 65, "mult": 1.5}}
const PICK_AFTER_S := 2.6  # tyle widać ofertę, zanim sonda wybierze


func _ready() -> void:
	var gamble := false
	var offer := "double"
	var pick := ""
	var result := "win"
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
		elif a == "--done=1":
			done = true
		elif a.begins_with("--fail-stamp="):
			assert(LifeSummaryScreen.FAIL_STAMPS.has(StringName(v)), "--fail-stamp: none | torn | void")
			LifeSummaryScreen.fail_stamp = StringName(v)
		elif a == "--gamble=1":
			gamble = true
		elif a.begins_with("--offer="):
			assert(OFFERS.has(v), "--offer: double | half")
			offer = v
		elif a.begins_with("--pick="):
			pick = v
		elif a.begins_with("--result="):
			result = v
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
	LifeSummaryScreen.gamble = {}
	if gamble:
		LifeSummaryScreen.gamble = {"stake": total, "win": roundi(total * float(OFFERS[offer]["mult"])),
			"chance": int(OFFERS[offer]["chance"]), "stamp": offer, "won": result == "win"}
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
	if gamble and pick != "":
		_auto_pick(s, pick == "stake")
	if quit_s > 0.0:
		await get_tree().create_timer(quit_s).timeout
		get_tree().quit()


## Wybór za gracza (filmy): po PICK_AFTER_S od pojawienia się pól – najpierw wskazanie, potem klik.
func _auto_pick(s: LifeSummaryScreen, stake: bool) -> void:
	var field: SummaryGambleField = s._annex._stake if stake else s._annex._take
	while not field.active:
		await get_tree().process_frame
	await get_tree().create_timer(PICK_AFTER_S).timeout
	field.mouse_entered.emit()
	await get_tree().create_timer(0.5).timeout
	field.mouse_exited.emit()
	field.pressed.emit()
