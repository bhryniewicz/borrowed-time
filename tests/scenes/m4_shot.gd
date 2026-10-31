# Scena do zrzutow M4 (regresja wizualna, nie test GUT): zakladka KOPERTY z szansami, Koperta przed
# odkryciem z zapowiedzia rzadkiej, odkryte karty (7 ramek, holo, klatwa), reka 3/3 + card_lost,
# reka w Piwnicy z Paktem i klatwa tempa, Kronika.
# Uzycie: godot --path . res://tests/scenes/m4_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 8
extends Node

## "tab" – zakladka KOPERTY (Krew 12: Szara do kupienia, Czerwona zablokowana); "rare" – Koperta otwarta,
## pierwsza karta odkryta, nastepna rzadka (zapowiedz); "frames" – 7 odkrytych kart, rzadkosci 1..7;
## "lost" – reka 3/3, odkrycie Karty Ofiary -> card_lost; "hand" – Piwnica: reka, Pakt, klatwa ×2,
## okienko karty; "chronicle" – Kronika z kilkoma kartami.
@export var mode: String = "tab"
@export var seed_value: int = 7


func _ready() -> void:
	# LifeSystem startuje zycie odroczone (M5) – czekamy klatke, zeby nie skasowal ustawionego stanu.
	await get_tree().process_frame
	Rng.set_seed(seed_value)
	Hourglass.add_sand(900.0, &"shot")
	match mode:
		"tab":
			Run.blood = 12
			_tab()
		"rare":
			_open(&"red", [&"parts_two_chains", &"key_workshop", &"curse_double_fall"], 1)
		"frames":
			_open(&"wax", [&"time_handful", &"parts_wire_coil", &"schem_trapdoor_2", &"victim_glutton",
				&"curse_bleeding_glass", &"key_archive", &"key_workshop"], 7)
		"lost":
			Run.hand.append_array([&"pact_blood_oath", &"victim_wrathful", &"victim_greedy"])
			Events.hand_changed.emit()
			_open(&"grey", [&"time_handful", &"victim_glutton", &"parts_two_chains"], 2)
		"hand":
			Run.hand.append_array([&"pact_three_verdicts", &"victim_wrathful", &"pact_blood_oath"])
			Events.hand_changed.emit()
			EnvelopeSystem.use_card(0)
			_open(&"grey", [&"curse_double_fall"], 1)
			EnvelopeSystem.close()
			Run.hand.append(&"victim_glutton")
			Events.hand_changed.emit()
			_open_popup.call_deferred()
		"chronicle":
			Meta.add_key(&"archive")  # M8: Kronika lezy w Archiwum
			for id: StringName in [&"time_handful", &"curse_double_fall", &"key_workshop", &"victim_greedy",
					&"schem_pendulum_2", &"pact_blood_oath", &"parts_wire_coil"]:
				Meta.record_card(id)
			_tab()
			(get_node("Cellar/Chronicle") as ChroniclePanel).show_panel.call_deferred()


func _tab() -> void:
	(get_node("Cellar/Side/Tabs/Envelopes") as Button).button_pressed = true


## Otwiera Koperte i podmienia zakryte karty na zadana liste (deterministyczny zrzut), potem odkrywa `reveal`.
func _open(env: StringName, cards: Array, reveal: int) -> void:
	EnvelopeSystem.open(env)
	EnvelopeSystem._pending.clear()
	for c: StringName in cards:
		EnvelopeSystem._pending.append(c)
	Events.envelope_opened.emit(env, cards.size())
	for i in reveal:
		EnvelopeSystem.reveal_next()


func _open_popup() -> void:
	(get_node("Cellar/Scene/Hand/Cards") as HandView).open_popup(0)
