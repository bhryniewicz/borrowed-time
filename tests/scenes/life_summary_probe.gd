# Sonda ekranu podsumowania życia (Grafik, 22.12.2026 – druk raportu): LifeSummaryScreen stawiany wprost z danymi
# przykładowymi (jak payload `life_settled`), bez rozgrywki. Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/life_summary_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 40 -- \
#   [--locale=pl] [--motion=reduced] [--rows=N] [--won=1] [--abandoned=1]
#   [--done=1] [--quit=<s>] [--unlock=1|after] – sekcja ODBLOKOWANO: postać i piętra (`after` – dopiero po
#   decyzji o premii, razem z --gamble=1)
#   [--news=1] – razem z --unlock: pierwsze odblokowanie w całej grze (telefon z Kadr)
#   [--reason=machines_destroyed] – nazwany powód przegranej w stopce
#   [--unfinished=1] – śmierć na piętrach 6–8 po bossie 5. (razem z --won=1)
#   [--center=1]
#   --rows – ile wierszy premii (1..6, domyślnie 4; 5. i 6. są tylko w sondzie); --won=1 –
#   po wygranej (pieczątka); --abandoned=1 – porzucone (bez wierszy i Udziałów)
#   --done=1 – od razu gotowy ekran; --quit – wyjście po s sekundach
#   [--fail-stamp=none|torn|void] – pole pieczątki po przegranej (gra = torn, reszta to próbki)
#   [--gamble=1 --pick=take|stake --result=win|lose] – „wszystko albo nic” za premię
#   (oferta z danych gry, wynik z `--result`): przyciski na raporcie i rzut monetą.
#   Bez `--pick` oferta czeka na klik. --hover=take|stake – najechanie na pole
#   --center=1 – wariant do porównania: druk na środku ekranu (tylko w sondzie)
extends Node

const SCREEN := preload("res://scenes/screens/life_summary/life_summary.tscn")
const ROWS := [
	{"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": 14, "k": 1.0}, "scars": 14},
	{"id": "no_wrong_currency", "label_key": "SCARS_BONUS_NO_WRONG_CURRENCY", "args": {}, "scars": 2},
	{"id": "three_machines", "label_key": "SCARS_BONUS_THREE_MACHINES", "args": {}, "scars": 3},
	{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 1},
]
const EXTRA_ROWS := [
	{"id": "main_boss", "label_key": "SCARS_BONUS_MAIN_BOSS_FMT", "args": {"n": 5}, "scars": 10},
	{"id": "terms", "label_key": "SCARS_DIFFICULTY_FMT", "args": {"k": 1.5}, "scars": 15},
]
const PICK_AFTER_S := 1.6  # tyle widać ofertę, zanim sonda wybierze


func _ready() -> void:
	var gamble := false
	var unlock := []
	var unlock_after := false
	var reason := ""
	var pick := ""
	var hover := ""
	var result := "win"
	var n := ROWS.size()
	var abandoned := false
	var done := false
	var news := false
	var outcome := ""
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
			n = clampi(int(v), 1, ROWS.size() + EXTRA_ROWS.size())
		elif a == "--won=1":
			won = true
		elif a.begins_with("--unlock="):
			unlock_after = v == "after"
			unlock = [{"kind": "person", "id": "butcher", "name_key": "CHAR_BUTCHER_NAME", "args": {}},
				{"kind": "floors", "id": "floors", "name_key": "UI_SUMMARY_FLOORS_FMT",
				"args": {"from": PhaseSystem.Depth.base() + 1, "to": PhaseSystem.Depth.deep()}}]
		elif a.begins_with("--reason="):
			reason = v
		elif a == "--news=1":
			news = true
		elif a == "--unfinished=1":
			outcome = LevelSystem.OUTCOME_UNFINISHED
		elif a == "--abandoned=1":
			abandoned = true
			outcome = LevelSystem.OUTCOME_ABANDONED
			n = 0
		elif a == "--done=1":
			done = true
		elif a.begins_with("--fail-stamp="):
			assert(LifeSummaryScreen.FAIL_STAMPS.has(StringName(v)), "--fail-stamp: none | torn | void")
			LifeSummaryScreen.fail_stamp = StringName(v)
		elif a == "--gamble=1":
			gamble = true
		elif a.begins_with("--pick="):
			pick = v
		elif a.begins_with("--hover="):
			hover = v
		elif a.begins_with("--result="):
			result = v
		elif a == "--center=1":
			center = true
		elif a.begins_with("--quit="):
			quit_s = float(v)
	Settings.persist = false
	Save.enabled = false
	var rows := (ROWS + EXTRA_ROWS).slice(0, n)
	if won and rows.size() > 1:  # prawdziwy raport po bossie 5. ma premię za zlecenie
		rows[1] = {"id": "finished", "label_key": "SCARS_BONUS_FINISHED", "args": {}, "scars": 15}
		if outcome == LevelSystem.OUTCOME_UNFINISHED:
			rows[1].merge({"label_key": "SCARS_BONUS_MAIN_BOSS_FMT", "args": {"n": PhaseSystem.Depth.base()}}, true)
	var total := 0
	for r: Dictionary in rows:
		total += int(r["scars"])
	var s := SCREEN.instantiate() as LifeSummaryScreen
	var offer := {}
	if gamble:
		offer = {"state": "open", "stake": total, "win": ShareGambleSystem.win_amount(total),
			"chance": float(DB.balance.get_value("share_gamble.win_chance", 0.0))}
		LifeSummaryScreen.mock_gamble = func(stake: bool) -> Dictionary:
			s.summary["unlocked_items"] = unlock
			return {"accepted": stake, "won": result == "win"}
	if reason == "":
		reason = "level_closed" if won else ("abandoned" if abandoned else "sand_out")
	s.setup({"reason": reason, "outcome": outcome, "won": won, "circle": 1,
		"level": 1, "time_s": 872.0, "scar_rows": rows, "scars_total": total, "cleared_total": 128,
		"machines_total": 5, "gamble": offer, "unlocked_items": [] if unlock_after else unlock, "floors_news": news})
	add_child(AudioHub.new())  # w grze stoi w main.tscn
	add_child(s)
	if center:
		var holder := s.find_child("SheetHolder", true, false) as Control
		holder.position = ((Vector2(1920, 1080) - SummarySheet.SIZE) * 0.5).round()
	if done:
		s.call(&"_finish_all")
	if gamble and hover != "":
		await get_tree().create_timer(0.8).timeout
		(s._gamble.get(StringName("_" + hover)) as Control).mouse_entered.emit()
	if gamble and pick != "":
		_auto_pick(s, pick == "stake")
	if quit_s > 0.0:
		await get_tree().create_timer(quit_s).timeout
		get_tree().quit()


## Wybór za gracza (filmy): po PICK_AFTER_S od pojawienia się pól – najpierw wskazanie, potem klik.
func _auto_pick(s: LifeSummaryScreen, stake: bool) -> void:
	while s._gamble._state != &"open":
		await get_tree().process_frame
	var field: Control = s._gamble.get(&"_stake" if stake else &"_take")
	await get_tree().create_timer(PICK_AFTER_S).timeout
	field.mouse_entered.emit()
	await get_tree().create_timer(0.5).timeout
	field.mouse_exited.emit()
	field.emit_signal(&"pressed")
