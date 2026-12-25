# Zrzut kontrolny Maszyn v5/v6 (Grafik, 19.11.2026; tools/art/machines_v6.py): Piwnica z Maszynami (budowa za darmo
# przez MachineSystem – tylko sonda wizualna, bez zapisu). Wygląd zależy wyłącznie
# od manifestu: po `machines_v6.py revert` ta sama sonda pokazuje v3.
# Użycie: godot --path . res://tests/scenes/machines_v5_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- [--state=cellar|work|kill] [--defs=a,b,c] [--helpers] [--filter=linear|nearest]
#   [--motion=reduced] [--wait=S]
# --helpers: Kat/Spowiednik przy pierwszych Maszynach; --filter: nadpisuje `floor_filter` wpisów v6 w pamięci
# (porównanie Nearest/Linear ×floor_scale bez zmiany manifestu).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WAVE_S := 6.0
const DEFS := [&"fear_condenser", &"soul_separator", &"resonance_cage", &"ecto_still", &"penance_clock",
	&"salt_pump", &"exorcism_bell", &"sigil_projector", &"seal_generator", &"sacred_light", &"mist_compressor"]

var _state := "cellar"
var _defs: Array = DEFS
var _helpers := false
var _wait := 0.0  # --wait=S: ile sekund fali minęło przed zrzutem (domyślnie WAVE_S)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--defs="):  # np. --defs=sacred_light,seal_generator (posadzka mieści nie wszystkie)
			_defs = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> StringName: return StringName(x))
		elif a.begins_with("--wait="):
			_wait = float(a.get_slice("=", 1))
		elif a == "--helpers":
			_helpers = true
		elif a.begins_with("--filter="):
			for d: StringName in DEFS:
				var e := UiAssets.entry((DB.machine(d) as MachineDef).art_id)
				if e.has("floor_filter"):
					e["floor_filter"] = a.get_slice("=", 1)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.slots_total = 99
	for d: StringName in _defs:
		Run.machines.build(d, true)
	if _helpers:
		var ms: Array = Run.snapshot()["machines"]
		for i in mini(4, ms.size()):
			var h := Run.helpers.add(&"executioner" if i % 2 == 0 else &"confessor", &"probe")
			_decide(&"helper_assign", {"helper": h.id, "machine": int(ms[i]["id"])})
	if _state in ["work", "kill"]:  # pułapki ładują się i biją; kill – stwory giną od pierwszego ciosu (D270: bez plam)
		await get_tree().process_frame
		GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
		for i in ceili(_wait if _wait > 0.0 else WAVE_S):
			GameAPI.advance(DB.balance.s_to_ticks(1.0))
			await get_tree().process_frame
		if _state == "kill":
			for v: VictimSystem.VictimInst in Run.chute.waiting():
				TrapSystem.set_hp(v, 1.0)


func _decide(id: StringName, params := {}) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			var p: Dictionary = a["params"].duplicate()
			p.merge(params, true)
			GameAPI.decide({"id": id, "params": p})
			return
