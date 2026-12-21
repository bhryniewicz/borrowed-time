# Zrzuty kontrolne demona v7 „Zawoalowany” (Grafik, 10.11.2026): miejsca z demonem w fazie 1–3 i w trybie krwi
# ograniczonej – w prawdziwej grze (main.tscn). Faza: etap Niepokoju ustawiony tylko w tej scenie (fixture jak
# Run.earn w innych probe; mapowanie etap → faza robi DemonSystem z balance.json → demon.phase_by_stage).
# Użycie: godot --path . res://tests/scenes/demon_v7_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 10 -- --state=<stan> [--phase=1|2|3] [--motion=reduced] [--hint[=close]]
# --hint: po otwarciu stanu podpowiedź samouczka na klepsydrę Piwnicy (cel przykryty nakładką → bez ramki);
#   --hint=close: potem `close_screen` – odłożona ramka wraca nad klepsydrą.
# --notut: bez samouczka (Settings.tutorial_skip) – zrzut Piwnicy bez okna samouczka.
# Stany: cellar_say (komentarz demona – od 21.12 dymek go NIE pokazuje),
#   cellar_tut (kwestia samouczka w dymku), counter (Lada), backroom (Zaplecze), alembic, build (Warsztat),
#   offer (oferta schematu – cała postać), scene (Scena Demona, krok 1, widok z fazą), summary (Koniec życia).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SCENE := preload("res://scenes/screens/demon_scene/demon_scene.tscn")

var _state := "cellar_say"
var _phase := 1
var _hint := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--phase="):
			_phase = clampi(int(a.get_slice("=", 1)), 1, 3)
		elif a.begins_with("--hint"):
			_hint = a.get_slice("=", 1) if a.contains("=") else "on"
		elif a == "--notut":
			Settings.tutorial_skip = true
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Settings.persist = false
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 300, &"probe")
	_set_phase()
	await _wait(0.4)
	match _state:
		"cellar_say":
			Run.demon.say(&"tutorial", "TUT_FIRST_KEY", 30.0)  # 21.12.2026: demon mowi tylko w samouczku
		"cellar_tut":
			Run.demon.clear()
			Run.demon.say(&"tutorial", "TUT_FIRST_DEATH", 30.0)
		"counter":
			_d("open_counter")
		"backroom":
			_d("open_backroom")
		"alembic":
			_d("open_room", {"room": "alembic"})
		"build":
			_d("debug_buy_schematics")
			_d("open_build")
		"offer":
			Run.schematics.grant(&"sand_cage", &"debug")
			Run.schematics.grant(&"glass_walk", &"debug")
			Run.schematics.grant(&"iron_maiden", &"debug")
			Run.schematics.progress[&"penance"] = {"victims": 30, "loot": 0}
			Run.schematics.make_offer()
			await _wait(0.1)
			_d("open_offer")
		"scene":
			var layer := CanvasLayer.new()
			layer.layer = 40
			add_child(layer)
			var sc := SCENE.instantiate() as DemonSceneScreen
			sc.set_view({"step": 1, "steps": 3, "threshold": 100, "line_key": "DEMON_SCENE_1",
				"line_args": {"threshold": 100, "cut": 10, "pct": 10}, "years_from": 100, "years_to": 90,
				"demon_phase": _phase})
			layer.add_child(sc)
		"summary":
			Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
			GameAPI.advance(DB.balance.s_to_ticks(400.0))
	if _hint != "":
		await _wait(0.5)
		EventBus.emit(&"tutorial_hint", {"flag": "PROBE", "target": "hourglass", "ttl_s": 30.0})
		if _hint == "close":
			await _wait(0.4)
			_d("close_screen")


## Etap Niepokoju dający fazę (balance.json → demon.phase_by_stage) – pierwszy pasujący indeks.
func _set_phase() -> void:
	var table: Array = DB.balance.get_value("demon.phase_by_stage", [])
	for i in table.size():
		if int(table[i]) == _phase:
			Run.years_sys.unrest_stage = i
			return


func _d(id: String, params := {}) -> Dictionary:
	var r := GameAPI.decide({"id": id, "params": params})
	if not bool(r.get("ok", false)):
		push_warning("probe: %s %s -> %s" % [id, params, r.get("reason", "")])
	return r


func _first(id: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			return a
	return {}


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
