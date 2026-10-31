# Dzwiek i muzyka (M9). Szyny Master / Music / SFX (AudioBuses, w kodzie). Mapa sygnal -> SFX i stan -> muzyka
# z danych: data/audio/audio_map.tres (AudioMap). Specyfikacja: docs/mechaniki/audio.md.
# Brak pliku = cisza (ostrzezenie raz na id, tylko w debug i poza testami). Sygnaly sfx_played / music_changed
# emitowane zawsze (takze bez pliku) – to „atrapa odtwarzacza" dla testow i debug.
extends Node

## Zagrany SFX (id po wyborze wariantu, np. kill_reduced). has_stream = plik istnieje.
signal sfx_played(sfx_id: StringName, has_stream: bool)
## Zmiana utworu (&"" = cisza).
signal music_changed(music_id: StringName)

const MAP_PATH := "res://data/audio/audio_map.tres"
const REDUCED_SUFFIX := "_reduced"
## Tryb headless (testy, harness, zrzuty): sterownik audio nie miksuje, wiec zatrzymane odtwarzania
## zostaja w AudioServer do wyjscia („resources still in use"). Wtedy nie gramy – sygnaly dalej ida.
var silent: bool = DisplayServer.get_name() == "headless"

const FLOW_MENU := &"menu"
const FLOW_INTRO := &"intro"
const FLOW_LIFE := &"life"
const FLOW_BETWEEN := &"between_lives"

var map: AudioMap
## Biezacy utwor (&"" = cisza).
var current_music: StringName = &""

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _loop_player: AudioStreamPlayer
## Grajacy SFX w petli (np. alarm) – &"" = brak. Gasnie stop_loop() (alarm_ended, koniec / porzucenie zycia).
var _loop_id: StringName = &""
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_tween: Tween
var _streams: Dictionary = {}        # sciezka -> AudioStream albo null (brak pliku)
var _warned: Dictionary = {}         # sciezka -> true
var _last_played: Dictionary = {}    # sfx_id -> ms
var _flow: StringName = FLOW_MENU
var _alarm: bool = false
var _gamble_open: Dictionary = {}    # kind -> true
var _demon_line: int = 0
var _last_tick_s: int = -1
var _last_sand: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioBuses.ensure()
	map = load(MAP_PATH) as AudioMap
	if map == null:
		push_error("Audio: brak %s – uzywam domyslnej mapy" % MAP_PATH)
		map = AudioMap.new()
	for i in map.sfx_voices:
		var p := AudioStreamPlayer.new()
		p.bus = AudioBuses.SFX
		add_child(p)
		_sfx_players.append(p)
	_loop_player = AudioStreamPlayer.new()
	_loop_player.bus = AudioBuses.SFX
	add_child(_loop_player)
	_music_a = _new_music_player()
	_music_b = _new_music_player()
	_connect_events()


## Wyjscie z gry: zatrzymuje odtwarzacze i zwalnia strumienie (bez „resources still in use at exit").
func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	for p in _sfx_players + [_loop_player, _music_a, _music_b]:
		if p != null:
			p.stop()
			p.stream = null
	_streams.clear()


# --- API ---

## Gra SFX o danym id (UI: ui_click / ui_hover / ui_back). Krew ograniczona: SFX z gore_sfx -> <id>_reduced.
## Ten sam id nie czesciej niz map.sfx_min_interval. Zwraca id faktycznie wybrany (&"" = zdlawiony).
func play_sfx(sfx_id: StringName) -> StringName:
	if sfx_id == &"":
		return &""
	var id := resolve_sfx(sfx_id)
	var now := Time.get_ticks_msec()
	if _last_played.has(id) and now - int(_last_played[id]) < int(map.sfx_min_interval * 1000.0):
		return &""
	_last_played[id] = now
	var stream := _stream(map.sfx_path(id))
	if stream != null and map.looping_sfx.has(id):
		_loop_id = id
		if not silent:
			_loop_player.stream = stream
			_loop_player.play()
	elif stream != null and not silent and not _sfx_players.is_empty():
		var p := _sfx_players[_next_voice]
		_next_voice = (_next_voice + 1) % _sfx_players.size()
		p.stream = stream
		p.play()
	sfx_played.emit(id, stream != null)
	return id


