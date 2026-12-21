# Sonda „demon milczy” (Grafik, 21.12.2026): film zwykłej gry bez samouczka – sonda automatu reel_film_probe
# (te same argumenty: --seed, --plan, --lang…) z wyłączonym samouczkiem (Settings.tutorial_skip). Dymek demona
# ma się nie pojawić ani razu (komentarze / kwestie przy zdarzeniach logika dalej kolejkuje – UI ich nie pokazuje).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/demon_silence_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --seed=1 --plan=1,2,3
extends Node

const FILM := preload("res://tests/scenes/reel_film_probe.tscn")


func _ready() -> void:
	Settings.persist = false
	Settings.tutorial_skip = true
	EventBus.demon_speech.connect(func(p: Dictionary) -> void:
		print("demon_silence_probe: demon_speech (ukryty w UI: %s) %s" % [
			not J4DemonBar.shown_speech(p), p.get("key", "")]))
	add_child(FILM.instantiate())
