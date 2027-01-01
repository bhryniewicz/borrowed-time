# Dzwiek i muzyka (M12, szkielet): wezel tworzony przez main.gd (nie autoload – project.godot bez zmian), dostep
# statyczny AudioHub.play(id). Mapa: data/audio.json (DB.audio): sounds id -> {file, bus, volume_db, pitch_var},
# music (petle), screen_music (ekran -> petla), triggers (zdarzenie EventBus -> dzwiek). Systemy gry nie znaja
# audio – Audio tylko slucha EventBus. Koncowka czasu (24.12.2026): jedno tykniecie `alarm_enter` na `alarm_started`
# (timer robi sie czerwony), bez tykania w petli.
# Zasady: pula balance.audio.pool_size odtwarzaczy SFX, ten sam dzwiek najwyzej co audio.throttle_ms, wlasny
# RandomNumberGenerator (wariacja wysokosci) – nie rusza strumieni Rng gry; brakujacy plik = cisza bez bledu;
# glosnosci = szyny Master/Music/SFX/Clock (Settings.apply_audio;
# Clock – tykniecie konca czasu, Z18). Spec: docs/mechaniki/ustawienia_i_zapis.md §5.
# Sciezka dzwiekowa (01.01.2027, autor: soundtrack): plynne przenikanie petli przez audio.crossfade_s (stala moc;
# audio.crossfade_steps > 0 = dawne skoki glosnosci). Muzyka wg fazy gry: audio.json -> phase_music (faza PhaseSystem
# -> petla, boss na sali -> petla bossa) – zmienia sie tylko, gdy gra muzyka rozgrywki; rozstrzygane raz na klatke
# (phase_changed i boss_started z jednego ticku daja jedno przejscie). music.<id>.over_beds: petla gra takze pod
# tlem zakladki (eventy, Sklep).
# Tla zakladek (24.12.2026, autor: „tylko te dzwieki, zadne inne”): audio.json -> tab_beds.loops zakladka -> petla
# (MASZYNY kuznia, SKLEP szepty, ALEMBIK bulgot). PanelTabs zglasza zakladke (set_tab_bed); na czas zakladki z tlem
# muzyka gry cichnie do zera w tab_beds.fade_s i wraca po wyjsciu (gra dalej pod spodem – nie startuje od nowa).
# Tlok na sali (25.12.2026): wpis dzwieku moze miec max_voices (ile kopii naraz), group (audio.json -> groups:
# wspolny limit max_voices grupy) i gap_ms (najkrotszy odstep zamiast audio.throttle_ms). Komplet = nowy dzwiek nie
# gra (juz grajace nie sa ucinane). Szyna Machines (bus_setup) idzie do SFX: wlasna glosnosc, suwak efektow dziala.
# Trigger z with_trap: id gra tylko, gdy taka pulapka stoi i dziala (pulapki bez wlasnego uderzenia).
class_name AudioHub
extends Node

## Seed wariacji wysokosci (stala techniczna – kosmetyka, poza strumieniami gry).
const PITCH_SEED := 1
const MUTE_DB := -80.0
## Warunki stanu dla petli (audio.json -> loop_triggers.<id>.while). "" = zawsze.
const LOOP_CONDITIONS: Array[String] = ["", "alarm"]
## Zdarzenia, po ktorych petla fazy moze byc inna (phase_music).
const PHASE_EVENTS: Array[StringName] = [&"phase_changed", &"boss_started", &"boss_killed", &"run_loaded"]

## Biezaca instancja (main.gd); null = brak dzwieku (testy scen, headless).
static var instance: AudioHub = null

## Ile razy cos zagralo / zostalo pominiete (testy, debug).
var played: int = 0
var throttled: int = 0
## Pominiete, bo max_voices dzwieku albo grupy zajete.
var crowded: int = 0
var silent: int = 0
## Ostatnio zagrane id (testy).
var last_ids: Array[String] = []
## Biezaca petla muzyki ("" = cisza).
var music_id: String = ""

