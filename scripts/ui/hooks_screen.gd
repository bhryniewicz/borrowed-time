# Hakownia i Piec – THE HOOKS (M7 §2, §8; makieta ScreenHooks v3, system designu – D56; spec
# docs/grafika/ekrany/hooks.md). Nakładka na pole gry 1416×960, czas PŁYNIE (`open_room {room: hooks}` bez pauzy).
# Tło `bg_hooks` ×3, napis `THE HOOKS · BLOOD ONLY · …`, belka `hooks_beam` ×3 z 5 miejscami (HX makiety): kupiony
# hak `hooks_hook` ×4 (wolny / z Trofeum ×5), następny do kupienia `+1 HOOK · 50` (`buy_hook`), dalsze gwóźdź +
# `NO HOOK`; suma `KILLS GIVE +n% · HOOKS n / max`; Piec ×5 (zimny / pali – taśma `furnace_burn` Animatora, po
# spaleniu raz `furnace_flare`, na `hit_frame` plakietka efektu `+piasek`) z plakietką `THE FURNACE · BURN A TROPHY ·
# +{burn_sand_s}`; taca `THE TRAY · n / 4` z kartami Trofeów (specjalne – ramka `alarm` i `!`); panel `BURN OR HANG?`
# (wybrane specjalne – jego efekt). Powieszone Trofea kołyszą się (`hooks_sway_<rodzaj>[_reduced]`, każdy hak od
# innej klatki). Klik karty → wybór (stan UI); klik wolnego haka → `trophy_hang`, klik Pieca → `trophy_burn` /
# `trophy_unhang_burn`; klik powieszonego → wybór. Demon ze stałym miejscem (W2, Q-132 a – RoomDemon).
# Dane: `run.trophies` (TrophyBits.state()) i available_actions – nic nie liczy.
class_name HooksScreen
extends Control

signal close_requested

const HX: Array[int] = [150, 330, 510, 690, 870]  # x środków haków (makieta HX)
const BEAM_AT := Vector2(60, 196)
const HOOK_Y := 228
const NAIL_Y := 232
const HUNG_Y := 287  # Trofeum wisi od wiersza 13 haka ×4 (top + hook.h − 9)
const HOOK_LABEL_Y := 410
const BUY_Y := 300
const SUM_AT := Vector2(60, 500)
const SUM_NOTE_W := 380
const FURNACE_AT := Vector2(1060, 250)
const FURNACE_LABEL_Y := 500
const TRAY_AT := Vector2(40, 600)
const TRAY_W := 1000
const CARD_W := 226
const DET_AT := Vector2(1076, 600)
const DET_W := 300
const TROPHY_SCALE := 5
const FLOAT_S := 1.4  # plakietka efektu spalenia nad Piecem (s)
const FLOAT_PX_S := 30.0  # tempo unoszenia (px/s, krokami po 3 px)
const NAV := [
	[&"backroom", "UI_NAV_BACKROOM"], [&"choir", "UI_NAV_CHOIR"], [&"alembic", "UI_NAV_ALEMBIC"],
	[&"hooks", "UI_NAV_HOOKS"], [&"chapel", "UI_NAV_CHAPEL"],
]

