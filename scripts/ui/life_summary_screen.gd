# Ekran Koniec życia (M3 §8, makieta ScreenLifeSummary – system designu D56; 03_ekrany §12, ekrany/life_summary.md).
# Tło `life_summary_bg` ×3 + HourglassRain; karta 1424×880 (`PanelCardSummary`): `LIFE n · ENDED` (+ `NEW BEST`),
# `THE SAND RAN OUT` 64 `alarm`, czas `TIME SURVIVED m:ss`; lewa kolumna demon ×10 i kwestia (`summary.demon_key`),
# środek „Where the scars came from” = gotowe wiersze `summary.scar_rows` + suma, prawa `+n` i saldo `SCARS a > b`
# + 4 kafelki; stopka `SCAR TREE · n TO SPEND` (open_scar_tree) i `BEGIN LIFE n` (next_life – M11: Pakt/postać).
# Dane tylko z payloadu `life_settled` (= GameAPI.last_summary) i Meta – nic nie liczy.
# M7: na wejściu warstwa ParchmentBurn (Stół kreślarski płonie – `schematics_parchment_burn`), potem karta.
class_name LifeSummaryScreen
extends Control

const CARD := Vector2(1424, 880)
const COL_DEMON := 340
const COL_SCORE := 420
const COL_GAP := 40
const ROW_GAP := 28
const DEMON_SCALE := 10
## id wiersza → ikona (premie spoza listy: ikona Blizny)
const ROW_ICON := {
	"minutes": [&"ui_hourglass_small", 4], "years": [&"icon_years", 3], "found": [&"icon_scar", 4],
	"first_survivor": [&"icon_helper", 3], "no_wrong_currency": [&"icon_soul", 4],
	"three_machines": [&"icon_slot", 3],
}
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES", "years": "UI_ROW_SUB_YEARS", "found": "UI_ROW_SUB_FOUND"}
const STATS := [["UI_STAT_KILLED", "kills"], ["UI_STAT_SPARED", "spared"], ["UI_STAT_SURVIVORS", "survivors"],
	["UI_STAT_MACHINES", "machines_built"]]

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
	var bg := UiAssets.sprite(&"life_summary_bg", 3)
	_center(bg, -bg.size * 0.5)
	add_child(bg)
	var rain := HourglassRain.new()
	rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rain)
	_frame()
	var card := UiBits.panel(&"PanelCardSummary")
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size = CARD
	card.size = CARD
	_center(card, Vector2(-716, -444))  # makieta: left 244, top 96 w 1920×1080
	add_child(card)
	var col := UiBits.vbox(0)
	card.add_child(col)
	col.add_child(_head())
	col.add_child(_sep(ROW_GAP))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", COL_GAP)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_demon())
	body.add_child(_rows())
	body.add_child(_score())
	col.add_child(body)
	col.add_child(_foot())
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: _sync_spend())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _sync_spend())
	_sync_spend()
	add_child(ParchmentBurn.new())  # M7 (Q-132 c, D83 ROBOCZE): Stół kreślarski płonie przed podsumowaniem


## Kotwica w środku ekranu (aspect `expand` – przy innych proporcjach karta zostaje na środku).
static func _center(c: Control, off: Vector2) -> void:
	var sz := c.size
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y


func _frame() -> void:
	for r: Rect2 in [Rect2(0, 0, 1920, 4), Rect2(0, 1076, 1920, 4), Rect2(0, 0, 4, 1080), Rect2(1916, 0, 4, 1080)]:
		var c := ColorRect.new()
		c.color = Pal.INK
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)


func _head() -> Control:
	var v := UiBits.vbox(0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 32)
	var t := UiBits.vbox(8)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_END
	var kick := UiBits.hbox(0)
	kick.alignment = BoxContainer.ALIGNMENT_BEGIN
	var kl := UiBits.label(tr("UI_LIFE_ENDED_FMT").format({"n": int(summary.get("life", 0))}), &"LabelTitle",
		Pal.FLESH)
	kl.uppercase = true
	kick.add_child(kl)
	if bool(summary.get("new_best", false)):
		var nb := UiBits.label(" · " + tr("UI_NEW_BEST"), &"LabelTitle", Pal.BONE)
		nb.uppercase = true
		kick.add_child(nb)
	t.add_child(kick)
	var reason := str(summary.get("reason", "sand_out"))
	# M9: wygrana (`game_won`) – `THE DEAL IS PAID`
	var title_key: String = {"sand_out": "UI_SAND_RAN_OUT", "game_won": "UI_DEAL_PAID"}.get(reason, "UI_LIFE_CUT_SHORT")
	var title := UiBits.label(tr(title_key), &"LabelTimer", Pal.ALARM)
	title.uppercase = true
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	title.add_theme_constant_override(&"shadow_offset_x", 6)
	title.add_theme_constant_override(&"shadow_offset_y", 6)
	t.add_child(title)
	row.add_child(t)
	var tb := UiBits.panel(&"PanelInsetTime")
	tb.size_flags_vertical = Control.SIZE_SHRINK_END
	var tr_row := UiBits.hbox(20)
	tr_row.add_child(UiBits.icon(&"ui_hourglass_alarm", 2))
	var tv := UiBits.vbox(0)
	var tk := UiBits.label(tr("UI_TIME_SURVIVED"), &"LabelMuted")
	tk.uppercase = true
	tv.add_child(tk)
	var ts := UiBits.label(_mmss(float(summary.get("time_s", 0.0))), &"LabelTimer")
	ts.add_theme_constant_override(&"shadow_offset_x", 0)
	ts.add_theme_constant_override(&"shadow_offset_y", 0)
	tv.add_child(ts)
	tr_row.add_child(tv)
	tb.add_child(tr_row)
	row.add_child(tb)
	v.add_child(row)
	v.add_child(_sep(24))
	v.add_child(_rule())
	return v