var _pool: Array[AudioStreamPlayer] = []
var _next_player: int = 0
## Co gra w slocie puli: indeks -> {id, group, until (msec)}; liczone z dlugosci pliku, wiec dziala tez w headless.
var _voices: Dictionary = {}
var _music: AudioStreamPlayer = null
var _music_old: AudioStreamPlayer = null
## Postep przenikania [s] i czy juz skonczone.
var _fade_t: float = 0.0
var _fade_done: bool = true
## Glosnosc (liniowo) schodzacej petli w chwili zmiany i czy tlo zakladki jej nie wycisza (over_beds).
var _old_from: float = 0.0
var _old_over: bool = false
## Faza albo boss sie zmienily – petla fazy do ustalenia w tej klatce.
var _phase_dirty: bool = false
var _music_held: bool = false
## Glosnosc muzyki z przejscia [dB] – przed wyciszeniem zakladki (_duck).
var _music_db: float = MUTE_DB
var _old_db: float = MUTE_DB
## Otwarta zakladka z tlem ("" = zadna albo zakladka bez wpisu w tab_beds.loops).
var bed_tab: String = ""
## Mnoznik glosnosci muzyki gry: 1 = pelna, 0 = wyciszona przez zakladke z tlem.
var _duck: float = 1.0
var _streams: Dictionary = {}  # path -> AudioStream | null
var _last_ms: Dictionary = {}  # id -> msec
var _rng := RandomNumberGenerator.new()
var _connections: Array[Dictionary] = []
## false w trybie --headless (sterownik Dummy nic nie gra): logika (liczniki, music_id, petle) dziala, ale
## odtwarzacze nie dostaja play() – playbacki nie zostaja w AudioServer przy wyjsciu (wycieki ObjectDB, M12).
var _audible: bool = DisplayServer.get_name() != "headless"
## Petle (Q-226): id -> wlasny AudioStreamPlayer poza pula (pula nie traci slotu na stale).
var _loops: Dictionary = {}
## id -> bool: petla wlaczona (stan logiczny, niezalezny od sterownika audio w headless).
var _loop_on: Dictionary = {}
## id -> Tween wejscia / wyciszenia petli (loop_triggers.<id>.fade_s).
var _loop_fade: Dictionary = {}


func _ready() -> void:
	instance = self
	_rng.seed = PITCH_SEED
	ensure_buses()
	Settings.apply_audio()
	var size := maxi(1, int(DB.balance.get_value("audio.pool_size", 1)))
	for i in size:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = &"Music"
	add_child(_music)
	_music_old = AudioStreamPlayer.new()
	_music_old.name = "MusicOld"
	_music_old.bus = &"Music"
	add_child(_music_old)
	var triggers: Dictionary = DB.audio.get("triggers", {})
	for ev: Variant in triggers:
		var name := StringName(str(ev))
		if EventBus.has_signal(name):
			var c := _on_event.bind(name)
			EventBus.connect(name, c)
			_connections.append({"signal": name, "callable": c})
	EventBus.screen_changed.connect(_on_screen_changed)
	EventBus.quit_requested.connect(_on_quit_requested)
	EventBus.menu_closed.connect(_on_menu_closed)
	for ev2: StringName in PHASE_EVENTS:
		EventBus.connect(ev2, _on_phase_event)
		_connections.append({"signal": ev2, "callable": _on_phase_event})
	_connect_loops()


func _exit_tree() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()
	if EventBus.screen_changed.is_connected(_on_screen_changed):
		EventBus.screen_changed.disconnect(_on_screen_changed)
	if EventBus.quit_requested.is_connected(_on_quit_requested):
		EventBus.quit_requested.disconnect(_on_quit_requested)
	if EventBus.menu_closed.is_connected(_on_menu_closed):
		EventBus.menu_closed.disconnect(_on_menu_closed)
	if instance == self:
		instance = null
	_release_players()


