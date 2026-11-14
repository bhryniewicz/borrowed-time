# Klocki UI M9 (Lata, Kajdany, Scena Demona, koniec gry): kolory i nazwy tagów, teksty Kajdan z kluczy,
# ikona Kajdan po id, numer Kręgu rzymski. Nic nie liczy – formatuje to, co podał stan (kontrakt widoku w
# docs/grafika/ekrany/shackles.md §Dane; widok `run.years_state` – API.md §4.7).
class_name ShackleBits
extends RefCounted

## tag Kajdan → kolor ramki tagu (Tag na karcie). Kanon: ramka ikony Kajdan `blood`, Ostatnich `alarm`
## (perki/03 §8); kolor tagu = materiał stylu: Wyrok `blood`, Pokuta `bone-shade`, hazard `bone` (BRANCH gamble),
## automatyzacja `ash-light` (Maszyny), czas `flesh` (piasek), ekonomia `flesh-dark`.
const TAG_COLOR := {
	&"kill": Pal.BLOOD, &"spare": Pal.BONE_SHADE, &"gamble": Pal.BONE, &"automation": Pal.ASH_LIGHT,
	&"time": Pal.FLESH, &"economy": Pal.FLESH_DARK, &"default": Pal.ALARM,
}
## etykieta Niepokoju → klucz (SLOWNIK `demon_unrest`). D244: 6 etapów Kręgu I (0–6: calm … furious); przy innej
## liczbie etapów etykietę wybiera YearsSystem (`label_key` w `run.years_state` i `stages[]`) – UI jej nie liczy.
## Indeks klucza = numer ikony `icon_unrest_<n>` (0 calm … 6 furious).
const UNREST_KEYS: Array[String] = ["UI_UNREST_CALM", "UI_UNREST_WATCHFUL", "UI_UNREST_UNEASY", "UI_UNREST_TENSE",
	"UI_UNREST_ANGRY", "UI_UNREST_WRATHFUL", "UI_UNREST_FURIOUS"]
const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V", "VI", "VII"]
const ICON_SCALE := 2  # ikony 16×16 (Ostatnie 24×24) ×2 w HUD
const TYPE_S := 0.03  # typewriter demona: +1 znak co 30 ms (juice – ekrany-ui)
## Stare kadry taśm M9 (px pixel artu; prefiks id → kadr) – v3 (A2) nie ma `_old_size`. Dłuższy prefiks pierwszy.
const OLD_PX := {
	"shackle_lock_final_": Vector2i(28, 28), "shackle_lock_": Vector2i(20, 20), "unrest_to_": Vector2i(16, 16),
	"years_bloody_hour": Vector2i(14, 18), "years_tick": Vector2i(16, 24),
}
## Rozmiary v3 na ekranie (px): ikona Kajdan w HUD / Ostatnich, kafel na karcie, oko Niepokoju w nagłówku.
const HUD_PX := 32
const HUD_FINAL_PX := 48
const CARD_PX := 144
const EYE_PX := 64
## Przyciemnienie pod nakładkami Lat (v3: przygaszona Piwnica zamiast pasków 45° – ilustracja v3 dopuszcza alfę).
const DIM_A := 0.82  # `void` z alfą
static func tag_color(tag: String) -> Color:
	return TAG_COLOR.get(StringName(tag), Pal.ASH_LIGHT)


static func tag_name(tag: String) -> String:
	return CardBits.tr_or("UI_SHACKLE_TAG_%s" % tag.to_upper(), tag.to_upper())


## Nazwa etapu: `key` ze stanu (`label_key`), bez niego – klucz po numerze etapu (6 etapów, D244).
static func unrest_name(stage: int, key := "") -> String:
	return TranslationServer.translate(key if key != "" else UNREST_KEYS[_unrest_index(stage, key)])


## Oko Niepokoju `icon_unrest_<n>`: n = indeks etykiety (`label_key`), nie numer etapu – przy Kręgu z inną liczbą
## etapów oko pasuje do nazwy. Brak wpisu w manifeście → najbliższe niższe oko.
static func unrest_icon(stage: int, key := "") -> StringName:
	for i in range(_unrest_index(stage, key), -1, -1):
		var id := StringName("icon_unrest_%d" % i)
		if UiAssets.has(id):
			return id
	return &"icon_unrest_0"