## Wariant SFX dla biezacych ustawien (krew ograniczona -> <id>_reduced dla gore_sfx).
func resolve_sfx(sfx_id: StringName) -> StringName:
	if not Settings.blood_full and map.gore_sfx.has(sfx_id):
		return StringName(String(sfx_id) + REDUCED_SUFFIX)
	return sfx_id


## Gra utwor z przejsciem (fade < 0 = map.music_fade). Ten sam utwor = nic. &"" = wycisza.
func play_music(music_id: StringName, fade: float = -1.0) -> void:
	if music_id == current_music:
		return
	current_music = music_id
	var t := map.music_fade if fade < 0.0 else fade
	var stream: AudioStream = null if music_id == &"" else _stream(map.music_path(music_id))
	var old := _music_a
	var fresh := _music_b
	_music_a = fresh
	_music_b = old
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if stream != null:
		fresh.stream = stream
		fresh.volume_db = linear_to_db(0.0001) if t > 0.0 else 0.0
		if not silent:
			fresh.play()
	else:
		fresh.stop()
	if t > 0.0 and is_inside_tree():
		_music_tween = create_tween().set_parallel(true)
		if stream != null:
			_music_tween.tween_property(fresh, ^"volume_db", 0.0, t)
		if old.playing:
			_music_tween.tween_property(old, ^"volume_db", linear_to_db(0.0001), t)
			_music_tween.chain().tween_callback(old.stop)
	else:
		old.stop()
	music_changed.emit(music_id)


## Zatrzymuje SFX w petli (alarm).
func stop_loop() -> void:
	_loop_player.stop()
	_loop_id = &""


func looping_sfx() -> StringName:
	return _loop_id


func stop_music(fade: float = -1.0) -> void:
	play_music(&"", fade)


## Utwor wynikajacy ze stanu gry: intro / menu / Miedzy zyciami; w zyciu hazard > alarm > Piwnica.
func desired_music() -> StringName:
	match _flow:
		FLOW_INTRO:
			return map.music_intro
		FLOW_MENU:
			return map.music_menu
		FLOW_BETWEEN:
			return map.music_between_lives
	if not _gamble_open.is_empty():
		return map.music_gamble
	if _alarm:
		return map.music_tension
	return map.music_cellar


func refresh_music() -> void:
	play_music(desired_music())


# --- Sygnaly ---

func _connect_events() -> void:
	for sig: StringName in map.signal_sfx:
		if not Events.has_signal(sig):
			push_error("Audio: Events nie ma sygnalu '%s'" % sig)
			continue
		var argc := _signal_argc(sig)
		var cb := play_sfx.bind(map.signal_sfx[sig])
		Events.connect(sig, cb.unbind(argc) if argc > 0 else cb)
	Events.trap_hit.connect(_on_trap_hit)
	Events.victim_died.connect(func(_v: StringName, _n: int) -> void: play_sfx(&"kill"))
	Events.part_sacrificed.connect(func(_p: StringName, _s: float) -> void: play_sfx(&"sacrifice"))
	Events.card_drawn.connect(_on_card_drawn)
	Events.bet_placed.connect(_on_bet_placed)
	Events.bet_resolved.connect(_on_bet_resolved)
	Events.last_chance_used.connect(func(won: bool, _r: StringName) -> void: play_sfx(map.win_sfx if won else map.lose_sfx))
	Events.demon_spoke.connect(_on_demon_spoke)
	Events.sand_changed.connect(_on_sand_changed)
	# Muzyka
	Events.flow_state_changed.connect(_on_flow)
	Events.life_started.connect(_on_life_started)
	Events.life_settled.connect(func(_s: Dictionary) -> void: _on_flow(FLOW_BETWEEN))
	Events.life_abandoned.connect(_on_life_abandoned)
	Events.life_ended.connect(stop_loop)
	Events.alarm_started.connect(_on_alarm.bind(true))
	Events.alarm_ended.connect(_on_alarm.bind(false))
	Events.gamble_opened.connect(_on_gamble_opened)
	Events.gamble_closed.connect(_on_gamble_closed)


func _on_alarm(on: bool) -> void:
	_alarm = on
	if not on:
		stop_loop()
	refresh_music()