## Zatrzymuje wszystkie odtwarzacze (pula, muzyka, petle), odpina streamy i czysci cache – bez tego playbacki Ogg
## zostaja w AudioServer i przy wyjsciu leca "ObjectDB instances leaked" / "resources still in use". Wezly zostaja
## (zwalnia je drzewo); ponowne wejscie do drzewa dziala, bo play_* ustawia stream od nowa.
func _release_players() -> void:
	for id: String in _loop_fade.keys():
		_kill_loop_fade(id)
	var players: Array[AudioStreamPlayer] = []
	players.append_array(_pool)
	for p: Variant in _loops.values():
		players.append(p as AudioStreamPlayer)
	players.append(_music)
	players.append(_music_old)
	for p in players:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	# Synchronizacja z watkiem miksera: stop() wchodzi do AudioServer przed jego zamknieciem (best effort w oknie).
	AudioServer.lock()
	AudioServer.unlock()
	_loop_on.clear()
	_voices.clear()
	_streams.clear()
	music_id = ""
	bed_tab = ""


## Wyjscie z gry (quit_requested): cisza od tej klatki, nowe dzwieki juz nie graja. Movie Maker (--write-movie)
## miksuje dzwiek tylko przy zapisie klatki – playback zatrzymany dopiero w _exit_tree nie schodzi juz z AudioServer
## (wyciek ObjectDB + "resources still in use" przy wyjsciu). Zatrzymany tu – schodzi w miksie tej klatki.
## Uwaga: --quit-after i get_tree().quit() bez quit_requested omijaja ten krok (silnik nie daje sygnalu).
func _on_quit_requested(_p: Dictionary) -> void:
	_release_players()
	_audible = false


## Szyny z audio.json -> buses (brakujace dodane). bus_setup.<szyna>: send (domyslnie Master; szyna wczesniejsza na
## liscie) i volume_db. Bez default_bus_layout.tres.
static func ensure_buses() -> void:
	for b: Variant in DB.audio.get("buses", []):
		var name := StringName(str(b))
		if AudioServer.get_bus_index(name) >= 0:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, name)
		var setup: Dictionary = (DB.audio.get("bus_setup", {}) as Dictionary).get(String(name), {})
		AudioServer.set_bus_send(idx, StringName(str(setup.get("send", "Master"))))
		AudioServer.set_bus_volume_db(idx, float(setup.get("volume_db", 0.0)))


## Wygodne wywolanie z UI (klik, blip demona): brak instancji = nic.
static func play(id: String, opts: Dictionary = {}) -> bool:
	return instance.play_sound(id, opts) if instance != null else false


## Gra dzwiek id z audio.json. opts: volume_db (dodatek), pitch (staly), from (od ktorej sekundy pliku).
## false = brak wpisu/pliku, throttling albo komplet glosow.
func play_sound(id: String, opts: Dictionary = {}) -> bool:
	var snd: Variant = (DB.audio.get("sounds", {}) as Dictionary).get(id, null)
	if not snd is Dictionary:
		silent += 1
		return false
	var now := Time.get_ticks_msec()
	var gap := int((snd as Dictionary).get("gap_ms", DB.balance.get_value("audio.throttle_ms", 0)))
	if _last_ms.has(id) and now - int(_last_ms[id]) < gap:
		throttled += 1
		return false
	var stream := _stream(str((snd as Dictionary).get("file", "")))
	if stream == null:
		silent += 1
		return false
	var group := str((snd as Dictionary).get("group", ""))
	if _is_crowded(id, group, int((snd as Dictionary).get("max_voices", 0)), now):
		crowded += 1
		return false
	_last_ms[id] = now
	var slot := _free_player()
	var p := _pool[slot]
	p.stop()
	p.stream = stream
	p.bus = StringName(str((snd as Dictionary).get("bus", "SFX")))
	p.volume_db = float((snd as Dictionary).get("volume_db", 0.0)) + float(opts.get("volume_db", 0.0))
	var var_p := float((snd as Dictionary).get("pitch_var", DB.balance.get_value("audio.pitch_var", 0.0)))
	p.pitch_scale = float(opts["pitch"]) if opts.has("pitch") else 1.0 + _rng.randf_range(-var_p, var_p)
	var from := float(opts.get("from", 0.0))
	_voices[slot] = {"id": id, "group": group,
		"until": now + ceili((stream.get_length() - from) / maxf(p.pitch_scale, 0.01) * 1000.0)}
	if _audible:
		p.play(from)
	played += 1
	last_ids.append(id)
	if last_ids.size() > _pool.size():
		last_ids.remove_at(0)
	return true


