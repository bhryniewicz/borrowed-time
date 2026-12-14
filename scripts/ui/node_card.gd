# NodeCard (M10) – karta wybranego węzła drzewka Maszyny w prawym panelu (makieta machine-hd-screen.png, sekcja
# „Ekrany · Perki w grze”): `DRIVE · RING 3` + `TIER II`, zębatka ×4 na siatce, nazwa premii i wartość, stan, opis
# (Pixelify 22), wiersz `TOTAL · SPEED +4% → +7%` (z `total` systemu – UI nie liczy, F9), cena w walucie gałęzi
# (D255: chipy `cost` – kropla Krwi / płomyk Duszy, dopłata piasku NOTABLE/KEYSTONE; brak środków: liczba `alarm` +
# `YOU HAVE n`), przycisk `INSTALL · 20` z ikoną waluty (ButtonLg) →
# `install_requested` (ekran woła `GameAPI.decide(buy_upgrade)`); zablokowany przycisk z powodem.
# D269 (Q-330): nagłówek `GAŁĄŹ · RING k` + charakter węzła (FLAT / CONDITIONAL / WITH A FLAW / NOTABLE / KEYSTONE)
# zamiast rangi; stan `planned` – `NOT YET FORGED` (karta i przycisk); warunkowy zamontowany – `ACTIVE` / `COLD`
# + licznik; wiersz `NEXT · <nazwa>` (następny pierścień toru, `next_name` od ekranu).
class_name NodeCard
extends VBoxContainer

signal install_requested(id: String)

const W := 436
const PREVIEW_S := 3  # D269: ×3 (płytka 72 px) – karta mieści listę wymagań i BACK w 1080 px

var _id := ""