var _wall_sub: Label
var _hooks: Control
var _furnace: TextureRect
var _furnace_anim := UiAnim.new()
var _furnace_label: Control
var _sum: PanelContainer
var _tray: PanelContainer
var _det: PanelContainer
var _badge: PanelContainer
var _sel := {}  # {src: "tray", id} / {src: "hook", i}
var _key := ""
var _clock := 0.0
var _flaring := false  # `furnace_flare` w toku (po spaleniu)
var _flare_hit := false
var _flare_text := ""
var _floats: Array[Dictionary] = []  # plakietki efektu nad Piecem {node, t}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(RoomBits.backdrop(&"bg_hooks"))
	var w := RoomBits.wall(tr("UI_THE_HOOKS"), "")
	_wall_sub = UiBits.label("", &"LabelMuted")
	(w.get_child(0) as HBoxContainer).add_child(_wall_sub)
	w.position = Vector2(40, 156)
	add_child(w)
	var beam := UiAssets.sprite(&"hooks_beam")
	beam.position = BEAM_AT
	add_child(beam)
	_hooks = Control.new()
	_hooks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hooks)
	_furnace = UiAssets.sprite(&"furnace_cold")
	_furnace.position = FURNACE_AT
	_furnace_anim.target = _furnace
	_furnace.add_child(_furnace_anim)
	RoomBits.clickable(_furnace, _on_furnace)
	add_child(_furnace)
	_furnace_label = Control.new()
	_furnace_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_furnace_label)
	_sum = UiBits.panel(&"PanelSumBlood")
	_sum.position = SUM_AT
	add_child(_sum)
	_tray = UiBits.panel(&"PanelContainer")
	_tray.position = TRAY_AT
	_tray.custom_minimum_size = Vector2(TRAY_W, 0)
	add_child(_tray)
	_det = UiBits.panel(&"PanelContainer")
	_det.position = DET_AT
	_det.custom_minimum_size = Vector2(DET_W, 0)
	add_child(_det)
	_badge = RoomBits.badge_run()
	add_child(_badge)
	add_child(RoomDemon.new("UI_DEMON_SAY_HOOKS"))
	M6Nav.build(self, &"hooks", NAV, func() -> void: close_requested.emit())
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _key = "")
	EventBus.trophy_burnt.connect(_on_trophy_burnt)
	_furnace_anim.finished.connect(_on_flare_finished)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func _process(delta: float) -> void:
	if _flaring and not _flare_hit and _furnace_anim.frame() >= _furnace_anim.hit_frame():
		_flare_hit = true
		_float_effect(_flare_text)
	_tick_floats(delta)
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		refresh()


func _state() -> Dictionary:
	return TrophyBits.state()


func _actions() -> Array:
	return SurvivorBits.actions()


## Klucz przebudowy bez wieku Trofeów (`age_s` rośnie co klatkę – przebudowa zatrzymywałaby kołysanie).
static func _stable(st: Dictionary) -> String:
	var c := st.duplicate(true)
	for k in ["tray", "hung", "hung_list"]:
		for t: Variant in c.get(k, []):
			if t is Dictionary:
				(t as Dictionary).erase("age_s")
	return JSON.stringify(c)


func refresh() -> void:
	RoomBits.set_badge_run(_badge)
	var st := _state()
	var acts := _actions()
	var buy := SurvivorBits.find(acts, ["buy_hook"])
	var key := "%s|%s|%s|%s|%s|%s" % [_stable(st), JSON.stringify(buy), JSON.stringify(_sel),
		Settings.blood_mode, Settings.reduce_motion, TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	if not _sel.is_empty() and _selected(st).is_empty():
		_sel = {}
	_wall_sub.text = tr("UI_HOOKS_SUB_FMT").format({"pct": _each_pct(st)})
	_build_hooks(st, buy)
	_build_sum(st)
	_build_furnace(st)
	_build_tray(st)
	_build_det(st)


# --- haki ---------------------------------------------------------------------------------------------------------

func _hooks_owned(st: Dictionary) -> int:
	return int(st.get("hooks", DB.balance.get_value("trophies.hooks_start", 0)))


func _hung(st: Dictionary) -> Array:
	var h: Variant = st.get("hung", [])
	return h if h is Array else []


func _build_hooks(st: Dictionary, buy: Dictionary) -> void:
	UiBits.clear(_hooks)
	var owned := _hooks_owned(st)
	var hung := _hung(st)
	var hmax := int(st.get("hooks_max", DB.balance.get_value("trophies.hooks_max", HX.size())))
	var sel := _selected(st)
	var hangable := not sel.is_empty() and str(_sel.get("src", "")) == "tray" and TrophyBits.can_hang(sel)
	for i in mini(hmax, HX.size()):
		var x := HX[i]
		if i < owned:
			var t: Variant = hung[i] if i < hung.size() else null
			var hook := UiAssets.sprite(&"hooks_hook")
			hook.position = Vector2(x - hook.size.x * 0.5, HOOK_Y)
			_hooks.add_child(hook)
			var lbl: PanelContainer
			if t is Dictionary and not (t as Dictionary).is_empty():
				var tr_d: Dictionary = t
				var pic := UiAssets.sprite(TrophyBits.art(tr_d), TROPHY_SCALE)
				pic.position = Vector2(roundf(x - pic.size.x * 0.5), HUNG_Y)
				_hooks.add_child(pic)
				_sway(pic, tr_d, i)
				RoomBits.clickable(pic, _select.bind({"src": "hook", "i": i}))
				if str(_sel.get("src", "")) == "hook" and int(_sel.get("i", -1)) == i:
					_outline(pic)
				var row := UiBits.hbox(4)
				row.add_child(UiBits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)}), &"LabelLabel", Pal.FLESH))
				row.add_child(UiBits.currency_icon("blood"))
				lbl = RoomBits.map_label(TrophyBits.name_of(tr_d), row)
			else:
				lbl = RoomBits.map_label(tr("UI_FREE_HOOK"), null)
				(lbl.get_child(0).get_child(0) as Label).add_theme_color_override(&"font_color", Pal.FLESH_DARK)
				if hangable:
					RoomBits.clickable(hook, _hang.bind(i))
					_outline(hook)
			_place_under(lbl, x, HOOK_LABEL_Y)
		else:
			var nail := UiAssets.sprite(&"hooks_nail")
			nail.position = Vector2(x - nail.size.x * 0.5, NAIL_Y)
			_hooks.add_child(nail)
			if i == owned and not buy.is_empty() and str(buy.get("why_disabled", "")) != "max_hooks":
				_place_under(_buy_button(buy, st), x, BUY_Y)
			else:
				var l := RoomBits.map_label(tr("UI_NO_HOOK"), null)
				(l.get_child(0).get_child(0) as Label).add_theme_color_override(&"font_color", Pal.FLESH_DARK)
				_place_under(l, x, BUY_Y)


