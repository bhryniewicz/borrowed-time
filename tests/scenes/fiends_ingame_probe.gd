# Pokaz demonów W GRZE (Grafik, 20.12.2026): prawdziwa gra (main.tscn, panel boczny, HUD), na pierścieniach
# zestawy po 4 postacie przez ten sam widok `Damned` co ofiary (z pętlą stania `<art>_idle`). W każdym zestawie
# jedna zwykła ofiara (medium / Kapłan) dla skali. Sukkub = prawdziwa ofiara special_succubus (poświata + łup).
# Demony nie mają definicji ofiar: sonda dokłada W PAMIĘCI tymczasowe VictimDef (kopia `medium` z art_id demona,
# weight_share 0) do DB.defs – bez plików w data/victims i bez zmian logiki. Bez zapisu Meta.
# Użycie:
#   zrzut zestawu: godot --path . res://tests/scenes/fiends_ingame_probe.tscn -- --set=N --shot=<out>.png
#   film (wszystkie): godot --path . res://tests/scenes/fiends_ingame_probe.tscn --write-movie X.avi --fixed-fps 60
#   druga paczka (20.12, demony v2 – Paleta 1, `fiend2_*` z art/v3/cut_fiends_v2_proba.py --install): dodaj `--pack=v2`
#   (7 zestawów: 3 demony + ofiara medium/Kapłan; szerokie – Bestia 1, Upadły, Lucyfer – MIĘDZY sąsiadami).
# Powitalny dymek demona sonda zamyka akcją `dismiss_speech` (jak klik gracza), a ramkę podpowiedzi samouczka
# (`TutorialHint`) ukrywa przezroczystością – żeby nie zasłaniały postaci.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SET_S := 4.5
const SHOT_AFTER_S := 3.0
const FIENDS: Array = [
	&"special_succubus", &"fiend_whelp", &"fiend_stalker",
	&"fiend_brute", &"fiend_matron", &"fiend_imp_1",
	&"fiend_imp_2", &"fiend_imp_3", &"fiend_imp_4",
	&"fiend_demon_1", &"fiend_demon_2", &"fiend_demon_3",
	&"fiend_devil_1", &"fiend_devil_2", &"fiend_devil_3",
	&"fiend_archdevil_1", &"fiend_archdevil_2", &"fiend_archdevil_3",
	&"fiend_prince_1", &"fiend_prince_2", &"fiend_prince_3",
	&"fiend_lucifer",
]

## Paczka v2: kolejność = pierścienie od lewej (summon wypełnia pierścienie po kolei).
const SETS_V2: Array = [
	[&"fiend2_sin_1", &"fiend2_sin_2", &"medium", &"fiend2_sin_3"],
	[&"fiend2_demon_1", &"special_priest", &"fiend2_demon_2", &"fiend2_demon_3"],
	[&"medium", &"fiend2_devil_1", &"fiend2_devil_2", &"fiend2_archdevil"],
	[&"fiend2_nightmare_1", &"fiend2_nightmare_2", &"fiend2_nightmare_3", &"special_priest"],
	[&"fiend2_beast_2", &"fiend2_beast_1", &"medium", &"fiend2_lord_1"],
	[&"fiend2_lord_2", &"fiend2_fallen", &"special_priest", &"fiend2_prince_1"],
	[&"medium", &"fiend2_lucifer", &"fiend2_prince_2", &"special_priest"],
]

var sets: Array = []
var _pack := ""
var _t := 0.0
var _set := -1
var _only := -1
var _shot := ""
var _shot_done := false


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			_only = int(a.get_slice("=", 1)) - 1
		elif a.begins_with("--pack="):
			_pack = a.get_slice("=", 1)
		elif a.begins_with("--shot="):
			_shot = a.get_slice("=", 1)
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	_build_sets()
	add_child(MAIN.instantiate())
	_setup.call_deferred()


## Zestawy: 3 postacie + zwykła ofiara (na zmianę medium / Kapłan), ofiara wstawiana na różne miejsca.
func _build_sets() -> void:
	if _pack == "v2":
		sets = SETS_V2.duplicate(true)
		return
	var refs: Array = [&"medium", &"special_priest"]
	var i := 0
	var n := 0
	while i < FIENDS.size():
		var s: Array = []
		for k in 3:
			if i < FIENDS.size():
				s.append(FIENDS[i])
				i += 1
		# niepełny ostatni zestaw (Lucyfer): ofiara na początku, żeby Lucyfer stał MIĘDZY sąsiadami (test kolizji)
		s.insert(0 if s.size() < 3 else n % 4, refs[n % 2])
		sets.append(s)
		n += 1


## Tymczasowa definicja ofiary dla demona (tylko w pamięci sondy).
func _temp_def(art: StringName) -> void:
	var bucket: Dictionary = DB.defs.get(&"victims", {})
	if bucket.has(art):
		return
	var d := (DB.victim(&"medium") as VictimDef).duplicate() as VictimDef
	d.id = art
	d.art_id = art
	d.weight_share = 0.0
	d.is_rare = false
	d.glow = false
	bucket[art] = d


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	for s: Array in sets:
		for w: StringName in s:
			if String(w).begins_with("fiend"):
				_temp_def(w)
	if _only >= 0:
		_set = clampi(_only, 0, sets.size() - 1) - 1
	_next()


func _next() -> void:
	_set = (_set + 1) % sets.size()
	print("fiends_ingame_probe: set %d = %s" % [_set + 1, sets[_set]])
	for w: StringName in sets[_set]:
		Run.chute.summon(w, 1.0, &"probe")
	Run.chute.shuffle_rings(&"probe")
	Meta.tutorial_flags = {}


func _process(delta: float) -> void:
	if _set < 0:
		return
	_t += delta
	if Run.demon != null and not Run.demon.current.is_empty():
		GameAPI.decide({"id": &"dismiss_speech", "params": {}})
	_hide_hints(self)
	if _only >= 0:
		if _shot != "" and not _shot_done and _t >= SHOT_AFTER_S:
			_shot_done = true
			get_viewport().get_texture().get_image().save_png(_shot)
			print("fiends_ingame_probe: shot -> ", _shot)
			get_tree().quit()
		return
	if _t >= SET_S:
		_t -= SET_S
		_next()


func _hide_hints(n: Node) -> void:
	for c: Node in n.get_children():
		if c is TutorialHint:
			(c as Control).modulate = Color(1, 1, 1, 0)
		else:
			_hide_hints(c)
