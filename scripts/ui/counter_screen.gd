# Lada Demona (M4 §8; makieta ScreenDemonCounter, system designu v138 – D56; spec docs/grafika/ekrany/counter.md).
# Nakładka na pole gry 1416×960: tło `bg_counter` ×3, demon za ladą (wariant B, 74×80 ×3, taśmy Animatora idle /
# look_left / look_right / pleased), lada i ręce, napisy działów (PAID IN BLOOD / SOULS / YEARS), towary ×5 na
# półkach z ceną liczbą pod każdym, dymek demona (`say_key` wybranego towaru), karta wybranego (nazwa, opis, stan,
# cena, BUY), `BACK TO THE CELLAR` (Esc). Szał: wybór Maszyny w karcie (`buy_counter {item: frenzy, machine}`).
# M9: dział Lat na ladzie (Pieczęć, Zerwanie, Ostatnia Szansa; Danina na półce Krwi daje lata) – cena w latach na
# plakietce `scab` z ikoną Lat (L6: „osobny kolor” = `scab` + ikona, bez nowego tokena); Zerwanie: wybór noszonych
# Kajdan w karcie (`buy_counter {item: break_shackle, shackle}` – akcja per Kajdany; Ostatnie nie do zerwania).
# Z08 (D207, D220, D223): `WYKUJ PIERŚCIEŃ` (`crowd`, półka Krwi – miejsce dawnej Daniny) i `SITO` (`sieve`, półka Dusz)
# – `buy_counter {item}`; linia stanu `CROWD 1 / 4` z `preview {path, level, max, next}` akcji. Danina usunięta z Lady.
# D237: Lada nie pauzuje piasku (`open_counter` / `close_screen` tylko otwierają i zamykają) – ekran tylko czyta
# `run.counter` i woła GameAPI.decide. Nic nie liczy (ceny, `why`, odnowienie – ze snapshotu).
# Feedback 14.11 (D243, Z14, Q-292): `+1 SLOT` (`floor_slot`) na drugiej półce Krwi, pod półkami „na posadzce” Upust
# Krwi (`bloodletting`), Prasa (`press`) i Hartowanie (`temper` – akcja per Maszyna jak Szał, cena z `cost` akcji
# wybranej Maszyny – `price.mode machine_level`, przy przycisku Maszyny jej poziom `TEMPER n`). Pozycje z
# `requires_unlock` przed odblokowaniem (why `locked`): przyciemniona sylwetka towaru + plakietka `LOCKED`, w karcie
# podpowiedź, że odblokowuje je zębatka drzewka Maszyny. `floor_full` – plakietka `FLOOR FULL` jak MAX.
# v3 (G6): tło, lada, strzałka i towary – ilustracje tuszem (SchemBits.art, filtr liniowy, ten sam rozmiar na ekranie);
# demon – taśmy v3 Animatora (Zawoalowany z dłońmi na blacie), więc osobne `counter_hands` nie są rysowane.
# E6 (D186: obecny układ, grafiki dużo bardziej szczegółowe): demon większy (kadr 400×432 = popiersie 888×960 ×0,45)
# w fazie z `run.demon_phase` (J4Bits.demon_phase; taśmy `<anim>_p2` / `_p3` z tego samego SpriteFrames), towary
# ×~0,45 (manifest E6), kryształy z taśmą `crystal_glint_<k>` (Animator; reduce_motion – klatka 0), pomocnicy HD.
class_name CounterScreen
extends Control

signal close_requested