## Kołysanie powieszonego Trofeum (`hooks_sway_<rodzaj>` / `_reduced` – Animator): klatka startowa wg indeksu haka,
## żeby haki nie bujały się równo; brak taśmy → sprite statyczny. „Ogranicz ruch” – UiAnim stoi na klatce 0.
func _sway(pic: TextureRect, t: Dictionary, hook_i: int) -> void:
	var kind := String(TrophyBits.art(t)).trim_prefix("trophy_").trim_suffix("_reduced")
	var id := UiAssets.blood_variant(StringName("hooks_sway_%s" % kind))
	if UiAssets.sprite_frames(id) == null:
		return
	var anim := UiAnim.new(pic)
	pic.add_child(anim)
	if UiAssets.show_art(pic, anim, id, TROPHY_SCALE, UiAssets.frame_size(id)):
		anim.show_frame(hook_i % maxi(1, anim.frame_count()))


## Premia jednego Haka w % (snapshot `hook_bonus_each` – stat z modyfikatorami).
func _each_pct(st: Dictionary) -> String:
	return TextFmt.fmt(st.get("hook_bonus_each", DB.balance.get_value("trophies.hook_bonus", 0.0)), "pct")


func _place_under(c: Control, cx: float, y: float) -> void:
	_hooks.add_child(c)
	c.reset_size()
	c.position = Vector2(roundf(cx - c.size.x * 0.5), y)


## `+1 HOOK · 50` (ikona Krwi): akcja `buy_hook`, cena z `cost.blood`; brak Krwi → cena `alarm`, przycisk void-2.
func _buy_button(a: Dictionary, st: Dictionary) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var row := UiBits.hbox(6)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.label(tr("ACTION_BUY_HOOK"), &"LabelLabel", null if ok else Pal.FLESH_DARK))
	var price := int((a.get("cost", {}) as Dictionary).get("blood", st.get("next_hook_cost", 0)))
	var poor := not ok and str(a.get("why_disabled", "")) == "no_blood"
	row.add_child(RoomBits.price_row("blood", price, &"LabelLabel", poor))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 16)
	row.minimum_size_changed.connect(fit)
	fit.call()
	b.resized.connect(func() -> void: b.position.x = roundf(HX[_hooks_owned(st)] - b.size.x * 0.5))
	if not ok and not a.is_empty():
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b