## Czy limit glosow dzwieku (`own`, 0 = bez limitu) albo jego grupy jest wyczerpany.
func _is_crowded(id: String, group: String, own: int, now: int) -> bool:
	var g: Dictionary = (DB.audio.get("groups", {}) as Dictionary).get(group, {})
	var shared := int(g.get("max_voices", 0))
	return (own > 0 and voices("id", id, now) >= own) or (shared > 0 and voices("group", group, now) >= shared)


## Ile glosow puli gra w chwili `now`: field "id" albo "group".
func voices(field: String, value: String, now: int = Time.get_ticks_msec()) -> int:
	var out := 0
	for v: Dictionary in _voices.values():
		if str(v[field]) == value and int(v["until"]) > now:
			out += 1
	return out


## Ucina grajacy dzwiek id (23.12.2026: sygnal startu przy pominieciu wejscia menu). Brak instancji / wpisu = nic.
static func stop(id: String) -> void:
	var snd: Variant = (DB.audio.get("sounds", {}) as Dictionary).get(id, null)
	if instance == null or not snd is Dictionary:
		return
	var stream := instance._stream(str((snd as Dictionary).get("file", "")))
	for i in instance._pool.size():
		var p := instance._pool[i]
		if stream != null and p.stream == stream:
			p.stop()
			instance._voices.erase(i)


## Wstrzymuje wejscie muzyki (zostaje wyciszona, dopoki `on`) – wejscie menu: muzyka dopiero po stemplu tytulu.
static func hold_music(on: bool) -> void:
	if instance != null:
		instance._music_held = on


## Indeks odtwarzacza z puli: pierwszy wolny od _next_player (dlugie dzwieki automatu, 3–12 s, nie sa ucinane
## przez krotkie klikniecia); wszystkie zajete -> najstarszy wg kolejki (jak dawniej).
func _free_player() -> int:
	var n := _pool.size()
	var idx := _next_player
	for k in n:
		var i := (_next_player + k) % n
		if not _pool[i].playing:
			idx = i
			break
	_next_player = (idx + 1) % n
	return idx


## Petla muzyki (id z audio.json -> music). Ta sama = nic; "" = cisza. Przejscie: stara cichnie, nowa rosnie
## skokami w audio.crossfade_steps krokach przez audio.crossfade_s.
func play_music(id: String) -> void:
	if id == music_id:
		return
	var was := music_id
	music_id = id
	var m: Variant = (DB.audio.get("music", {}) as Dictionary).get(id, null)
	var stream: AudioStream = _stream(str((m as Dictionary).get("file", ""))) if m is Dictionary else null
	# Druga zmiana, zanim poprzednia petla zdazyla wejsc (jeszcze niema): schodzaca gra dalej, podmiana tylko nowej.
	if _music_db > MUTE_DB or _fade_done:
		_music_old.stop()
		if _music.playing and _audible:
			_music_old.stream = _music.stream
			_old_db = _music_db
			_old_from = db_to_linear(_music_db)
			_old_over = over_beds(was)
			_music_old.volume_db = _music.volume_db
			_music_old.play(_music.get_playback_position())
		_fade_t = 0.0
	_music.stop()
	_music.stream = stream
	_fade_done = false
	if stream != null:
		_music_db = MUTE_DB
		_music.volume_db = MUTE_DB
		if _audible:
			_music.play()


func stop_music() -> void:
	play_music("")


## Pętla dla ekranu (audio.json -> screen_music); brak wpisu = bez zmian.
func music_for(screen: String) -> void:
	var map: Dictionary = DB.audio.get("screen_music", {})
	if map.has(screen):
		play_music(str(map[screen]))


## Dzwieki dla zdarzenia (czysta funkcja – testy): lista id wg triggers[event].
static func resolve(event: StringName, payload: Dictionary) -> Array[String]:
	var out: Array[String] = []
	_resolve_spec((DB.audio.get("triggers", {}) as Dictionary).get(String(event), null), payload, out)
	return out


