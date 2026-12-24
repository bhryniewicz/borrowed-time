# Kurs udzialow (decyzja autora 24.12.2026, zamiast Akt pracownika): Udzialy sa tylko zarabiane (Meta.scars = kurs
# laczny, nigdy nie maleje), a progi z data/share_track.json (DB.share_track) same odblokowuja zawartosc.
# Stan wylacznie w Meta (scars, shares_seen) – odblokowanie rzeczy = kurs >= prog, bez osobnej listy. Wyjatek:
# postacie maja tez Meta.characters_unlocked (stare zapisy, plansza) – dopisuje je CharacterSystem.check_unlocks()
# (warunek kind "shares" z progiem stad). Maszyny: schemat spoza kursu nie wypada w bonusie automatu.
class_name ShareTrackSystem
extends RefCounted

const KIND_MACHINE := "machine"
const KIND_PERSON := "person"
## Rodzaj odblokowania -> kategoria DB. Nowy rodzaj = wpis tutaj + czytelnik is_unlocked().
const CATEGORY := {KIND_MACHINE: &"machines", KIND_PERSON: &"characters"}
const KIND_KEY_FMT := "UI_SHARES_KIND_%s"
const DESC_KEY_FMT := "UI_SHARES_D_%s"
const PERSON_ICON_FMT := "char_glyph_%s"
const MAX_ITEMS := 3
const WHY_SEEN: StringName = &"nothing_new"


static func levels() -> Array:
	var l: Variant = DB.share_track.get("levels", [])
	return l if l is Array else []


static func unlocks_of(level: Dictionary) -> Array:
	var u: Variant = level.get("unlocks", [])
	return u if u is Array else []


## Prog rzeczy w lacznych Udzialach; -1 = nie ma jej na kursie (dostepna od poczatku).
static func threshold(kind: String, id: StringName) -> int:
	for l: Dictionary in levels():
		for u: Dictionary in unlocks_of(l):
			if str(u.get("kind", "")) == kind and str(u.get("id", "")) == String(id):
				return int(l.get("at", 0))
	return -1


static func is_unlocked(kind: String, id: StringName) -> bool:
	return Meta.scars >= threshold(kind, id)


## Rzeczy z progow przekroczonych miedzy `before` (bez) a `after` (wlacznie), kolejnosc kursu:
## [{kind, id, at, icon, name_key, desc_key}].
static func unlocks_between(before: int, after: int) -> Array:
	var out: Array = []
	for l: Dictionary in levels():
		var at := int(l.get("at", 0))
		if at > before and at <= after:
			for u: Dictionary in unlocks_of(l):
				out.append(item_json(u).merged({"at": at}))
	return out


## Jedyne naliczanie Udzialow: kurs w gore -> scars_changed; nowe rzeczy -> share_unlocks. Zwraca nowe odblokowania.
static func earn(amount: int, source: String) -> Array:
	if amount <= 0:
		return []
	var before := Meta.scars
	Meta.scars += amount
	EventBus.emit(&"scars_changed", {"delta": amount, "scars": Meta.scars, "source": source})
	var fresh := unlocks_between(before, Meta.scars)
	if not fresh.is_empty():
		EventBus.emit(&"share_unlocks", {"shares": Meta.scars, "before": before, "source": source, "unlocks": fresh})
	return fresh


## Ekran dorysowal linie do biezacego kursu (akcja share_track_seen).
static func mark_seen() -> Dictionary:
	Meta.shares_seen = Meta.scars
	Save.save_meta()
	EventBus.emit(&"share_track_seen", {"shares": Meta.scars})
	return {"seen": Meta.shares_seen}


static func item_json(u: Dictionary) -> Dictionary:
	var kind := str(u.get("kind", ""))
	var id := str(u.get("id", ""))
	var def := DB.get_def(CATEGORY.get(kind, &""), StringName(id))
	return {
		"id": id, "kind": kind,
		"icon": PERSON_ICON_FMT % id if kind == KIND_PERSON else (str(def.get(&"icon_id")) if def != null else ""),
		"name_key": str(def.get(&"name_key")) if def != null else "",
		"desc_key": DESC_KEY_FMT % id.to_upper(),
	}


