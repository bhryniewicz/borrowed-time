# Sonda umiejętności pułapki (Grafik, 25.12.2026): prawdziwa Piwnica, pułapka --trap na środku sąsiadów, trwająca fala,
# działa tylko jej umiejętność; gdy na pierścieniach stoi --crowd stworów, sonda ładuje ją i czeka na odpalenie.
# Użycie (patrz KONTRAKT, rozdział WYGLAD): godot --path . res://tests/scenes/trap_ability_probe.tscn --fixed-fps 20 \
#   -- --trap=<id> --sheet=<plik.png> [opcje]
#   --at=0,1,2,4,6,9,14,20   klatki po odpaleniu do zrzutu (−1 = przed); --cols=2 kolumn w arkuszu
#   --rect=x,y,w,h           wycinek ekranu (domyślnie sala); --full=<katalog> – całe klatki PNG zamiast arkusza
#   --with=a,b               sąsiedzi (domyślnie sin_archive,salt_pump); --crowd=4 --rings=5 --hp=3 (× życie)
#   --attack=<obrażenia/s>   stwory biją; --hurt=0.5 życie pułapek; --broken=1 pierwszy sąsiad zepsuty
#   --all                    działają umiejętności wszystkich pułapek; --boss – jeden stwór jest bossem; --rm --lang=pl
#   --film=7 --near=2        film: od LEAD_S przed odpaleniem (gdy przy pułapce albo jej sąsiadach idzie --near stworów)
#                            do tylu sekund gry po nim
#   --frames=<katalog>       klatki filmu jako 0000.jpg…; gotowe pomija, sam kończy po --budget=240 s zegara (ponów to
#                            samo polecenie, aż wypisze KOMPLET) – dla maszyny, na której nagranie się nie mieści
# Bez --sheet i --full: gra do --quit-after (film: --write-movie). Wypisuje zdarzenia umiejętności z numerem klatki.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const ABILITY := preload("res://scripts/systems/trap_abilities/base.gd")
const WAIT_S := 2.0  # tyle zostaje na opuszczenie sztandaru wejścia
const LEAD_S := 1.5  # tyle filmu przed odpaleniem
const GIVE_UP := 1200  # klatek bez odpalenia
const SIGNALS: Array[StringName] = [&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended",
	&"zone_spawned", &"zone_hit", &"zone_ended", &"creature_status", &"creature_pushed", &"creature_jailed",
	&"creature_released", &"trap_buffed"]

var _o := {"trap": "seal_generator", "with": "sin_archive,salt_pump", "at": "0,1,2,4,6,9,14,20", "cols": "2",
	"rect": "230,230,1170,370", "crowd": "4", "rings": "5", "hp": "3"}
var _id := -1
var _n := 0
var _cast_n := -1
var _shots: Array[Image] = []
var _live := false
var _film_t := 0.0
var _lead := 0.0
var _frame := 0  # klatka filmu


func _ready() -> void:
	for n: String in ["DB", "EventBus", "Run", "GameAPI"]:
		if get_tree().root.get_node_or_null(n) == null:
			print("SONDA: autoload %s się nie wczytał (ktoś zmienia wspólny kod) – spróbuj za chwilę" % n)
			get_tree().quit(2)
			return
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _o.has("rm")
	if _o.has("lang"):
		TranslationServer.set_locale(str(_o["lang"]))
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_setup.call_deferred()


func _setup() -> void:
	var trap := str(_o["trap"])
	if _o.has("film"):
		RenderingServer.render_loop_enabled = false
		Engine.time_scale = 6.0  # dojście stworów; od START zwykłe tempo
	var over := {"phase.traps.abilities": true, "phase.traps.abilities_only": [] if _o.has("all") else [trap]}
	if _o.has("attack"):
		over["phase.reach.enabled"] = false  # stwory biją, zamiast wyłączać i spowalniać
	GameAPI.start_life({"seed": 5, "overrides": over})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	var ids := Array(str(_o["with"]).split(",", false))
	ids.insert(mini(1, ids.size()), trap)
	for i in ids.size():
		var m := Run.machines.build(StringName(str(ids[i])), true)
		if m == null:
			push_error("sonda: nie zbudowano %s" % ids[i])
			get_tree().quit(1)
			return
		if i == mini(1, ids.size() - 1):
			_id = m.id
	if DB.trap_ability(StringName(trap)).is_empty():
		print("UWAGA: brak data/trap_abilities/%s.json – pułapka nie ma umiejętności" % trap)
	while Run.chute.rings.size() < int(_o["rings"]):
		Run.chute.rings.append(null)
	for s in SIGNALS:
		EventBus.connect(s, func(p: Dictionary) -> void: _log(s, p))
	await get_tree().create_timer(WAIT_S).timeout
	for s: FloorSign in get_tree().root.find_children("*", "FloorSign", true, false):
		s.clear()
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	_live = true
	if _o.has("hurt"):
		for m in Run.machines.instances:
			m.hp = m.hp_max * float(_o["hurt"])
	if _o.has("broken"):
		Run.machines.instances[0].hp = 0.0
		Run.machines.break_down(Run.machines.instances[0])