func _build_sum(st: Dictionary) -> void:
	UiBits.clear(_sum)
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var n := _hung(st).filter(func(t: Variant) -> bool:
		return t is Dictionary and not (t as Dictionary).is_empty()).size()
	row.add_child(UiBits.label(tr("UI_HOOKS_SUM_FMT").format({"pct": TextFmt.fmt(st.get("bonus", 0.0), "pct")}),
		&"LabelTitle"))
	row.add_child(UiBits.currency_icon("blood"))
	row.add_child(UiBits.label("· " + tr("UI_HOOKS_COUNT_FMT").format({"n": n, "max": _hooks_owned(st)})))
	var hmax := int(st.get("hooks_max", DB.balance.get_value("trophies.hooks_max", 0)))
	var each := float(st.get("hook_bonus_each", DB.balance.get_value("trophies.hook_bonus", 0.0)))
	var note := UiBits.label(tr("UI_HOOKS_SUM_NOTE_FMT").format({"max": hmax, "pct": TextFmt.fmt(each * hmax, "pct")}),
		&"LabelBody", Pal.BONE_SHADE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD  # PL dłuższe – zawija się, nie wchodzi pod plakietkę Pieca
	note.custom_minimum_size = Vector2(SUM_NOTE_W, 0)
	row.add_child(note)
	_sum.add_child(row)


# --- Piec ---------------------------------------------------------------------------------------------------------

func _build_furnace(st: Dictionary) -> void:
	var hot := not _sel.is_empty()
	if _flaring:
		pass  # `flare` dogrywa się do końca, potem _on_flare_finished przebudowuje
	elif hot and not Settings.reduce_motion and UiAssets.sprite_frames(&"furnace_burn") != null:
		_furnace_anim.play(&"furnace_burn", &"burn")
	else:
		_furnace_anim.stop()
		UiAssets.set_sprite(_furnace, &"furnace_burn_0" if hot else &"furnace_cold")
	if hot:
		_outline(_furnace)
	else:
		for c in _furnace.get_children():
			if c is PanelContainer:
				c.queue_free()
	UiBits.clear(_furnace_label)
	var row := UiBits.hbox(6)
	row.add_child(UiBits.label(_furnace_sub(st), &"LabelLabel", Pal.FLESH))
	row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	var l := RoomBits.map_label(tr("UI_THE_FURNACE"), row)
	var kc := TrophyBits.kill_cap(st)
	if not kc.is_empty():
		(l.get_child(0) as VBoxContainer).add_child(_kill_limit(kc))
	_furnace_label.add_child(l)
	l.reset_size()
	l.position = Vector2(roundf(FURNACE_AT.x + 120 - l.size.x * 0.5), FURNACE_LABEL_Y)


## `BURN A TROPHY · +0:15 · CAP`: piasek wybranego Trofeum (albo pierwszego z tacy / Haków) po limicie zabójstw.
func _furnace_sub(st: Dictionary) -> String:
	var t := _selected(st)
	var pv := TrophyBits.preview(t) if not t.is_empty() else {}
	if not TrophyBits.has_sand(pv):
		pv = TrophyBits.first_preview(st)
	return tr("UI_FURNACE_SUB_FMT").format({"t": _burn_short(pv).trim_prefix("+")})


## Pasek limitu przy Piecu: `KILL LIMIT 0:07 LEFT` + `MeterThin` (reszta / limit) – ten sam limit co `KILLS` w HUD.
func _kill_limit(kc: Dictionary) -> Control:
	var col := UiBits.vbox(4)
	col.size_flags_horizontal = Control.SIZE_FILL
	var left: float = kc["left"]
	var cap: float = kc["cap"]
	var lbl := UiBits.label(tr("UI_KILL_LIMIT_LINE_FMT").format({"left": TextFmt.fmt(left, "mmss")}), &"LabelLabel",
		Pal.BONE_SHADE if left > 0.0 else Pal.FLESH_DARK)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl)
	var bar := ProgressBar.new()
	bar.theme_type_variation = &"MeterThin"
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = 1.0
	bar.value = clampf(left / cap, 0.0, 1.0) if cap > 0.0 else 0.0
	col.add_child(bar)
	return col


