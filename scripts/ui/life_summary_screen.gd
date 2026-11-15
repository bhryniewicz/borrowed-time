# Ekran Koniec życia (M3 §8; 03_ekrany §12, ekrany/life_summary.md). E4 (v3 1:1, D182, 09.11.2026) wg wzorca
# `Screens/full/lifesummary`: pełny ekran bez karty na środku – tło `meta_backdrop` pod welonem; u góry `LIFE n ·
# ENDED` (+ `NEW BEST`), tytuł 64 `alarm` (`THE SAND RAN OUT` / `LIFE CUT SHORT` / `THE DEAL IS PAID`) z linią,
# z prawej `TIME SURVIVED m:ss`; po lewej duża scena demona za Ladą (`life_summary_demon`, kadr 600×712, plakietka
# `THE DEMON · COUNTER`, dymek z `summary.demon_key`); środek „Where the scars came from” – wiersze `summary.scar_rows`
# z ikonami źródeł + pas `TOTAL`; prawa kolumna `THIS LIFE`: `SCARS EARNED +n`, saldo `SCARS a → b` z paskiem,
# 4 kafle (zabici, oszczędzeni, Ocaleni, Maszyny) z ikonami; pas stopki: `SCAR TREE · n TO SPEND`, `MAIN MENU`,
# `BEGIN LIFE n`. Dane tylko z payloadu `life_settled` (= GameAPI.last_summary) i Meta – nic nie liczy.
# Wejście (D182): animacja śmierci `demon_death_beam` (Animator; demon otwiera paszczę, zielone światło leci na
# gracza) na pełnym ekranie, w klatce `hit_frame` (9) wstrząs i dźwięk; potem płonący Stół (ParchmentBurn, M7) i
# ekran. „Ogranicz ruch” – od razu ekran (bez animacji śmierci). Deszcz klepsydr (HourglassRain) – wyłączony.
class_name LifeSummaryScreen
extends Control

const BACKDROP := &"meta_backdrop"
const DEMON_V3 := &"life_summary_demon"
const DEATH_ANIM := &"demon_death_beam"
const BG_DIM := 0.55
const DEMON_ZOOM := 1.4
const DEMON_LIFT := 70
const TITLE_LINE := Rect2(34, 140, 1236, 4)
const TIME_BOX := Rect2(1556, 26, 330, 118)
const DEMON_BOX := Rect2(34, 172, 600, 712)
const ROWS_BOX := Rect2(664, 174, 612, 702)
const RIGHT_X := 1312
const RIGHT_W := 574
const FOOT := Rect2(34, 914, 1852, 112)
## id wiersza → ikona źródła (premie spoza listy: ikona Blizny)
const ROW_ICON := {
	"minutes": &"ui_hourglass_small", "years": &"icon_years", "found": &"icon_scar",
	"first_survivor": &"icon_helper", "no_wrong_currency": &"icon_soul", "three_machines": &"icon_slot",
}
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES", "years": "UI_ROW_SUB_YEARS", "found": "UI_ROW_SUB_FOUND"}
## [klucz, pole summary, kolor kwadracika, ikona]
const STATS := [["UI_STAT_KILLED", "kills", "blood", &"icon_kill"], ["UI_STAT_SPARED", "spared", "grace", &"icon_soul"],
	["UI_STAT_SURVIVORS", "survivors", "grace", &"icon_helper"],
	["UI_STAT_MACHINES", "machines_built", "ash", &"cog_gear_normal_installed"]]
## Wstrząs przy klatce trafienia: przesunięcia w całych px (deterministycznie – kosmetyka, bez RNG)
const SHAKE := [Vector2(2, 0), Vector2(-2, 1), Vector2(1, -2), Vector2(-1, 2), Vector2(2, -1), Vector2(-2, 0),
	Vector2(1, 1), Vector2(0, 0)]
