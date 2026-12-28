# PanelCrest – głowa w kapturze w łuku nad bębnami = przycisk mocy klasy, a pod nią licznik ładunku.
# 24.12.2026 (autor): zamiast czaszki ramy – czarny kaptur z pustką zamiast twarzy (PanelHood); kropki wyryte
# w listwie zastąpiły osobne lampki w oprawkach. Lampki, poświata, rozbłysk i snop mają barwę klasy – białą, czerwoną
# albo zieloną, tę samą, co kamień postaci na ekranie wyboru (KIND ↔ CharEnterFx.COL).
#
# Stan wyłącznie z `Run.snapshot().reels.class_power` {id, charge, max, ready, armed, needs_target, effect}
# (ReelClassPower) i zdarzeń reels_class_power_charged / _used. Klik = `GameAPI.decide({id: reels_class_power})`;
# Zegarmistrz (`needs_target`) – sygnał `target_requested` (wybór kolumny rysuje ReelPowerFx). UI nic nie liczy.
#
# Światło z kaptura: niegotowa – pustka, przy ładowaniu słaby żar w głębi (tym jaśniejszy, im więcej lampek);
# gotowa – poświata wypełnia pustkę i wylewa się na rąbek i krawędź, spokojny puls; najechanie – jaśniej;
# odmowa – błysk `alarm`, drżenie 2 px i tabliczka powodu; użycie – rozbłysk w barwie klasy (snop na bębny rysuje
# ReelPowerFx). „Ogranicz ruch”: stała poświata, bez pulsu, mgły i drżenia.
class_name PanelCrest
extends Control

## Zegarmistrz: klik w gotowy kaptur – wybór kolumny (ReelPowerFx).
signal target_requested

const ACTION: StringName = &"reels_class_power"
## kaptur (px panelu v6): obszar klikania i środek
const HEAD := Rect2(208, 64, 104, 112)
const HEAD_C := Vector2(260, 121)
const PIP := 12
const PIP_GAP := 5
const PIP_Y := 179  # górna krawędź rzędu kropek (px panelu) – między żuchwą a nadprożem
const BOX := Rect2(176, 40, 168, 160)  # węzeł (px panelu)
const POLL_S := 0.2
const LIT_S := 0.45  # błysk zapalanej lampki
const DENY_S := 0.36
const WHY_S := 1.6
const ACT_S := 0.9
const LAMP_PAD := 6  # klikalny margines rzędu lampek (px)
const LAMP_SCALE := 2.0  # plik lampki ma margines na poświatę: 24 px na lampkę 12 px
## poziomy światła kaptura
const CHARGE_LVL := Vector2(0.14, 0.42)  # pierwsza lampka … pełny ładunek bez gotowości
const READY_LVL := 0.92
const HOVER_LVL := 1.12
const USED_LVL := 1.5
## rząd lampek mieści się w tej szerokości (px) – przy wielu lampkach mniejsze i ciaśniej (min. PIP_MIN / 2 px)
const PIPS_MAX_W := 150.0
const PIP_MIN := 6
const MAX_PIPS := 10
const DENY_SHAKE := 2.0  # drżenie kaptura przy odmowie (px)
const CHARS: Array[StringName] = [&"condemned", &"butcher", &"clockmaker", &"gambler", &"penitent"]
## barwa klasy: white / red / green / blue – jak światło kamienia na wyborze postaci (CharEnterFx.COL `glow`)
const KIND := {
	&"condemned": &"white", &"butcher": &"red", &"penitent": &"green", &"gambler": &"white", &"clockmaker": &"blue",
}
## ta sama barwa jako token palety (rozbłysk przy użyciu, snopy ReelPowerFx)
const CLASS_COL := {
	&"condemned": Pal.BONE, &"butcher": Pal.BLOOD, &"penitent": Pal.GRACE, &"gambler": Pal.BONE,
	&"clockmaker": Pal.VOLT,
}

## postać i stan mocy z Run (false – ustawia je wołający, np. sonda bez logiki)
var follow_run := true
var character: StringName = &""
var segments := 0
var charge := 0
var ready_now := false
var armed := ""
var needs_target := false

var _t := 0.0
var _poll := 0.0
var _hover := false
var _lit: Dictionary = {}  # indeks lampki → czas od zapalenia
var _deny_t := -1.0
var _why_t := -1.0
var _act_t := -1.0
var _hood: PanelHood
var _clip: Control  # wycięcie na czas przemiany w maszynę bonusową
var _body: Control
var _row: Control  # lampki (nad kapturem)
var _why: Control
var _why_l: Label