static func _mmss(s: float) -> String:
	var t := maxi(0, floori(s))
	return "%d:%02d" % [t / 60, t % 60]


func _demon() -> Control:
	var v := UiBits.vbox(20)
	v.custom_minimum_size = Vector2(COL_DEMON, 0)
	var d := UiBits.icon(&"demon_portrait", DEMON_SCALE)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(d)
	v.add_child(_speech())
	return v


## Dymek `.ls-speech`: bone, ink 4, cień 6, ogonek do demona (schodkowy trójkąt z prostokątów).
func _speech() -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(COL_DEMON, 0)
	var box := UiBits.panel(&"PanelSpeech")
	var col := UiBits.vbox(4)
	var who := UiBits.label(tr("UI_DEMON"), &"LabelSpeechWho", Pal.SCAB)
	who.uppercase = true
	col.add_child(who)
	var key := str(summary.get("demon_key", ""))
	var t := UiBits.label(tr(key) if key != "" else "", &"LabelSpeech")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(COL_DEMON - 44, 0)
	col.add_child(t)
	box.add_child(col)
	box.custom_minimum_size = Vector2(COL_DEMON, 0)
	box.size_flags_horizontal = Control.SIZE_FILL
	var v := UiBits.vbox(0)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(COL_DEMON, 12)
	for i in 3:
		var w := 4 + i * 4
		var ink := ColorRect.new()
		ink.color = Pal.INK
		ink.position = Vector2(COL_DEMON / 2 - 2 - i * 2, i * 4)
		ink.size = Vector2(w + 4, 4)
		tail.add_child(ink)
		if i > 0:
			var bone := ColorRect.new()
			bone.color = Pal.BONE
			bone.position = ink.position + Vector2(2, 0)
			bone.size = Vector2(w, 4)
			tail.add_child(bone)
	v.add_child(tail)
	v.add_child(box)
	return v


func _rows() -> Control:
	var v := UiBits.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UiBits.label(tr("UI_WHERE_SCARS"), &"LabelMuted")
	h.uppercase = true
	v.add_child(h)
	var p := UiBits.panel(&"PanelInset")
	var list := UiBits.vbox(0)
	p.add_child(list)
	var rows: Array = summary.get("scar_rows", [])
	for i in rows.size():
		var r: Dictionary = rows[i]
		if i > 0:
			list.add_child(_line(Pal.VOID_2, 3))
		list.add_child(_row(r))
	list.add_child(_line(Pal.PANEL, 4))
	var tot := HBoxContainer.new()
	tot.add_theme_constant_override(&"separation", 16)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(56, 48)
	tot.add_child(sp)
	var tl := UiBits.label(tr("UI_TOTAL"), &"LabelTitle", Pal.ALARM)
	tl.uppercase = true
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tot.add_child(tl)
	tot.add_child(UiBits.label("+%d" % int(summary.get("scars_total", 0)), &"LabelPlaque", Pal.ALARM))
	list.add_child(tot)
	v.add_child(p)
	return v


