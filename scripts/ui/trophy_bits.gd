# Klocki Trofeów (M7): rodzaj z data/trophies.json (DB.trophy_kind), grafika wg rodzaju/wyglądu ofiary, nazwa
# i tekst efektu spalenia (TextFmt z desc_args – liczby z danych), wariant krwi (`_reduced`), odczyt stanu
# `run.trophies` ze snapshotu. Nic nie liczy – Hakownia, ROOMS, TrophyPop i HUD biorą stąd te same teksty.
class_name TrophyBits
extends RefCounted


## Stan Trofeów ze snapshotu (`run.trophies`, M7 – Q-135); brak pola → {} (pusty stan, faza A).
static func state() -> Dictionary:
	if not Run.is_alive:
		return {}
	var t: Variant = Run.snapshot().get("trophies", {})
	return t if t is Dictionary else {}


static func kind_def(kind: String) -> Dictionary:
	return DB.trophy_kind(StringName(kind)) if kind != "" else {}


## Grafika Trofeum: `art_id` instancji (wariant wg wyglądu ofiary) → `art_id` rodzaju → ząb; krew ograniczona →
## `<id>_reduced`, gdy jest w manifeście (F4).
static func art(t: Dictionary) -> StringName:
	var d := kind_def(str(t.get("kind", "")))
	var id := str(t.get("art_id", ""))
	if id == "":
		var by_look: Dictionary = d.get("art_by_look", {})
		id = str(by_look.get(str(t.get("look", "")), d.get("art_id", "trophy_tooth")))
	return UiAssets.blood_variant(StringName(id))


static func name_of(t: Dictionary) -> String:
	var d := kind_def(str(t.get("kind", "")))
	return TranslationServer.translate(str(d.get("name_key", t.get("name_key", "UI_TRAY"))))


## Efekt spalenia słownie i liczbą (`TROPHY_<KIND>_EFFECT` z desc_args). Piasek Pieca (`{sand}`) – z podglądu po
## limicie C3 (P-050 A, F9): `pv` = `burn_preview` / preview akcji / payload `trophy_burnt` (te same pola); bez `pv`
## – `t.burn_preview`. Ucięty limitem → dopisek ` · CAP`.
static func effect_of(t: Dictionary, pv: Variant = null) -> String:
	var d := kind_def(str(t.get("kind", "")))
	if d.is_empty():
		return ""
	var p := preview(t, pv)
	var spec: Variant = d.get("desc_args", {})
	if not has_sand(p) or not spec is Dictionary or not (spec as Dictionary).has("sand"):
		return TextFmt.text(d)
	var a := TextFmt.args(spec, d)
	a["sand"] = TextFmt.fmt(p.get("sand_s", 0.0), "mmss")
	return TranslationServer.translate(str(d.get("desc_key", ""))).format(a) + cap_tag(p)


## Podgląd piasku spalenia: jawny `pv` albo `t.burn_preview` ({} gdy brak).
static func preview(t: Dictionary, pv: Variant = null) -> Dictionary:
	if pv is Dictionary and not (pv as Dictionary).is_empty():
		return pv
	var b: Variant = t.get("burn_preview", {})
	return b if b is Dictionary else {}


## Spalenie daje piasek (podgląd ma `sand_requested_s` > 0).
static func has_sand(pv: Dictionary) -> bool:
	return float(pv.get("sand_requested_s", 0.0)) > 0.0


## Piasek spalenia po limicie: `+0:15` / `+0:07 · CAP` (`sand_s`, `sand_capped`).
static func sand_text(pv: Dictionary) -> String:
	return "+" + TextFmt.fmt(pv.get("sand_s", 0.0), "mmss") + cap_tag(pv)


## ` · CAP`, gdy limit zabójstw ucina piasek spalenia ("" w przeciwnym razie).
static func cap_tag(pv: Dictionary) -> String:
	return " · " + TranslationServer.translate("UI_BURN_CAP") if bool(pv.get("sand_capped", false)) else ""


## Pierwszy podgląd piasku z tacy, potem z Haków ({} – nic do spalenia; plakietka Pieca).
static func first_preview(st: Dictionary) -> Dictionary:
	for k in ["tray", "hung"]:
		for t: Variant in st.get(k, []):
			if t is Dictionary and has_sand(preview(t)):
				return preview(t)
	return {}


## Reszta limitu zabójstw (`kill_cap_left_s` / `kill_cap_s` ze snapshotu); `burn_kill_capped` false → {}.
static func kill_cap(st: Dictionary) -> Dictionary:
	if not bool(st.get("burn_kill_capped", false)):
		return {}
	return {"left": float(st.get("kill_cap_left_s", 0.0)), "cap": float(st.get("kill_cap_s", 0.0))}


static func is_special(t: Dictionary) -> bool:
	if t.has("special"):
		return bool(t["special"])
	return bool(kind_def(str(t.get("kind", ""))).get("special", false))


static func can_hang(t: Dictionary) -> bool:
	if t.has("hang"):
		return bool(t["hang"])
	return bool(kind_def(str(t.get("kind", ""))).get("hang", true))


## Skąd Trofeum: `CLOCKMAKER · SAND CAGE` (klucze nazw ofiary i Maszyny w instancji – Q-135).
static func from_of(t: Dictionary) -> String:
	var parts: Array[String] = []
	for k in ["from_victim_key", "from_machine_key"]:
		var key := str(t.get(k, ""))
		if key != "":
			parts.append(TranslationServer.translate(key))
	return " · ".join(parts)
