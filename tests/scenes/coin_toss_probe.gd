# Sonda rzutu monetą w Dziale Umów (26.12.2026): sam ekran na prawdziwej logice, bez Piwnicy pod spodem.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/coin_toss_probe.tscn --write-movie <out>.png --fixed-fps 10 --quit-after 45 -- \
#   [--result=win|lose] [--locale=pl] [--motion=reduced]
# Premia na raporcie: life_summary_probe --done=1 --won=1 --gamble=1 --pick=stake --result=win|lose.
extends Node

const Calm := preload("res://tests/fixtures/calm.gd")
const SCENE := preload("res://scenes/screens/credit_hour/credit_hour.tscn")


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	var win := 1.0
	for a in OS.get_cmdline_user_args():
		match a:
			"--result=lose":
				win = 0.0
			"--locale=pl":
				TranslationServer.set_locale("pl")
			"--motion=reduced":
				Settings.reduce_motion = true
	add_child(AudioHub.new())
	Calm.apply()
	GameAPI.start_life({"seed": 5})
	Run.earn(&"blood", 1000, &"probe")
	Run.credit._offer()
	GameAPI.decide({"id": "credit_open"})
	var s: CreditHourScreen = SCENE.instantiate()
	add_child(s)
	s.skip()
	s.form.pick_at(0)
	DB.balance.override("credit.waiver.win_chance", win)  # po zbudowaniu druku – na nim stoi szansa z danych
	await get_tree().create_timer(1.0).timeout
	s.form.gamble_here()
