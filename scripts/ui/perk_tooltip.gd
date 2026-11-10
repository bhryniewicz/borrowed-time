# PerkTooltip 520 px (E8: wzorzec v3 ScreenScarTree `.tip`; wcześniej makieta `.st-tip`, Interfejs › PerkTooltip):
# pasek kolorów gałęzi (1/2/3), ikona 70 w polu 88,
# nazwa 32, rodzaj i poziom, efekt 22, cena Paktu w ramce `scab` + nota Kręgu V, wymagania
# z kwadracikami, koszt `base + wyryte = cena` i saldo, pasek akcji (CLICK TO CARVE / NEED n MORE SCARS /
# CARVED · YOURS FOREVER / REQUIRES… ), plakietka NOT YET IN GAME (perk `waiting_for_effect`).
# Tylko wyświetla węzeł ze snapshotu (`scar_tree.nodes[]` = `buy_perk.preview`) – nic nie liczy.
class_name PerkTooltip
extends PanelContainer

const WIDTH := 520
const TEXT_W := 472
const ICON_BOX := 70


func _ready() -> void:
	theme_type_variation = &"PanelTooltip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)


## node – wpis snapshotu (albo korzeń: {"perk": "root", "branch": "root"}); branch_of – id perka → gałąź (kolory
## paska zbiegu/Paktu); scars – saldo.
func show_node(node: Dictionary, scars: int, branch_of: Dictionary) -> void:
	UiBits.clear(self)
	var col := UiBits.vbox(0)
	add_child(col)
	var branch := StringName(str(node.get("branch", "")))
	var is_root := branch == &"root"
	col.add_child(_band(_band_colors(node, branch_of)))
	col.add_child(_head(node, branch, is_root))
	var bd := MarginContainer.new()
	for k: String in ["left", "right"]:
		bd.add_theme_constant_override("margin_" + k, 20)
	bd.add_theme_constant_override(&"margin_top", 14)
	bd.add_theme_constant_override(&"margin_bottom", 16)
	var body := UiBits.vbox(12)
	bd.add_child(body)
	col.add_child(bd)
	# Q-218: opis i cena przez `desc_args` węzła (ScarTreeSystem.node_json → TextFmt.args) – bez surowych `{s}`.
	var dargs: Dictionary = node.get("desc_args", {})
	body.add_child(_section(tr("UI_TIP_EFFECT"),
		_wrap(CharBits.tr_key(_key(node, "desc_key", "UI_ROOT_DESC"), dargs), Pal.BONE)))
	if branch == &"pact":
		var price_key := str(node.get("name_key", "")).replace("_NAME", "_PRICE")
		if tr(price_key) != price_key:
			var pr := UiBits.panel(&"PanelPriceScab")
			var pw := _wrap(CharBits.tr_key(price_key, dargs), Pal.BONE, TEXT_W - 40)
			pr.add_child(_section(tr("UI_TIP_PRICE"), pw, Pal.ALARM))
			body.add_child(pr)
		body.add_child(_upper(tr("UI_TIP_PACT_NOTE"), Pal.BONE_SHADE, TEXT_W - 40))
	if bool(node.get("waiting", false)):
		var nb := UiBits.panel(&"PanelGoal")
		var ms := str(node.get("effect_milestone", ""))
		nb.add_child(_upper(tr("UI_NOT_YET_IN_GAME") + ("" if ms == "" else " · " + ms), Pal.FLESH))
		nb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		body.add_child(nb)
	var opt := _option_line(str(node.get("perk", node.get("id", ""))))
	if opt != null:
		body.add_child(opt)
	var req: Array = node.get("requires", [])
	if not req.is_empty():
		body.add_child(_requires(node, branch, req))
	if not is_root:
		body.add_child(_cost(node, scars))
	col.add_child(_action(node, branch, req, scars, is_root))
	reset_size()
	_shrink.call_deferred()  # E8: po zawinięciu tekstów – bez pustego pasa pod paskiem akcji


func _shrink() -> void:
	size = Vector2.ZERO
	reset_size()


func _key(node: Dictionary, field: String, fallback: String) -> String:
	var k := str(node.get(field, ""))
	return k if k != "" else fallback