## Strzałka `→` pikselami (Silkscreen nie ma znaku): 6×5 px rysunku ×3, `bone`.
class Arrow:
	extends Control
	const ROWS := ["...#..", "....#.", "######", "....#.", "...#.."]

	func _init() -> void:
		custom_minimum_size = Vector2(18, 15)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		for y in ROWS.size():
			for x in (ROWS[y] as String).length():
				if (ROWS[y] as String)[x] == "#":
					draw_rect(Rect2(Vector2(x, y) * 3.0, Vector2(3, 3)), Pal.BONE)


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `n` – definicja węzła (+ `state`, `price`, `total` jak `node_json`), `act` – akcja `buy_upgrade` z
## available_actions (pusta dla installed/locked), `sand_s` – piasek teraz (do `YOU HAVE`).
func show_node(n: Dictionary, act: Dictionary, sand_s: float) -> void:
	UiBits.clear(self)
	_id = str(n.get("id", ""))
	if n.is_empty():
		return
	var st := str(n.get("state", "locked"))
	var box := SchemBits.box(Pal.VOID_2, 4, Vector4(18, 14, 18, 16), Pal.BLOOD)  # E5b: ramka karty v3 `blood`
	var col := UiBits.vbox(12)
	box.add_child(col)
	add_child(box)
	# nagłówek: gałąź · pierścień, ranga z kwadracikiem w kolorze rangi
	var head := UiBits.hbox(8)
	if CogBits.is_hub(n):
		head.add_child(_grow(UiBits.label(tr("UI_UT_COGS_N_FMT").format({"n": int(n.get("installed_count", 0))}),
			&"LabelLabel", Pal.BONE_SHADE)))
	else:
		var where := CogBits.branch_name(str(n.get("branch", ""))) if CogBits.kind_of(n) == "keystone" \
			else tr("UI_UT_RING_FMT").format({"branch": CogBits.branch_name(str(n.get("branch", ""))),
			"k": int(n.get("ring", 0)) + 1})
		head.add_child(_grow(UiBits.label(where, &"LabelLabel", Pal.BONE_SHADE)))
		# D269: ranga I–V odpada – w nagłówku charakter węzła (kształt płytki) zamiast TIER
		var sk := "UI_UT_STYLE_%s" % str(n.get("style", "flat")).to_upper()
		if CogBits.kind_of(n) != "normal":
			sk = "UI_UT_KIND_%s" % CogBits.kind_of(n).to_upper()
		var stl0 := UiBits.label(tr(sk), &"LabelLabel", Pal.BONE_SHADE)
		stl0.uppercase = true
		head.add_child(stl0)
	col.add_child(head)
	# podgląd ×4 na siatce + nazwa, wartość, stan
	var row := UiBits.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var frame := SchemBits.box(Pal.VOID, 3, Vector4(6, 6, 6, 6), Pal.BONE if st in ["installed", "available", "poor"]
		else Pal.PANEL)
	var g := GearNode.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cpx := CogBits.canvas_of(n)
	var gs := PREVIEW_S if cpx <= 32 else 2
	g.setup(n, st, gs)
	frame.add_child(g)
	row.add_child(frame)
	var info := UiBits.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_l := UiBits.label(CogBits.name_of(n), &"LabelTitle")
	name_l.uppercase = true
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_l.custom_minimum_size = Vector2(200, 0)
	info.add_child(name_l)
	if not CogBits.is_hub(n):
		if CogBits.has_title(n):  # NOTABLE / KEYSTONE: rodzaj + premia (nagłówek zostaje krótki – PL)
			var kl := UiBits.label("%s · %s" % [tr("UI_UT_KIND_%s" % CogBits.kind_of(n).to_upper()),
				CogBits.stat_name(n)], &"LabelLabel", Pal.BONE_SHADE)
			kl.autowrap_mode = TextServer.AUTOWRAP_WORD
			kl.custom_minimum_size = Vector2(200, 0)
			info.add_child(kl)
		info.add_child(UiBits.label(CogBits.node_value(n, false), &"LabelPlaque"))
		var reqs: Array = n.get("requirements", []) if st != "installed" else []
		var blocked := st == "locked" and not reqs.is_empty() and not UpgradeTreeScreen.req_met(reqs)
		var planned := st == "planned" or bool(n.get("planned", false)) and st != "installed"
		var st_key := "UI_UT_STATE_LOCKED_REQ" if blocked else "UI_UT_STATE_%s" % st.to_upper()
		if planned:  # D269: węzeł [N] – efekt zamówiony, niekupowalny
			st_key = "WHY_PLANNED"
		elif st == "installed" and str(n.get("style", "")) == "cond":  # żar / zimny + licznik
			st_key = ""
		if st == "poor" and CogBits.short_of(str(act.get("why_disabled", ""))) != "":  # D255: której waluty brakuje
			st_key = "WHY_%s" % str(act["why_disabled"]).to_upper()
		var stl := UiBits.label(tr(st_key) if st_key != "" else UpgradeTreeScreen._cond_text(n),
			&"LabelLabel",
			Pal.ALARM if st == "poor" else (Pal.BONE if st in ["installed", "available"] else Pal.FLESH))
		stl.autowrap_mode = TextServer.AUTOWRAP_WORD
		stl.custom_minimum_size = Vector2(200, 0)
		info.add_child(stl)
	row.add_child(info)
	col.add_child(row)
	var need: Array = n.get("requirements", []) if str(n.get("state", "")) != "installed" else []
	if not need.is_empty():  # D241: wymagania węzła środkowego – kwadraciki jak w Drzewie Blizn
		col.add_child(UpgradeTreeScreen.req_list(need))
	var desc := CogBits.stat_desc(n) if not CogBits.is_hub(n) else tr("UI_UT_HUB_DESC")
	if desc != "":
		var d := UiBits.label(desc, &"LabelBody", Pal.BONE_SHADE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		d.custom_minimum_size = Vector2(W - 38, 0)
		col.add_child(d)
	if CogBits.is_hub(n):
		return
	col.add_child(_total_row(n))
	if str(n.get("next_name", "")) != "":  # D269 §6.2 pkt 3: zapowiedź następnego pierścienia toru
		var nx := UiBits.label(tr("UI_UT_NEXT_FMT").format({"name": str(n["next_name"])}), &"LabelLabel",
			Pal.FLESH_DARK if bool(n.get("next_planned", false)) else Pal.BONE_SHADE)
		nx.uppercase = true
		nx.autowrap_mode = TextServer.AUTOWRAP_WORD
		nx.custom_minimum_size = Vector2(W - 38, 0)
		col.add_child(nx)
	col.add_child(_price_row(n, st, act, sand_s))
	add_child(_button(n, st, act, sand_s))


static func _grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## `TOTAL · SPEED` + `+4% → +7%` (zainstalowany: sama suma) – liczby z `total` (UpgradeTreeSystem.total_preview).
## Węzeł z `extra` (np. ŁAŃCUCH OKUPU): po wierszu na każdy mod z `total.extra_totals`, krótkie etykiety
## (`UI_UT_SHORT_<KOD>`, `UI_UT_SHORT_STAT_<STAT>`), żeby dwa wiersze mieściły się w 436 px w EN i PL.
func _total_row(n: Dictionary) -> Control:
	var tot: Dictionary = n.get("total", {})
	var extras: Array = tot.get("extra_totals", [])
	var installed := str(n.get("state", "")) == "installed"
	var box := SchemBits.box(Pal.VOID, 3, Vector4(14, 8, 14, 8))
	var col := UiBits.vbox(6)
	var main_name := CogBits.short_name(n) if not extras.is_empty() else CogBits.stat_name(n)
	col.add_child(_total_line(main_name, tot, str(tot.get("unit", n.get("unit", ""))), installed))
	for e: Dictionary in extras:
		col.add_child(_total_line(CogBits.extra_short_name(str(e.get("stat", ""))), e, str(e.get("unit", "")),
			installed))
	box.add_child(col)
	return box


func _total_line(stat_label: String, t: Dictionary, unit: String, installed: bool) -> Control:
	var r := UiBits.hbox(8)
	var l := UiBits.label(tr("UI_UT_TOTAL_FMT").format({"stat": stat_label}), &"LabelLabel", Pal.BONE_SHADE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(120, 0)
	r.add_child(_grow(l))
	var from := CogBits.value_text(float(t.get("shown_from", 0.0)), unit)
	var to := CogBits.value_text(float(t.get("shown_to", 0.0)), unit)
	if from == "":
		from = "0"
	r.add_child(UiBits.label(from, &"LabelTitle"))
	if not installed:
		r.add_child(Arrow.new())
		r.add_child(UiBits.label(to, &"LabelTitle"))
	return r


## D255: `PRICE · PAID AT ONCE` + chipy ceny (`cost` systemu: kropla Krwi / płomyk Duszy, ramka w kolorze waluty;
## dopłata piasku NOTABLE/KEYSTONE osobnym chipem z klepsydrą). Brak środków (`why` need_*): liczba `alarm` +
## `YOU HAVE n` w tej walucie (odczyt Run / Hourglass – nic nie liczymy).
func _price_row(n: Dictionary, st: String, act: Dictionary, sand_s: float) -> Control:
	var col := UiBits.vbox(6)
	var why := _why(st, act)
	var chips := CogBits.cost_row(n, why, &"LabelTitle", 1.5)
	var c: Dictionary = n.get("cost", {})
	var two := int(c.get("sand_s", 0)) > 0 and (int(c.get("blood", 0)) > 0 or int(c.get("souls", 0)) > 0)
	if two:  # waluta + dopłata piasku: napis nad chipami (karta 436 px)
		col.add_child(UiBits.label(tr("UI_UT_PRICE"), &"LabelLabel", Pal.BONE_SHADE))
		chips.alignment = BoxContainer.ALIGNMENT_END
		chips.add_theme_constant_override(&"separation", 10)
		col.add_child(chips)
	else:
		var r := UiBits.hbox(10)
		r.add_child(_grow(UiBits.label(tr("UI_UT_PRICE"), &"LabelLabel", Pal.BONE_SHADE)))
		r.add_child(chips)
		col.add_child(r)
	var short := CogBits.short_of(why)
	if st == "poor" and short != "":
		var have := UiBits.label(tr("UI_UT_HAVE_FMT").format({"t": _have_text(short, sand_s)}), &"LabelLabel",
			Pal.ALARM)
		have.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(have)
	return col


## Powód braku środków: z akcji (`why_disabled`), a gdy akcji nie ma – brak.
static func _why(st: String, act: Dictionary) -> String:
	return str(act.get("why_disabled", "")) if st == "poor" else ""


static func _have_text(cur: String, sand_s: float) -> String:
	match cur:
		"blood":
			return tr_cur("UI_UT_AMOUNT_BLOOD_FMT", Run.blood)
		"souls":
			return tr_cur("UI_UT_AMOUNT_SOULS_FMT", Run.souls)
	return CogBits.price_text(sand_s)


static func tr_cur(key: String, v: int) -> String:
	return TranslationServer.translate(key).format({"n": v})


## Kwota na przycisku: waluta gałęzi (+ dopłata `+0:15`); tryb `formula` – `m:ss`.
static func _cost_label(n: Dictionary, with_sand := true) -> String:
	var c: Dictionary = n.get("cost", {})
	var parts := PackedStringArray()
	for cur: String in ["blood", "souls"]:
		if int(c.get(cur, 0)) > 0:
			parts.append(CogBits.cost_text(cur, int(c[cur])))
	var sand := float(c.get("sand_s", n.get("price", 0)))
	if (sand > 0.0 and with_sand) or parts.is_empty():
		parts.append(CogBits.cost_text("sand", sand, not parts.is_empty()))
	return " ".join(parts)


## Główna waluta ceny (`currency` systemu; brak – piasek).
static func _main_cur(n: Dictionary) -> String:
	var cur := str(n.get("currency", ""))
	return cur if cur in ["blood", "souls", "sand"] else "sand"


func _button(n: Dictionary, st: String, act: Dictionary, sand_s: float) -> PlaqueButton:
	var ok := bool(act.get("enabled", false))
	var b := PlaqueButton.make("", Vector2(0, 75 if ok else 64), ok)  # D269: nieaktywny niższy (karta + BACK ≤ 1080)
	b.focus_mode = Control.FOCUS_NONE
	var icon_cur := _main_cur(n)
	match st:
		"installed":
			b.text = tr("UI_UT_BTN_INSTALLED")
			icon_cur = ""
		"locked":
			b.text = tr("UI_UT_BTN_LOCKED")
			icon_cur = ""
		"planned":
			b.text = tr("WHY_PLANNED")
			icon_cur = ""
		"poor":
			# F9: brak środków liczbą – ile brakuje w walucie z powodu `need_*` (różnica do wyświetlenia, nie reguła)
			var short := CogBits.short_of(_why(st, act))
			if short == "":
				short = icon_cur
			icon_cur = short
			var c: Dictionary = n.get("cost", {})
			var have := float(Run.blood if short == "blood" else (Run.souls if short == "souls" else sand_s))
			var need := float(c.get("sand_s" if short == "sand" else short, n.get("price", 0)))
			b.text = tr("UI_UT_MISSING_FMT").format({"t": CogBits.cost_text(short, maxf(1.0, need - have))})
		_:
			b.text = tr("UI_UT_INSTALL_FMT").format({"t": _cost_label(n)})
	# PlaqueButton (D261) nie ma ikony – waluta widoczna na chipie ceny karty (cost_row)
	_fit_text(b)
	if st in ["available"] and b.needed_width() > float(W):  # D269: dopłata piasku tylko na chipie ceny karty
		b.text = tr("UI_UT_INSTALL_FMT").format({"t": _cost_label(n, false)})
	elif st == "installed" and b.needed_width() > float(W):  # `INSTALLED · TURNING` za szeroki – sam stan
		b.text = tr("UI_UT_STATE_INSTALLED")
	b.disabled = not ok
	if not ok and str(act.get("why_disabled", "")) != "":
		b.tooltip_text = tr("WHY_%s" % str(act["why_disabled"]).to_upper())
	b.pressed.connect(func() -> void: install_requested.emit(_id))
	return b


## Długi napis przycisku (PL `ZAMONTOWANA · KRĘCI SIĘ`) nie może poszerzyć karty: gdy tabliczka 75 px (Silkscreen 32)
## nie mieści się w szerokości karty, przycisk dostaje tabliczkę 64 px (`hd-title` 24).
func _fit_text(b: PlaqueButton) -> void:
	if b.needed_width() > float(W):
		b.custom_minimum_size = Vector2(0, 64)