func _row(r: Dictionary) -> Control:
	var id := str(r.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var ic := CenterContainer.new()
	ic.custom_minimum_size = Vector2(56, 60)
	var spec: Array = ROW_ICON.get(id, [&"icon_scar", 4])
	ic.add_child(UiBits.icon(spec[0], spec[1]))
	row.add_child(ic)
	var l := UiBits.vbox(2)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	l.add_child(UiBits.label(tr(str(r.get("label_key", ""))).format(args), &"LabelBody", Pal.BONE))
	var sub := UiBits.label(tr(ROW_SUB.get(id, "UI_ROW_SUB_BONUS")), &"LabelMuted",
		Pal.BONE_SHADE if id == "found" else Pal.FLESH)
	sub.uppercase = true
	l.add_child(sub)
	row.add_child(l)
	var scars := int(r.get("scars", 0))
	row.add_child(UiBits.label(("+%d" % scars) if id != "minutes" else str(scars), &"LabelPlaque"))
	return row


func _score() -> Control:
	var v := UiBits.vbox(12)
	v.custom_minimum_size = Vector2(COL_SCORE, 0)
	var h := UiBits.label(tr("UI_THIS_LIFE"), &"LabelMuted")
	h.uppercase = true
	v.add_child(h)
	var sc := UiBits.panel(&"PanelScoreScab")
	var c := UiBits.vbox(6)
	var k := UiBits.label(tr("UI_SCARS_EARNED"), &"LabelAlarm")
	k.uppercase = true
	c.add_child(k)
	var big := UiBits.hbox(18)
	big.alignment = BoxContainer.ALIGNMENT_BEGIN
	big.add_child(UiBits.icon(&"icon_scar", 6))
	var bl := UiBits.label("+%d" % int(summary.get("scars_total", 0)), &"LabelTimer", Pal.ALARM)
	bl.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	big.add_child(bl)
	c.add_child(big)
	var bal := UiBits.hbox(0)
	bal.alignment = BoxContainer.ALIGNMENT_BEGIN
	var bk := UiBits.label(tr("HUD_SCARS") + " ", &"LabelTitle", Pal.FLESH)
	bk.uppercase = true
	bal.add_child(bk)
	bal.add_child(UiBits.label("%d > %d" % [int(summary.get("scars_before", 0)), int(summary.get("scars_after", 0))],
		&"LabelTitle"))
	c.add_child(bal)
	sc.add_child(c)
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	var marks: Array[Color] = [Pal.BLOOD, Pal.GRACE, Pal.GRACE_DARK, Pal.ASH_LIGHT]  # kafle .ls-stat
	for si in STATS.size():
		var s: Array = STATS[si]
		var t := UiBits.panel(&"PanelInsetStat")
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tv := UiBits.vbox(4)
		var kr := UiBits.hbox(8)
		kr.alignment = BoxContainer.ALIGNMENT_BEGIN
		var sq := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.anti_aliasing = false
		sb.bg_color = marks[si]
		sb.border_color = Pal.INK
		sb.set_border_width_all(2)
		sq.add_theme_stylebox_override(&"panel", sb)
		sq.custom_minimum_size = Vector2(16, 16)
		sq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		kr.add_child(sq)
		var kl := UiBits.label(tr(s[0]), &"LabelMuted")
		kl.uppercase = true
		kr.add_child(kl)
		tv.add_child(kr)
		tv.add_child(UiBits.label(str(int(summary.get(s[1], 0))), &"LabelPlaque"))
		t.add_child(tv)
		grid.add_child(t)
	var gm := MarginContainer.new()
	gm.add_theme_constant_override(&"margin_top", 8)
	gm.add_child(grid)
	v.add_child(gm)
	return v


func _foot() -> Control:
	var v := UiBits.vbox(0)
	v.add_child(_rule())
	v.add_child(_sep(24))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	var p := UiBits.label(tr("UI_SUMMARY_FOOT"), &"LabelBody", Pal.BONE_SHADE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(p)
	_tree_btn = Button.new()
	_tree_btn.theme_type_variation = &"ButtonSecondary"
	_tree_btn.focus_mode = Control.FOCUS_NONE
	_tree_btn.custom_minimum_size = Vector2(0, 76)
	var tb := UiBits.hbox(14)
	var tl := UiBits.label(tr("UI_SCAR_TREE"), &"LabelTitle")
	tl.uppercase = true
	tb.add_child(tl)
	_spend = UiBits.label("", &"LabelMuted")
	_spend.uppercase = true
	tb.add_child(_spend)
	_tree_btn.add_child(tb)
	_tree_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "open_scar_tree"}))
	TutorialHint.tag(_tree_btn, "scar_tree_button")
	row.add_child(_tree_btn)
	# M12 (Q-222 p. 9): MAIN MENU = akcja `main_menu` (między życiami zawsze dostępna; brak sceny menu – ukryty).
	var mm := MenuBits.action_button(&"main_menu", "ACTION_MAIN_MENU", &"ButtonSecondary", {}, 0)
	mm.focus_mode = Control.FOCUS_NONE
	mm.custom_minimum_size = Vector2(0, 76)
	mm.visible = mm.visible and ResourceLoader.exists("res://scenes/screens/menu/main_menu.tscn")
	row.add_child(mm)
	var go := Button.new()
	go.theme_type_variation = &"ButtonPrimary"
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(0, 76)
	go.text = tr("UI_BEGIN_LIFE_FMT").format({"n": Meta.lives_played + 1})
	go.pressed.connect(func() -> void: GameAPI.decide({"id": "next_life"}))  # M11 (Q-202): Pakt / wybór postaci
	row.add_child(go)
	v.add_child(row)
	return v


func _sync_spend() -> void:
	if _spend == null:
		return
	_spend.text = tr("UI_TO_SPEND_FMT").format({"n": Meta.scars})
	var tb := _tree_btn.get_child(0) as Control
	tb.reset_size()
	_tree_btn.custom_minimum_size.x = tb.get_combined_minimum_size().x + 56
	tb.position = Vector2(28, 0)
	tb.size = Vector2(tb.get_combined_minimum_size().x, 76)


func _sep(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _rule() -> ColorRect:
	return _line(Pal.PANEL, 4)


func _line(c: Color, h: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()  # koniec życia nie zamyka się Esc – tylko przyciski
