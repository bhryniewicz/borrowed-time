# Niepokoj Demona i Kajdany (M9). Od 22.12.2026 (decyzja autora) Lat, Sceny Demona, Ostatnich Kajdan, Pieczeci, Zerwania
# i Ostatniej Szansy nie ma – zostaly Kajdany od numeru fali. Nazwa klasy, Run.years_sys i snapshot run.years_state
# zostaja (kontrakt UI).
# ChuteSystem po kazdej fali wola on_wave(): osiagniety prog LevelSystem.shackle_waves(Krag, poziom) = etap Niepokoju
# (raz na zycie) -> stage_counts[etap] wyborow Kajdan (data/circles.json). Oferta 1 z shackle_choices w pauzie shackles;
# GameAPI.available_actions = tylko pick_shackle.
# Drugi wyzwalacz oferty: symbol kontrolera na automacie (ControllerVisit w polu visit; wpis pending z source, stage 0).
# Rozporzadzenia (25.12.2026, DecreeDef): kary na tym, co gracz ma – pozycje oferty kontrolera obok dawnych Kajdan; ich
# konkrety trzyma offer.decrees, wykonuje DecreeOffer. Blokada perka (blocks) trwa do nastepnego pietra.
# Tagi oferty: balance.json → years.style_* / general_tags. Kajdany z Godziny na kredyt: wear_random().
class_name YearsSystem
extends RefCounted

const EPS := 0.000001
## Ekran nakladki (Q-170: router UI – screen_opened / screen_closed {id}).
const SCREEN_PICK: StringName = &"shackle_pick"
## Etapy Niepokoju (indeks = unrest_stage 0–6); liczba etapow = dlugosc stage_counts Kregu; etykieta – _label_of().
const STAGE_LABELS: Array[StringName] = [&"calm", &"watchful", &"uneasy", &"tense", &"angry", &"wrathful",
	&"furious"]
## Klucz tekstu etapu: UI_UNREST_<LABEL> (locale/strings.csv).
const LABEL_KEY_PREFIX := "UI_UNREST_"
const STREAM: StringName = &"shackles"
## Nakladka (GameAPI.overlay) = powod pauzy (Hourglass.PAUSE_REASONS).
const OVERLAY_PICK: StringName = &"shackles"
const WHY_NO_SHACKLE: StringName = &"no_shackle"

## Krag (DB.circle) – pola scalone.
var circle: Dictionary = {}
var stages_done: Array[bool] = []
var unrest_stage: int = 0
## Kolejka wyborow: {stage, n, of, source? (controller)}.
var pending: Array[Dictionary] = []
## Otwarta oferta: {cards: Array[String], stage, n, of, decrees {id: DecreeOffer.build}} albo {}.
var offer: Dictionary = {}
var offers_shown: int = 0
## Noszone Kajdany – id; log wyborow do metryk.
var shackles: Array[StringName] = []
var picks: Array[Dictionary] = []
## Wizyta kontrolera (symbol na automacie).
var visit: ControllerVisit = ControllerVisit.new()
## Ekran nakladki ogloszony przez screen_opened (Q-170).
var _screen: StringName = &""
## Trwajace blokady perkow: {offer: konkret kary, stash: PerkBlock}.
var blocks: Array[Dictionary] = []


func _init() -> void:
	EventBus.floor_entered.connect(_on_floor)
	circle = DB.circle(Run.circle)
	for i in stage_counts().size():
		stages_done.append(false)


## Tickuje takze w pauzie – otwiera zalegla oferte.
func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	if EventBus.floor_entered.is_connected(_on_floor):
		EventBus.floor_entered.disconnect(_on_floor)


## Nowe pietro: zablokowane perki wracaja, bezpieczniki wizyty od zera.
func _on_floor(_payload: Dictionary) -> void:
	visit.on_floor()
	var over := blocks
	blocks = []
	for b in over:
		PerkBlock.restore(b["stash"])
		var o: Dictionary = b["offer"]
		EventBus.emit(&"decree_expired", {"id": o["id"], "kind": o["kind"], "perk": o["perk"]})


func tick(_ticks: int = 1) -> void:
	if Run.is_alive:
		visit.tick()
		_maybe_open()


# --- etapy Niepokoju -------------------------------------------------------------------------------------------

## Etykieta etapu 0..n (ostatni etap zawsze furious – Krag z mniejsza liczba etapow pomija srodkowe nazwy od konca:
## etap i z n -> STAGE_LABELS[i] gdy n = 6; przy innej liczbie etapow – proporcjonalnie, koniec = furious).
func _label_of(stage: int) -> StringName:
	var n := stage_counts().size()
	var last := STAGE_LABELS.size() - 1
	if stage <= 0 or n <= 0:
		return STAGE_LABELS[0]
	if n == last:
		return STAGE_LABELS[mini(stage, last)]
	return STAGE_LABELS[clampi(roundi(float(stage) * last / n), 1, last)]


