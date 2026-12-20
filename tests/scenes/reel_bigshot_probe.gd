# Sonda filmiku „WIELKI STRZAŁ” (Grafik, 16.12.2026): ta sama prawdziwa gra co reel_spin_probe (main.tscn, kursor
# klika gałkę wajchy, pociągnięcia przed planem przewijane prawdziwym GameAPI.decide pull_lever) + wybór języka
# `--lang=pl|en` (napis PL/EN wg bieżącego języka). Wyniki bębnów PRAWDZIWE
# (strumień Rng `reels` z seeda życia).
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_bigshot_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --seed=1812 --plan=61 --lang=pl
extends "res://tests/scenes/reel_spin_probe.gd"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	super._ready()