static func _unrest_index(stage: int, key: String) -> int:
	var i := UNREST_KEYS.find(key)
	return i if i >= 0 else clampi(stage, 0, UNREST_KEYS.size() - 1)


## Klucz etykiety etapu ze stanu Lat: bieżący (`label_key`) albo z listy `stages[]` (`{stage, label_key}`); brak – "".
static func stage_key(view: Dictionary, stage: int) -> String:
	if int(view.get("stage", -1)) == stage and str(view.get("label_key", "")) != "":
		return str(view["label_key"])
	for s: Variant in view.get("stages", []):
		if s is Dictionary and int((s as Dictionary).get("stage", -1)) == stage:
			return str((s as Dictionary).get("label_key", ""))
	return ""


## Etap „gniewny” (Gniew, Furia – dwie ostatnie etykiety): oko i napis mocniejsze. Wg etykiety, nie numeru etapu.
static func unrest_hot(stage: int, key := "") -> bool:
	return _unrest_index(stage, key) >= UNREST_KEYS.size() - 2


## Nazwa Kajdan: `name_key` ze stanu (ShackleDef), rezerwa `SHACKLE_<ID>_NAME`, potem id wielkimi literami.
static func shackle_name(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	return CardBits.tr_or(str(s.get("name_key", "SHACKLE_%s_NAME" % id.to_upper())), id.replace("_", " ").to_upper())


## Efekt liczbami: `desc_key` + `desc_args` (liczby z danych/statów – UI ich nie liczy, F9).
static func shackle_desc(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	return CardBits.tr_or(str(s.get("desc_key", "SHACKLE_%s_DESC" % id.to_upper())), "", s.get("desc_args", {}))


## Ikona po id z ShackleDef.icon; rezerwa `icon_shackle_<id>` / `icon_final_<id>` (data/assets.json).
static func icon_id(s: Dictionary) -> StringName:
	var ic := str(s.get("icon", ""))
	if ic != "":
		return StringName(ic)
	var id := str(s.get("id", ""))
	return StringName(("icon_final_%s" if bool(s.get("is_final", false)) else "icon_shackle_%s") % id)


static func roman(n: int) -> String:
	return ROMAN[n] if n >= 0 and n < ROMAN.size() else str(n)


## Podpowiedź ikony w HUD: nazwa, efekt liczbami, `BREAK · 12 YEARS` albo `CANNOT BE BROKEN` (Ostatnie).
static func tooltip(s: Dictionary, break_price: int) -> String:
	var lines: Array[String] = [shackle_name(s)]
	var d := shackle_desc(s)
	if d != "":
		lines.append(d)
	if bool(s.get("is_final", false)):
		lines.append(TranslationServer.translate("UI_SHACKLE_UNBREAKABLE"))
	elif break_price > 0:
		lines.append(TranslationServer.translate("UI_SHACKLE_BREAK_FMT").format({"n": break_price}))
	return "\n".join(lines)


## Tło pola nakładki: v3 – przygaszenie `void` (DIM_A) zamiast ditheru 50% (dawniej theme_9p_checker ×3).
static func dither(rect: Rect2) -> ColorRect:
	var t := ColorRect.new()
	t.color = Color(Pal.VOID, DIM_A)
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	return t


## Animacja jednorazowa (taśma Animatora, id z data/assets.json) nad ikoną: TextureRect w kadrze ekranu w `at`
## rodzica (rodzic bez układu); po ostatniej klatce znika i woła `done`. reduce_motion albo brak taśmy → od razu
## `done` (stan końcowy) i null. Kadr na ekranie: `box` (px ekranu) albo stary kadr pixel artu (`OLD_PX`) × `scale` –
## taśmy v3 są 4–12× większe, więc rozmiar nie zależy od rozdzielczości taśmy (lekcja etapu 1).
static func oneshot(parent: Node, id: StringName, at: Vector2, scale: int, done := Callable(),
		box := Vector2.ZERO) -> TextureRect:
	if Settings.reduce_motion or UiAssets.sprite_frames(id) == null:
		if done.is_valid():
			done.call()
		return null
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.position = at
	r.size = box if box != Vector2.ZERO else Vector2(old_px(id)) * scale
	var a := UiAnim.new(r)
	r.add_child(a)
	parent.add_child(r)
	if not a.play(id):
		r.queue_free()
		if done.is_valid():
			done.call()
		return null
	UiAssets.apply_filter(r, id)
	a.finished.connect(func() -> void:
		r.queue_free()
		if done.is_valid():
			done.call())
	return r


## Stary kadr taśmy (px pixel artu) – rozmiar na ekranie = stary kadr × skala, niezależnie od taśmy v3.
static func old_px(id: StringName) -> Vector2i:
	for k: String in OLD_PX:
		if String(id).begins_with(k):
			return OLD_PX[k]
	return UiAssets.frame_size(id)


## Klucz zatrzasku `shackle_lock_<klucz>` z id ikony: `icon_shackle_heavy_sand` → `heavy_sand`,
## `icon_final_mutiny` → `final_mutiny` (Q-171).
static func lock_anim(s: Dictionary) -> StringName:
	return StringName("shackle_lock_" + String(icon_id(s)).trim_prefix("icon_shackle_").trim_prefix("icon_"))


## Argumenty kwestii i zasad Kręgu ze stanu (`line_args`, `rule_args`) → tekst liczb przez TextFmt (lista
## `20 / 45 / 70 / 85`, liczby bez zbędnych zer, przecinek w PL). UI nic nie liczy – tylko formatuje.
static func fmt_args(args: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in args:
		var v: Variant = args[k]
		if v is Array:
			out[str(k)] = TextFmt.fmt(v, "list")
		elif v is int or v is float:
			out[str(k)] = TextFmt.fmt(v, "num")
		else:
			out[str(k)] = str(v)
	return out


## Widok Lat ze stanu (`run.years_state`, API.md §4.7); bez życia – pusty.
static func years_state() -> Dictionary:
	return Run.snapshot().get("years_state", {}) if Run.is_alive else {}


## Kajdany po id: najpierw z noszonych/ostatnich w widoku Lat (pełny słownik ShackleDef.to_json), inaczej samo id.
static func find(state: Dictionary, id: String) -> Dictionary:
	for key: String in ["final_shackles", "shackles"]:
		for s: Dictionary in state.get(key, []):
			if str(s.get("id", "")) == id:
				return s
	for c: Dictionary in (state.get("offer", {}) as Dictionary).get("cards", []):
		if str(c.get("id", "")) == id:
			return c
	return {"id": id, "is_final": true}


## Faza demona 1–3 (E5, D183): pole `run.demon_phase` ze stanu (mapowanie z etapu Niepokoju robi DemonSystem – UI
## nic nie liczy). Widok probe może podać `demon_phase`; bez życia – `fallback`.
static func demon_phase(view: Dictionary = {}, fallback := 3) -> int:
	if view.has("demon_phase"):
		return clampi(int(view["demon_phase"]), 1, 3)
	return J4Bits.demon_phase(Run.snapshot()) if Run.is_alive else fallback


## Grafika demona w fazie: `<base>_p<n>` (popiersie, cała postać, miniatura); brak wpisu – najbliższa niższa faza.
static func demon_art(base: String, phase: int) -> StringName:
	for p in range(clampi(phase, 1, 3), 0, -1):
		var id := StringName("%s_p%d" % [base, p])
		if UiAssets.has(id):
			return id
	return StringName(base + "_p3")


## Taśma Animatora w fazie: faza 1 – id bazowe (`demon_counter_angry_talk`), 2–3 – sufiks `_p2` / `_p3` (A4);
## krew ograniczona – wpis `<id>_reduced`, gdy jest (F4, Q-252).
static func demon_anim(base: String, phase: int) -> StringName:
	var id := StringName("%s_p%d" % [base, phase])
	return UiAssets.blood_variant(id if phase > 1 and UiAssets.has(id) else StringName(base))


## Pisanie dymku (+1 znak co `TYPE_S`, F: juice): zwraca true, gdy jeszcze pisze. reduce_motion – od razu cały.
static func type_step(l: Label, t: float) -> bool:
	var total := l.get_total_character_count()
	if Settings.reduce_motion:
		l.visible_characters = -1
		return false
	var n := int(t / TYPE_S)
	l.visible_characters = -1 if n >= total else n
	return n < total