const DEATH_HOLD_S := 0.5
const DEATH_SOUND := "demon_scene"  # ROBOCZE: brak osobnego dźwięku śmierci (prośba do Reżysera – audio)

var summary: Dictionary = {}
var _tree_btn: Button
var _spend: Label


func setup(args: Dictionary) -> void:
	summary = args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if summary.is_empty():
		summary = GameAPI.last_summary
	var base := ColorRect.new()
	base.color = Pal.INK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var bg3 := CharBits.art(BACKDROP, Vector2(1920, 1080), true)
	bg3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg3)
	var veil := CharBits.dither(Rect2(0, 0, 1920, 1080), BG_DIM)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var page := Control.new()  # kadr 1920×1080; Z01: na cały ekran – nagłówek u góry, pasek akcji przy dole
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_head(page)
	_demon(page)
	_rows(page)
	_score(page)
	_foot(page)
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: _sync_spend())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _sync_spend())
	_sync_spend()
	_intro()
	ScreenFit.attach(page)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## D182: animacja śmierci → płonący Stół (M7) → ekran. reduce_motion / wygrana / brak taśmy – bez animacji śmierci.
func _intro() -> void:
	var won := str(summary.get("reason", "")) == "game_won"
	if Settings.reduce_motion or won or UiAssets.sprite_frames(DEATH_ANIM) == null:
		add_child(ParchmentBurn.new())
		return
	var death := DemonDeath.new()
	death.done.connect(func() -> void: add_child(ParchmentBurn.new()))
	add_child(death)


func _head(page: Control) -> void:
	var kick := CharBits.box(Pal.SCAB, Pal.INK, 0, 0)
	kick.position = Vector2(34, 24)
	var kr := UiBits.hbox(0)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 8)
	m.add_child(kr)
	kick.add_child(m)
	var kl := UiBits.label(tr("UI_LIFE_ENDED_FMT").format({"n": int(summary.get("life", 0))}), &"LabelLabel", Pal.BONE)
	kl.uppercase = true
	kr.add_child(kl)
	if bool(summary.get("new_best", false)):
		var nb := UiBits.label(" · " + tr("UI_NEW_BEST"), &"LabelLabel", Pal.BONE)
		nb.uppercase = true
		kr.add_child(nb)
	page.add_child(kick)
	var reason := str(summary.get("reason", "sand_out"))
	var title_key: String = {"sand_out": "UI_SAND_RAN_OUT", "game_won": "UI_DEAL_PAID",
		"body_gone": "UI_BODY_GONE"}.get(reason, "UI_LIFE_CUT_SHORT")
	var title := UiBits.label(tr(title_key), &"LabelTimer", Pal.ALARM)
	title.uppercase = true
	CharBits.text_shadow(title, Pal.SCAB, 6)
	title.position = Vector2(36, 58)
	page.add_child(title)
	var line := ColorRect.new()
	line.color = Pal.BLOOD
	line.position = TITLE_LINE.position
	line.size = TITLE_LINE.size
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(line)
	var tb := CharBits.box(Pal.VOID_2, Pal.SCAB, 4, 14)
	tb.position = TIME_BOX.position
	tb.size = TIME_BOX.size
	var tr_row := UiBits.hbox(22)
	tr_row.add_child(UiAssets.boxed(&"ui_hourglass_alarm", Vector2(60, 90)))
	var tv := UiBits.vbox(0)
	var tk := UiBits.label(tr("UI_TIME_SURVIVED"), &"LabelLabel", Pal.BONE_SHADE)
	tk.uppercase = true
	tv.add_child(tk)
	var ts := UiBits.label(_mmss(float(summary.get("time_s", 0.0))), &"LabelTimer", Pal.BONE)
	CharBits.text_shadow(ts, Pal.INK, 4)
	tv.add_child(ts)
	tr_row.add_child(tv)
	tb.add_child(tr_row)
	page.add_child(tb)


static func _mmss(s: float) -> String:
	var t := maxi(0, floori(s))
	return "%d:%02d" % [t / 60, t % 60]


