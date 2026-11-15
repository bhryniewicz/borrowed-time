# Szczegół Maszyny – dymek obok Maszyny w Piwnicy (E6, D187: tylko wygląd v3 na istniejących danych; wzorce
# Screens/machine-detail/*.webp, flow/04-machine-detail). Karta 520 px: plakietki rodziny i tieru (`VERDICT II`,
# `KILLS -> BLOOD`), scena z ilustracją Maszyny v3 (wariant krwi), nazwa, reguła z liczbami (`TextFmt`), kafle
# STATS (cykl, cykle w tym życiu, ostatni łup), szanse (Próba `p_survive`, Słój `40 / 45 / 15`, Trofeum / Ocalenie /
# ×2, pomocnik, tempo – F9), GNIAZDA KRYSZTAŁU (osadzony: kamień + efekt dla rodziny; pusty: `CHOOSE A CRYSTAL` –
# kryształy z zapasu, `SET` = akcja `insert_crystal`), `DISMANTLE · +n SCRAP` (akcja `dismantle`, zablokowana →
# `WHY_*`). Tier IV, wytrzymałość, naprawa i przenoszenie z wzorca – odrzucone (D187), nie pokazujemy.
# Esc / klik poza dymkiem zamyka (Piwnica). Nic nie liczy.
# Z12 (D208, D221): ta sama karta jako PANEL SZCZEGÓŁÓW (`panel_mode`) – podwójny klik Maszyny, wysuwany na środku
# nad Piwnicą – środek pola w obu osiach
# (3 skoki z góry co 0,05 s; „Ogranicz ruch” – od razu), bez pauzy, z `CLOSE` w nagłówku; statystyki
# Maszyn są tylko tutaj (nie na planszy). Piwnica odświeża treść, gdy zmienią się dane Maszyny.
class_name MachinePopup
extends PanelContainer

signal dismantle_requested(machine_id: int)
signal insert_requested(machine_id: int, crystal: String)
signal close_requested

const WIDTH := 520
const INNER := WIDTH - 40
const GAP := 20  # odstęp od Maszyny (makieta: half + 20)
const STAGE_H := 156
const ART := Vector2(144, 144)
const GEM := Vector2(40, 52)
const GEM_SM := Vector2(28, 37)  # kamień w wierszu wyboru (kompaktowo – do 4 kryształów w polu)

const SLIDE: Array[int] = [-160, -60, 0]  # Z12: wysuwanie z góry skokami
const SLIDE_S := 0.05

var machine_id := -1
## Z12: panel szczegółów (środek nad Piwnicą, wysuwany, przycisk CLOSE) zamiast dymka obok Maszyny.
var panel_mode := false
var _slide_i := -1
var _slide_t := 0.0
var _rest_y := 0.0
var _bounds := Rect2()


func _ready() -> void:
	TutorialHint.tag(self, "machine_detail")  # samouczek modalny (D250)
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID_2, 4, Vector4(20, 18, 20, 18), Pal.INK)
	add_theme_stylebox_override(&"panel", sb)


