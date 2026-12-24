# Film sygnału zakładki MASZYNY (Grafik, 24.12.2026): od razu tryb bonusu (stan ustawiony wprost), spin ze schematem,
# lot żetonu → podskok ikony, klik w zakładkę, powrót – ikona zgaszona. Sklep oznaczony jako obejrzany.
# Użycie: godot --rendering-driver opengl3 --path . res://tests/scenes/tab_signals_film.tscn --write-movie <out>.avi \
#   --fixed-fps 60 -- --resume --machines --only=schematic --lang=pl
extends "res://tests/scenes/schem_new_probe.gd"

var _closed := false


func _skip_to_bonus() -> void:
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	_bonus.reset_from_snapshot()
	for item in Run.counter.shelf:
		PanelTabs._seen_shop[item] = true


func _process(delta: float) -> void:
	if _phase != 5 or _step < 2:
		super._process(delta)
		return
	_st += delta
	if not _closed and _st >= 1.8:
		_closed = true
		(find_children("*", "PanelTabs", true, false)[0] as PanelTabs).close()
		_move(REST)
		_mark("closed_fresh_%s" % str(_tab().fresh))
	elif _st >= 4.2:
		get_tree().quit()
