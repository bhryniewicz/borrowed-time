# Rejestr danych gry (autoload DB). Laduje .tres z res://data/<rodzaj>/ przy starcie (DirAccess).
# W eksporcie pliki maja koncowke .remap – ladujemy przez ResourceLoader nazwe bez .remap.
# Testy dokladaja fixtures przez register() i sprzataja przez reload().
extends Node

const DATA_DIR := "res://data/"
## Rodzaje (= foldery w data/) ladowane przez DB.
const KINDS: Array[StringName] = [&"traps", &"parts", &"schematics", &"sins", &"victims", &"helpers", &"cards", &"envelopes", &"perks", &"gamble", &"sacrifice", &"tutorials"]

# rodzaj -> {id: Resource}
var _defs: Dictionary = {}


func _ready() -> void:
	reload()


## Laduje wszystko od nowa z data/ (usuwa wpisy z register()).
func reload() -> void:
	_defs.clear()
	for kind in KINDS:
		_defs[kind] = {}
		_load_dir(kind)


func _load_dir(kind: StringName) -> void:
	var dir_path := DATA_DIR + String(kind)
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for file in dir.get_files():
		var name := file.trim_suffix(".remap")
		if not name.ends_with(".tres"):
			continue
		var res := ResourceLoader.load(dir_path.path_join(name))
		if res == null:
			push_error("DB: nie moge wczytac %s/%s" % [dir_path, name])
			continue
		register(kind, res)


## Dodaje zasob do rejestru (id z pola `id`). Zdublowane id = blad, nowszy wygrywa.
func register(kind: StringName, res: Resource) -> void:
	var id: StringName = StringName(res.get("id")) if "id" in res else &""
	if id == &"":
		push_error("DB.register: zasob bez id (%s)" % res.resource_path)
		return
	var bucket: Dictionary = _defs.get_or_add(kind, {})
	if bucket.has(id) and bucket[id] != res:
		push_error("DB.register: zdublowane id '%s' w '%s'" % [id, kind])
	bucket[id] = res


## Zasob danego rodzaju albo null.
func get_def(kind: StringName, id: StringName) -> Resource:
	var bucket: Dictionary = _defs.get(kind, {})
	return bucket.get(id, null)


func has_def(kind: StringName, id: StringName) -> bool:
	return get_def(kind, id) != null


## Wszystkie zasoby rodzaju, posortowane po id (stala kolejnosc dla UI i testow).
func all(kind: StringName) -> Array:
	var bucket: Dictionary = _defs.get(kind, {})
	var ids: Array = bucket.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var out: Array = []
	for id: StringName in ids:
		out.append(bucket[id])
	return out


func trap(id: StringName) -> TrapDef:
	return get_def(&"traps", id) as TrapDef


func part(id: StringName) -> PartDef:
	return get_def(&"parts", id) as PartDef


func schematic(id: StringName) -> SchematicDef:
	return get_def(&"schematics", id) as SchematicDef


func card(id: StringName) -> FateCardDef:
	return get_def(&"cards", id) as FateCardDef


func envelope(id: StringName) -> EnvelopeDef:
	return get_def(&"envelopes", id) as EnvelopeDef


## M7: tabela hazardu (data/gamble/): &"wheel", &"demon_game".
func gamble_table(id: StringName) -> GambleTableDef:
	return get_def(&"gamble", id) as GambleTableDef


func perk(id: StringName) -> PerkDef:
	return get_def(&"perks", id) as PerkDef


## M8: czesc ciala Pokoju Ofiary (data/sacrifice/).
func sacrifice(id: StringName) -> SacrificeDef:
	return get_def(&"sacrifice", id) as SacrificeDef


## Perki siatki galezi (PerkDef.Branch) posortowane po tier, potem po id. M8: bez odnog (requires_perk) – patrz perk_extras.
func perks_in_branch(branch: int) -> Array[PerkDef]:
	var out: Array[PerkDef] = []
	for p: PerkDef in all(&"perks"):
		if p.branch == branch and not p.is_extra():
			out.append(p)
	out.sort_custom(func(a: PerkDef, b: PerkDef) -> bool: return a.tier < b.tier if a.tier != b.tier else String(a.id) < String(b.id))
	return out


## M8: odnogi spoza siatki 8 x 3 wymagajace danego perka (PerkDef.requires_perk), po id.
func perk_extras(parent_id: StringName) -> Array[PerkDef]:
	var out: Array[PerkDef] = []
	for p: PerkDef in all(&"perks"):
		if p.requires_perk == parent_id and parent_id != &"":
			out.append(p)
	return out
