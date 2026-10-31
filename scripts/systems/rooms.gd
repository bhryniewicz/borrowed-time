# Klucze i pomieszczenia (M8, KONCEPT §10, D-084). Klasa statyczna (bez autoloadu): stan w Meta.keys.
# Id pomieszczenia = id klucza. Kazde pomieszczenie ma jedna realna funkcje:
#   workshop   – etap 5 automatyzacji (AutomationSystem.is_stage_unlocked(STAGE_WORKSHOP))
#   chapel     – Pokoj Ofiary (SacrificeSystem)
#   trial_room – Sala Prob: tablica grzech x Proba i szanse dla kolejki (wiedza, bez bonusu)
#   archive    – Archiwum: Kronika (UI otwiera ChroniclePanel tylko po kluczu; zapis kart trwa zawsze)
# Specyfikacja: docs/mechaniki/rooms.md.
class_name Rooms
extends RefCounted

const WORKSHOP := &"workshop"
const CHAPEL := &"chapel"
const TRIAL_ROOM := &"trial_room"
const ARCHIVE := &"archive"
## Kolejnosc na liscie zakladki POMIESZCZENIA.
const ROOMS: Array[StringName] = [WORKSHOP, CHAPEL, TRIAL_ROOM, ARCHIVE]
## Teksty: nazwa pomieszczenia i opis jego funkcji (strings.csv).
const NAME_KEYS := {
	WORKSHOP: "ROOM_WORKSHOP", CHAPEL: "ROOM_CHAPEL", TRIAL_ROOM: "ROOM_TRIAL_ROOM", ARCHIVE: "ROOM_ARCHIVE",
}
const DESC_KEYS := {
	WORKSHOP: "ROOM_WORKSHOP_DESC", CHAPEL: "ROOM_CHAPEL_DESC", TRIAL_ROOM: "ROOM_TRIAL_ROOM_DESC", ARCHIVE: "ROOM_ARCHIVE_DESC",
}


static func is_room(room_id: StringName) -> bool:
	return ROOMS.has(room_id)


## Czy pomieszczenie otwarte (klucz w Meta.keys – trwaly, przezywa smierc i zapis).
static func is_unlocked(room_id: StringName) -> bool:
	return is_room(room_id) and Meta.has_key(room_id)


static func name_key(room_id: StringName) -> String:
	return String(NAME_KEYS.get(room_id, ""))


static func desc_key(room_id: StringName) -> String:
	return String(DESC_KEYS.get(room_id, ""))


## Skad klucz (napis „SKAD KLUCZ”): [{kind: &"perk"|&"card", id: StringName, name_key: String}],
## perki z grants_keys i karty z efektem UnlockKey(key_id), po id.
static func key_sources(room_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: PerkDef in DB.all(&"perks"):
		if p.grants_keys.has(room_id):
			out.append({"kind": &"perk", "id": p.id, "name_key": p.name_key})
	for c: FateCardDef in DB.all(&"cards"):
		var e := c.effect as UnlockKey
		if e != null and e.key_id == room_id:
			out.append({"kind": &"card", "id": c.id, "name_key": c.name_key})
	return out


## Sala Prob: tablica dopasowan grzech x Proba. Bez klucza = [] (funkcja zablokowana).
## Wiersze: {trap_id, sin_id, chance (0..1, ResolveSystem.base_trial_chance), sin_match: bool}, po trap_id, potem sin_id.
static func trial_room_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_unlocked(TRIAL_ROOM):
		return out
	for t: TrapDef in DB.all(&"traps"):
		if t.kind != TrapDef.Kind.TRIAL:
			continue
		for s: SinDef in DB.all(&"sins"):
			out.append({
				"trap_id": t.id,
				"sin_id": s.id,
				"chance": ResolveSystem.base_trial_chance(t.id, s.id),
				"sin_match": ResolveSystem.is_survival_match(t.id, s.id),
			})
	return out


## Sala Prob: szanse ofiar z kolejki w zbudowanych Probach (przed HELP/HINDER). Bez klucza = [].
## Wiersze: {victim_id, sin_id, nest_id, trap_id, chance, sin_match}.
static func queue_trial_preview() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_unlocked(TRIAL_ROOM):
		return out
	for v: Dictionary in Run.queue:
		var sin_id := StringName(v.get("sin", &""))
		for n: NestState in Run.nests:
			if not n.has_trap() or n.trap().kind != TrapDef.Kind.TRIAL:
				continue
			var t := n.trap()
			out.append({
				"victim_id": StringName(v.get("id", &"")),
				"sin_id": sin_id,
				"nest_id": n.id,
				"trap_id": t.id,
				"chance": ResolveSystem.base_trial_chance_for(t, sin_id),
				"sin_match": ResolveSystem.is_survival_match_for(t, sin_id),
			})
	return out