static func _resolve_spec(spec: Variant, payload: Dictionary, out: Array[String]) -> void:
	if spec is String:
		out.append(spec)
	elif spec is Array:
		for x: Variant in spec:
			_resolve_spec(x, payload, out)
	elif spec is Dictionary:
		var d: Dictionary = spec
		var where: Variant = d.get("where", {})
		if where is Dictionary:
			for k: Variant in where:
				if str(payload.get(k, "")).to_lower() != str((where as Dictionary)[k]).to_lower():
					return
		if d.has("with_trap") and not trap_works(StringName(str(d["with_trap"]))):
			return
		if d.has("sound"):
			out.append(str(d["sound"]))
		elif d.has("template"):
			out.append(str(d["template"]).format(payload))
		elif d.has("by"):
			var key := str(payload.get(str(d["by"]), ""))
			var map: Dictionary = d.get("map", {})
			if map.has(key):
				out.append(str(map[key]))
			elif d.has("default"):
				out.append(str(d["default"]))


## Czy na sali stoi dzialajaca (sprawna, niezacieta) pulapka `id`. Tylko odczyt stanu gry.
static func trap_works(id: StringName) -> bool:
	return Run.is_alive and Run.machines != null and TrapSystem.active().any(
		func(m: MachineSystem.MachineInst) -> bool: return m.def_id == id)


func _on_event(payload: Dictionary, event: StringName) -> void:
	for id in resolve(event, payload):
		play_sound(id)


# --- petle (Q-226, D83) -------------------------------------------------------------------------------------
# loop_triggers: id -> {start, stop, recheck, while, stop_on_pause}. start = gra, gdy warunek spelniony; stop =
# cisza; recheck = gra albo cisza wg warunku. Pauza: muzyka na pauze nie reaguje (zmienia ja tylko
# screen_changed), ale petla alarmu stoi (stop_on_pause) – alarm dotyczy plynacego piasku.

func _connect_loops() -> void:
	var loops: Dictionary = DB.audio.get("loop_triggers", {})
	for lid: Variant in loops:
		var id := str(lid)
		var p := AudioStreamPlayer.new()
		p.name = "Loop_%s" % id
		add_child(p)
		_loops[id] = p
		var spec: Dictionary = loops[lid]
		for kind: String in ["start", "stop", "recheck"]:
			for ev: Variant in spec.get(kind, []):
				var name := StringName(str(ev))
				if EventBus.has_signal(name):
					# Lambda, nie bind(): dwie petle na tym samym zdarzeniu – bind daje rowne Callable i druga by odpadla.
					var c := func(p2: Dictionary) -> void: _on_loop_event(p2, id, kind)
					EventBus.connect(name, c)
					_connections.append({"signal": name, "callable": c})


## Czy petla id powinna teraz grac (warunek while + pauza). Czysta wzgledem stanu gry (tylko odczyt).
static func loop_wanted(id: String) -> bool:
	var spec: Variant = (DB.audio.get("loop_triggers", {}) as Dictionary).get(id, null)
	if not spec is Dictionary:
		return false
	if bool((spec as Dictionary).get("stop_on_pause", false)) and Hourglass.is_paused():
		return false
	match str((spec as Dictionary).get("while", "")):
		"alarm":
			return Run.is_alive and Hourglass.alarm
	return true


func is_loop_playing(id: String) -> bool:
	return bool(_loop_on.get(id, false))


## Petla tla wlaczana przez ekran (bulgot Alembiku): on – gra (druga prosba nic nie dubluje), off – cichnie przez
## loop_triggers.<id>.fade_s i staje. Brak instancji = nic.
static func set_loop(id: String, on: bool) -> void:
	if instance == null:
		return
	if on:
		instance.start_loop(id)
	else:
		instance.fade_out_loop(id)


func fade_out_loop(id: String) -> void:
	if not is_loop_playing(id):
		return
	var s := _loop_fade_s(id)
	if s <= 0.0:
		stop_loop(id)
		return
	_loop_on[id] = false
	_kill_loop_fade(id)
	var p: AudioStreamPlayer = _loops[id]
	var tw := create_tween()
	tw.tween_property(p, ^"volume_linear", 0.0, s)
	tw.tween_callback(p.stop)
	_loop_fade[id] = tw