# --- taca ---------------------------------------------------------------------------------------------------------

func _tray_list(st: Dictionary) -> Array:
	var t: Variant = st.get("tray", [])
	return t if t is Array else []


func _build_tray(st: Dictionary) -> void:
	UiBits.clear(_tray)
	var col := UiBits.vbox(10)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tray := _tray_list(st)
	var title := UiBits.label(tr("UI_TRAY_TITLE_FMT").format({"n": tray.size(),
		"max": int(st.get("tray_max", DB.balance.get_value("trophies.tray_max", 0)))}), &"LabelTitle")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiBits.label(tr("UI_TRAY_NOTE"), &"LabelLabel", Pal.FLESH))
	col.add_child(head)
	var cards := UiBits.hbox(12)
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.mouse_filter = Control.MOUSE_FILTER_PASS
	if tray.is_empty():
		var e := UiBits.label(tr("UI_TRAY_EMPTY"), &"LabelBody", Pal.BONE_SHADE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD
		e.custom_minimum_size = Vector2(TRAY_W - 40, 64)
		cards.add_child(e)
	for t: Variant in tray:
		if t is Dictionary:
			cards.add_child(_card(t))
	col.add_child(cards)
	_tray.add_child(col)


## Karta Trofeum (.rm-card.tro): ikona ×5, nazwa 24, skąd, `BURN +{burn_sand_s} · HANG +5%` / `ONLY BURNS · +2 YEARS`;
## specjalne – ramka `alarm` i `!`; wybrana – `PanelTrophyCardOn`.
func _card(t: Dictionary) -> Control:
	var on := str(_sel.get("src", "")) == "tray" and str(_sel.get("id", "")) == str(t.get("id", ""))
	var special := TrophyBits.is_special(t)
	var p := UiBits.panel(&"PanelTrophyCardOn" if on else (&"PanelTrophyCardRare" if special else &"PanelTrophyCard"))
	p.custom_minimum_size = Vector2(CARD_W, 236)
	RoomBits.clickable(p, _select.bind({"src": "tray", "id": t.get("id", "")}))
	var col := UiBits.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := UiAssets.sprite(TrophyBits.art(t), TROPHY_SCALE)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var n := UiBits.label(TrophyBits.name_of(t), &"LabelTitle")
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD
	n.custom_minimum_size = Vector2(CARD_W - 30, 0)
	col.add_child(n)
	var from := TrophyBits.from_of(t)
	if from != "":
		var f := UiBits.label(from, &"LabelLabel", Pal.BONE_SHADE)
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f.autowrap_mode = TextServer.AUTOWRAP_WORD
		f.custom_minimum_size = Vector2(CARD_W - 30, 0)
		col.add_child(f)
	var v := UiBits.label(_card_line(t), &"LabelLabel")
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.custom_minimum_size = Vector2(CARD_W - 30, 0)
	col.add_child(v)
	p.add_child(col)
	if special:
		var wrap := Control.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_PASS
		wrap.custom_minimum_size = p.custom_minimum_size
		wrap.add_child(p)
		var bang := _bang()
		wrap.add_child(bang)
		bang.reset_size()
		bang.position = Vector2(CARD_W - bang.size.x + 10, -12)
		return wrap
	return p


## Linia karty (Q-137 a): zawsze od `BURN` – zwykłe `BURN +piasek · HANG +5%`, specjalne `BURN {efekt} · HANG +5%`
## (TROPHY_<KIND>_EFFECT – krótki, bez „Burn:”); Klepsydra (nie wisi) – `BURN {efekt}` (tekst mówi, że nie wisi).
func _card_line(t: Dictionary) -> String:
	var hang := "%s %s" % [tr("ACTION_TROPHY_HANG"), tr("UI_PCT_FMT").format({"pct": _each_pct(_state())})]
	if TrophyBits.is_special(t):
		var burn := "%s %s" % [tr("ACTION_TROPHY_BURN"), TrophyBits.effect_of(t)]
		return burn if not TrophyBits.can_hang(t) else "%s · %s" % [burn, hang]
	return "%s %s · %s" % [tr("ACTION_TROPHY_BURN"), _burn_short(TrophyBits.preview(t)), hang]


## Krótki efekt spalenia zwykłego Trofeum: piasek PO limicie zabójstw (`burn_preview.sand_s`, ` · CAP` – P-050 A,
## F9); bez podglądu (pusta taca) – liczba z danych.
func _burn_short(pv: Dictionary) -> String:
	if TrophyBits.has_sand(pv):
		return TrophyBits.sand_text(pv)
	return "+" + TextFmt.fmt(DB.balance.get_value("trophies.burn_sand_s", 0), "mmss")


func _bang() -> PanelContainer:
	var b := UiBits.panel(&"PanelBang")
	b.custom_minimum_size = Vector2(22, 22)
	var l := UiBits.label("!", &"LabelDark")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b


# --- panel BURN OR HANG? ------------------------------------------------------------------------------------------

func _build_det(st: Dictionary) -> void:
	UiBits.clear(_det)
	var col := UiBits.vbox(8)
	var t := _selected(st)
	if not t.is_empty() and TrophyBits.is_special(t):
		col.add_child(UiBits.label(TrophyBits.name_of(t), &"LabelTitle"))
		var from := UiBits.label(tr("UI_SPECIAL_FROM_FMT").format({"from": TrophyBits.from_of(t)}), &"LabelLabel",
			Pal.FLESH)
		from.autowrap_mode = TextServer.AUTOWRAP_WORD
		from.custom_minimum_size = Vector2(DET_W - 32, 0)
		col.add_child(from)
		col.add_child(_det_row(tr("ACTION_TROPHY_BURN"), UiBits.label(TrophyBits.effect_of(t))))
		if TrophyBits.has_sand(TrophyBits.preview(t)):
			_det_cap_row(col, st)
		var hang: Control = UiBits.label(tr("UI_NO"))
		if TrophyBits.can_hang(t):
			hang = UiBits.hbox(4)
			hang.add_child(UiBits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)})))
			hang.add_child(UiBits.currency_icon("blood"))
		col.add_child(_det_row(tr("ACTION_TROPHY_HANG"), hang))
		col.add_child(_det_help("UI_SPECIAL_HELP"))
	else:
		col.add_child(UiBits.label(tr("UI_BURN_OR_HANG"), &"LabelTitle"))
		var pv := TrophyBits.preview(t) if not t.is_empty() else TrophyBits.first_preview(st)
		col.add_child(_det_row(tr("ACTION_TROPHY_BURN"), UiBits.label(_burn_short(pv))))
		_det_cap_row(col, st)
		var hang := UiBits.hbox(4)
		hang.add_child(UiBits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)})))
		hang.add_child(UiBits.currency_icon("blood"))
		hang.add_child(UiBits.label(tr("UI_TILL_DEATH")))
		col.add_child(_det_row(tr("ACTION_TROPHY_HANG"), hang))
		col.add_child(_det_row(tr("UI_SPECIAL_ROW"), UiBits.label(tr("UI_OWN_EFFECT"), &"LabelLabel", Pal.ALARM)))
		col.add_child(_det_help("UI_BURN_HELP"))
	_det.add_child(col)