## Lewa scena: demon za Ladą w kadrze 600×712, plakietka `THE DEMON · COUNTER`, dymek u dołu.
func _demon(page: Control) -> void:
	var fr := CharBits.box(Pal.VOID, Pal.PANEL, 4)
	fr.position = DEMON_BOX.position
	fr.size = DEMON_BOX.size
	page.add_child(fr)
	var clip := Control.new()
	clip.position = DEMON_BOX.position + Vector2(4, 4)
	clip.size = DEMON_BOX.size - Vector2(8, 8)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(clip)
	var art := TextureRect.new()
	art.texture = UiAssets.texture(UiAssets.blood_variant(DEMON_V3) if UiAssets.has(DEMON_V3) else &"demon_portrait")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.size = (clip.size * DEMON_ZOOM).round()  # wzorzec: kadr bliżej demona (popiersie nad Ladą)
	art.position = Vector2(-roundf((art.size.x - clip.size.x) / 2), -DEMON_LIFT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(art)
	var tag := CharBits.box(Pal.SCAB, Pal.INK, 0, 0)
	tag.position = Vector2(16, 18)
	var tm := MarginContainer.new()
	tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		tm.add_theme_constant_override("margin_" + k, 10)
	var tl := UiBits.label(tr("UI_DEMON_COUNTER"), &"LabelLabel", Pal.BONE)
	tl.uppercase = true
	tm.add_child(tl)
	tag.add_child(tm)
	clip.add_child(tag)
	var sp := UiBits.panel(&"PanelSpeech")
	sp.position = Vector2(DEMON_BOX.position.x + 24, 738)
	sp.custom_minimum_size = Vector2(DEMON_BOX.size.x - 48, 0)
	var col := UiBits.vbox(4)
	var who := UiBits.label(tr("UI_DEMON"), &"LabelSpeechWho", Pal.SCAB)
	who.uppercase = true
	col.add_child(who)
	var key := str(summary.get("demon_key", ""))
	var t := UiBits.label(tr(key) if key != "" else "", &"LabelSpeech")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(DEMON_BOX.size.x - 96, 0)
	col.add_child(t)
	sp.add_child(col)
	page.add_child(sp)


func _rows(page: Control) -> void:
	var p := UiBits.panel(&"PanelCharSide")
	p.position = ROWS_BOX.position
	p.size = ROWS_BOX.size
	p.custom_minimum_size = ROWS_BOX.size
	page.add_child(p)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 8)
	m.add_theme_constant_override(&"margin_top", 6)
	p.add_child(m)
	var v := UiBits.vbox(0)
	m.add_child(v)
	var rows: Array = summary.get("scar_rows", [])
	var head := UiBits.hbox(0)
	var h := UiBits.label(tr("UI_WHERE_SCARS"), &"LabelTitle", Pal.BONE)
	h.uppercase = true
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	head.add_child(UiBits.label(tr("UI_SOURCES_FMT").format({"n": rows.size()}), &"LabelLabel", Pal.FLESH))
	v.add_child(head)
	v.add_child(_sep(14))
	for i in rows.size():
		v.add_child(_row(rows[i]))
		v.add_child(_line(Pal.PANEL, 3))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var tot := CharBits.box(Pal.SCAB, Pal.INK, 4, 0)
	tot.custom_minimum_size = Vector2(0, 74)
	var tm := MarginContainer.new()
	tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		tm.add_theme_constant_override("margin_" + k, 18)
	var tr_row := UiBits.hbox(14)
	var tl := UiBits.label(tr("UI_TOTAL"), &"LabelTitle", Pal.BONE)
	tl.uppercase = true
	tr_row.add_child(tl)
	tr_row.add_child(UiAssets.boxed(&"icon_scar", Vector2(34, 30)))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_row.add_child(gap)
	var tv := UiBits.label("+%d" % int(summary.get("scars_total", 0)), &"LabelTimer", Pal.BONE)
	CharBits.text_shadow(tv, Pal.INK, 4)
	tr_row.add_child(tv)
	tm.add_child(tr_row)
	tot.add_child(tm)
	v.add_child(tot)
	TutorialHint.tag(tot, "summary_scars")  # samouczek modalny (D250)
	TutorialHint.tag(tot, "scars")
	v.add_child(_sep(14))