func _loop_fade_s(id: String) -> float:
	return float(((DB.audio.get("loop_triggers", {}) as Dictionary).get(id, {}) as Dictionary).get("fade_s", 0.0))


func _kill_loop_fade(id: String) -> void:
	if _loop_fade.has(id):
		(_loop_fade[id] as Tween).kill()
		_loop_fade.erase(id)


func start_loop(id: String) -> bool:
	if not _loops.has(id) or is_loop_playing(id):
		return is_loop_playing(id)
	var snd: Variant = (DB.audio.get("sounds", {}) as Dictionary).get(id, null)
	var stream := _stream(str((snd as Dictionary).get("file", ""))) if snd is Dictionary else null
	if stream == null:
		silent += 1
		return false
	_kill_loop_fade(id)
	var p: AudioStreamPlayer = _loops[id]
	p.stream = stream
	p.bus = StringName(str((snd as Dictionary).get("bus", "SFX")))
	p.volume_db = float((snd as Dictionary).get("volume_db", 0.0))
	var fade_s := _loop_fade_s(id)
	if fade_s > 0.0:
		var full := p.volume_linear
		p.volume_linear = 0.0
		var tw := create_tween()
		tw.tween_property(p, ^"volume_linear", full, fade_s)
		_loop_fade[id] = tw
	if _audible:
		p.play()
	_loop_on[id] = true
	played += 1
	return true


func stop_loop(id: String) -> void:
	_kill_loop_fade(id)
	if _loops.has(id):
		(_loops[id] as AudioStreamPlayer).stop()
	_loop_on[id] = false


func stop_all_loops() -> void:
	for id: String in _loops:
		stop_loop(id)


func _on_loop_event(_payload: Dictionary, id: String, kind: String) -> void:
	if kind == "stop" or not loop_wanted(id):
		stop_loop(id)
	else:
		start_loop(id)


