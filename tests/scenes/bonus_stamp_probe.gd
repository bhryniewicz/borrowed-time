# Sonda wejścia w bonus (BonusStampEntry): reel_bonus_probe (prawdziwa gra, sztuczny kursor, `--seed --trigger --wait
# --lang --rm --resume --only`) + na wyjściu pamięć karty przed wejściem, w jego trakcie i po zwolnieniu taśm oraz
# najdłuższa klatka wejścia (`MEM`, `SLOW`).
extends "res://tests/scenes/reel_bonus_probe.gd"

const MB := 1048576.0

var _seen := -1
var _worst := 0
var _last_us := 0


func _process(delta: float) -> void:
	super(delta)
	if _bonus == null:
		return
	var b := _bonus.banner
	var stage := 0 if not b.visible else (2 if b.time() > BonusStampEntry.BLAST_S + 0.1 else (1 if b.active() else 0))
	if stage != _seen and stage >= _seen:
		_seen = stage
		print("MEM %s %.1f MB" % [["przed", "uderzenie", "po"][stage],
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB])
	var now := Time.get_ticks_usec()
	if b.visible and absf(b.time()) < 0.5 and now - _last_us > _worst:
		_worst = now - _last_us
		print("SLOW %.3f s osi: %.1f ms" % [b.time(), _worst / 1000.0])
	_last_us = now