## Buduje treść ze wpisu snapshotu Maszyny i akcji `dismantle` (pełny kształt z available_actions).
func setup(m: Dictionary, dismantle: Dictionary, inserts: Array = []) -> void:
	UiBits.clear(self)
	machine_id = int(m.get("id", -1))
	var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
	var fam := str(m.get("family", ""))
	var fam_col: Color = Pal.FAMILY_FRAME.get(StringName(fam), Pal.PANEL)
	var col := UiBits.vbox(12)
	add_child(col)
	if panel_mode:
		col.add_child(_panel_head())
	# plakietki: rodzina + tier, efekt rodziny, Seria, grzech
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override(&"h_separation", 8)
	tags.add_theme_constant_override(&"v_separation", 6)
	var tier := SchemBits.box(fam_col, 2, Vector4(8, 2, 8, 2), Pal.INK)
	var tier_txt := "%s %s" % [tr("UI_FAMILY_%s" % fam.to_upper()), tr("UI_TIER_%d" % int(m.get("tier", 1)))]
	tier.add_child(UiBits.label(tier_txt, &"LabelLabel", Pal.BONE if fam == "verdict" else Pal.VOID))
	tags.add_child(tier)
	tags.add_child(_chip(tr("UI_BUILD_FAM_SUB_%s" % fam.to_upper()), Pal.PANEL))
	if int(m.get("series_size", 1)) > 1:
		tags.add_child(_chip(tr("UI_SCHEM_SERIES_FMT").format({"n": int(m["series_size"])}), Pal.PANEL))
	var bonus := roundi(float(m.get("loot_bonus_pct", 0.0)) * 100.0)  # Z09 (D218): premia Maszyny (0–1) zamiast grzechu
	if bonus > 0:
		tags.add_child(_chip(tr("UI_LOOT_BONUS_FMT").format({"n": bonus}), Pal.BONE_SHADE))
	if int(m.get("temper", 0)) > 0:  # Hartowanie (Z14 L3): poziom ze snapshotu; tempo – plakietka `×n` na scenie
		tags.add_child(_chip(tr("UI_TEMPER_LEVEL_FMT").format({"n": int(m["temper"])}), Pal.BONE))
	col.add_child(tags)
	col.add_child(_stage(def, m))
	var name_l := UiBits.label(tr(def.name_key) if def != null else "", &"LabelPlaque")
	name_l.uppercase = true
	col.add_child(name_l)
	if def != null and def.rule_key != "":
		col.add_child(_wrap(UiBits.label(TextFmt.text(def, "rule_key"), &"LabelBody", Pal.BONE_SHADE)))
	col.add_child(_stats(def, m))
	for line: String in _odds_lines(m):
		col.add_child(_wrap(UiBits.label(line, &"LabelLabel", Pal.BONE_SHADE)))
	col.add_child(_sockets(m, fam, inserts))
	col.add_child(_dismantle_row(dismantle))


# --- części karty ---------------------------------------------------------------------------------------------------

## Scena: ilustracja Maszyny (v3 spoczynku, wariant krwi) na tle `void`.
func _stage(def: MachineDef, m: Dictionary) -> Control:
	var stage := Panel.new()
	stage.custom_minimum_size = Vector2(INNER, STAGE_H)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID, 3, Vector4.ZERO, Pal.INK))
	if def != null:
		var art := UiAssets.boxed(UiAssets.blood_variant(def.art_id), ART)
		art.position = Vector2(roundf((INNER - ART.x) * 0.5), roundf((STAGE_H - ART.y) * 0.5))
		stage.add_child(art)
	if not is_equal_approx(float(m.get("speed", 1.0)), 1.0):  # Szał – tempo w rogu sceny
		var sp := SchemBits.box(Pal.SCAB, 2, Vector4(8, 2, 8, 2), Pal.INK)
		sp.add_child(UiBits.label(tr("UI_SPEED_FMT").format({"m": "%.2f" % float(m.get("speed", 1.0))})))
		sp.position = Vector2(10, 10)
		stage.add_child(sp)
	return stage


## Kafle: cykl, cykle w tym życiu, ostatni łup (wzorzec STATS – bez wytrzymałości, D187).
func _stats(def: MachineDef, m: Dictionary) -> Control:
	var row := UiBits.hbox(8)
	var cyc := _num(def.work_time_s) if def != null else "0"
	row.add_child(_tile(tr("UI_MD_CYCLE"), UiBits.label(tr("UI_MD_SECONDS_FMT").format({"s": cyc}), &"LabelTitle")))
	row.add_child(_tile(tr("UI_MD_CYCLES"), UiBits.label(str(int(m.get("cycles", 0))), &"LabelTitle")))
	var lr := UiBits.hbox(4)
	lr.alignment = BoxContainer.ALIGNMENT_BEGIN
	var last: Dictionary = m.get("last_loot", {})
	for cur in ["blood", "souls"]:
		if last.has(cur) and int(last[cur]) > 0:
			lr.add_child(UiBits.currency_icon(cur))
			lr.add_child(UiBits.label("+%d" % int(last[cur]), &"LabelTitle"))
	if lr.get_child_count() == 0:
		lr.add_child(UiBits.label("–", &"LabelTitle", Pal.FLESH_DARK))
	row.add_child(_tile(tr("UI_MD_LAST_LOOT"), lr))
	return row