func _on_screen_changed(p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	var game_screen := str((DB.audio.get("phase_music", {}) as Dictionary).get("screen", ""))
	var track := phase_track_now() if id == game_screen else ""
	if track != "":
		play_music(track)
	else:
		music_for(id)


# --- muzyka wg fazy gry (phase_music) -------------------------------------------------------------------------

## Petla dla fazy (czysta – testy): boss na sali w fazie z boss_phases -> phase_music.boss, inaczej phases[faza];
## "" = faza bez wpisu (muzyka bez zmian).
static func phase_track(phase: String, boss: bool) -> String:
	var pm: Dictionary = DB.audio.get("phase_music", {})
	if boss and pm.has("boss") and (pm.get("boss_phases", []) as Array).has(phase):
		return str(pm["boss"])
	return str((pm.get("phases", {}) as Dictionary).get(phase, ""))


## Petla biezacej fazy trwajacego zycia ("" = poza zyciem albo faza bez wpisu). Tylko odczyt stanu gry.
static func phase_track_now() -> String:
	if not Run.is_alive or Run.phase == null:
		return ""
	return phase_track(String(Run.phase.phase), Run.phase.boss_kind != &"")


## Czy `id` to muzyka rozgrywki: petla ekranu gry (screen_music[phase_music.screen]) albo ktoras z phase_music.
static func is_game_music(id: String) -> bool:
	var pm: Dictionary = DB.audio.get("phase_music", {})
	if id == "" or pm.is_empty():
		return false
	var screen_loop := str((DB.audio.get("screen_music", {}) as Dictionary).get(str(pm.get("screen", "")), ""))
	var by_phase: Array = (pm.get("phases", {}) as Dictionary).values()
	return id == screen_loop or id == str(pm.get("boss", "")) or by_phase.has(id)


## Czy tlo zakladki nie wycisza tej petli (music.<id>.over_beds).
static func over_beds(id: String) -> bool:
	var m: Variant = (DB.audio.get("music", {}) as Dictionary).get(id, null)
	return m is Dictionary and bool((m as Dictionary).get("over_beds", false))


func _on_phase_event(_p: Dictionary) -> void:
	_phase_dirty = true


## Ustawia petle biezacej fazy – tylko gdy gra muzyka rozgrywki (menu, podsumowanie i ekrany bez muzyki zostaja).
func apply_phase_music() -> void:
	_phase_dirty = false
	var track := phase_track_now()
	if track != "" and is_game_music(music_id):
		play_music(track)


func _process(delta: float) -> void:
	if _phase_dirty:
		apply_phase_music()
	_step_fade(delta)
	_step_duck(delta)


# --- tla zakladek (tab_beds) ----------------------------------------------------------------------------------

## Zakladka-ekran otwarta ("" = zamknieta) – wola PanelTabs. Brak instancji = nic.
static func set_tab_bed(tab: String) -> void:
	if instance != null:
		instance.tab_bed(tab)


## Petla tla zakladki `tab` ("" = brak wpisu w tab_beds.loops).
static func bed_of(tab: String) -> String:
	var beds: Dictionary = DB.audio.get("tab_beds", {})
	return str((beds.get("loops", {}) as Dictionary).get(tab, ""))


## Przelacza tlo: petla poprzedniej zakladki cichnie (loop_triggers.<id>.fade_s), nowa wchodzi; muzyka gry
## cichnie / wraca w _step_duck. Ta sama zakladka drugi raz = nic.
func tab_bed(tab: String) -> void:
	var was := bed_of(bed_tab)
	var now := bed_of(tab)
	bed_tab = tab if now != "" else ""
	if was != "" and was != now:
		fade_out_loop(was)
	if now != "":
		start_loop(now)


## Wyciszenie muzyki gry pod tlem zakladki: 0 = cisza, 1 = pelna (testy).
func music_duck() -> float:
	return _duck


## Menu gasi petle tla (loop_triggers.<id>.stop) – po powrocie tlo otwartej zakladki gra dalej.
func _on_menu_closed(_p: Dictionary) -> void:
	if bed_tab != "":
		start_loop(bed_of(bed_tab))


func _step_duck(delta: float) -> void:
	var to := 0.0 if bed_tab != "" else 1.0
	var fade_s := float((DB.audio.get("tab_beds", {}) as Dictionary).get("fade_s", 0.0))
	_duck = move_toward(_duck, to, delta / fade_s) if fade_s > 0.0 else to
	_music.volume_db = _music_db if over_beds(music_id) else _ducked(_music_db)
	if _music_old.playing:
		_music_old.volume_db = _old_db if _old_over else _ducked(_old_db)


func _ducked(db: float) -> float:
	return maxf(MUTE_DB, db + linear_to_db(_duck)) if _duck > 0.0 else MUTE_DB


## Przenikanie petli: nowa rosnie, stara cichnie ze stala moca (sin / cos) przez audio.crossfade_s.
## audio.crossfade_steps > 0 – postep skokami (dawny wyglad „bez krzywych”).
func _step_fade(delta: float) -> void:
	if _fade_done or _music_held:
		return
	_fade_t += delta
	var total := float(DB.balance.get_value("audio.crossfade_s", 0.0))
	var k := clampf(_fade_t / total, 0.0, 1.0) if total > 0.0 else 1.0
	var steps := int(DB.balance.get_value("audio.crossfade_steps", 0))
	if steps > 0:
		k = floorf(k * steps + 0.0001) / steps
	var target := 0.0
	var m: Variant = (DB.audio.get("music", {}) as Dictionary).get(music_id, null)
	if m is Dictionary:
		target = float((m as Dictionary).get("volume_db", 0.0))
	_music_db = maxf(MUTE_DB, target + linear_to_db(sin(k * PI * 0.5))) if k > 0.0 else MUTE_DB
	if _music_old.playing:
		_old_db = maxf(MUTE_DB, linear_to_db(_old_from * cos(k * PI * 0.5))) if k < 1.0 else MUTE_DB
	if k >= 1.0:
		_music_db = target
		_music_old.stop()
		_fade_done = true


func _stream(path: String) -> AudioStream:
	if path == "":
		return null
	if not _streams.has(path):
		_streams[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _streams[path]
