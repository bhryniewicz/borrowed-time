# Gotowe pola raportu konca zlecenia (decyzja autora 29.12.2026) – widok tylko je wypisuje, niczego nie sklada:
#   cleared_total  – wszystkie wyczyszczone demony: male stwory + mini-bossy + bossy (Run.kills liczy kazdego raz),
#   machines_total – Maszyny, ktore gracz mial w zleceniu: startowa + zbudowane (machines_built = bez startowej),
#   unlocked_items – odblokowania tego zlecenia: [{kind: person|floors|machine, id, name_key, args}] w tej kolejnosci,
#                    napis = tr(name_key).format(args); [] = nic nowego.
# Wola CharacterSystem.settle (ostatni krok rozliczenia), a po decyzji o premii – ShareGambleSystem.
extends RefCounted

const KIND_FLOORS := "floors"
const FLOORS_KEY := "UI_SUMMARY_FLOORS_FMT"


static func fill(summary: Dictionary) -> void:
	summary["cleared_total"] = int(summary.get("kills", 0))
	summary["machines_total"] = Run.machines.next_id - 1 if Run.machines != null else 0
	refresh_unlocks(summary)


## Decyzja o premii zmienia odblokowania z kursu – lista od nowa z pol summary.
static func refresh_unlocks(summary: Dictionary) -> void:
	var out: Array = []
	for id: Variant in summary.get("unlocks", []):
		out.append(_def_item(ShareTrackSystem.KIND_PERSON, str(id)))
	var floors: Dictionary = summary.get("unlocked_floors", {})
	if not floors.is_empty():
		out.append({"kind": KIND_FLOORS, "id": KIND_FLOORS, "name_key": FLOORS_KEY,
			"args": {"from": int(floors["from"]), "to": int(floors["to"])}})
	# Postacie z kursu sa juz w `unlocks` (CharacterSystem.check_unlocks).
	for u: Dictionary in summary.get("share_unlocks", []):
		if str(u["kind"]) != ShareTrackSystem.KIND_PERSON:
			out.append(_def_item(str(u["kind"]), str(u["id"])))
	summary["unlocked_items"] = out


static func _def_item(kind: String, id: String) -> Dictionary:
	var item := ShareTrackSystem.item_json({"kind": kind, "id": id})
	return {"kind": kind, "id": id, "name_key": str(item["name_key"]), "args": {}}