func _init() -> void:
	name = "Crest"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = BOX.position
	size = BOX.size


func _ready() -> void:
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_body)
	_apply_open(Vector2(0, ReelBonusMorph.PANEL_H))
	_hood = PanelHood.new()
	_hood.position = PanelHood.RECT.position - BOX.position
	_body.add_child(_hood)
	_row = Control.new()
	_row.name = "Lamps"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.size = size
	UiAssets.apply_filter(_row, &"panel_lamp_off")
	_row.draw.connect(_draw_lamps)
	_body.add_child(_row)
	_why = Control.new()
	_why.name = "Why"
	_why.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_why.visible = false
	_why.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, _why.size)
		_why.draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Pal.INK)
		_why.draw_rect(r, Pal.INK)
		_why.draw_rect(r.grow(-2), Pal.SCAB)
		_why.draw_rect(r.grow(-4), Pal.VOID_DEEP))
	add_child(_why)
	_why_l = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_why_l.uppercase = true
	_why.add_child(_why_l)
	mouse_entered.connect(func() -> void:
		_hover = true)
	mouse_exited.connect(func() -> void:
		_hover = false)
	EventBus.reels_class_power_charged.connect(_on_charged)
	EventBus.reels_class_power_used.connect(_on_used)
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_lit.clear()
		_act_t = -1.0
		_poll = 0.0)
	_sync_run()


## Zgodność ze starym układem (SidePanelJ4._ready): pozycja stała – łuk ramy v6.
func place(_slot: Rect2) -> void:
	position = BOX.position


## Postać ustawiana ręcznie (sonda bez Run).
func set_character(id: StringName) -> void:
	if id != character:
		character = id
		_lit.clear()
		_act_t = -1.0
		_refresh_tip()
		queue_redraw()


func class_color() -> Color:
	return CLASS_COL.get(character, Pal.BONE)


## Barwa klasy postaci `id`: white / red / green / blue (nieznana – biała).
static func kind_of(id: StringName) -> StringName:
	return KIND.get(id, &"white")


## Kaptur – maszyna podaje mu chwilowe światło (ReelHud, ReelNearMiss, ReelBonusMorph).
func hood() -> PanelHood:
	return _hood


## Kursor nad kapturem (ReelPowerFx – podgląd stawki Va banque).
func hovered() -> bool:
	return _hover


func is_ready() -> bool:
	return character != &"" and ready_now


## Środki lampek w układzie panelu.
func pip_centers() -> Array[Vector2]:
	return pip_layout(segments)