## Dane ekranu (snapshot.share_track) w ksztalcie ShareTrackScreen.setup: {shares, seen, next_at, track: [{at, reached,
## items: [{id, kind, icon, name_key, desc_key, unlocked}]}]}; next_at = najblizszy prog z rzeczami (-1 = komplet).
static func to_json() -> Dictionary:
	var track: Array = []
	var next_at := -1
	for l: Dictionary in levels():
		var at := int(l.get("at", 0))
		var reached := Meta.scars >= at
		var items: Array = []
		for u: Dictionary in unlocks_of(l):
			items.append(item_json(u).merged({"unlocked": reached}))
		if next_at < 0 and not reached and not items.is_empty():
			next_at = at
		track.append({"at": at, "reached": reached, "items": items})
	return {"shares": Meta.scars, "seen": mini(Meta.shares_seen, Meta.scars), "next_at": next_at, "track": track}


## Akcje miedzy zyciami i w menu glownym: open/close_share_track (ekran), share_track_seen.
static func actions(out: Array[Dictionary]) -> void:
	var open := GameAPI.between_screen == GameAPI.SCREEN_SHARE_TRACK
	out.append(GameAPI._action(&"open_share_track", GameAPI.KIND_SCREEN, {}, {}, not open,
		GameAPI.WHY_SCREEN_OPEN if open else &"", "ACTION_OPEN_SHARE_TRACK"))
	out.append(GameAPI._action(&"close_share_track", GameAPI.KIND_SCREEN, {}, {}, open,
		&"" if open else GameAPI.WHY_NO_SCREEN, "ACTION_CLOSE_SHARE_TRACK"))
	var fresh := Meta.shares_seen < Meta.scars
	out.append(GameAPI._action(&"share_track_seen", GameAPI.KIND_SCREEN, {}, {}, fresh,
		&"" if fresh else WHY_SEEN, "ACTION_CONTINUE_UNLOCK"))


## Bledy data/share_track.json (DB.validate): progi rosnace > 0, do MAX_ITEMS rzeczy, znane rodzaje i definicje,
## bez powtorzen, ikony i klucze tekstow; kazda postac z warunkiem kind "shares" ma prog.
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if levels().is_empty():
		return ["share_track.json: brak poziomow"]
	var prev := 0
	var seen := {}
	for l: Variant in levels():
		if not l is Dictionary:
			out.append("share_track.json: poziom nie jest obiektem")
			continue
		var at := int((l as Dictionary).get("at", 0))
		if at <= prev:
			out.append("share_track.json: prog %d nie rosnie (poprzedni %d)" % [at, prev])
		prev = at
		var list := unlocks_of(l)
		if list.size() > MAX_ITEMS:
			out.append("share_track.json %d: %d rzeczy (najwyzej %d)" % [at, list.size(), MAX_ITEMS])
		for u: Variant in list:
			if not u is Dictionary or not CATEGORY.has(str((u as Dictionary).get("kind", ""))):
				out.append("share_track.json %d: nieznany rodzaj %s" % [at, u])
				continue
			var it := item_json(u)
			var where := "share_track.json %d %s/%s" % [at, it["kind"], it["id"]]
			if seen.has("%s/%s" % [it["kind"], it["id"]]):
				out.append("%s: powtorzone" % where)
			seen["%s/%s" % [it["kind"], it["id"]]] = true
			if DB.get_def(CATEGORY[it["kind"]], StringName(str(it["id"]))) == null:
				out.append("%s: brak definicji" % where)
			if str(it["icon"]) == "":
				out.append("%s: brak ikony" % where)
			for k: String in [it["name_key"], it["desc_key"], KIND_KEY_FMT % str(it["kind"]).to_upper()]:
				if not keys.has(k):
					out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, k])
	for d in CharacterSystem.all_defs():
		for g in d.goals():
			if str(g.get("kind", "")) == CharacterSystem.GOAL_SHARES and not seen.has("%s/%s" % [KIND_PERSON, d.id]):
				out.append("characters/%s: warunek shares bez progu w share_track.json" % d.id)
	return out
