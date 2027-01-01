# Wygląd ataku Maszyny: data/machine_attack_fx/<id Maszyny>.json, a czego w nim nie ma – z pliku klasy
# data/machine_attack_fx/<family>.json. Bez obu plików zostaje stary efekt (TrapFx). Opis pól i kontrakt:
# art/v3/three/machine_attacks/README.md.
extends RefCounted

const DIR := "res://data/machine_attack_fx/"
const SCRIPTS := "res://scripts/ui/machine_attacks/"
const PARTS: Array[StringName] = [&"strike", &"kill", &"aura"]
const KINDS: Array[String] = ["place", "fly", "span", "beam", "script"]
const EACH: Array[String] = ["target", "cast"]
const POINTS: Array[String] = ["muzzle", "base", "body", "chest", "feet", "head", "prev"]
const LAYERS: Array[String] = ["ground", "back", "over"]
const NEEDS: Array[String] = ["texture", "frame_w", "frame_h", "frames", "fps", "anchor", "still", "filter"]

static var _cache: Dictionary = {}


## {tapes, strike [kroki], kill [kroki], aura {every_s, targets, steps}}; {} = nic własnego.
static func of(machine: String, family: String) -> Dictionary:
	var key := "%s/%s" % [machine, family]
	if not _cache.has(key):
		var out := read(family)
		var own := read(machine)
		var tapes: Dictionary = (out.get("tapes", {}) as Dictionary).merged(own.get("tapes", {}), true)
		out.merge(own, true)
		out["tapes"] = tapes
		_cache[key] = out
	return _cache[key]


static func has_part(machine: String, family: String, part: StringName) -> bool:
	return of(machine, family).has(String(part))


static func common(key: String) -> float:
	return float(read("_wspolne").get(key, 0.0))


static func read(id: String) -> Dictionary:
	if not _cache.has(id):
		var path := DIR + id + ".json"
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
		if not d is Dictionary:
			push_warning("machine_attack_fx: nieczytelny %s" % path)
			d = {}
		_cache[id] = d
	return (_cache[id] as Dictionary).duplicate()


## Testy: podstawiony plik; {} zdejmuje podstawienie (i resztę pamięci).
static func put(id: String, cfg: Dictionary) -> void:
	_cache.clear()
	if not cfg.is_empty():
		_cache[id] = cfg


static func tape_names(step: Dictionary) -> Array:
	var t: Variant = step.get("tape", [])
	var out: Array = t if t is Array else [t]
	return out + ([step["tip"]] if step.has("tip") else [])


## Błędy jednego pliku (test_machine_attacks.gd).
static func problems(cfg: Dictionary, tapes: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for n: String in cfg.get("tapes", {}):
		_check_tape(out, n, cfg["tapes"][n])
	for part: StringName in PARTS:
		if not cfg.has(String(part)):
			continue
		var steps: Array = cfg["aura"].get("steps", []) if part == &"aura" else cfg[String(part)]
		if part == &"aura" and float(cfg["aura"].get("every_s", 0.0)) <= 0.0:
			out.append("aura: every_s > 0")
		if steps.is_empty():
			out.append("%s: brak kroków" % part)
		for i in steps.size():
			_check_step(out, "%s[%d]" % [part, i], steps[i], tapes, part == &"strike")
	return out


static func _check_tape(out: PackedStringArray, n: String, t: Dictionary) -> void:
	for k in NEEDS:
		if not t.has(k):
			out.append("taśma %s: brak pola %s" % [n, k])
			return
	if not ResourceLoader.exists(str(t["texture"])):
		out.append("taśma %s: brak pliku %s" % [n, t["texture"]])
		return
	var cols := int(t.get("cols", t["frames"]))
	var want := Vector2(float(t["frame_w"]) * cols, float(t["frame_h"]) * ceilf(float(t["frames"]) / cols))
	var got := (load(str(t["texture"])) as Texture2D).get_size()
	if got != want:
		out.append("taśma %s: plik %s, z pól wychodzi %s" % [n, got, want])


static func _check_step(out: PackedStringArray, at: String, s: Dictionary, tapes: Dictionary, strike: bool) -> void:
	var kind := str(s.get("kind", ""))
	if not KINDS.has(kind):
		out.append("%s: kind „%s”" % [at, kind])
		return
	if not EACH.has(str(s.get("each", "target"))) or not LAYERS.has(str(s.get("layer", "over"))):
		out.append("%s: each albo layer" % at)
	if kind == "script":
		if not ResourceLoader.exists(SCRIPTS + str(s.get("script", "")) + ".gd"):
			out.append("%s: brak skryptu" % at)
		return
	if tape_names(s).is_empty():
		out.append("%s: brak tape" % at)
	for n: Variant in tape_names(s):
		if not tapes.has(str(n)):
			out.append("%s: nieznana taśma %s" % [at, n])
	for k: String in ["at", "from", "to"]:
		if s.has(k) and not POINTS.has(str(s[k])):
			out.append("%s: punkt %s" % [at, s[k]])
	if kind == "fly" and float(s.get("time_s", 0.0)) <= 0.0:
		out.append("%s: time_s > 0" % at)
	var lag := float(s.get("delay_s", 0.0)) + float(s.get("time_s", s.get("grow_s", 0.0)))
	if strike and not bool(s.get("after", false)) and lag > common("max_lag_s"):
		out.append("%s: dotyk po %.2f s, a obrażenia padają od razu (albo after: true)" % [at, lag])
