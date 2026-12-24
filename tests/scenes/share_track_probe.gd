# Sonda ekranu „kurs udziałów” (propozycja, 23.12.2026) – jedyne wejście: ekran nie jest podpięty do gry.
# Dane przykładowe: tests/fixtures/share_track_sample.gd (progi nie są balansem gry).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/share_track_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 -- \
#   [--shares=N] [--seen=M] [--pick=K] [--scroll=auto] [--locale=pl] [--motion=reduced] [--variant=b] [--layout=old]
#   --seen   – ostatnio widziany kurs (bez niego = shares, czyli bez animacji wejścia)
#   --variant – a: sam druk na cały ekran, b: druk z ilustracją i kwitem
#   --layout=old – poprzedni koncept (wersja 1, pliki share_track_*_v1.gd)
#   --pick   – wskazany kamień 1…28 (karta)
#   --scroll=0…1 – kadr w tym miejscu toru
#   --scroll=auto – po wejściu przewija oś na początek i do końca, potem zamyka sondę
extends Node

const SCREEN := preload("res://scenes/screens/share_track/share_track.tscn")
const OLD := preload("res://scenes/screens/share_track/share_track_v1.tscn")
const SAMPLE := preload("res://tests/fixtures/share_track_sample.gd")
const HOLD_S := 1.0
const PAN_S := 7.0

var _screen: Control  # ShareTrackScreen albo ShareTrackScreenV1


func _ready() -> void:
	Settings.persist = false
	Save.enabled = false
	var cfg := {"shares": 225, "track": SAMPLE.make()}
	var pick := 0
	var scroll := ""
	var scene := SCREEN
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--shares":
				cfg["shares"] = int(v)
			"--seen":
				cfg["seen"] = int(v)
			"--pick":
				pick = int(v)
			"--layout":
				if v == "old":
					scene = OLD
					cfg["track"] = SAMPLE.make_flat()
			"--variant":
				cfg["variant"] = v
			"--scroll":
				scroll = v
			"--locale":
				TranslationServer.set_locale(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
	_screen = scene.instantiate() as Control
	_screen.setup(cfg)
	_screen.back_pressed.connect(func() -> void: get_tree().quit())
	add_child(_screen)
	if pick > 0:
		_screen.pick(pick - 1)
	if scroll == "auto":
		_tour()
	elif scroll != "":
		_screen.scroll_unit(float(scroll))


func _tour() -> void:
	while _screen.playing():
		await get_tree().process_frame
	await get_tree().create_timer(HOLD_S).timeout
	_screen.scroll_unit(0.0)
	await get_tree().create_timer(HOLD_S * 1.5).timeout
	var tw := create_tween()
	tw.tween_method(_screen.scroll_unit, 0.0, 1.0, PAN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await get_tree().create_timer(HOLD_S).timeout
	get_tree().quit()