func _row(r: Dictionary) -> Control:
	var id := str(r.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	row.custom_minimum_size = Vector2(0, 100)
	var cell := UiBits.panel(&"PanelSlotDark")
	cell.custom_minimum_size = Vector2(70, 70)
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ic := UiAssets.boxed(ROW_ICON.get(id, &"icon_scar"), Vector2(52, 52))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(ic)
	row.add_child(cell)
	var l := UiBits.vbox(4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	l.add_child(UiBits.label(tr(str(r.get("label_key", ""))).format(args), &"LabelBody", Pal.BONE))
	var sub := UiBits.label(tr(ROW_SUB.get(id, "UI_ROW_SUB_BONUS")), &"LabelLabel", Pal.FLESH)
	sub.uppercase = true
	l.add_child(sub)
	row.add_child(l)
	var scars := int(r.get("scars", 0))
	var val := UiBits.label(("+%d" % scars) if id != "minutes" else str(scars), &"LabelPlaque", Pal.BONE)
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(val)
	return row


func _score(page: Control) -> void:
	var sec := CharBits.section(tr("UI_THIS_LIFE"))
	sec.position = Vector2(RIGHT_X, 162)
	sec.size = Vector2(RIGHT_W, 20)
	page.add_child(sec)
	var sc := CharBits.box(Pal.VOID_2, Pal.BLOOD, 4, 22)
	sc.position = Vector2(RIGHT_X + 2, 198)
	sc.size = Vector2(RIGHT_W - 2, 280)
	page.add_child(sc)
	TutorialHint.tag(sc, "summary_score")  # samouczek modalny (D250)
	var c := UiBits.vbox(10)
	sc.add_child(c)
	var hr := UiBits.hbox(0)
	var k := UiBits.label(tr("UI_SCARS_EARNED"), &"LabelTitle", Pal.ALARM)
	k.uppercase = true
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(k)
	var lf := UiBits.label(tr("UI_LIFE_FMT").format({"n": int(summary.get("life", 0))}), &"LabelLabel", Pal.FLESH)
	lf.uppercase = true
	hr.add_child(lf)
	c.add_child(hr)
	var big := UiBits.hbox(28)
	big.alignment = BoxContainer.ALIGNMENT_BEGIN
	big.add_child(UiAssets.boxed(&"icon_scar", Vector2(124, 112)))
	var bl := UiBits.label("+%d" % int(summary.get("scars_total", 0)), &"LabelTimer", Pal.ALARM)
	CharBits.text_shadow(bl, Pal.SCAB, 6)
	big.add_child(bl)
	c.add_child(big)
	var bal := UiBits.hbox(14)
	var b0 := int(summary.get("scars_before", 0))
	var b1 := int(summary.get("scars_after", 0))
	var bk := UiBits.label(tr("HUD_SCARS"), &"LabelTitle", Pal.BONE_SHADE)
	bk.uppercase = true
	bal.add_child(bk)
	bal.add_child(UiBits.label(str(b0), &"LabelTitle", Pal.FLESH))
	bal.add_child(UiBits.label(">", &"LabelTitle", Pal.ALARM))
	var after := UiBits.label(str(b1), &"LabelTitle", Pal.BONE)
	after.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bal.add_child(after)
	var plus := CharBits.box(Pal.SCAB, Pal.BLOOD, 3, 6)
	plus.add_child(UiBits.label("+%d" % int(summary.get("scars_total", 0)), &"LabelLabel", Pal.BONE))
	bal.add_child(plus)
	c.add_child(bal)
	var bar := CharBits.box(Pal.VOID, Pal.INK, 3)
	bar.custom_minimum_size = Vector2(0, 16)
	var fill := Control.new()  # część sprzed życia `flesh-dark`, przyrost `blood` (proporcje z liczb summary)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.draw.connect(func() -> void:
		var w := fill.size.x
		var f0 := float(b0) / float(b1) if b1 > 0 else 0.0
		fill.draw_rect(Rect2(0, 0, roundf(w * f0), fill.size.y), Pal.FLESH_DARK)
		fill.draw_rect(Rect2(roundf(w * f0), 0, w - roundf(w * f0), fill.size.y), Pal.BLOOD if b1 > 0 else Pal.VOID))
	bar.add_child(fill)
	c.add_child(bar)
	for si in STATS.size():
		var s: Array = STATS[si]
		var t := CharBits.box(Pal.VOID_2, Pal.PANEL, 4, 18)
		t.position = Vector2(RIGHT_X + 2 + (si % 2) * 298, 504 + floori(si / 2.0) * 194)
		t.size = Vector2(276, 170)
		var tv := UiBits.vbox(14)
		var kr := UiBits.hbox(10)
		kr.alignment = BoxContainer.ALIGNMENT_BEGIN
		var mark: Color = {"blood": Pal.BLOOD, "grace": Pal.GRACE, "ash": Pal.ASH_LIGHT}[s[2]]
		kr.add_child(CharBits.dot(mark, 12))
		var kl := UiBits.label(tr(s[0]), &"LabelLabel", Pal.BONE_SHADE)
		kl.uppercase = true
		kr.add_child(kl)
		tv.add_child(kr)
		var vr := UiBits.hbox(0)
		var num := UiBits.label(str(int(summary.get(s[1], 0))), &"LabelTimer", Pal.BONE)
		CharBits.text_shadow(num, Pal.INK, 4)
		num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vr.add_child(num)
		vr.add_child(UiAssets.boxed(s[3], Vector2(88, 88)))
		tv.add_child(vr)
		t.add_child(tv)
		page.add_child(t)


func _foot(page: Control) -> void:
	var bar := UiBits.panel(&"PanelCharSide")
	bar.position = FOOT.position
	bar.size = FOOT.size
	bar.custom_minimum_size = FOOT.size
	page.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	bar.add_child(row)
	var coin := CharBits.box(Pal.SCAB, Pal.INK, 3, 6)
	coin.custom_minimum_size = Vector2(70, 70)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.add_child(UiAssets.boxed(&"icon_scar", Vector2(52, 48)))
	row.add_child(coin)
	var p := UiBits.label(tr("UI_SUMMARY_FOOT"), &"LabelBody", Pal.BONE_SHADE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(p)
	_tree_btn = Button.new()
	_tree_btn.theme_type_variation = &"ButtonSecondary"
	_tree_btn.focus_mode = Control.FOCUS_NONE
	_tree_btn.custom_minimum_size = Vector2(0, 76)
	_tree_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tb := UiBits.hbox(16)
	var tl := UiBits.label(tr("UI_SCAR_TREE"), &"LabelPlaque", Pal.BONE)
	tl.uppercase = true
	tb.add_child(tl)
	_spend = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_spend.uppercase = true
	tb.add_child(_spend)
	_tree_btn.add_child(tb)
	_tree_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "open_scar_tree"}))
	TutorialHint.tag(_tree_btn, "scar_tree_button")
	row.add_child(_tree_btn)
	# M12 (Q-222 p. 9): MAIN MENU = akcja `main_menu` (wzorzec v3 go nie ma – zostaje jako mniejszy przycisk).
	var mm := MenuBits.action_button(&"main_menu", "ACTION_MAIN_MENU", &"ButtonSecondary", {}, 0)
	mm.focus_mode = Control.FOCUS_NONE
	mm.custom_minimum_size = Vector2(0, 76)
	mm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mm.visible = mm.visible and ResourceLoader.exists("res://scenes/screens/menu/main_menu.tscn")
	row.add_child(mm)
	var go := Button.new()
	go.theme_type_variation = &"ButtonPrimary"
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(362, 76)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.text = tr("UI_BEGIN_LIFE_FMT").format({"n": Meta.lives_played + 1})
	go.add_theme_font_size_override(&"font_size", 32)
	go.icon = UiAssets.texture(&"ui_hourglass_small")
	go.expand_icon = true
	go.add_theme_constant_override(&"icon_max_width", 30)
	go.add_theme_constant_override(&"h_separation", 16)
	go.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	go.pressed.connect(func() -> void: GameAPI.decide({"id": "next_life"}))  # M11 (Q-202): Pakt / wybór postaci
	row.add_child(go)