func _tile(title: String, value: Control) -> PanelContainer:
	var t := SchemBits.box(Pal.VOID, 2, Vector4(10, 6, 10, 8), Pal.PANEL)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := UiBits.vbox(4)
	c.add_child(UiBits.label(title, &"LabelLabel", Pal.FLESH))
	c.add_child(value)
	t.add_child(c)
	return t


## Szanse liczbami (F9): Słój / Próba, Trofeum · Ocalenie · ×2, pomocnik przy Maszynie.
func _odds_lines(m: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if m.has("p_backfire"):
		out.append(tr("UI_JAR_FMT").format({"p": roundi(float(m.get("p_survive", 0.0)) * 100.0),
			"d": roundi(float(m.get("p_die", 0.0)) * 100.0), "b": roundi(float(m["p_backfire"]) * 100.0)}))
	elif m.has("p_survive"):
		out.append(tr("UI_TRIAL_FMT").format({"p": roundi(float(m["p_survive"]) * 100.0)}))
	var odds := chances_text(m)  # M10: szanse po premiach drzewka
	if odds != "":
		out.append(odds)
	if int(m.get("helper_pts", 0)) != 0:  # M6 (D16, D91): `TRIAL +10 · CONFESSOR`
		out.append(tr("UI_HELPER_PTS_FMT").format({"pts": "%+d" % int(m["helper_pts"]),
			"name": SurvivorBits.class_name_text(StringName(str(m.get("helper_class", ""))))}))
	return out


## GNIAZDA KRYSZTAŁU: osadzony kamień z efektem albo pusty slot + wybór z zapasu (`insert_crystal`).
func _sockets(m: Dictionary, fam: String, inserts: Array) -> Control:
	var box := UiBits.vbox(6)
	TutorialHint.tag(box, "crystal_sockets")
	var slots := int(m.get("crystal_slots", 0))
	var cid := str(m.get("crystal", ""))
	if slots <= 0:
		box.add_child(_section(tr("UI_MD_SOCKETS"), ""))
		box.add_child(UiBits.label(tr("UI_NO_CRYSTAL_SLOT"), &"LabelLabel", Pal.FLESH_DARK))
		return box
	box.add_child(_section(tr("UI_MD_SOCKETS"), tr("UI_MD_SOCKET_SET_FMT").format(
		{"n": 1 if cid != "" else 0, "total": slots})))
	if cid != "":
		var row := _socket_box(Pal.SCAB)
		var r := UiBits.hbox(14)
		r.alignment = BoxContainer.ALIGNMENT_BEGIN
		r.add_child(_gem(cid, Pal.SCAB))
		var tx := UiBits.vbox(2)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.add_child(UiBits.label(tr("UI_MD_SOCKET_N"), &"LabelLabel", Pal.FLESH))
		tx.add_child(UiBits.label(_crystal_name(cid), &"LabelTitle"))
		var eff := _wrap(UiBits.label(_crystal_desc(cid, fam), &"LabelBody", Pal.BONE_SHADE), INNER - 110)
		tx.add_child(eff)
		r.add_child(tx)
		row.add_child(r)
		box.add_child(row)
		box.add_child(UiBits.label(tr("UI_MD_LOST_ON_DISMANTLE"), &"LabelLabel", Pal.FLESH_DARK))
		return box
	var empty := _socket_box(Pal.PANEL)
	var er := UiBits.hbox(14)
	er.alignment = BoxContainer.ALIGNMENT_BEGIN
	var plus := SchemBits.box(Pal.VOID, 2, Vector4(14, 4, 14, 4), Pal.BONE_SHADE)
	plus.add_child(UiBits.label("+", &"LabelTitle"))
	er.add_child(plus)
	er.add_child(UiBits.label(tr("UI_MD_SOCKET_EMPTY"), &"LabelLabel", Pal.FLESH))
	empty.add_child(er)
	box.add_child(empty)
	if inserts.is_empty():
		box.add_child(UiBits.label(tr("UI_MD_NO_CRYSTALS"), &"LabelBody", Pal.FLESH_DARK))
		return box
	box.add_child(UiBits.label(tr("UI_MD_CHOOSE_CRYSTAL"), &"LabelLabel", Pal.FLESH))
	var stock: Dictionary = Run.snapshot().get("crystals", {})
	for a: Dictionary in inserts:
		var c := str(a["params"]["crystal"])
		var pr := SchemBits.box(Pal.VOID, 2, Vector4(8, 4, 8, 4), Pal.PANEL)
		var r2 := UiBits.hbox(10)
		r2.alignment = BoxContainer.ALIGNMENT_BEGIN
		r2.add_child(_gem(c, Pal.PANEL, GEM_SM))
		var t2 := UiBits.vbox(2)
		t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t2.add_child(UiBits.label("%s ×%d" % [_crystal_name(c), int(stock.get(c, 0))], &"LabelLabel"))
		t2.add_child(_wrap(UiBits.label(_crystal_desc(c, fam), &"LabelLabel", Pal.BONE_SHADE), INNER - 200))
		r2.add_child(t2)
		var b := RoomBits.small_button(tr("UI_MD_SET"), true)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not bool(a.get("enabled", false))
		if b.disabled:
			b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "busy")).to_upper())
		b.pressed.connect(func() -> void: insert_requested.emit(machine_id, c))
		r2.add_child(b)
		pr.add_child(r2)
		box.add_child(pr)
	return box


