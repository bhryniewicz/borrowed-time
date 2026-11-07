# Kajdany (data/shackles/<id>.tres; zawartosc – Projektant perkow, klasa – Mechanik). L4, D31, Q-166 (D83).
# Zwykle Kajdany: demon zaklada je przy progach Niepokoju (wybor 1 z 3 kart dobranych do profilu runu – tag).
# Ostatnie Kajdany (is_final): Scena Demona, bez wyboru – wg najwyzszego tagu profilu (targets_profile); nie da sie
# ich zapieczetowac ani zerwac. Efekty w formacie katalogu: [{"type": "<id z data/effects_catalog.json>", …}] – liczba
# albo sciezka balance.json (shackles.*) w polach liczbowych (EffectSystem.resolve_numbers). Zrodlo: shackle:<id>.
# Specyfikacja: docs/mechaniki/11_lata_kajdany_final.md §2.6–2.8, §5.
class_name ShackleDef
extends Resource

## Tagi profilu runu (RunProfile.TAGS) – kolejnosc = rozstrzyganie remisow.
const TAGS: Array[StringName] = [&"kill", &"spare", &"gamble", &"automation", &"time", &"economy"]
## Ostatnie Kajdany bez tagu >= style_min_share (Pekniety Klepsydra).
const TARGET_DEFAULT: StringName = &"default"

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Liczby w opisie (TextFmt): {nazwa: [zrodlo, format]}, np. {"v": ["@effects.0.value", "mult"]}.
@export var desc_args: Dictionary = {}
## kill / spare / gamble / automation / time / economy.
@export var tag: StringName = &"time"
@export var is_final: bool = false
## Ostatnie: top tag profilu, ktory trafiaja (TAGS albo "default"). Zwykle: puste.
@export var targets_profile: StringName = &""
@export var effects: Array[Dictionary] = []
## Ikona w data/assets.json (Grafik, Q-170): icon_shackle_<nazwa_en> / Ostatnie icon_final_<nazwa_en>
## (lista: docs/grafika/ekrany/shackles.md). UI szuka ikony po tym polu, nie po id.
@export var icon: StringName = &""
@export_multiline var note: String = ""


func source() -> StringName:
	return StringName("shackle:%s" % id)


func to_json() -> Dictionary:
	return {
		"id": String(id), "shackle": String(id), "name_key": name_key, "desc_key": desc_key,
		"desc_args": TextFmt.args(desc_args, self),
		"tag": String(tag), "is_final": is_final, "targets_profile": String(targets_profile),
		"icon": String(icon), "effects": effects.duplicate(true),
	}


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	if not TAGS.has(tag):
		out.append("tag '%s' spoza %s" % [tag, TAGS])
	if is_final and targets_profile != TARGET_DEFAULT and not TAGS.has(targets_profile):
		out.append("Ostatnie Kajdany: targets_profile '%s' spoza %s + default" % [targets_profile, TAGS])
	if not is_final and targets_profile != &"":
		out.append("UWAGA: targets_profile tylko dla Ostatnich (is_final)")
	if effects.is_empty():
		out.append("brak efektow")
	for e in effects:
		if not e.has("type"):
			out.append("efekt bez pola type: %s" % e)
	return out
