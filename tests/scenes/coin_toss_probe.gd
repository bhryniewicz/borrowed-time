# Sonda rzutu monetą w Dziale Umów (26.12.2026): sam ekran na prawdziwej logice, bez Piwnicy pod spodem.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/coin_toss_probe.tscn --write-movie <out>.png --fixed-fps 10 --quit-after 45 -- \
#   [--result=win|lose] [--locale=pl] [--motion=reduced] [--click=1] [--pay=1] [--hover=gamble|seal]
#   --pay=1 – razem z --click=1: zamiast rzutu klik w pole PŁACĘ
#   --hover=gamble|seal|none – samo najechanie na pole (none – spoczynek), bez rzutu
#   --click=1 – film: najazd na WSZYSTKO ALBO NIC i prawdziwy klik myszą (bez tego rzut rusza z kodu)
# Premia na raporcie: life_summary_probe --done=1 --won=1 --gamble=1 --pick=stake --result=win|lose.
extends Node

const Calm := preload("res://tests/fixtures/calm.gd")
const SCENE := preload("res://scenes/screens/credit_hour/credit_hour.tscn")


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	var win := 1.0
	var click := false
	var hover := ""
	var pay := false
	for a in OS.get_cmdline_user_args():
		match a:
			"--result=lose":
				win = 0.0
			"--locale=pl":
				TranslationServer.set_locale("pl")
			"--hover=gamble", "--hover=seal", "--hover=none":
				hover = a.get_slice("=", 1)
			"--pay=1":
				pay = true
			"--click=1":
				click = true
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
	if hover != "":
		if hover != "none":
			_mouse(InputEventMouseMotion.new(), (s.form.get("_" + hover) as Control).get_global_rect().get_center())
		return
	if not click:
		s.form.gamble_here()
		return
	var at := ((s.form._seal if pay else s.form._gamble) as Control).get_global_rect().get_center()
	_mouse(InputEventMouseMotion.new(), at)
	await get_tree().create_timer(0.6).timeout
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		_mouse(e, at)


func _mouse(e: InputEventMouse, at: Vector2) -> void:
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)