func _band_colors(node: Dictionary, branch_of: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	var branch := StringName(str(node.get("branch", "")))
	if Pal.BRANCH.has(branch):
		out.append(Pal.BRANCH[branch])
	elif branch == &"junction" or branch == &"pact":
		for r: Dictionary in node.get("requires", []):
			var b: StringName = branch_of.get(str(r.get("perk", "")), &"")
			if Pal.BRANCH.has(b):
				out.append(Pal.BRANCH[b])
	if out.is_empty():
		out.append(Pal.ALARM if branch != &"root" else Pal.BLOOD)
	return out


func _band(colors: Array[Color]) -> Control:
	var v := UiBits.vbox(0)
	v.add_child(_rect(Pal.INK, Vector2(0, 4)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 0)
	for c in colors:
		var r := _rect(c, Vector2(0, 10))
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(r)
	v.add_child(h)
	v.add_child(_rect(Pal.INK, Vector2(0, 4)))
	return v


func _head(node: Dictionary, branch: StringName, is_root: bool) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.VOID_2
	sb.border_color = Pal.PANEL
	sb.border_width_bottom = 3
	sb.anti_aliasing = false
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 14
	p.add_theme_stylebox_override(&"panel", sb)
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var ib := UiBits.panel(&"PanelInsetBare")
	ib.custom_minimum_size = Vector2(88, 88)
	# v3 (E8, wzorzec `.tip .ib`): pole 88 (krawędź 4 + wewn. 3 + margines 5) – ikona 70×70
	var ic := CharBits.art(StringName(str(node.get("icon_id", "icon_perk_root"))), Vector2(ICON_BOX, ICON_BOX))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ib.add_child(ic)
	row.add_child(ib)
	var t := UiBits.vbox(6)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UiBits.label(tr(_key(node, "name_key", "UI_ROOT_NAME")), &"LabelPlaque")
	nm.uppercase = true
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(TEXT_W - 102, 0)
	t.add_child(nm)
	var kd := _upper(_kind(node, branch, is_root), Pal.BONE_SHADE)
	t.add_theme_constant_override(&"separation", 10)
	t.add_child(kd)
	row.add_child(t)
	p.add_child(row)
	return p


func _kind(node: Dictionary, branch: StringName, is_root: bool) -> String:
	if is_root:
		return tr("UI_TIP_ROOT")
	match branch:
		&"junction":
			return tr("UI_TIP_JUNCTION")
		&"pact":
			return tr("UI_TIP_PACT")
		&"capstone":
			return tr("UI_TIP_CAPSTONE_FMT").format({"n": int(node.get("requires_any", 0))})
	var tier := int(node.get("tier", 1))
	if str(node.get("shape", "")) == "octagon":
		return tr("UI_TIP_TIER_STRONG_FMT").format({"t": _roman(tier)})
	return tr("UI_TIP_TIER_FMT").format({"t": _roman(tier)})


static func _roman(t: int) -> String:
	return ["I", "II", "III", "IV"][clampi(t, 1, 4) - 1]


func _requires(node: Dictionary, branch: StringName, req: Array) -> Control:
	var have := 0
	for r: Dictionary in req:
		if bool(r.get("carved", false)):
			have += 1
	var need := int(node.get("requires_any", 0))
	if need <= 0:
		need = req.size()
	var key := "UI_TIP_REQ_FMT"
	if int(node.get("requires_any", 0)) > 0:
		key = "UI_TIP_REQ_ANY_FMT"
	elif branch == &"pact":
		key = "UI_TIP_REQ_PATHS_FMT"
	elif branch == &"junction":
		key = "UI_TIP_REQ_BOTH_FMT"
	var v := UiBits.vbox(6)
	v.add_child(_upper(tr(key).format({"have": have, "n": need}), Pal.FLESH))
	for r: Dictionary in req:
		var on := bool(r.get("carved", false))
		var row := UiBits.hbox(10)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		var ck := Panel.new()
		ck.theme_type_variation = &"PanelCheckOn" if on else &"PanelCheck"
		ck.custom_minimum_size = Vector2(20, 20)
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ck)
		var pid := str(r.get("perk", ""))
		row.add_child(_upper(tr("PERK_%s_NAME" % pid.to_upper()), Pal.BONE if on else Pal.FLESH))
		v.add_child(row)
	return v


func _cost(node: Dictionary, scars: int) -> Control:
	var carved := str(node.get("state", "")) == "carved"
	var price := int(node.get("price", 0))
	var v := UiBits.vbox(0)
	v.add_child(_rect(Pal.PANEL, Vector2(0, 3)))
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var m := UiBits.vbox(2)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(_upper(tr("UI_TIP_PAID") if carved else tr("UI_TIP_COST"), Pal.FLESH))
	var sub := tr("UI_TIP_BACK_ON_RESET") if carved else tr("UI_TIP_COST_FMT").format(
		{"base": int(node.get("base_cost", 0)), "carved": int(node.get("carved_count", 0)), "scars": scars})
	m.add_child(_upper(sub, Pal.FLESH, TEXT_W - 160))
	row.add_child(m)
	var val := UiBits.hbox(12)
	val.add_child(UiBits.icon(&"icon_scar", 4))
	var poor := not carved and price > scars
	val.add_child(UiBits.label(str(int(node.get("paid", 0))) if carved else str(price), &"LabelPlaque",
		Pal.ALARM if poor else Pal.BONE))
	row.add_child(val)
	var mg := MarginContainer.new()
	mg.add_theme_constant_override(&"margin_top", 12)
	mg.add_child(row)
	v.add_child(mg)
	return v


func _action(node: Dictionary, branch: StringName, req: Array, scars: int, is_root: bool) -> Control:
	var st := str(node.get("state", "carved" if is_root else "locked"))
	var text := ""
	var kind := "no"
	if str(node.get("why", "")) == "placeholder":
		text = tr("WHY_PLACEHOLDER")
	elif st == "carved":
		text = tr("UI_CARVED_FOREVER")
		kind = "own"
	elif st == "open":
		text = tr("UI_CLICK_TO_CARVE")
		kind = "go"
	elif st == "poor":
		text = tr("UI_NEED_MORE_FMT").format({"n": int(node.get("price", 0)) - scars})
	else:
		var have := 0
		for r: Dictionary in req:
			if bool(r.get("carved", false)):
				have += 1
		if int(node.get("requires_any", 0)) > 0:
			text = tr("UI_LOCK_ANY_FMT").format({"n": int(node.get("requires_any", 0))})
		elif branch == &"pact":
			var left := req.size() - have
			text = tr("UI_LOCK_PACT_ONE") if left == 1 else tr("UI_LOCK_PACT_FMT").format({"n": left})
		elif branch == &"junction":
			text = tr("UI_LOCK_JUNCTION")
		else:
			text = tr("UI_LOCK_PERK")
	var v := UiBits.vbox(0)
	v.add_child(_rect(Pal.INK, Vector2(0, 4)))
	if kind == "go":
		v.add_child(_rect(Pal.ALARM, Vector2(0, 4)))
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = {"go": Pal.BLOOD, "own": Pal.SCAB}.get(kind, Pal.VOID_2)
	if kind == "no":
		sb.border_color = Pal.PANEL
		sb.set_border_width_all(3)
	sb.content_margin_top = 8 if kind == "go" else 12
	sb.content_margin_bottom = 8 if kind == "go" else 12
	p.add_theme_stylebox_override(&"panel", sb)
	var l := UiBits.label(text, &"LabelTitle", Pal.FLESH if kind == "no" else Pal.BONE)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	v.add_child(p)
	if kind == "go":
		v.add_child(_rect(Pal.SCAB, Vector2(0, 4)))
	return v


## M5: perk z wyborem opcji (Remembered Drawing): `FAMILY · VERDICT` + `CLICK TO CHANGE` (gdy wyryty) –
## akcje `choose_perk_option` (bieżąca w `preview.current`).
func _option_line(perk: String) -> Control:
	var cur := ""
	var can := false
	for o: Dictionary in GameAPI.available_actions():
		if o["id"] == &"choose_perk_option" and str(o["params"].get("perk", "")) == perk:
			cur = str((o.get("preview", {}) as Dictionary).get("current", cur))
			can = can or bool(o.get("enabled", false))
	if cur == "":
		return null
	# Q-126: perk z własnym formatem opcji (Pact of the Flock: `HELPER · {class}`, klasa = `HELPER_<CLASS>_NAME`);
	# reszta (Remembered Drawing) – `FAMILY · {family}`.
	var own := "PERK_%s_OPTION_FMT" % perk.to_upper()
	var t := tr(own).format({"class": tr("HELPER_%s_NAME" % cur.to_upper())}) if tr(own) != own \
		else tr("UI_PERK_OPTION_FMT").format({"family": tr("UI_FAMILY_%s" % cur.to_upper())})
	if can:
		t += " · " + tr("UI_PERK_OPTION_CHANGE")
	return _section(tr("UI_PERK_OPTION"), _upper(t, Pal.BONE, TEXT_W))


func _section(title: String, content: Control, title_color: Color = Pal.FLESH) -> Control:
	var v := UiBits.vbox(4)
	v.add_child(_upper(title, title_color))
	v.add_child(content)
	return v


func _wrap(text: String, color: Color, w := TEXT_W) -> Label:
	var l := UiBits.label(text, &"LabelBody", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	l.add_theme_constant_override(&"line_spacing", 2)
	return l


func _upper(text: String, color: Color, wrap_w := 0) -> Label:
	var l := UiBits.label(text, &"LabelLabel", color)
	l.uppercase = true
	if wrap_w > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap_w, 0)
	return l


func _rect(c: Color, min_size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = min_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
