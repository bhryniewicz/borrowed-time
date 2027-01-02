# Fala stworów z bossem na prawdziwej sali, z Maszynami (odbiór matowych stworów, 1.01.2027).
# Opis: art/v3/three/creatures_mat/README.md, „W sali”.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/creature_mat_probe.tscn --write-movie <avi> --fixed-fps 10
#     -- [--kinds=medium,light] [--count=<n>] [--boss=<id z data/bosses.json>] [--hp=<życie bossa>]
#        [--vhp=<mnożnik życia stworów>] [--limit=<s>] [--batch=<n> --every=<s>] (stworów naraz, co ile)
#        [--warm=<s>] (tyle walki bez renderowania; początek filmu obetnij wg „ZNAK … obraz”)
# Bez --kinds: wszystkie sześć rodzajów. Rodzaj wpisany dwa razy (medium,medium,light) losuje się dwa razy częściej.
extends "res://tests/scenes/boss_r1_probe.gd"

const KINDS := "light,medium,heavy,contrite,hardened,timebomb"


func _run() -> void:
	_o.merge({"boss": "bell_bailiff", "hp": "5000", "limit": "12", "count": "6", "kinds": KINDS,
		"vhp": "1", "warm": "0", "batch": "2", "every": "4"})
	var kinds := str(_o["kinds"]).split(",", false)
	var pool := {}
	for k in kinds:
		pool[k] = int(pool.get(k, 0)) + 10
	DB.floors = DB.floors.merged({"generator": false, "bomb_from_floor": 1, "creatures": [{"weights": pool}],
		"plans": [[{"kind": "horde", "count": int(_o["count"]), "attack": 1, "boss": "mini"}]]}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.spawn_batch": int(_o["batch"]), "phase.spawn_every_s": float(_o["every"]),
		"phase.boss.mini_hp": int(_o["hp"]), "phase.boss.random_hp": int(_o["hp"])}})
	Run.phase.bosses.floor_id = str(_o["boss"])
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	_mark("play", {})
	GameAPI.decide({"id": "start_horde"})
	var t := 0.0
	var warm := float(_o["warm"])
	if warm > 0.0:
		RenderingServer.render_loop_enabled = false
	while t < float(_o["limit"]):
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if float(_o["vhp"]) != 1.0 and not v.has_meta(&"probe"):
				v.set_meta(&"probe", true)
				TrapSystem.set_hp(v, v.hp_max * float(_o["vhp"]))
		await get_tree().process_frame
		t += get_process_delta_time()
		if warm > 0.0 and t >= warm:
			warm = 0.0
			RenderingServer.render_loop_enabled = true
			_mark("obraz", {})
	_mark("koniec", {})
	EventBus.emit(&"quit_requested", {})
