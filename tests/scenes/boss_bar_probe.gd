# Sonda paska życia bossa (scripts/ui/phase_boss_bar.gd) w prawdziwej walce.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 30 res://tests/scenes/boss_bar_probe.tscn -- --boss=mini|main --boss-hp=<n> --shots=<kat>
# Zrzuty: pełny, połowa (z jasną smugą), prawie pusty. Bez --shots: pokaz ciosów do śmierci bossa (do --write-movie).
extends "res://tests/scenes/phase_hud_probe.gd"

const AT := {"pelny": 1.0, "polowa": 0.5, "prawie_pusty": 0.04}
const FILM: Array[float] = [0.02, 0.02, 0.02, 0.09, 0.015, 0.015, 0.015, 0.015, 0.015, 0.22, 0.03, 0.03, 0.03,
	0.18, 0.02, 0.02, 0.02, 0.12, 0.02, 0.02]
const SMUDGE := 0.06  # część życia zdjęta tuż przed zrzutem


func _boss() -> void:
	await super._boss()
	var max_hp := Run.phase.boss_hp_max
	while max_hp <= 0 or _hud.intro.busy():
		await get_tree().process_frame
		max_hp = Run.phase.boss_hp_max
	await _wait(0.8)
	if not _arg.has("shots"):
		for part in FILM:
			_hurt(max_hp * part)
			await _wait(1.1 if part > 0.05 else 0.35)
		await _wait(0.6)
		_hurt(max_hp)
		await _wait(2.0)
		get_tree().quit()
		return
	for file: String in AT:
		var to := float(AT[file]) * max_hp
		if AT[file] < 1.0:
			_hurt(Run.phase.boss_hp - to - SMUDGE * max_hp)
			await _wait(2.0)
			_hurt(Run.phase.boss_hp - to)
			await _wait(0.3)
		else:  # Maszyny już biły – z powrotem pełne życie
			Run.chute.victim_at_ring(Run.phase.boss_id).hp = max_hp
			Run.phase.boss_hp = max_hp
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_arg["shots"], _arg["boss"], file])
	get_tree().quit()


## Cios od pierwszej Maszyny – zaklęcie bossa nie dobija.
func _hurt(damage: float) -> void:
	var v := Run.chute.victim_at_ring(Run.phase.boss_id)
	if v != null and damage > 0.0:
		Run.traps.hurt(v, damage, Run.machines.instances[0], &"probe")