## Środki `n` lampek (1…MAX_PIPS) – rząd wyśrodkowany pod kapturem; rozmiar i odstęp wg pip_size / pip_gap.
static func pip_layout(n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	n = clampi(n, 0, MAX_PIPS)
	var s := pip_size(n)
	var g := pip_gap(n)
	var w := n * s + (n - 1) * g
	var x0 := roundf(HEAD_C.x - w * 0.5)
	for i in n:
		out.append(Vector2(x0 + i * (s + g) + s * 0.5, PIP_Y + PIP * 0.5))
	return out


## Rozmiar lampki (parzysty, ≤ PIP): największy, przy którym rząd mieści się w PIPS_MAX_W.
static func pip_size(n: int) -> int:
	var s := PIP
	var g := PIP_GAP
	while s > PIP_MIN and float(n * s + (n - 1) * g) > PIPS_MAX_W:
		s -= 2
		g = maxi(2, g - 1)
	return s


static func pip_gap(n: int) -> int:
	var s := PIP
	var g := PIP_GAP
	while s > PIP_MIN and float(n * s + (n - 1) * g) > PIPS_MAX_W:
		s -= 2
		g = maxi(2, g - 1)
	return g


func _sync_run() -> void:
	if not follow_run or ReelNearMiss.secret:  # trwa pokaz pociągnięcia – ładunek nie zdradza wyniku
		return
	var cp: Dictionary = {}
	if Run.is_alive:
		cp = (Run.snapshot().get("reels", {}) as Dictionary).get("class_power", {})
	var id := StringName(str(cp.get("id", "")))
	set_character(id)
	var new_charge := int(cp.get("charge", 0))
	var was := charge
	segments = int(cp.get("max", 0))
	charge = clampi(new_charge, 0, maxi(segments, 0))
	if charge > was and character != &"" and not Settings.reduce_motion:
		for i in range(was, charge):
			_lit[i] = -0.06 * float(i - was)
	ready_now = bool(cp.get("ready", false))
	armed = str(cp.get("armed", ""))
	needs_target = bool(cp.get("needs_target", false))
	_apply_mouse()
	_refresh_tip()


## Ustawia stan ręcznie (sonda bez logiki / testy).
func set_state(id: StringName, chg: int, mx: int, rdy: bool) -> void:
	follow_run = false
	set_character(id)
	if chg > charge and not Settings.reduce_motion:
		for i in range(charge, chg):
			_lit[i] = -0.06 * float(i - charge)
	segments = mx
	charge = chg
	ready_now = rdy
	_apply_mouse()
	_refresh_tip()


func _apply_mouse() -> void:
	var on := character != &"" and segments > 0
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW


## Pas wysokości (px panelu), w którym widać kaptur: rama bonusowa (ReelBonus – rodzeństwo w panelu) odsłania się i
## znika za kurtyną krwi – kaptur jest przycięty dokładnie do części zajętej przez zwykłą ramę, więc ani nie wystaje
## nad kielich przy wejściu, ani nie zostawia pustego łuku przy powrocie. (0, 0) = cały zakryty. „Ogranicz ruch” –
## widać cały, przenika się z ramą (krycie ustawia ReelBonus).
func open_band() -> Vector2:
	var all := Vector2(0, ReelBonusMorph.PANEL_H)
	var b: ReelBonus = null
	if get_parent() != null:
		b = get_parent().get_node_or_null(^"ReelBonus") as ReelBonus
	if b == null or b.state == ReelBonus.St.IDLE or b.state == ReelBonus.St.PENDING:
		return all
	if Settings.reduce_motion:
		return Vector2.ZERO if b.morph.fade() >= 1.0 else all
	var band := b.morph.band()
	# skórka elektryczna wraca od dołu (pasmo zwija się ku górze), krwawa – od góry
	return Vector2(band.y, all.y) if b.morph.entering() or b.volt() else Vector2(0, band.x)


func _apply_open(o: Vector2) -> void:
	_clip.position = Vector2(-BOX.position.x, o.x - BOX.position.y)
	_clip.size = Vector2(SidePanelJ4.frame_width(), maxf(0.0, o.y - o.x))
	_body.position = -_clip.position


func _has_point(p: Vector2) -> bool:
	var r := Rect2(HEAD.position - BOX.position, HEAD.size).grow_individual(0, 0, 0, PIP + 10)
	if r.has_point(p):
		return true
	var pts := pip_centers()  # cały rząd lampek też klika
	if pts.is_empty():
		return false
	var h := float(pip_size(segments)) * 0.5 + LAMP_PAD
	return Rect2(pts[0] - BOX.position - Vector2(h, h), pts[-1] - pts[0] + Vector2(h, h) * 2.0).has_point(p)


func _on_charged(_p: Dictionary) -> void:
	_poll = 0.0


func _on_used(_p: Dictionary) -> void:
	_act_t = 0.0 if not Settings.reduce_motion else -1.0
	_lit.clear()
	_poll = 0.0


func _process(delta: float) -> void:
	var o := open_band()  # 19.12.2026 (autor): na maszynie bonusowej bez licznika ładunku i kaptura
	visible = o.y > maxf(o.x, BOX.position.y) and o.x < BOX.end.y
	_apply_open(o)
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync_run()
	_t += delta
	for k: int in _lit.keys():
		_lit[k] = float(_lit[k]) + delta
		if float(_lit[k]) >= LIT_S:
			_lit.erase(k)
	if _deny_t >= 0.0:
		_deny_t += delta
		if _deny_t >= DENY_S:
			_deny_t = -1.0
	if _why_t >= 0.0:
		_why_t += delta
		if _why_t >= WHY_S:
			_why_t = -1.0
			_why.visible = false
	if _act_t >= 0.0:
		_act_t += delta
		if _act_t >= ACT_S:
			_act_t = -1.0
	_light_hood()
	_row.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	press()


## Klik w kaptur (też sonda): gotowa → decyzja / wybór kolumny; inaczej drżenie + powód.
func press() -> void:
	if character == &"":
		return
	var a := _action()
	if a.is_empty() or not bool(a.get("enabled", false)):
		_deny(str(a.get("why_disabled", "no_character")) if not a.is_empty() else "no_character")
		return
	if needs_target:
		target_requested.emit()
		return
	GameAPI.decide({"id": ACTION, "params": a.get("params", {})})


## Akcja mocy z available_actions (pierwsza dostępna; inaczej pierwsza z powodem blokady).
func _action() -> Dictionary:
	var out := {}
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == ACTION:
			if bool(a.get("enabled", false)):
				return a
			if out.is_empty():
				out = a
	return out


func _deny(why: String) -> void:
	_deny_t = 0.0
	_why_l.text = _why_text(why)
	_why_l.reset_size()
	var ls := _why_l.get_minimum_size()
	_why.size = Vector2(ceilf(ls.x) + 20, ceilf(ls.y) + 8)
	_why_l.position = ((_why.size - ls) * 0.5).round()
	_why.position = Vector2(roundf(HEAD_C.x - BOX.position.x - _why.size.x * 0.5),
		PIP_Y - BOX.position.y + PIP + 8)
	_why.visible = true
	_why.queue_redraw()
	_why_t = 0.0


func _why_text(why: String) -> String:
	if why == "not_charged":
		return tr("UI_CREST_WHY_NOT_CHARGED").format({"n": charge, "max": segments})
	for k: String in ["UI_CREST_WHY_%s" % why.to_upper(), "WHY_%s" % why.to_upper()]:
		if tr(k) != k:
			return tr(k)
	return tr("UI_CREST_WHY_UNKNOWN")


func _refresh_tip() -> void:
	if character == &"" or segments <= 0:
		tooltip_text = ""
		return
	var k := "UI_CREST_%s" % String(character).to_upper()
	var state := tr("UI_CREST_READY") if ready_now else tr("UI_CREST_CHARGE_FMT").format(
		{"n": charge, "max": segments})
	if armed != "":
		state = tr("UI_CREST_ARMED")
	var pv: Dictionary = _action().get("preview", {})  # jawne liczby (szansa, mnożnik) z podglądu akcji
	var desc := tr(k + "_DESC").format({"p": roundi(float(pv.get("chance", 0.0)) * 100.0),
		"mult": DB.whole_num(float(pv.get("mult", 2.0)))})
	tooltip_text = "%s · %s\n%s" % [tr(k + "_NAME"), state, desc]


# --- wygląd ---

## Światło kaptura ze stanu mocy (poziomy w nagłówku pliku); drżenie przy odmowie.
func _light_hood() -> void:
	var still := Settings.reduce_motion
	var lvl := 0.0
	_hood.kind = kind_of(character)
	_hood.position = PanelHood.RECT.position - BOX.position
	if character == &"" or segments <= 0:
		_hood.level = 0.0
		return
	if _deny_t >= 0.0:
		var u := _deny_t / DENY_S
		lvl = 0.9 * (1.0 - u)
		_hood.kind = &"red"
		if not still:
			_hood.position.x += roundf(sin(u * TAU * 3.0) * DENY_SHAKE * (1.0 - u))
	elif _act_t >= 0.0:
		var u := _act_t / ACT_S
		lvl = USED_LVL * (1.0 - u * u)
	elif is_ready():
		lvl = (HOVER_LVL if _hover else READY_LVL) + (0.0 if still else 0.09 * sin(_t * 2.2))
	elif charge > 0:
		lvl = lerpf(CHARGE_LVL.x, CHARGE_LVL.y, float(charge) / float(segments))
	_hood.level = lvl


## Lampki licznika: zgaszona / zapalona; świeżo zapalona błyska (poświata ×1,6 opadająca do zwykłej).
func _draw_lamps() -> void:
	if character == &"" or segments <= 0:
		return
	var off := UiAssets.texture(&"panel_lamp_off")
	var on := UiAssets.texture(StringName("panel_lamp_%s_on" % kind_of(character)))
	var pts := pip_centers()
	var s := float(pip_size(segments)) * LAMP_SCALE
	var full := Vector2(s, s)
	for i in pts.size():
		var c := pts[i] - BOX.position
		var age := float(_lit.get(i, LIT_S))
		var lit := i < charge and age >= 0.0
		_row.draw_texture_rect(on if lit else off, Rect2(c - full * 0.5, full), false)
		if lit and age < LIT_S:
			var u := age / LIT_S
			var big := full * (1.6 - 0.6 * u)
			_row.draw_texture_rect(on, Rect2(c - big * 0.5, big), false, Color(1, 1, 1, 0.7 * (1.0 - u)))