## Wiersz `KILL LIMIT 0:07 LEFT` (`flesh`) – Piec dzieli limit C3 z zabójstwami (P-050 A); bez limitu – nic.
func _det_cap_row(col: VBoxContainer, st: Dictionary) -> void:
	var kc := TrophyBits.kill_cap(st)
	if kc.is_empty():
		return
	var l := UiBits.label(tr("UI_KILL_LIMIT_LINE_FMT").format({"left": TextFmt.fmt(kc["left"], "mmss")}),
		&"LabelLabel", Pal.FLESH)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(DET_W - 32, 0)
	col.add_child(l)


func _det_row(name: String, value: Control) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiBits.label(name)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if value is Label:
		(value as Label).autowrap_mode = TextServer.AUTOWRAP_WORD
		(value as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size = Vector2(DET_W - 32 - 80, 0)
	row.add_child(value)
	return row


func _det_help(key: String) -> Label:
	var p := UiBits.label(tr(key), &"LabelBody", Pal.BONE_SHADE)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD
	p.custom_minimum_size = Vector2(DET_W - 32, 0)
	return p


# --- wybór i akcje ------------------------------------------------------------------------------------------------

func _selected(st: Dictionary) -> Dictionary:
	match str(_sel.get("src", "")):
		"tray":
			for t: Variant in _tray_list(st):
				if t is Dictionary and str((t as Dictionary).get("id", "")) == str(_sel.get("id", "")):
					return t
		"hook":
			var h := _hung(st)
			var i := int(_sel.get("i", -1))
			if i >= 0 and i < h.size() and h[i] is Dictionary:
				return h[i]
	return {}


func _select(s: Dictionary) -> void:
	_sel = {} if _sel == s else s
	_key = ""
	refresh()


## Wolny hak → `trophy_hang {trophy}` (hak wybiera system: pierwszy wolny; `hook` – do Q-135, gdy akcja go przyjmie).
func _hang(_hook: int) -> void:
	var a := SurvivorBits.find(_actions(), ["trophy_hang"], {"trophy": _sel.get("id", "")})
	if not a.is_empty():
		SurvivorBits.decide(a)
	_sel = {}
	_key = ""


func _on_furnace() -> void:
	if _sel.is_empty():
		return
	var a: Dictionary
	if str(_sel.get("src", "")) == "tray":
		a = SurvivorBits.find(_actions(), ["trophy_burn"], {"trophy": _sel.get("id", "")})
	else:
		var t := _selected(_state())
		a = SurvivorBits.find(_actions(), ["trophy_unhang_burn"], {"trophy": t.get("id", "")})
	if not a.is_empty():
		SurvivorBits.decide(a)
	_sel = {}
	_key = ""


# --- spalenie: `furnace_flare` i plakietka efektu -----------------------------------------------------------------

## Ręczne spalenie (`trophy_burnt {auto: false}`): raz `flare` (hit → plakietka efektu), potem stan Pieca.
## „Ogranicz ruch” – bez taśmy, od razu plakietka (stan końcowy).
func _on_trophy_burnt(p: Dictionary) -> void:
	if bool(p.get("auto", false)) or not is_visible_in_tree():
		return
	var kind := str(p.get("kind", ""))
	_flare_text = TrophyBits.effect_of({"kind": kind}, p) if bool(p.get("special", false)) else _burn_short(p)
	_furnace_anim.stop()  # ta sama taśma po raz drugi – od klatki 0
	if Settings.reduce_motion or not _furnace_anim.play(&"furnace_flare", &"flare"):
		_float_effect(_flare_text)
		return
	_flaring = true
	_flare_hit = false


func _on_flare_finished() -> void:
	if not _flaring:
		return
	_flaring = false
	if not _flare_hit:
		_float_effect(_flare_text)
	_key = ""
	refresh()


## Plakietka efektu nad Piecem (`+piasek po limicie` / tekst specjalnego) – w górę całymi pikselami, znika po FLOAT_S.
func _float_effect(text: String) -> void:
	if text == "":
		return
	var p := UiBits.panel(&"PanelPull")
	p.add_child(UiBits.label(text, &"LabelDark"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.reset_size()
	p.position = Vector2(roundf(FURNACE_AT.x + 120 - p.size.x * 0.5), FURNACE_AT.y - p.size.y - 8)
	_floats.append({"node": p, "t": FLOAT_S, "y": p.position.y})


func _tick_floats(delta: float) -> void:
	for f in _floats.duplicate():
		f["t"] = float(f["t"]) - delta
		var n := f["node"] as Control
		if float(f["t"]) <= 0.0:
			n.queue_free()
			_floats.erase(f)
		elif not Settings.reduce_motion:
			n.position.y = float(f["y"]) - floorf((FLOAT_S - float(f["t"])) * FLOAT_PX_S / 3.0) * 3.0


## Obrys wyboru 3 px `bone` (.rm-o.hl / .sel) – PanelSelect na obiekcie.
func _outline(c: Control) -> void:
	var o := UiBits.panel(&"PanelSelect")
	o.position = Vector2(-3, -3)
	o.size = c.size + Vector2(6, 6)
	c.add_child(o)