func _on_gamble_opened(kind: StringName, _context: Dictionary) -> void:
	_gamble_open[kind] = true
	refresh_music()


func _on_gamble_closed(kind: StringName) -> void:
	_gamble_open.erase(kind)
	refresh_music()


func _on_flow(state: StringName) -> void:
	_flow = state
	refresh_music()


func _on_life_started() -> void:
	_alarm = Hourglass.is_alarm()
	_gamble_open.clear()
	_last_tick_s = -1
	_last_sand = Hourglass.sand
	_on_flow(FLOW_LIFE)


func _on_life_abandoned() -> void:
	stop_loop()
	_alarm = false
	_gamble_open.clear()


func _on_trap_hit(nest_id: int) -> void:
	var n := TrapSystem.nest(nest_id)
	var id := map.trap_fallback_sfx
	if n != null and n.schematic != null and n.schematic.trap != null:
		var candidate := StringName(map.trap_sfx_prefix + String(n.schematic.trap.id))
		if ResourceLoader.exists(map.sfx_path(candidate)):
			id = candidate
	play_sfx(id)


func _on_card_drawn(card_id: StringName, _index: int) -> void:
	var card := DB.card(card_id)
	var rare := card != null and card.rarity >= map.card_rare_min
	play_sfx(map.card_rare_sfx if rare else map.card_flip_sfx)


func _on_bet_placed(kind: StringName, _stake: float, _option: Variant, _chance: float, _mult: float) -> void:
	play_sfx(map.bet_place_sfx.get(kind, &""))


func _on_bet_resolved(kind: StringName, won: bool, _outcome: Dictionary) -> void:
	if map.bet_resolve_sfx.has(kind):
		var pair: PackedStringArray = map.bet_resolve_sfx[kind]
		play_sfx(StringName(pair[1] if won else pair[0]))
	else:
		play_sfx(map.win_sfx if won else map.lose_sfx)


## Glos demona: wariant 1..demon_speak_count z hasha linijki (ta sama linijka = ten sam glos; bez Rng,
## zeby dzwiek nie zmienial losowan rozgrywki).
func _on_demon_spoke(line_key: String) -> void:
	_demon_line = absi(hash(line_key)) % map.demon_speak_count + 1
	play_sfx(StringName("%s%d" % [map.demon_speak_prefix, _demon_line]))


func _on_sand_changed(sand: float) -> void:
	var delta := sand - _last_sand
	_last_sand = sand
	var reason := Hourglass.last_change_reason
	if not map.sand_silent_reasons.has(reason) and absf(delta) >= map.sand_sfx_min_delta:
		play_sfx(map.sand_gain_sfx if delta > 0.0 else map.sand_loss_sfx)
	if Hourglass.is_alarm() and not Hourglass.is_life_over():
		var s := ceili(sand)
		if s != _last_tick_s:
			if _last_tick_s != -1:
				play_sfx(map.tick_sfx)
			_last_tick_s = s
	else:
		_last_tick_s = -1


# --- Wewnetrzne ---

func _new_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = AudioBuses.MUSIC
	add_child(p)
	return p


func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	elif not _warned.has(path):
		_warned[path] = true
		if OS.is_debug_build() and not Save.is_running_tests():
			push_warning("Audio: brak pliku %s – cisza" % path)
	_streams[path] = s
	_apply_loop(path, s)
	return s


## Petle ustawiane w kodzie (bez zaleznosci od .import): muzyka OGG z map.music_loop_offset, SFX z map.looping_sfx.
func _apply_loop(path: String, s: AudioStream) -> void:
	var ogg := s as AudioStreamOggVorbis
	if ogg != null:
		var mid := StringName(path.get_file().get_basename())
		ogg.loop = not map.music_no_loop.has(mid)
		ogg.loop_offset = float(map.music_loop_offset.get(mid, 0.0))
		return
	var wav := s as AudioStreamWAV
	if wav != null and map.looping_sfx.has(StringName(path.get_file().get_basename())):
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)


func _signal_argc(sig: StringName) -> int:
	for info in Events.get_signal_list():
		if StringName(info.name) == sig:
			return (info.args as Array).size()
	return 0
