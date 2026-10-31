# Mapa dzwiekow (M9): sygnal Events -> SFX, sciezki plikow, przejscia muzyki. Plik: data/audio/audio_map.tres.
# Specyfikacja: docs/mechaniki/audio.md. Brak pliku dzwieku = cisza (Audio), nie blad danych.
class_name AudioMap
extends Resource

const EVENTS_SCRIPT := "res://scripts/autoload/events.gd"

@export var id: StringName = &"default"
## Katalogi i rozszerzenia: <sfx_dir>/<id><sfx_ext>, <music_dir>/<id><music_ext>.
@export var sfx_dir: String = "res://assets/sfx"
@export var sfx_ext: String = ".wav"
@export var music_dir: String = "res://assets/music"
@export var music_ext: String = ".ogg"
## Proste mapowanie: nazwa sygnalu Events -> id SFX (ladunek sygnalu pomijany).
@export var signal_sfx: Dictionary[StringName, StringName] = {}
## SFX z krwia/krzykiem: przy krwi ograniczonej grany jest <id>_reduced (nigdy wersja pelna).
@export var gore_sfx: Array[StringName] = [&"kill", &"sacrifice"]
## bet_placed: rodzaj zakladu -> SFX (np. roulette -> drum_spin).
@export var bet_place_sfx: Dictionary[StringName, StringName] = {}
## bet_resolved: rodzaj -> [SFX przegranej, SFX wygranej]; rodzaj spoza mapy -> lose_sfx / win_sfx.
@export var bet_resolve_sfx: Dictionary[StringName, PackedStringArray] = {}
@export var win_sfx: StringName = &"win"
@export var lose_sfx: StringName = &"lose"
## trap_hit: <trap_sfx_prefix><TrapDef.id>, gdy plik istnieje; inaczej trap_fallback_sfx.
@export var trap_sfx_prefix: String = "trap_"
@export var trap_fallback_sfx: StringName = &"build"
## card_drawn: rzadkosc >= card_rare_min -> card_rare_sfx, inaczej card_flip_sfx.
@export var card_flip_sfx: StringName = &"card_flip"
@export var card_rare_sfx: StringName = &"card_rare"
@export_range(1, 7) var card_rare_min: int = 4                 # ROBOCZE
## demon_spoke: kolejno <demon_speak_prefix>1..demon_speak_count (bez losowania – Rng zostaje dla rozgrywki).
@export var demon_speak_prefix: String = "demon_speak_"
@export_range(1, 9) var demon_speak_count: int = 3
## sand_changed: tykanie co pelna sekunde piasku w alarmie; zysk/strata piasku z progiem (bez odplywu).
@export var tick_sfx: StringName = &"tick"
@export var sand_gain_sfx: StringName = &"sand_gain"
@export var sand_loss_sfx: StringName = &"sand_loss"
@export_range(0.0, 600.0) var sand_sfx_min_delta: float = 5.0  # s piasku, ROBOCZE
## Powody zmian piasku bez dzwieku zysku/straty (Hourglass.last_change_reason).
@export var sand_silent_reasons: Array[StringName] = [&"drain", &"start_life", &"debug"]
## Ten sam SFX nie czesciej niz co tyle s (tykanie kola, seria kart).
@export_range(0.0, 2.0) var sfx_min_interval: float = 0.05      # ROBOCZE
@export_range(1, 32) var sfx_voices: int = 8                    # ROBOCZE
## SFX grane w petli na osobnym odtwarzaczu (alarm: do alarm_ended / konca zycia).
@export var looping_sfx: Array[StringName] = [&"alarm"]
## Muzyka: utwory bez petli (reszta zapetlona) i punkt powrotu petli w s (utwor -> offset), ustawiane w kodzie.
@export var music_no_loop: Array[StringName] = [&"intro"]
@export var music_loop_offset: Dictionary[StringName, float] = {}
## Przejscie miedzy utworami (crossfade), s.
@export_range(0.0, 10.0) var music_fade: float = 1.5            # ROBOCZE
## Muzyka: stan przeplywu / sytuacja -> id utworu.
@export var music_menu: StringName = &"menu"
@export var music_intro: StringName = &"intro"
@export var music_cellar: StringName = &"cellar"
@export var music_tension: StringName = &"tension"
@export var music_gamble: StringName = &"gamble"
@export var music_between_lives: StringName = &"between_lives"


func sfx_path(sfx_id: StringName) -> String:
	return sfx_dir.path_join(String(sfx_id) + sfx_ext)


func music_path(music_id: StringName) -> String:
	return music_dir.path_join(String(music_id) + music_ext)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	var ev := load(EVENTS_SCRIPT) as Script
	for sig: StringName in signal_sfx:
		if ev != null and not ev.has_script_signal(sig):
			out.append("signal_sfx: '%s' nie jest sygnalem Events" % sig)
		if signal_sfx[sig] == &"":
			out.append("signal_sfx: pusty SFX dla '%s'" % sig)
	for kind: StringName in bet_resolve_sfx:
		if bet_resolve_sfx[kind].size() != 2:
			out.append("bet_resolve_sfx['%s']: potrzebne 2 SFX [przegrana, wygrana]" % kind)
	if not DirAccess.dir_exists_absolute(sfx_dir):
		out.append("UWAGA: brak katalogu %s (cisza)" % sfx_dir)
	if not DirAccess.dir_exists_absolute(music_dir):
		out.append("UWAGA: brak katalogu %s (cisza)" % music_dir)
	return out
