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
## etap Niepokoju (0–4, `unrest_stage`) → klucz etykiety (SLOWNIK `demon_unrest`)
const UNREST_KEYS: Array[String] = ["UI_UNREST_CALM", "UI_UNREST_WATCHFUL", "UI_UNREST_UNEASY",
	"UI_UNREST_WRATHFUL", "UI_UNREST_FURIOUS"]
const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V", "VI", "VII"]
const ICON_SCALE := 2  # ikony 16×16 (Ostatnie 24×24) ×2 w HUD
const CARD_ICON_SCALE := 4  # na karcie i w Scenie ×4
const TYPE_S := 0.03  # typewriter demona: +1 znak co 30 ms (juice – ekrany-ui)


static func tag_color(tag: String) -> Color:
	return TAG_COLOR.get(StringName(tag), Pal.ASH_LIGHT)


static func tag_name(tag: String) -> String:
	return CardBits.tr_or("UI_SHACKLE_TAG_%s" % tag.to_upper(), tag.to_upper())


static func unrest_name(stage: int) -> String:
	return TranslationServer.translate(UNREST_KEYS[clampi(stage, 0, 4)])


static func unrest_icon(stage: int) -> StringName:
	return StringName("icon_unrest_%d" % clampi(stage, 0, 4))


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


## Tło pola nakładki ditherem `void` 50% (theme_9p_checker ×3 – siatka świata), bez przezroczystości (F4 §5.3).
static func dither(rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiAssets.texture(&"theme_9p_checker")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size / 3.0
	t.scale = Vector2(3, 3)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	return t


## Animacja jednorazowa (taśma Animatora, id z data/assets.json) nad ikoną: TextureRect kadr × `scale` w `at`
## rodzica (rodzic bez układu); po ostatniej klatce znika i woła `done`. reduce_motion albo brak taśmy → od razu
## `done` (stan końcowy) i null.
static func oneshot(parent: Node, id: StringName, at: Vector2, scale: int, done := Callable()) -> TextureRect:
	if Settings.reduce_motion or UiAssets.sprite_frames(id) == null:
		if done.is_valid():
			done.call()
		return null
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = at
	r.size = Vector2(UiAssets.frame_size(id)) * scale
	var a := UiAnim.new(r)
	r.add_child(a)
	parent.add_child(r)
	if not a.play(id):
		r.queue_free()
		if done.is_valid():
			done.call()
		return null
	a.finished.connect(func() -> void:
		r.queue_free()
		if done.is_valid():
			done.call())
	return r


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


## Pisanie dymku (+1 znak co `TYPE_S`, F: juice): zwraca true, gdy jeszcze pisze. reduce_motion – od razu cały.
static func type_step(l: Label, t: float) -> bool:
	var total := l.get_total_character_count()
	if Settings.reduce_motion:
		l.visible_characters = -1
		return false
	var n := int(t / TYPE_S)
	l.visible_characters = -1 if n >= total else n
	return n < total
