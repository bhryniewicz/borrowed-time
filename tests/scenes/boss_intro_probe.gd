# Sonda scenki przed bossem (scripts/ui/boss_splash.gd) w prawdziwej grze.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . --fixed-fps 60 res://tests/scenes/boss_intro_probe.tscn -- --boss=overtime
#     --lang=pl --shots=<kat>
# --boss=<id z data/bosses.json>. Reszta opcji jak w boss_card_probe (--click, --at, --out, --mouse, --fight, --rm).
# Film: --write-movie <avi> --fixed-fps 30 i zamiast --shots opcja --film=<s>: klik po --click s, koniec po <s> od
#   wejścia scenki; z --fight walka rusza po --ready s od kliknięcia (domyślnie 1,5).
extends "res://tests/scenes/boss_card_probe.gd"


func _setup() -> void:
	var id := str(_arg["boss"])
	var pool := str(PhaseSystem.BossPool.info(id)["pool"])
	if pool == "":
		push_error("nie ma bossa '%s' w data/bosses.json" % id)
		get_tree().quit(1)
		return
	_arg["id"] = id
	_arg["boss"] = "main" if PhaseSystem.BossPool.is_main(id) else "mini"
	await super._setup()
	if _arg.has("film"):
		await _film_run(float(_arg["film"]))


func _film_run(end_s: float) -> void:
	var click := float(_arg["click"])
	await _wait(click)
	GameAPI.decide({"id": PhaseSystem.BossCard.ACTION_DONE})
	if "--fight" in _flags:
		var ready_s := float(_arg.get("ready", "1.5"))
		await _wait(ready_s)
		_hud.start()
		click += ready_s
	await _wait(end_s - click)
	get_tree().quit()