const CX := 708  # oś demona i lady (makieta: 708)
const DEMON_BOTTOM := 584  # dół kadru demona (za blatem lady – DESK_Y + zakładka)
const DEMON_BOX := Vector2i(400, 432)  # E6: popiersie 888×960 ×0,45 (klatka taśmy 237×256 ×1,69)
## Kryształ na półce → taśma połysku Animatora (klatka 0 = sprite statyczny `counter_<k>`).
const GLINT := {&"counter_quartz": &"crystal_glint_quartz", &"counter_garnet": &"crystal_glint_garnet"}
const DESK_Y := 556
const BUBBLE_AT := Vector2(708, 148)  # dół-środek dymka (E6: nad kapturem większego demona)
const BUBBLE_W := 380
const OFFER := Vector2(438, 700)
const OFFER_W := 540
const LIFT := 6  # uniesienie wybranego towaru (px ekranu)
## Towar zablokowany (`locked`): sylwetka – mnożenie przez `ash-light` (ilustracja v3, filtr liniowy).
const LOCKED_TINT := Pal.ASH_LIGHT
## why → plakietka „skończone” pod towarem (bez ceny)
const DONE_WHY: Array[String] = ["sold_out", "limit", "floor_full", "locked"]
const PLEASED_S := 1.5
## Środek podstawy towaru na półce (makieta CounterRoom `IT`: x, y). Rząd 3 przesunięty w lewo – Hartowanie
## z dala od świec (feedback 14.11).
const SHELF := {
	&"discount": Vector2(100, 354), &"crowd": Vector2(230, 354), &"hire_executioner": Vector2(360, 354),
	&"frenzy": Vector2(100, 516), &"quartz": Vector2(230, 516), &"floor_slot": Vector2(360, 516),
	&"bloodletting": Vector2(90, 692), &"press": Vector2(194, 692), &"temper": Vector2(290, 692),
	&"hour_vial": Vector2(386, 692),  # D256 T1: Fiolka Godziny – koniec rzędu 3 działu Krwi
	&"ransom": Vector2(1060, 354), &"grace": Vector2(1190, 354), &"hire_confessor": Vector2(1320, 354),
	&"garnet": Vector2(1060, 516), &"sieve": Vector2(1190, 516), &"soul_wick": Vector2(1320, 516),  # D256 T2
	&"credit_hour": Vector2(1190, 692),  # D256 T4: Kredyt – płaci Danina (nie Krew), posadzka pod półkami
	&"seal": Vector2(510, 570), &"break_shackle": Vector2(600, 570), &"last_chance": Vector2(906, 570),
}
## E6: napisy działów wyżej (większe towary na półkach)
const WALLS := [["UI_PAID_IN_BLOOD", Vector2(42, 142)], ["UI_PAID_IN_SOULS", Vector2(994, 142)]]
const YEARS_WALL := Vector2(592, 630)
## efekt pozycji → kategoria w nagłówku karty
const CATS := {
	"add_sand_instant": "UI_CAT_TIME", "ransom_step": "UI_CAT_TIME", "add_years": "UI_CAT_YEARS",
	"machine_boost_timed": "UI_CAT_BOOST", "timed_stat_mod": "UI_CAT_BOOST", "add_crystal": "UI_CAT_CRYSTAL",
	"hire_helper": "UI_CAT_HELPER", "seal_shackle": "UI_CAT_YEARS", "break_shackle": "UI_CAT_YEARS",
	"last_chance_arm": "UI_CAT_YEARS", "chute_upgrade": "UI_CAT_CHUTE", "add_floor_slot": "UI_CAT_FLOOR",
	"stat_mod": "UI_CAT_TIME", "add_souls": "UI_CAT_SOULS", "machine_temper": "UI_CAT_BOOST",
	"sand_on_credit": "UI_CAT_TIME",
}
## D256 T4 (Kredyt): powody bez ceny – plakietka ciemna z powodem (`IN DEBT`, `NO TRIBUTE`).
const CREDIT_WHY: Array[String] = ["debt_active", "no_tribute"]
const CREDIT_ICON := Vector2(18, 21)  # kielich Daniny w plakietce ceny (v3 `icon_tribute`, 6:7)

var selected := &""

