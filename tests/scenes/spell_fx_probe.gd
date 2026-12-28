# UWAGA: na tej maszynie programowy OpenGL pada bez GALLIUM_OVERRIDE_CPU_CAPS=avx.
# Sonda efektów zaklęć automatu bitewnego (scripts/ui/j4/spell_fx/): tryb bitewny, stwory pod pierścieniami, jedno
# pociągnięcie, które na pewno rzuca wskazane zaklęcie, zrzuty i wyjście.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . --fixed-fps 30 res://tests/scenes/spell_fx_probe.tscn -- --spell=bolt --shots=<kat>
# Opcje: --spell=<id>; --count=<n> – siła ×n; --overload – przeładowanie; --rm – „Ogranicz ruch”;
#   --machines=<n>; --lang=pl|en; --shots=<katalog> – PNG co --every klatek (2) od rzucenia (--from=cast)
#   albo od pociągnięcia (--from=pull); --len=<s> – ile trwa nagranie (2.5);
#   --abilities[=<id>,…] – umiejętności wszystkich pułapek (albo wskazanych) odpalają razem z pociągnięciem;
#   --traps=<id>,… – jakie pułapki stoją;
#   --demo – zamiast skryptu zaklęcia wzór z spell_fx_demo/. Działa też z --write-movie <plik>.avi (bez --shots).
extends "res://tests/scenes/phase_hud_probe.gd"

const DEMO := "res://tests/scenes/spell_fx_demo/"
const VICTIMS := "contrite,light,heavy,light,contrite,light"
const WEAK_HP := 20.0
const STRONG_HP := 5000.0
const WEAR := 0.4  # część życia zużytych Maszyn (Naprawa ma co naprawiać)

var _hub: Control
var _symbols: Array  # z danych – wspólna sonda podstawia skróconą listę
var _f := 0
var _n := 0
var _shooting := false
var _keep_alive := false  # pułapki nie zabijają stworów przed pociągnięciem


func _ready() -> void:
	if "--abilities" in OS.get_cmdline_user_args():
		_arg["abilities"] = ""
	_arg.merge({"spell": "bolt", "count": "1", "shots": "", "every": "2", "len": "2.5", "from": "cast"}, true)
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_flags.append("--horda")
	_film_off(true)
	super._ready()


func _horda() -> void:
	_cursor.queue_free()
	_cursor = null
	var id := str(_arg["spell"])
	var spells: Dictionary = DB.balance.get_value("battle_reels.spells", {})
	if not spells.has(id):
		push_error("spell_fx_probe: nie ma zaklęcia %s (%s)" % [id, ", ".join(spells.keys())])
		get_tree().quit(1)
		return
	_hub = get_tree().root.find_child("SpellFxHub", true, false) as Control
	if "--demo" in _flags:
		_demo_scripts(id)
	DB.balance.override("battle_reels.symbols", _with_all(spells, id))
	DB.balance.override("battle_reels.spells.%s.charge_need" % id, maxi(1, 9 / maxi(1, int(_arg["count"]))))
	DB.balance.override("phase.boss.mini_hp", 60)
	DB.balance.override("phase.boss.random_hp", 60)
	DB.balance.override("phase.traps.abilities", _arg.has("abilities"))  # zwykle na zrzutach same zaklęcia
	DB.balance.override("phase.traps.abilities_only", Array(str(_arg.get("abilities", "")).split(",", false)))
	if "--overload" in _flags:
		DB.balance.override("battle_reels.stakes", [{"cost_mult": 1, "gain_mult": 1, "overload": true}])
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible:
		await get_tree().process_frame
	_hud.start()
	_arg["victims"] = VICTIMS if _arg["victims"] == "" else _arg["victims"]
	await _show_victims()
	_keep_alive = true
	await _wait(1.6)
	_keep_alive = false
	var alive := Run.chute.waiting()
	for i in alive.size():  # co drugi stwór ginie od ciosu, reszta go przeżywa
		alive[i].hp = WEAK_HP if i % 2 == 0 else STRONG_HP
	for m in Run.machines.instances:
		m.hp = m.hp_max * WEAR
	EventBus.spell_cast.connect(func(p: Dictionary) -> void: print("spell_cast ", p))
	if _arg.has("abilities"):
		for a: RefCounted in Run.traps.field.abilities.values():
			a.ready = true
	_shooting = _arg["from"] == "pull"
	_film_off(not _shooting)
	var ok := GameAPI.decide({"id": BattleReelSystem.ACTION_PULL})
	print("battle_pull ", ok["ok"], " ", ok.get("reason", ""), " stwory: ", alive.size())
	await get_tree().process_frame
	while not _hub._wait.is_empty():
		await get_tree().process_frame
	_shooting = true
	_film_off(false)
	print("efekty: ", _hub.running())
	await _wait(float(_arg["len"]))
	print("klatki: ", _n)
	get_tree().quit()


func _build_traps() -> void:
	super._build_traps()
	if not _arg.has("traps"):
		return
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for id: String in str(_arg["traps"]).split(",", false):
		Run.machines.build(StringName(id), true)


## Bez rysowania aż do nagrania (programowy OpenGL jest wolny); z --write-movie wszystko widać.
func _film_off(off: bool) -> void:
	RenderingServer.render_loop_enabled = not off or _arg["shots"] == ""


## Symbol zaklęcia z wagą, która wygrywa zawsze; reszta z wagą śladową.
func _with_all(spells: Dictionary, id: String) -> Array:
	var out: Array = []
	for s: Dictionary in _symbols:
		if spells.has(s["spell"]) and (float(s["weight"]) > 0.0 or s["spell"] == id):
			out.append(s.merged({"weight": 1.0 if s["spell"] == id else 0.000001}, true))
	return out


## Wzór pod nazwą zaklęcia: katalog tymczasowy z kopią demo.
func _demo_scripts(id: String) -> void:
	var dir := "user://spell_fx_demo_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(DEMO + "demo.gd"), dir + id + ".gd")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(DEMO + "demo.json"), dir + id + ".json")
	_hub.script_dir = dir
	_hub.data_dir = dir
	tree_exiting.connect(func() -> void:
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + f)
		DirAccess.remove_absolute(dir))


func _process(delta: float) -> void:
	super._process(delta)
	if _keep_alive:
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			v.hp = STRONG_HP
	if not _shooting or _arg["shots"] == "":
		return
	if _f % maxi(1, int(_arg["every"])) == 0:
		_shot(_n)
		_n += 1
	_f += 1


func _shot(i: int) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_arg["shots"], _arg["spell"], i])