func label_key(stage: int) -> String:
	return LABEL_KEY_PREFIX + String(_label_of(stage)).to_upper()


func stage_counts() -> Array:
	var v: Variant = circle.get("stage_counts", [])
	return v if v is Array else []


## Progi etapow w falach – LevelSystem.shackle_waves; [] przy poziomie bez konca.
func stage_waves() -> Array[int]:
	return LevelSystem.shackle_waves(Run.circle, Run.level)


## ChuteSystem po kazdej fali: osiagniete progi -> unrest_stage + wybory Kajdan w kolejce.
func on_wave() -> void:
	if not Run.is_alive:
		return
	var counts := stage_counts()
	var marks := stage_waves()
	var wave := Run.chute.waves if Run.chute != null else 0
	for i in mini(counts.size(), marks.size()):
		if stages_done[i] or wave < marks[i]:
			continue
		stages_done[i] = true
		unrest_stage = i + 1
		var count := int(counts[i])
		EventBus.emit(&"unrest_stage", {
			"stage": unrest_stage, "label": String(_label_of(unrest_stage)), "label_key": label_key(unrest_stage),
			"stages": counts.size(), "shackles": count, "wave": wave,
			"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		})
		for n in count:
			pending.append({"stage": unrest_stage, "n": n + 1, "of": count})
	_maybe_open()


## Wybor rozporzadzenia od kontrolera (ControllerVisit): poza etapami Niepokoju (stage 0).
func open_visit_offer(controllers: int = 1) -> void:
	pending.append({"stage": 0, "n": 1, "of": 1, "source": ControllerVisit.SOURCE, "controllers": controllers})
	_maybe_open()


## Nakladka teraz: shackles / "".
func overlay() -> StringName:
	return OVERLAY_PICK if not offer.is_empty() else &""


## Otwiera oferte Kajdan z kolejki, gdy zadna nie trwa.
func _maybe_open() -> void:
	if Run.is_alive and offer.is_empty():
		while not pending.is_empty():
			if _open_offer():
				break
	_sync_screen()


## Q-170: ekran UI odpowiadajacy nakladce – zmiana -> screen_closed (stary) / screen_opened (nowy).
func _sync_screen() -> void:
	var now: StringName = SCREEN_PICK if Run.is_alive and not offer.is_empty() else &""
	if now == _screen:
		return
	if _screen != &"":
		EventBus.emit(&"screen_closed", {"id": String(_screen)})
	_screen = now
	if now != &"":
		EventBus.emit(&"screen_opened", {"id": String(now), "machine": ""})


# --- Kajdany ---------------------------------------------------------------------------------------------------

static func all_shackles() -> Array[ShackleDef]:
	var out: Array[ShackleDef] = []
	for r: Resource in DB.all(&"shackles"):
		if r is ShackleDef:
			out.append(r as ShackleDef)
	return out


static func shackle(id: StringName) -> ShackleDef:
	return DB.get_def(&"shackles", id) as ShackleDef


## Style (tagi stylu >= style_min_share) od najwiekszego udzialu; remis – kolejnosc TAGS.
func styles() -> Array[StringName]:
	var out: Array[StringName] = []
	if Run.profile == null:
		return out
	var min_share := float(DB.balance.get_value("years.style_min_share", 0.0))
	for t: Variant in DB.balance.get_value("years.style_tags", []):
		if Run.profile.share(StringName(str(t))) + EPS >= min_share and Run.profile.total() > 0.0:
			out.append(StringName(str(t)))
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var sa := Run.profile.share(a)
		var sb := Run.profile.share(b)
		return sa > sb + EPS or (absf(sa - sb) <= EPS and RunProfile.TAGS.find(a) < RunProfile.TAGS.find(b)))
	return out


## Pula Kajdan do zalozenia: bez dawnych Ostatnich (is_final), noszonych i z martwym efektem.
func wearable() -> Array[ShackleDef]:
	var pool: Array[ShackleDef] = []
	if PhaseSystem.on():
		return pool  # petla pietra: Kajdany wylaczone
	for d in all_shackles():
		if not d.is_final and not shackles.has(d.id) and not EffectSystem.any_dead(d.effects):
			pool.append(d)
	return pool


## Kontroler ma co wreczyc: dawne Kajdany albo wykonalna kara.
func has_visit_offer() -> bool:
	return not wearable().is_empty() or not DecreeOffer.roll(1, []).is_empty()


## Zaklada od razu losowe Kajdany z puli (strumien shackles) poza etapami Niepokoju – warunek Godziny na kredyt ->
## shackle_picked {stage: 0, source}. &"" = pula pusta.
func wear_random(source: StringName) -> StringName:
	var pool := wearable()
	if pool.is_empty():
		return &""
	var d := pool[Rng.randi_range(STREAM, 0, pool.size() - 1)]
	_wear(d)
	var row := {"shackle": String(d.id), "tag": String(d.tag), "stage": 0, "n": 0, "of": 0, "cards": [String(d.id)],
		"in_style": styles().has(d.tag), "source": String(source),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	picks.append(row)
	EventBus.emit(&"shackle_picked", row.duplicate(true))
	return d.id


## Oferta Kajdan (L4, Q-166 p. 6): choices − 1 kart ze stylow (najwyzej style_cards_max najwiekszych; jeden styl –
## wszystkie z niego), 1 karta ogolna (general_tags). Brak karty w tagu -> inne style -> pula ogolna -> reszta.
## Bez noszonych i bez powtorek w ofercie. Strumien shackles.
func offer_shackles(choices: int) -> Array[StringName]:
	var pool := wearable()
	var general: Array[StringName] = []
	for t: Variant in DB.balance.get_value("years.general_tags", []):
		general.append(StringName(str(t)))
	var st := styles()
	st = st.slice(0, maxi(1, int(DB.balance.get_value("years.style_cards_max", 1))))
	var out: Array[StringName] = []
	for i in maxi(0, choices - 1):
		var tag: StringName = st[i] if i < st.size() else (st[0] if not st.is_empty() else &"")
		var cand := _cands(pool, out, func(d: ShackleDef) -> bool: return d.tag == tag)
		if cand.is_empty():
			cand = _cands(pool, out, func(d: ShackleDef) -> bool: return st.has(d.tag))
		if cand.is_empty():
			cand = _cands(pool, out, func(d: ShackleDef) -> bool: return general.has(d.tag))
		if cand.is_empty():
			cand = _cands(pool, out, func(_d: ShackleDef) -> bool: return true)
		if cand.is_empty():
			break
		out.append(cand[Rng.randi_range(STREAM, 0, cand.size() - 1)])
	if choices > 0:
		var g := _cands(pool, out, func(d: ShackleDef) -> bool: return general.has(d.tag))
		if g.is_empty():
			g = _cands(pool, out, func(_d: ShackleDef) -> bool: return true)
		if not g.is_empty():
			out.append(g[Rng.randi_range(STREAM, 0, g.size() - 1)])
	return out


static func _cands(pool: Array[ShackleDef], taken: Array[StringName], pred: Callable) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in pool:
		if not taken.has(d.id) and bool(pred.call(d)):
			out.append(d.id)
	return out


## Otwiera oferte dla pierwszego wyboru z kolejki. false = pula pusta (wybor pominiety – shackle_skipped).
func _open_offer() -> bool:
	var p: Dictionary = pending[0]
	var decrees := {}
	var cards: Array[StringName] = []
	if str(p.get("source", "")) == ControllerVisit.SOURCE:
		var n := ControllerVisit.choices_for(int(p.get("controllers", 1)))
		var mix := DecreeOffer.roll(n, offer_shackles(n))
		cards.assign(mix.keys())
		for c: StringName in mix:
			if not (mix[c] as Dictionary).is_empty():
				decrees[String(c)] = mix[c]
	else:
		cards = offer_shackles(int(circle.get("shackle_choices", 0)))
	if cards.is_empty():
		pending.remove_at(0)
		EventBus.emit(&"shackle_skipped", {"stage": int(p["stage"]), "n": int(p["n"]), "reason": "pool_empty",
			"source": str(p.get("source", ""))})
		return false
	var ids: Array[String] = []
	for c in cards:
		ids.append(String(c))
	offer = {"cards": ids, "stage": int(p["stage"]), "n": int(p["n"]), "of": int(p["of"]),
		"source": str(p.get("source", "")), "decrees": decrees}
	offers_shown += 1
	Hourglass.push_pause(OVERLAY_PICK)
	EventBus.emit(&"shackle_offer", {
		"cards": ids.duplicate(), "tags": cards.map(_tag_of), "decrees": decrees.duplicate(true),
		"stage": int(p["stage"]), "n": int(p["n"]), "of": int(p["of"]), "source": str(p.get("source", "")),
		"profile": Run.profile.shares_json() if Run.profile != null else {},
		"styles": styles().map(func(t: StringName) -> String: return String(t)),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})
	return true


## {ok, why}: karta z otwartej oferty.
func can_pick(id: StringName) -> Dictionary:
	if offer.is_empty() or not (offer["cards"] as Array).has(String(id)):
		return {"ok": false, "why": WHY_NO_SHACKLE}
	return {"ok": true, "why": &""}


## Wybor karty (sprawdz can_pick): efekt (zrodlo shackle:<id>) -> shackle_picked; kolejny wybor albo koniec pauzy.
func pick_shackle(id: StringName) -> Dictionary:
	var d := shackle(id)
	var o := offer.duplicate(true)
	var decree: Dictionary = (o.get("decrees", {}) as Dictionary).get(String(id), {})
	if decree.is_empty():
		_wear(d)
	var top := Run.profile.top_tag() if Run.profile != null else &""
	var row := {
		"shackle": String(id), "tag": _tag_of(id), "stage": int(o["stage"]), "n": int(o["n"]), "of": int(o["of"]),
		"cards": (o["cards"] as Array).duplicate(), "top_tag": String(top),
		"top_share": Run.profile.share(top) if Run.profile != null and top != &"" else 0.0,
		"in_style": d != null and styles().has(d.tag), "source": str(o.get("source", "")),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	if not decree.is_empty():
		row["decree"] = decree
	picks.append(row)
	EventBus.emit(&"shackle_picked", row.duplicate(true))
	pending.remove_at(0)
	offer = {}
	if not decree.is_empty():
		_apply_decree(decree)
	# Nastepna oferta przed zdjeciem pauzy (bez migniecia pause_changed).
	_maybe_open()
	Hourglass.pop_pause(OVERLAY_PICK)
	return row


func _apply_decree(decree: Dictionary) -> void:
	var stash := DecreeOffer.apply(decree)
	if not stash.is_empty():
		blocks.append({"offer": decree, "stash": stash})


static func _tag_of(id: StringName) -> String:
	var d := shackle(id)
	return String(d.tag) if d != null else String(DecreeOffer.TAG)


func _wear(d: ShackleDef) -> void:
	shackles.append(d.id)
	for e in d.effects:
		Run.effects.apply_effect(e, d.source())


# --- stan ------------------------------------------------------------------------------------------------------

func settle(summary: Dictionary) -> void:
	summary["stage_reached"] = unrest_stage
	summary["shackles"] = shackles.map(func(s: StringName) -> String: return String(s))
	summary["shackles_picked"] = picks.duplicate(true)
	summary["profile_shares"] = Run.profile.shares_json() if Run.profile != null else {}


## snapshot run.years_state: etapy Niepokoju, noszone Kajdany, otwarta oferta.
func to_json() -> Dictionary:
	var stages: Array = []
	var counts := stage_counts()
	var marks := stage_waves()
	for i in counts.size():
		stages.append({"stage": i + 1, "label": String(_label_of(i + 1)), "label_key": label_key(i + 1),
			"wave": marks[i] if i < marks.size() else -1, "count": int(counts[i]), "done": stages_done[i]})
	var cards: Array = []
	var st := styles() if not offer.is_empty() else ([] as Array[StringName])
	for c: Variant in offer.get("cards", []):
		var cj := card_json(StringName(str(c)))
		if not cj.is_empty():
			cj["style"] = st.has(StringName(str(cj["tag"])))
			cards.append(cj)
	var next := stages_done.find(false)
	return {
		"circle": Run.circle, "stage": unrest_stage, "label": String(_label_of(unrest_stage)),
		"label_key": label_key(unrest_stage), "stage_count": counts.size(), "stage_counts": counts.duplicate(),
		"stages_done": stages_done.duplicate(), "stages": stages, "stage_waves": marks,
		"next_stage_wave": marks[next] if next >= 0 and next < marks.size() else -1,
		"shackles": shackles.map(_worn_json) + blocks.map(
			func(b: Dictionary) -> Dictionary: return DecreeOffer.to_json(b["offer"])),
		"overlay": String(overlay()), "screen": String(_screen),
		"pending_picks": pending.size(),
		"offer": {"cards": cards, "stage": int(offer["stage"]), "n": int(offer["n"]), "of": int(offer["of"]),
			"pick_index": int(offer["n"]), "pick_count": int(offer["of"]),
			"source": str(offer.get("source", ""))} if not offer.is_empty() else {},
		"say_key": "SHACKLE_SAY_%d" % int(offer["stage"]) if int(offer.get("stage", 0)) > 0 else "",
		"rule_key": str(circle.get("rule_key", "")), "rule_args": DB.circle_rule_args(Run.circle),
	}


## Druk z otwartej oferty (ten sam ksztalt dla Kajdan i kar DecreeDef) albo {}.
func card_json(id: StringName) -> Dictionary:
	var decree: Dictionary = (offer.get("decrees", {}) as Dictionary).get(String(id), {})
	if not decree.is_empty():
		return DecreeOffer.to_json(decree)
	var d := shackle(id)
	return d.to_json() if d != null else {}


func _worn_json(id: StringName) -> Dictionary:
	var d := shackle(id)
	return d.to_json() if d != null else {"id": String(id), "shackle": String(id)}