var _items_layer: Control
var _demon: TextureRect
var _demon_anim := UiAnim.new()
var _bubble: PanelContainer
var _bubble_text: Label
var _offer: PanelContainer
var _arrow: TextureRect
var _say := ""
var _pleased_t := 0.0
var _frenzy_machine := -1
var _break_shackle := ""  # M9: Kajdany wybrane do Zerwania (stan UI)
var _dirty := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := SchemBits.art(UiAssets.blood_variant(&"bg_counter"))  # G8: `_reduced` bez krwi
	bg.position = Vector2.ZERO
	add_child(bg)
	for w: Array in WALLS:
		var p := RoomBits.wall(tr(w[0]))
		p.position = w[1]
		add_child(p)
	_demon = TextureRect.new()
	_demon.mouse_filter = Control.MOUSE_FILTER_STOP
	_demon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_demon)
	_demon_anim.target = _demon
	add_child(_demon_anim)
	RoomBits.clickable(_demon, func() -> void: _select(&""))
	TutorialHint.tag(_demon, "counter_demon")  # samouczek modalny (D250) – rejestr docs/grafika/hint_targets.md
	var desk := SchemBits.art(&"counter_desk")
	desk.position = Vector2(CX - desk.size.x * 0.5, DESK_Y)
	add_child(desk)
	var yw := RoomBits.wall(tr("UI_PAID_IN_YEARS"))
	yw.position = YEARS_WALL
	add_child(yw)
	_items_layer = Control.new()
	_items_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_items_layer)
	_arrow = SchemBits.art(&"counter_arrow")
	_arrow.visible = false
	add_child(_arrow)
	_bubble = UiBits.panel(&"PanelSpeech")
	var bcol := UiBits.vbox(2)
	bcol.add_child(UiBits.label(tr("UI_THE_DEMON"), &"LabelSpeechWho"))
	_bubble_text = UiBits.label("", &"LabelSpeech")
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	bcol.add_child(_bubble_text)
	_bubble.add_child(bcol)
	add_child(_bubble)
	_offer = PanelContainer.new()
	_offer.position = OFFER
	_offer.custom_minimum_size = Vector2(OFFER_W, 0)
	_offer.mouse_filter = Control.MOUSE_FILTER_STOP
	TutorialHint.tag(_offer, "counter_offer")
	add_child(_offer)
	# 15.11: tabliczka 64 px – krótki napis `‹ BACK` (pełny w podpowiedzi), żeby nie wchodzić na kartę oferty
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(0, 64))
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: close_requested.emit())
	TutorialHint.tag(back, "counter_back")
	add_child(back)
	back.reset_size()
	back.position = Vector2(RoomBits.BACK_POS.x, size.y - RoomBits.BACK_POS.y - back.size.y)
	for s: Signal in [EventBus.counter_bought, EventBus.counter_restocked, EventBus.currency_changed,
			EventBus.boost_started, EventBus.boost_ended, EventBus.crystal_gained, EventBus.machine_built,
			EventBus.machine_dismantled, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	for s2: Signal in [EventBus.years_changed, EventBus.shackle_picked, EventBus.shackle_broken, EventBus.seal_armed,
			EventBus.stage_sealed, EventBus.last_chance_armed]:
		s2.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.counter_bought.connect(_on_bought)
	_set_demon(&"idle")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(delta: float) -> void:
	if _pleased_t > 0.0:
		_pleased_t -= delta
		if _pleased_t <= 0.0:
			_set_demon(_look())
	if _dirty:
		_dirty = false
		refresh()
	if _bubble.size != _bubble.get_combined_minimum_size():  # autowrap liczy wysokość po układzie – dopasuj
		_place_later()


func _counter() -> Dictionary:
	return Run.snapshot().get("counter", {}) if Run.is_alive else {}


func _item(id: StringName) -> Dictionary:
	for it: Dictionary in _counter().get("items", []):
		if StringName(str(it.get("id", ""))) == id:
			return it
	return {}


func refresh() -> void:
	UiBits.clear(_items_layer)
	_arrow.visible = false
	for it: Dictionary in _counter().get("items", []):
		var id := StringName(str(it.get("id", "")))
		if not SHELF.has(id):
			continue
		_add_item(it, SHELF[id])
	_build_offer()
	_show_say()
	if _pleased_t <= 0.0:  # faza demona mogła się zmienić (lata) – ta sama taśma nie restartuje
		_set_demon(_look())


func _add_item(it: Dictionary, base: Vector2) -> void:
	var id := StringName(str(it["id"]))
	var on := id == selected
	var icon := UiAssets.blood_variant(StringName(str(it.get("icon_id", ""))))  # F4: Upust Krwi `_reduced`
	var spr := SchemBits.art(icon)
	if str(it.get("why", "")) == "locked":
		spr.modulate = LOCKED_TINT
	if GLINT.has(icon) and UiAssets.sprite_frames(GLINT[icon]) != null:
		var ga := UiAnim.new()
		ga.target = spr
		spr.add_child(ga)
		UiAssets.show_in(spr, ga, GLINT[icon], spr.size)
	spr.position = Vector2(roundf(base.x - spr.size.x * 0.5), base.y - spr.size.y - (LIFT if on else 0))
	spr.tooltip_text = tr(str(it.get("name_key", ""))) if str(it.get("why", "")) != "locked" \
		else "%s · %s" % [tr(str(it.get("name_key", ""))), tr("WHY_LOCKED")]
	RoomBits.clickable(spr, func() -> void: _select(&"" if selected == id else id))
	TutorialHint.tag(spr, "counter_item")
	TutorialHint.tag(spr, "counter_item_%s" % String(id))
	if id == &"seal":  # Pieczęć (TUT_FIRST_SEAL) – towar na ladzie Lat
		TutorialHint.tag(spr, "seal_icon")
	_items_layer.add_child(spr)
	if on:
		_arrow.position = Vector2(roundf(base.x - _arrow.size.x * 0.5), spr.position.y - _arrow.size.y - 8)
		_arrow.visible = true
	var tag := _price_tag(it)
	TutorialHint.tag(tag, "counter_price")
	_items_layer.add_child(tag)
	tag.reset_size()
	tag.position = Vector2(roundf(base.x - tag.size.x * 0.5), base.y + 8)


## Cena pod towarem (.rm-ptag): `bone` z ceną; brak środków → liczba `alarm`; NOT YET / SOLD OUT / MAX – ciemna.
func _price_tag(it: Dictionary) -> PanelContainer:
	var why := str(it.get("why", ""))
	if why in DONE_WHY or why in CREDIT_WHY:
		var d := UiBits.panel(&"PanelPtagDone")
		d.add_child(UiBits.label(tr("WHY_%s" % why.to_upper()), &"LabelMuted"))
		return d
	if why == "not_yet":  # cena zawsze liczbą (F9) – pozycja kolejnego kamienia przygaszona, `NOT YET` w karcie
		var n := UiBits.panel(&"PanelPtagDone")
		var row := RoomBits.price_row(str(it.get("currency", "")), int(it.get("price", 0)), &"LabelLabel")
		(row.get_child(1) as Label).add_theme_color_override(&"font_color", Pal.FLESH_DARK)
		n.add_child(row)
		n.tooltip_text = tr("UI_NOT_YET")
		return n
	if str(it.get("currency", "")) == "years":  # M9: cena w latach – plakietka `scab` + ikona Lat, liczba `bone`
		var y := SchemBits.box(Pal.SCAB, 3, Vector4(11, 5, 11, 5), Pal.INK)
		var yrow := RoomBits.price_row("years", int(it.get("price", 0)), &"LabelLabel", why == "no_currency")
		if why != "no_currency":
			(yrow.get_child(1) as Label).add_theme_color_override(&"font_color", Pal.BONE)
		y.add_child(yrow)
		y.tooltip_text = tr("UI_YEARS_PRICE_TIP")
		return y
	var p := UiBits.panel(&"PanelPtag")
	if _is_credit(it):  # D256 T4: zamiast „0 Krwi” – koszt długu liczbą: kielich Daniny + `+50% ×2`
		p.add_child(_credit_row(it, &"LabelDark", CREDIT_ICON))
		p.tooltip_text = tr("UI_CREDIT_PRICE_TIP_FMT").format(it.get("desc_args", {}))
		return p
	p.add_child(RoomBits.price_row(str(it.get("currency", "")), int(it.get("price", 0)), &"LabelDark",
		why == "no_currency", true))
	return p


## D256 T4: Godzina na Kredyt (efekt `sand_on_credit`) – cena 0 Krwi, prawdziwy koszt to dług Daniny.
static func _is_credit(it: Dictionary) -> bool:
	return str(it.get("effect", "")) == "sand_on_credit"


## D256 T4: `1 / 2` (zakupy / limit) + trwający dług `DEBT ×1.5 · 2` (`run.tribute.debt_left`, `debt_next_mult`).
func _credit_state(it: Dictionary) -> String:
	var t: Dictionary = Run.snapshot().get("tribute", {}) if Run.is_alive else {}
	var uses := tr("UI_USES_FMT").format({"n": int(it.get("uses", 0)), "max": int(it.get("limit", 0))})
	var debt := J4TributeBadge.debt_text(t)
	return uses if debt == "" else "%s · %s" % [uses, debt]


## Koszt Kredytu: kielich Daniny (`icon_tribute`, `_reduced` przy krwi ograniczonej) + `+{pct}% ×{n}` (desc_args
## z danych – UI nic nie liczy).
func _credit_row(it: Dictionary, style: StringName, icon_px: Vector2) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.add_child(UiAssets.boxed(UiAssets.blood_variant(&"icon_tribute"), icon_px))
	row.add_child(UiBits.label(tr("UI_CREDIT_COST_FMT").format(it.get("desc_args", {})), style))
	return row


func _select(id: StringName) -> void:
	selected = id
	_frenzy_machine = -1
	_break_shackle = ""
	_say = ""
	if _pleased_t <= 0.0:
		_set_demon(_look())
	refresh()


## Demon patrzy na wybrany towar: lewa ściana (Krew) → look_left, prawa (Dusze) → look_right, lada → idle.
func _look() -> StringName:
	var it := _item(selected)
	match str(it.get("section", "")):
		"blood":
			return &"look_left"
		"souls":
			return &"look_right"
	return &"idle"


## Demon w fazie `run.demon_phase` (1–3): taśma `demon_counter_<anim>`, animacja `<anim>_p<n>` dla faz 2–3.
func _set_demon(anim: StringName) -> void:
	var id := StringName("demon_counter_%s" % anim)
	var phase := J4Bits.demon_phase(Run.snapshot()) if Run.is_alive else 1
	var name := UiAssets.blood_anim(id, anim if phase <= 1 else StringName("%s_p%d" % [anim, phase]))  # F4 (Q-252)
	var box := Vector2(DEMON_BOX)
	if UiAssets.sprite_frames(id) != null and _demon_anim.play(id, name):
		_demon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_demon.stretch_mode = TextureRect.STRETCH_SCALE
		_demon.custom_minimum_size = box
		_demon.size = box
		_demon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	else:
		_demon_anim.stop()
		UiAssets.fit(_demon, &"demon_counter_centre", box)
	_demon.position = Vector2(CX - _demon.size.x * 0.5, DEMON_BOTTOM - _demon.size.y)


func _on_bought(_p: Dictionary) -> void:
	_say = tr("UI_COUNTER_SAY_BOUGHT")
	_pleased_t = PLEASED_S
	_set_demon(&"pleased")


func _show_say() -> void:
	var text := _say
	if text == "":
		var it := _item(selected)
		text = tr(str(it.get("say_key", ""))) if not it.is_empty() else tr("UI_COUNTER_SAY_IDLE")
	_bubble_text.text = text
	var font := _bubble_text.get_theme_font(&"font")
	var fs := _bubble_text.get_theme_font_size(&"font_size")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else 0.0
	_bubble_text.custom_minimum_size = Vector2(minf(ceilf(w) + 2.0, BUBBLE_W - 36), 0)
	_place_later.call_deferred()


## Dymek i karta po przeliczeniu rozmiarów (autowrap liczy wysokość dopiero w układzie).
func _place_later() -> void:
	_bubble_text.size = Vector2(_bubble_text.custom_minimum_size.x, 0)
	_bubble.reset_size()
	_bubble.position = Vector2(roundf(BUBBLE_AT.x - _bubble.size.x * 0.5), BUBBLE_AT.y - _bubble.size.y)
	_offer.reset_size()


# --- karta wybranego towaru ---------------------------------------------------------------------------------------

func _build_offer() -> void:
	UiBits.clear(_offer)
	var it := _item(selected)
	var col := UiBits.vbox(8)
	_offer.add_child(col)
	if it.is_empty():
		_offer.theme_type_variation = &"PanelOfferHelp"
		col.add_child(_wrap(UiBits.label(tr("UI_COUNTER_HELP"), &"LabelBody")))
		col.add_child(_wrap(UiBits.label(tr("UI_COUNTER_NOTE"), &"LabelMuted")))
		return
	_offer.theme_type_variation = &"PanelOffer"
	var hd := UiBits.hbox(12)
	var name_l := UiBits.label(tr(str(it.get("name_key", ""))), &"LabelPlaque")
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(name_l)
	hd.add_child(UiBits.label(tr(CATS.get(str(it.get("effect", "")), "UI_CAT_TIME")), &"LabelMuted"))
	col.add_child(hd)
	var desc := tr(str(it.get("desc_key", ""))).format(it.get("desc_args", {}))
	col.add_child(_wrap(UiBits.label(desc, &"LabelBody")))
	var state := _state_line(it)
	if state != "":
		col.add_child(UiBits.label(state, &"LabelMuted"))
	var acts := _buy_actions(StringName(str(it["id"])))
	if str(it.get("target", "")) == "machine":
		col.add_child(_machine_pick(acts))
	elif str(it.get("target", "")) == "shackle" and _has_param(acts, "shackle"):
		col.add_child(_shackle_pick(acts))
	var ft := UiBits.hbox(12)
	var why := str(it.get("why", ""))
	var act := _pick_action(acts)
	var cur := str(it.get("currency", ""))
	var amount := int(it.get("price", 0))
	var cost: Dictionary = act.get("cost", {})
	# Hartowanie: cena poziomu wybranej Maszyny (`cost` akcji)
	if _frenzy_machine >= 0 and (act.get("params", {}) as Dictionary).has("machine") and cost.has(cur):
		amount = int(cost[cur])
		why = str(act.get("why_disabled", why)) if not bool(act.get("enabled", false)) else ""
	var price := _credit_row(it, &"LabelPlaque", CREDIT_ICON * 1.5) if _is_credit(it) \
		else RoomBits.price_row(cur, amount, &"LabelPlaque", why == "no_currency", false, 3)
	if why == "not_yet":  # NOT YET – cena liczbą, przygaszona jak plakietka na półce (`flesh-dark`)
		(price.get_child(1) as Label).add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.alignment = BoxContainer.ALIGNMENT_BEGIN
	ft.add_child(price)
	var b := PlaqueButton.make("", Vector2(0, 64))
	b.focus_mode = Control.FOCUS_NONE
	var ok := not act.is_empty() and bool(act.get("enabled", false))
	b.disabled = not ok
	var why_b := _why(it, act)
	b.text = tr("UI_BUY") if ok else (tr("UI_PICK_SHACKLE") if why_b == "pick_shackle" else \
		tr("WHY_%s" % why_b.to_upper()))
	b.pressed.connect(_on_buy.bind(act))
	TutorialHint.tag(b, "counter_buy")
	ft.add_child(b)
	col.add_child(ft)


## Etykieta z zawijaniem o stałej szerokości wnętrza karty (wysokość liczona od razu, bez skoku układu).
func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(OFFER_W - 46, 0)
	l.size = l.custom_minimum_size
	return l


static func _has_param(acts: Array, key: String) -> bool:
	return not acts.is_empty() and (acts[0]["params"] as Dictionary).has(key)


## M9: wybór noszonych Kajdan do Zerwania – przycisk z nazwą (wybrane `Button`, podpowiedź: efekt); Ostatnie nie
## mają akcji.
## Zablokowane (np. brak lat) – podpis z `why_disabled` w przycisku BUY.
func _shackle_pick(acts: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	var st := ShackleBits.years_state()
	for a: Dictionary in acts:
		var id := str(a["params"]["shackle"])
		var sh := ShackleBits.find(st, id)
		var b := RoomBits.small_button(ShackleBits.shackle_name(sh), id == _break_shackle)
		b.seal = false
		b.tooltip_text = ShackleBits.tooltip(sh, int(st.get("break_price", 0)))
		b.pressed.connect(func() -> void:
			_break_shackle = id
			_dirty = true)
		flow.add_child(b)
	return flow


func _why(it: Dictionary, act: Dictionary) -> String:
	var w := str(act.get("why_disabled", "")) if not act.is_empty() else ""
	if w == "":
		w = str(it.get("why", "")) if str(it.get("why", "")) != "" else "no_target"
	return w


## Linia stanu pod opisem: oferta + odnowienie, poziom Okupu, zakupy / limit, kamień `NOT YET`.
func _state_line(it: Dictionary) -> String:
	var c := _counter()
	var why := str(it.get("why", ""))
	if why == "not_yet":
		return tr("UI_NOT_YET_MS_FMT").format({"m": str(it.get("milestone", ""))})
	if why == "locked":  # requires_unlock (D240c): odblokowuje zębatka drzewka Maszyny
		return tr("UI_COUNTER_LOCKED_HINT")
	if _is_credit(it):  # D256 T4: zakupy / limit + trwający dług
		return _credit_state(it)
	if str(it.get("effect", "")) == "add_floor_slot":  # D243: miejsca posadzki teraz / sufit (liczby ze stanu i danych)
		return tr("UI_FLOOR_SLOTS_FMT").format({"n": int(Run.snapshot().get("slots_total", 0)),
			"max": str((it.get("desc_args", {}) as Dictionary).get("max", "?"))})
	if str(it.get("effect", "")) == "chute_upgrade":  # Z08: poziom Tłumu / Sita z podglądu akcji
		var acts := _buy_actions(StringName(str(it.get("id", ""))))
		var pv: Dictionary = (acts[0] as Dictionary).get("preview", {}) if not acts.is_empty() else {}
		if not pv.is_empty():
			var key := "UI_CROWD_LEVEL_FMT" if str(pv.get("path", "")) == "crowd" else "UI_SIEVE_LEVEL_FMT"
			return tr(key).format({"n": int(pv.get("level", 0)), "max": int(pv.get("max", 0))})
	var offer := str(it.get("offer", ""))
	if offer != "":
		var left: Dictionary = c.get("offer", {})
		var mx: Dictionary = c.get("offer_max", {})
		return "%s · %s" % [tr("UI_OFFER_FMT").format({"n": int(left.get(offer, 0)), "max": int(mx.get(offer, 0))}),
			tr("UI_RESTOCK_FMT").format({"t": RoomBits.mmss(float(c.get("restock_left_s", 0.0)))})]
	if str(it.get("effect", "")) == "ransom_step":
		return tr("UI_RANSOM_NOW_FMT").format({"now": roundi(float(c.get("ransom_pct", 0.0)) * 100.0),
			"max": roundi(float(c.get("ransom_cap", 0.0)) * 100.0)})
	if int(it.get("limit", 0)) > 0:
		return tr("UI_USES_FMT").format({"n": int(it.get("uses", 0)), "max": int(it["limit"])})
	if int(it.get("uses", 0)) > 0:
		return tr("UI_USED_FMT").format({"n": int(it["uses"])})
	return ""


func _buy_actions(id: StringName) -> Array:
	var out: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and StringName(str(a["params"].get("item", ""))) == id:
			out.append(a)
	return out


## Akcja do BUY: przy Szale – ta z wybraną Maszyną, przy Zerwaniu – z wybranymi Kajdanami (bez wyboru: pierwsza,
## zablokowana z `no_target`).
func _pick_action(acts: Array) -> Dictionary:
	if acts.is_empty():
		return {}
	if _has_param(acts, "shackle"):
		for a: Dictionary in acts:
			if str(a["params"]["shackle"]) == _break_shackle:
				return a
		var b0: Dictionary = (acts[0] as Dictionary).duplicate()
		b0["enabled"] = false
		b0["why_disabled"] = "pick_shackle"
		return b0
	if not (acts[0]["params"] as Dictionary).has("machine"):
		return acts[0]
	for a: Dictionary in acts:
		if int(a["params"]["machine"]) == _frenzy_machine:
			return a
	var a0: Dictionary = (acts[0] as Dictionary).duplicate()
	a0["enabled"] = false
	a0["why_disabled"] = "no_target"
	return a0


## Wybór Maszyny dla Szału (ROBOCZE: w karcie Lady, API.md M4) – przyciski z nazwą Maszyny, wybrana `bone`.
func _machine_pick(acts: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	var machines := {}
	for m: Dictionary in Run.snapshot().get("machines", []):
		machines[int(m["id"])] = m
	for a: Dictionary in acts:
		var mid := int(a["params"]["machine"])
		var m: Dictionary = machines.get(mid, {})
		var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
		var label := "%s #%d" % [tr(def.name_key) if def != null else "?", mid]
		if int(m.get("temper", 0)) > 0:  # Hartowanie (Z14 L3): poziom Maszyny ze snapshotu
			label += " · " + tr("UI_TEMPER_LEVEL_FMT").format({"n": int(m["temper"])})
		var b := RoomBits.small_button(label, mid == _frenzy_machine)
		b.seal = false
		b.pressed.connect(func() -> void:
			_frenzy_machine = mid
			_dirty = true)
		flow.add_child(b)
	return flow


func _on_buy(act: Dictionary) -> void:
	if act.is_empty():
		return
	var r := GameAPI.decide({"id": "buy_counter", "params": act["params"]})
	if not bool(r.get("ok", false)):
		_say = tr("UI_COUNTER_SAY_POOR")
	_dirty = true
