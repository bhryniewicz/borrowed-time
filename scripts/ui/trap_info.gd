# TrapInfo – pola pułapki na druku budowy (MachinePermit) i na karcie stojącej sztuki (MachineSheet): tylko te, które
# dana pułapka ma. Liczby z `TrapSystem.def_json` (przed budową) albo z wpisu `machines` snapshotu (z kryształami
# i premiami sąsiadów); nic nie liczy. Wiersz: [podpis, wartość, ikony przed wartością].
class_name TrapInfo
extends RefCounted

## Efekty z polem `power` → jak je zapisać: % ze znakiem, % bez znaku, liczba punktów.
const POWER := {
	&"chain": "%s%%", &"weaken_all": "+%s%%", &"buff_neighbors": "+%s%%", &"shield_neighbors": "%s%%", &"slow": "%s%%",
	&"execute": "%s%%", &"stacking_buff": "+%s%%", &"repair_neighbors": "+%s",
}
const FLAT: Array[StringName] = [&"repair_neighbors"]  # power w punktach, nie w ułamku
const COUNTED: Array[StringName] = [&"single", &"chain", &"beam", &"hold", &"execute"]
const WHOLE_HALL: Array[StringName] = [&"burn_all", &"weaken_all", &"slow"]


static func rows(d: MachineDef, n: Dictionary) -> Array:
	var out := [[_t("UI_TRAP_ROLE"), _t("UI_TRAP_ROLE_%s" % String(d.role).to_upper()), []]]
	if d.damage > 0.0:
		out.append([_t("UI_TRAP_DAMAGE"), _num(n.get("damage", d.damage), "int"), []])
	var every := float(n.get("interval_s", d.work_time_s))
	out.append([_t("UI_TRAP_EVERY"), _seconds(every) if every > 0.0 else _t("UI_TRAP_ALWAYS"), []])
	out.append([_t("UI_TRAP_TARGET"), _target(d, n), []])
	if d.power > 0.0:
		var v := _num(n.get("power", d.power), "num" if FLAT.has(d.effect) else "pct")
		out.append([_t("UI_TRAP_POWER_%s" % String(d.effect).to_upper()), str(POWER[d.effect]) % v, []])
	elif d.damage <= 0.0:  # efekt bez liczby: ściąga stwory, dzieli ciosy, trzyma, chroni
		out.append([_t("UI_TRAP_EFFECT"), _t("UI_TRAP_DOES_%s" % String(d.effect).to_upper()), []])
	if d.effect_s > 0.0:
		out.append([_t("UI_TRAP_LASTS"), _seconds(float(n.get("effect_s", d.effect_s))), []])
	if d.souls > 0:
		out.append([_t("UI_TRAP_SOULS"), "+%d" % d.souls, [&"icon_soul"]])
	var hp_max := int(n.get("hp_max", 0))
	if hp_max > 0:
		out.append([_t("UI_TRAP_LIFE"), "%d / %d" % [int(n["hp"]), hp_max] if n.has("hp") else str(hp_max), []])
	return out


static func _target(d: MachineDef, n: Dictionary) -> String:
	var count := int(n.get("targets", d.targets))
	if COUNTED.has(d.effect):
		return _t("UI_TRAP_AT_ONE") if count == 1 else _t("UI_TRAP_AT_MANY_FMT").format({"n": count})
	if WHOLE_HALL.has(d.effect):
		return _t("UI_TRAP_AT_HALL")
	if d.effect == &"splash":
		return _t("UI_TRAP_AT_GROUP")
	if d.effect == &"stacking_buff":
		return _t("UI_TRAP_AT_TRAPS")
	var reach := int(n.get("reach", d.reach))
	return _t("UI_TRAP_AT_NEAR") if reach == 1 else _t("UI_TRAP_AT_REACH_FMT").format({"n": reach})


static func _seconds(s: float) -> String:
	return _t("UI_MSHEET_SECONDS_FMT").format({"s": _num(s, "num")})


static func _num(v: Variant, format: String) -> String:
	return TextFmt.fmt(v, format)


static func _t(key: String) -> String:
	return TranslationServer.translate(key)