func _socket_box(edge: Color) -> PanelContainer:
	return SchemBits.box(Pal.VOID, 2, Vector4(10, 8, 10, 8), edge)


## Kamień v3 (`icon_crystal_<id>`) w ramce.
func _gem(cid: String, edge: Color, box := GEM) -> PanelContainer:
	var f := SchemBits.box(Pal.VOID_2, 2, Vector4(4, 3, 4, 3), edge)
	f.add_child(UiAssets.boxed(StringName("icon_crystal_%s" % cid), box))
	return f


func _crystal_name(cid: String) -> String:
	var cdef := DB.crystal(StringName(cid))
	return tr(str(cdef.get(&"name_key"))) if cdef != null else cid


## Efekt kryształu dla rodziny tej Maszyny (liczby z `desc_args` przez TextFmt).
func _crystal_desc(cid: String, fam: String) -> String:
	var cdef := DB.crystal(StringName(cid))
	if cdef == null:
		return ""
	var by_fam: Dictionary = cdef.get(&"desc_key_by_family")
	if not by_fam.has(fam):
		return ""
	return TextFmt.desc(str(by_fam[fam]), cdef.get(&"desc_args"), cdef)


func _dismantle_row(dismantle: Dictionary) -> Control:
	var row := UiBits.hbox(12)
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.add_theme_font_size_override(&"font_size", 16)
	b.add_theme_font_override(&"font", get_theme_font(&"font", &"LabelLabel"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	var refund := int((dismantle.get("preview", {}) as Dictionary).get("refund_scrap", 0))
	b.text = tr("UI_DISMANTLE_FMT").format({"n": refund})
	b.disabled = dismantle.is_empty() or not bool(dismantle.get("enabled", false))
	if b.disabled:
		b.tooltip_text = tr("WHY_%s" % str(dismantle.get("why_disabled", "busy")).to_upper())
	b.pressed.connect(func() -> void: dismantle_requested.emit(machine_id))
	row.add_child(b)
	return row


## Nagłówek sekcji: tytuł 24 + linia `panel` + dopisek 16 po prawej.
func _section(title: String, right: String) -> Control:
	var row := UiBits.hbox(12)
	row.add_child(UiBits.label(title, &"LabelTitle"))
	var rule := ColorRect.new()
	rule.color = Pal.PANEL
	rule.custom_minimum_size = Vector2(0, 2)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rule)
	if right != "":
		row.add_child(UiBits.label(right, &"LabelLabel", Pal.FLESH))
	return row


func _chip(text: String, edge: Color) -> PanelContainer:
	var c := SchemBits.box(Pal.VOID, 2, Vector4(8, 2, 8, 2), edge)
	c.add_child(UiBits.label(text, &"LabelLabel"))
	return c


func _wrap(l: Label, w := INNER) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Z12: nagłówek panelu – `MACHINE` (Silkscreen 24) i `CLOSE` (ButtonSecondary 16).
func _panel_head() -> Control:
	var row := UiBits.hbox(8)
	var t := UiBits.label(tr("UI_MD_PANEL_TITLE"), &"LabelTitle", Pal.FLESH)
	t.uppercase = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var b := RoomBits.small_button(tr("UI_CLOSE"))
	b.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(b)
	return row


## Z12 (D221, recenzja 13.11): panel na środku pola gry w obu osiach (środek `bounds`); po każdej zmianie rozmiaru
## (przebudowa treści) wraca na środek; wysuwa się z góry skokami.
func place_center(bounds: Rect2) -> void:
	_bounds = bounds
	if not resized.is_connected(_recenter):
		resized.connect(_recenter)
	_recenter()
	if not Settings.reduce_motion:
		_slide_i = 0
		_slide_t = 0.0
		position.y = _rest_y + SLIDE[0]


func _recenter() -> void:
	if _bounds.size == Vector2.ZERO:
		return
	reset_size()
	var c := _bounds.get_center()
	_rest_y = roundf(clampf(c.y - size.y * 0.5, _bounds.position.y, maxf(_bounds.position.y, _bounds.end.y - size.y)))
	position = Vector2(roundf(c.x - size.x * 0.5), _rest_y if _slide_i < 0 else position.y)


func _process(delta: float) -> void:
	if _slide_i < 0:
		return
	_slide_t += delta
	if _slide_t < SLIDE_S:
		return
	_slide_t = 0.0
	_slide_i += 1
	if _slide_i >= SLIDE.size():
		_slide_i = -1
		return
	position.y = _rest_y + SLIDE[_slide_i]


## Ustawia dymek obok Maszyny (prawa strona, a gdy brak miejsca – lewa), w granicach pola.
func place_near(machine_rect: Rect2, bounds: Rect2) -> void:
	reset_size()
	var x := machine_rect.end.x + GAP
	if x + size.x > bounds.end.x:
		x = machine_rect.position.x - GAP - size.x
	var y := clampf(machine_rect.position.y - GAP, bounds.position.y, bounds.end.y - size.y)
	position = Vector2(roundf(x), roundf(y))


## M10: `TROPHY 5% · SURVIVOR 12% · ×2 3%` – `trophy_chance`, `survivor_chance`, `double_chance` (0–1) ze snapshotu
## Maszyny / preview `place_victim`; zero pomijane (np. Pokuta bez Trofeum, Wyrok bez Ocalenia, brak DOUBLE).
static func chances_text(m: Dictionary) -> String:
	var parts: Array[String] = []
	for pair: Array in [["trophy_chance", "UI_CHANCE_TROPHY_FMT"], ["survivor_chance", "UI_CHANCE_SURVIVOR_FMT"],
			["double_chance", "UI_CHANCE_DOUBLE_FMT"]]:
		var v := float(m.get(pair[0], 0.0))
		if v > 0.0:
			parts.append(TranslationServer.translate(pair[1]).format({"p": TextFmt.fmt(v * 100.0, "num")}))
	return " · ".join(parts)


static func _num(s: float) -> String:
	return str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s