func _sync_spend() -> void:
	if _spend == null:
		return
	_spend.text = tr("UI_TO_SPEND_FMT").format({"n": Meta.scars})
	var tb := _tree_btn.get_child(0) as Control
	tb.reset_size()
	_tree_btn.custom_minimum_size.x = tb.get_combined_minimum_size().x + 64
	tb.position = Vector2(32, 0)
	tb.size = Vector2(tb.get_combined_minimum_size().x, 76)


func _sep(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _line(c: Color, h: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()  # koniec życia nie zamyka się Esc – tylko przyciski


## Animacja śmierci (D182): pełny ekran `ink`, taśma `demon_death_beam` (960×540 × display_scale 2 = 1920×1080,
## filtr liniowy), w klatce `hit_frame` wstrząs (ScreenFX.enabled – ustawienie wstrząsu i „Ogranicz ruch”) i dźwięk;
## po ostatniej klatce chwila postoju i `done`. Klik pomija. Nie liczy niczego – tylko obraz.
class DemonDeath:
	extends Control

	signal done

	var _anim := UiAnim.new()
	var _art := TextureRect.new()
	var _hit := false
	var _shake := -1
	var _hold := -1.0
	var _age := 0.0
	const MAX_S := 8.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var base := ColorRect.new()
		base.color = Pal.INK
		base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(base)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.anchor_left = 0.5
		_art.anchor_right = 0.5
		_art.anchor_top = 0.5
		_art.anchor_bottom = 0.5
		add_child(_art)
		_anim.target = _art
		add_child(_anim)
		var box := UiAssets.anim_box(LifeSummaryScreen.DEATH_ANIM, 1, UiAssets.display_scale(LifeSummaryScreen.DEATH_ANIM))
		if not UiAssets.show_in(_art, _anim, LifeSummaryScreen.DEATH_ANIM, box):
			_hold = 0.0
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_art.offset_left = -box.x / 2.0
		_art.offset_top = -box.y / 2.0
		_art.offset_right = box.x / 2.0
		_art.offset_bottom = box.y / 2.0
		_anim.finished.connect(func() -> void: _hold = LifeSummaryScreen.DEATH_HOLD_S)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= MAX_S:  # bezpiecznik: kurtyna (STOP) nie zostaje nad ekranem, gdy taśma nie da `finished`
			_finish()
			return
		if not _hit and _anim.frame() >= _anim.hit_frame() and _anim.frame_count() > 0:
			_hit = true
			if AudioHub.instance != null:
				AudioHub.play(LifeSummaryScreen.DEATH_SOUND)
			if ScreenFX.enabled():
				_shake = 0
		if _shake >= 0:
			var sh: Array = LifeSummaryScreen.SHAKE
			position = sh[_shake]
			_shake += 1
			if _shake >= sh.size():
				_shake = -1
				position = Vector2.ZERO
		if _hold >= 0.0:
			_hold -= delta
			if _hold <= 0.0:
				_finish()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			accept_event()
			_finish()

	func _finish() -> void:
		if is_queued_for_deletion():
			return
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		done.emit()
		queue_free()