func _process(delta: float) -> void:
	if not _live or not Run.is_alive:
		return
	_n += 1
	_dress()
	if _cast_n < 0:
		var a: ABILITY = Run.traps.field.abilities.get(_id, null)
		if a != null and _o.has("film"):
			a.cooldown_until = Run.life_time_ticks + 20 if _lead < LEAD_S else 0
			a.progress = a.need() * lerpf(0.7, 0.99, minf(1.0, _lead / LEAD_S))
		if a != null and Run.chute.waiting().size() >= int(_o["crowd"]) \
				and (_lead > 0.0 or _standing() and (not _o.has("film") or _crowded(a))):
			_arm(a, delta)
		elif _n > GIVE_UP:
			print("BRAK ODPALENIA po %d klatkach (nie ma umiejętności, celu albo --crowd za duże)" % _n)
			get_tree().quit(1)
	elif _o.has("film"):
		_film_t += delta
		if _film_t >= float(_o["film"]):
			print("KOMPLET %d klatek" % _frame)
			get_tree().quit()
	_shoot()
	if _o.has("frames") and _lead > 0.0:
		_save_frame()


## Film: sala już stoi, kamera rusza, umiejętność czeka jeszcze LEAD_S. Bez filmu – od razu.
func _arm(a: ABILITY, delta: float) -> void:
	if _o.has("film"):
		if _lead == 0.0:
			Engine.time_scale = 1.0
			print("START klatka %d po %d ms" % [Engine.get_process_frames(), Time.get_ticks_msec()])
		_lead += delta
		if _lead < LEAD_S:
			return
	a.ready = true


func _crowded(a: ABILITY) -> bool:
	return a.creatures_near(a.near()).size() >= int(_o.get("near", 2))


## Obraz liczy się tylko dla brakujących klatek (i dwóch przed nimi), reszta gry biegnie bez rysowania.
func _save_frame() -> void:
	var name_of := func(k: int) -> String: return "%s/%04d.jpg" % [_o["frames"], k]
	var file: String = name_of.call(_frame)
	_frame += 1
	RenderingServer.render_loop_enabled = not FileAccess.file_exists(name_of.call(_frame + 2))
	if FileAccess.file_exists(file):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(file, 0.95)
	if Time.get_ticks_msec() > 1000.0 * float(_o.get("budget", 240)):
		get_tree().quit()


## Życie, ataki i boss na świeżo przybyłych.
func _dress() -> void:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.has_meta(&"probe"):
			continue
		v.set_meta(&"probe", true)
		TrapSystem.set_hp(v, v.hp_max * float(_o["hp"]))
		if _o.has("attack"):
			v.attack = float(_o["attack"])
		if _o.has("boss"):
			_o.erase("boss")
			v.boss = &"mini"


func _standing() -> bool:
	return Run.chute.waiting().all(func(v: VictimSystem.VictimInst) -> bool: return v.walk_left <= 0.0)


func _log(what: StringName, p: Dictionary) -> void:
	if what == &"trap_ability_cast" and int(p["machine"]) == _id and _cast_n < 0:
		_cast_n = _n
		print("ODPALENIE klatka %d" % Engine.get_process_frames())
	print("%+d %s %s" % [_n - _cast_n if _cast_n >= 0 else 0, what, JSON.stringify(p)])


func _shoot() -> void:
	if not _o.has("sheet") and not _o.has("full"):
		return
	var at := Array(str(_o["at"]).split(",", false)).map(func(s: String) -> int: return int(s))
	var k := _n - _cast_n if _cast_n >= 0 else -1
	if not at.has(k) or k < 0 and not _shots.is_empty() and not _o.has("full"):
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if _o.has("full"):
		img.save_png("%s/%s_%02d.png" % [_o["full"], _o["trap"], k])
	else:
		var r := str(_o["rect"]).split_floats(",")
		_shots.append(img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))))
	if k >= int(at.max()):
		if _o.has("sheet"):
			_save_sheet()
		get_tree().quit()


func _save_sheet() -> void:
	var cols := maxi(1, int(_o["cols"]))
	var s := _shots[0].get_size()
	var sheet := Image.create(s.x * cols, s.y * ceili(float(_shots.size()) / cols), false, _shots[0].get_format())
	for i in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % cols, i / cols) * s)
	sheet.save_png(str(_o["sheet"]))
	print("ARKUSZ ", _o["sheet"])
