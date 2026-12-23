# PanelCrest – czaszka ramy w łuku nad bębnami = przycisk mocy klasy (18.12.2026; poprawka autora: „zostańmy przy
# poprzedniej czaszce, ale musi być widać, że jest klikalna – kropki pod nią i animacja dookoła, gdy naładowana”).
# Emblematy klas (`panel_crest_<postać>[_lit|_active]`, art/v3/gen_panel_crests.py) są wyłączone (SHOW_EMBLEMS) –
# pliki i wpisy w manifeście zostają; zawsze widać czaszkę wpieczoną w ramę.
#
# Stan wyłącznie z `Run.snapshot().reels.class_power` {id, charge, max, ready, armed, needs_target, effect}
# (ReelClassPower) i zdarzeń reels_class_power_charged / _used. Klik = `GameAPI.decide({id: reels_class_power})`;
# Zegarmistrz (`needs_target`) – sygnał `target_requested` (wybór kolumny rysuje ReelPowerFx). UI nic nie liczy.
#
# Wygląd (UI – tokeny Pal; poświaty addytywne w barwie klasy jak poświata oczu ReelHud):
# * rząd kropek ładunku pod żuchwą: liczba = `max`, pełne = `charge`, barwa wg klasy (CLASS_COL); nowa kropka
#   „wbija się” z góry z błyskiem i iskrami;
# * najechanie – kursor ręki, narożniki `bone-shade` wokół czaszki i słaba poświata; podpowiedź z nazwą, opisem
#   i ładunkiem (albo powodem blokady);
# * GOTOWE – płomienny pierścień w barwie klasy (języki ognia ciągnięte w górę, żarzące się iskry), pulsujące oczy
#   (ReelHud.EYES), kropki z falą jasności, czaszka żarzy się addytywnie;
# * klik bez ładunku – czaszka drży (kopia z ramy), oczy błyskają `alarm`, pod kropkami tabliczka z powodem (tr);
# * użycie – fala uderzeniowa, rozbłysk czaszki, kropki pękają w iskry (napis z nazwą mocy – ReelPowerFx).
# „Ogranicz ruch”: płomienie i fala stoją (stan statyczny), bez drżenia i wbijania kropek.
#
# 18.12.2026 (autor): kropki nie wiszą na ramie – gniazda WYRYTE w wąskiej kamiennej listwie pod czaszką
# (CARVED_PIPS: dno `void-deep`, cień z góry-lewej, jasna krawędź z dołu-prawej; naładowane – płasko kolorem klasy).
# Efekty naładowania wyłączone (EYES_ONLY; kod pierścienia, iskier, fali, żarzenia i narożników zostaje): gotowa moc =
# tylko malowane oczy w barwie klasy, które miękko rozświetlają kość wokół oczodołów (spokojny puls); najechanie –
# kursor ręki, podpowiedź, oczy odrobinę jaśniejsze; odmowa – błysk oczu `alarm`, tabliczka powodu, drżenie 2 px.
#
# 18.12.2026 (autor, v2): liczba gniazd = `max` ze snapshotu (1–10: rząd wyśrodkowany, przy wielu gniazdach mniejsze
# i ciaśniej – pip_size/pip_gap); oczy jak źródło światła (SoftLight, miękka alfa, warstwa addytywna): gotowa –
# jasne jądro w oczodole, poświata na kości i krótkie migoczące snopy wychodzące z oczodołów na zewnątrz, spokojny
# puls; najechanie – dłuższe, jaśniejsze snopy i mocniejsze jądro; niegotowa – oczy ciemne; użycie – rozbłysk oczu
# (snop w dół na bębny rysuje ReelPowerFx). „Ogranicz ruch”: snopy stoją (bez migotania i pulsu).
class_name PanelCrest
extends Control

## Zegarmistrz: klik w gotową czaszkę – wybór kolumny (ReelPowerFx).
signal target_requested

const ACTION: StringName = &"reels_class_power"
## Emblematy klas na czaszce (wyłączone 18.12.2026 – decyzja autora; zawsze czaszka ramy).
const SHOW_EMBLEMS := false
const FRAME_ID := &"side_panel_v6_top"
## czaszka ramy (px panelu v6): obszar klikania i środek
const SKULL := Rect2(212, 64, 96, 112)
const SKULL_C := Vector2(260, 121)
const PIP := 12
const PIP_GAP := 5
const PIP_Y := 179  # górna krawędź rzędu kropek (px panelu) – między żuchwą a nadprożem
const BOX := Rect2(176, 40, 168, 160)  # węzeł (px panelu)
const POLL_S := 0.2
const DROP_S := 0.32
const DENY_S := 0.36
const WHY_S := 1.6
const ACT_S := 0.9
const FLAMES := 22
const EMBERS := 14
## autor 18.12.2026: tylko oczy (bez pierścienia, iskier, fali kropek, żarzenia czaszki, narożników)
const EYES_ONLY := true
## autor 18.12.2026: gniazda ładunku wyryte w kamiennej listwie (false – dawne kropki na ramie)
const CARVED_PIPS := true
const LEDGE_PAD := 6  # listwa wystaje poza skrajne gniazda (px)
## rząd gniazd mieści się w tej szerokości (px) – przy wielu gniazdach mniejsze i ciaśniej (min. PIP_MIN / 2 px)
const PIPS_MAX_W := 150.0
const PIP_MIN := 6
const MAX_PIPS := 10
## oczy jak źródło światła (false – dawne koła poświaty)
const EYE_LIGHT := true
const EYE_RAYS := [-1.3, -0.65, -0.05, 0.55, 1.2]  # kąty snopów od kierunku „na zewnątrz” (rad)
const DENY_SHAKE := 2.0  # drżenie czaszki przy odmowie (px; dawniej 4)
const EYE_HOVER := 0.18  # najechanie – oczy jaśniejsze o tyle (dawne oczy)
const CHARS: Array[StringName] = [&"condemned", &"butcher", &"clockmaker", &"gambler", &"penitent"]
## barwa klasy (kropki, płomienie, oczy) – tokeny palety
const CLASS_COL := {
	&"condemned": Pal.BONE, &"butcher": Pal.BLOOD, &"clockmaker": Pal.FLESH, &"gambler": Pal.ALARM,
	&"penitent": Pal.GRACE,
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
var _drops: Dictionary = {}  # indeks kropki → czas od wbicia
var _deny_t := -1.0
var _why_t := -1.0
var _act_t := -1.0
var _act_pips := 0  # kropki pełne w chwili użycia (iskry)
var _glow: Control  # poświaty (addytywnie)
var _skull: Control  # kopia czaszki z ramy (drżenie / rozbłysk)
var _skull_tex: AtlasTexture
var _why: Control
var _why_l: Label


func _init() -> void:
	name = "Crest"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = BOX.position
	size = BOX.size
	z_index = 1


func _ready() -> void:
	_skull_tex = AtlasTexture.new()
	_skull_tex.atlas = UiAssets.texture(FRAME_ID)
	_skull_tex.region = SKULL
	_skull = Control.new()
	_skull.name = "SkullCopy"
	_skull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skull.size = size
	UiAssets.apply_filter(_skull, FRAME_ID)
	_skull.draw.connect(_draw_skull)
	add_child(_skull)
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = size
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_why = Control.new()
	_why.name = "Why"
	_why.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_why.visible = false
	_why.z_index = 6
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
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	EventBus.reels_class_power_charged.connect(_on_charged)
	EventBus.reels_class_power_used.connect(_on_used)
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_drops.clear()
		_act_t = -1.0
		_poll = 0.0)
	_sync_run()


## Zgodność ze starym układem (SidePanelJ4._ready): pozycja stała – czaszka ramy v6.
func place(_slot: Rect2) -> void:
	position = BOX.position


## Postać ustawiana ręcznie (sonda bez Run).
func set_character(id: StringName) -> void:
	if id != character:
		character = id
		_drops.clear()
		_act_t = -1.0
		_refresh_tip()
		queue_redraw()


func class_color() -> Color:
	return CLASS_COL.get(character, Pal.BONE)


## Oczodoły czaszki ramy w układzie panelu (ReelHud.EYES).
func eyes() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e: Vector2 in ReelHud.EYES:
		out.append(e)
	return out


## Kursor nad czaszką (ReelPowerFx – podgląd stawki Va banque).
func hovered() -> bool:
	return _hover


func is_ready() -> bool:
	return character != &"" and ready_now


## Środki kropek w układzie panelu (ReelPowerFx – iskry lecą z kropek).
func pip_centers() -> Array[Vector2]:
	return pip_layout(segments)


## Środki `n` gniazd (1…MAX_PIPS) – rząd wyśrodkowany pod czaszką; rozmiar i odstęp wg pip_size / pip_gap.
static func pip_layout(n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	n = clampi(n, 0, MAX_PIPS)
	var s := pip_size(n)
	var g := pip_gap(n)
	var w := n * s + (n - 1) * g
	var x0 := roundf(SKULL_C.x - w * 0.5)
	for i in n:
		out.append(Vector2(x0 + i * (s + g) + s * 0.5, PIP_Y + PIP * 0.5))
	return out


## Rozmiar gniazda (parzysty, ≤ PIP): największy, przy którym rząd mieści się w PIPS_MAX_W.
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
	if charge > was and character != &"" and not Settings.reduce_motion and not CARVED_PIPS:
		for i in range(was, charge):
			if not _drops.has(i):
				_drops[i] = -0.06 * float(i - was)
	var r := bool(cp.get("ready", false))
	if r and not ready_now and not Settings.reduce_motion:
		_t = 0.0
	ready_now = r
	armed = str(cp.get("armed", ""))
	needs_target = bool(cp.get("needs_target", false))
	_apply_mouse()
	_refresh_tip()


## Ustawia stan ręcznie (sonda bez logiki / testy).
func set_state(id: StringName, chg: int, mx: int, rdy: bool) -> void:
	follow_run = false
	set_character(id)
	if chg > charge and not Settings.reduce_motion and not CARVED_PIPS:
		for i in range(charge, chg):
			_drops[i] = -0.06 * float(i - charge)
	segments = mx
	charge = chg
	ready_now = rdy
	_apply_mouse()
	_refresh_tip()


func _apply_mouse() -> void:
	var on := character != &"" and segments > 0
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW


## Rama bonusowa (ReelBonus – rodzeństwo w panelu) zakrywa rząd gniazd: kurtyna przemiany minęła listwę, spoczynek
## i kręcenie bonusu, powrót – dopóki pasmo ramy bonusowej sięga listwy. „Ogranicz ruch” – połowa przenikania.
func bonus_covers() -> bool:
	var b: ReelBonus = null
	if get_parent() != null:
		b = get_parent().get_node_or_null(^"ReelBonus") as ReelBonus
	if b == null or b.state == ReelBonus.St.IDLE or b.state == ReelBonus.St.PENDING:
		return false
	if Settings.reduce_motion:
		return b.morph.fade() >= 0.5
	var band := b.morph.band()
	return band.x <= float(PIP_Y) and band.y >= float(PIP_Y + PIP)


func _has_point(p: Vector2) -> bool:
	var r := Rect2(SKULL.position - BOX.position, SKULL.size).grow_individual(0, 0, 0, PIP + 10)
	if r.has_point(p):
		return true
	var pts := pip_centers()  # cała listwa gniazd też klika (przy wielu gniazdach szersza od czaszki)
	if pts.is_empty():
		return false
	var h := float(pip_size(segments)) * 0.5 + LEDGE_PAD
	return Rect2(pts[0] - BOX.position - Vector2(h, h), pts[-1] - pts[0] + Vector2(h, h) * 2.0).has_point(p)


func _on_charged(_p: Dictionary) -> void:
	_poll = 0.0


func _on_used(p: Dictionary) -> void:
	_act_pips = maxi(int(p.get("charge_used", segments)), 1)
	_act_t = 0.0 if not Settings.reduce_motion else -1.0
	_drops.clear()
	_poll = 0.0


func _process(delta: float) -> void:
	var hide := bonus_covers()  # 19.12.2026 (autor): na maszynie bonusowej bez gniazd ładunku (i bez czaszki-przycisku)
	if visible == hide:
		visible = not hide
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync_run()
	_t += delta
	for k: int in _drops.keys():
		_drops[k] = float(_drops[k]) + delta
		if float(_drops[k]) >= DROP_S + 0.25:
			_drops.erase(k)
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
	if character != &"":
		queue_redraw()
		_glow.queue_redraw()
		_skull.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	press()


## Klik w czaszkę (też sonda): gotowa → decyzja / wybór kolumny; inaczej drżenie + powód.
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
	_why.position = Vector2(roundf(SKULL_C.x - BOX.position.x - _why.size.x * 0.5),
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


# --- rysowanie ---

func _c() -> Vector2:
	return SKULL_C - BOX.position


func _draw() -> void:
	if character == &"" or segments <= 0:
		return
	if _hover and not EYES_ONLY:
		_draw_brackets()
	if CARVED_PIPS:
		_draw_ledge()
		_draw_sockets()
	else:
		_draw_pips()


## Wąska kamienna listwa pod czaszką (tokeny ramy) – w niej wyryte gniazda ładunku.
func _draw_ledge() -> void:
	var n := clampi(segments, 1, MAX_PIPS)
	var w := float(n * pip_size(n) + (n - 1) * pip_gap(n) + LEDGE_PAD * 2)
	var r := Rect2(roundf(SKULL_C.x - w * 0.5), PIP_Y - 4, w, PIP + 8)
	r.position -= BOX.position
	draw_rect(r.grow(1.0), Pal.VOID_DEEP)
	draw_rect(r, Pal.PANEL)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Pal.ASH_LIGHT)  # światło z góry
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), Pal.IRON_SHADOW)


## Gniazda wyryte: dno `void-deep`, cień z góry-lewej, jasna krawędź z dołu-prawej; pełne – płasko barwą klasy.
func _draw_sockets() -> void:
	var col := class_color()
	var pts := pip_centers()
	var s := float(pip_size(segments))
	for i in pts.size():
		var c := pts[i] - BOX.position
		_dot(self, c + Vector2(1, 1), s + 2.0, Pal.ASH_LIGHT)
		_dot(self, c + Vector2(-1, -1), s + 2.0, Pal.IRON_SHADOW)
		_dot(self, c, s, Pal.VOID_DEEP)
		if i < charge:  # wypełnienie przy dolnej-prawej krawędzi dna (cień z góry-lewej zostaje)
			var k := 2.0 if s >= 10.0 else 1.0
			var p := c - Vector2(s * 0.5, s * 0.5) + Vector2(k, k)
			var w := s - k
			var q := 2.0 if s >= 10.0 else 1.0
			draw_rect(Rect2(p + Vector2(q, 0), Vector2(w - 2.0 * q, w)), col)
			draw_rect(Rect2(p + Vector2(0, q), Vector2(w, w - 2.0 * q)), col)
			if q > 1.0:
				draw_rect(Rect2(p + Vector2(1, 1), Vector2(w - 2.0, w - 2.0)), col)


## Narożniki `bone-shade` (obrys `ink`) wokół czaszki – „to się klika”; oddychają o 2 px.
func _draw_brackets() -> void:
	var r := Rect2(SKULL.position - BOX.position, SKULL.size).grow(4.0)
	if not Settings.reduce_motion:
		r = r.grow(float(int(_t * 3.0) % 2) * 2.0)
	var col := class_color() if is_ready() else Pal.BONE_SHADE
	var ln := 14.0
	var th := 3.0
	for cx: float in [0.0, 1.0]:
		for cy: float in [0.0, 1.0]:
			var p := r.position + r.size * Vector2(cx, cy)
			var sx := 1.0 if cx == 0.0 else -1.0
			var sy := 1.0 if cy == 0.0 else -1.0
			var h := Rect2(p + Vector2(0.0 if sx > 0 else -ln, 0.0 if sy > 0 else -th), Vector2(ln, th))
			var v := Rect2(p + Vector2(0.0 if sx > 0 else -th, 0.0 if sy > 0 else -ln), Vector2(th, ln))
			draw_rect(h.grow(1.0), Pal.INK)
			draw_rect(v.grow(1.0), Pal.INK)
			draw_rect(h, col)
			draw_rect(v, col)


## Kropka pikselowa (koło 12 px ze schodków) – obrys `ink`.
func _dot(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var h := s * 0.5
	var q := maxf(1.0, roundf(s / 6.0))  # schodek całkowity (gniazda 6–12 px)
	ci.draw_rect(Rect2(c + Vector2(-h + 2.0 * q, -h), Vector2(s - 4.0 * q, s)), col)
	ci.draw_rect(Rect2(c + Vector2(-h, -h + 2.0 * q), Vector2(s, s - 4.0 * q)), col)
	ci.draw_rect(Rect2(c + Vector2(-h + q, -h + q), Vector2(s - 2.0 * q, s - 2.0 * q)), col)


func _draw_pips() -> void:
	var col := class_color()
	var lit := ReelFx.lit(col)
	var sh := ReelFx.shade(col)
	var pts := pip_centers()
	var bump := 0.0
	if _deny_t >= 0.0 and not Settings.reduce_motion:
		bump = roundf(sin(_deny_t / DENY_S * TAU * 3.0) * 3.0 * (1.0 - _deny_t / DENY_S))
	for i in pts.size():
		var c := pts[i] - BOX.position + Vector2(bump, 0)
		var full := i < charge
		var s := float(PIP)
		if _drops.has(i):
			var d := float(_drops[i])
			if d < 0.0:
				full = false
			elif d < DROP_S:
				var u := d / DROP_S
				var e := ReelHud._ease_out_back(u, 2.2)
				c.y -= roundf(18.0 * (1.0 - e))
				s = roundf(lerpf(20.0, float(PIP), minf(1.0, e)) / 2.0) * 2.0
		_dot(self, c, s + 4.0, Pal.INK)
		if not full:
			_dot(self, c, s, Pal.VOID_DEEP)
			draw_rect(Rect2(c + Vector2(-s * 0.5 + 2.0, -s * 0.5 + 2.0), Vector2(2, 2)), Pal.ASH_LIGHT)
			continue
		var body := col
		if is_ready() and not Settings.reduce_motion:
			var k := 0.5 + 0.5 * sin(_t * 6.0 - float(i) * 0.9)
			body = lit if k > 0.72 else col
		_dot(self, c, s, sh)
		_dot(self, c + Vector2(-1, -1), s - 2.0, body)
		draw_rect(Rect2(c + Vector2(-s * 0.5 + 2.0, -s * 0.5 + 2.0), Vector2(3, 3)), lit if body == col else Pal.BONE)


## Kopia czaszki z ramy: drżenie przy odmowie (bez ruchu – nic).
func _draw_skull() -> void:
	if _deny_t < 0.0 or Settings.reduce_motion:
		return
	var u := _deny_t / DENY_S
	var amp := DENY_SHAKE if EYES_ONLY else 4.0
	var dx := roundf(sin(u * TAU * 3.0) * amp * (1.0 - u))
	var dy := 0.0 if EYES_ONLY else roundf(cos(u * TAU * 4.0) * 1.0 * (1.0 - u))
	_skull.draw_texture_rect(_skull_tex, Rect2(SKULL.position - BOX.position + Vector2(dx, dy), SKULL.size), false)


func _draw_glow() -> void:
	if character == &"" or segments <= 0:
		return
	var col := class_color()
	var c := _c()
	var still := Settings.reduce_motion
	var t := 0.0 if still else _t
	if EYES_ONLY and EYE_LIGHT:
		_draw_eye_light(col, t)
		return
	if EYES_ONLY:
		_draw_eyes(col, t)
		return
	if _hover and not is_ready():
		for r: float in [60.0, 52.0, 44.0]:
			_glow.draw_circle(c, r, Color(col, 0.035))
	# oczy: odmowa – błysk `alarm`; gotowe – barwa klasy z pulsem
	var eye_col := col
	var eye_lvl := 0.0
	if _deny_t >= 0.0:
		eye_col = Pal.ALARM
		eye_lvl = 1.0 - _deny_t / DENY_S
	elif is_ready():
		eye_lvl = 0.75 + (0.0 if still else 0.25 * sin(t * 5.0))
	elif _act_t >= 0.0:
		eye_lvl = 1.0 - _act_t / ACT_S
	if eye_lvl > 0.0:
		for e: Vector2 in eyes():
			var p := e - BOX.position
			for r: float in [18.0, 13.0, 9.0, 6.0]:
				_glow.draw_circle(p, r, Color(eye_col, eye_lvl * 0.2))
			_glow.draw_circle(p, 3.0, Color(ReelFx.lit(eye_col), eye_lvl * 0.7))
	if is_ready():
		_draw_flames(c, t, col)
		_glow.draw_texture_rect(_skull_tex, Rect2(SKULL.position - BOX.position, SKULL.size), false,
			Color(col, 0.10 + (0.0 if still else 0.06 * sin(t * 5.0))))
		for p: Vector2 in pip_centers():
			_glow.draw_circle(p - BOX.position, 9.0, Color(col, 0.16))
	for i: int in _drops:
		var d := float(_drops[i])
		if d < 0.0 or i >= pip_centers().size():
			continue
		var p := pip_centers()[i] - BOX.position
		var u := clampf((d - DROP_S * 0.6) / 0.3, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			_glow.draw_arc(p, 6.0 + 16.0 * u, 0.0, TAU, 20, Color(col, 0.8 * (1.0 - u)), 2.0)
			for q in 6:
				var a := float(q) * TAU / 6.0 + 0.4
				_glow.draw_circle(p + Vector2(cos(a), sin(a)) * (6.0 + 20.0 * u), 1.6, Color(ReelFx.lit(col), 1.0 - u))
	if _act_t >= 0.0:
		_draw_burst(c, col)


## Tylko oczy: gotowa moc – oczodoły w barwie klasy miękko rozświetlają kość (spokojny puls); najechanie – jaśniej;
## odmowa – błysk `alarm`; po użyciu gasną.
func _draw_eyes(col: Color, t: float) -> void:
	var eye_col := col
	var lvl := 0.0
	if _deny_t >= 0.0:
		eye_col = Pal.ALARM
		lvl = 1.0 - _deny_t / DENY_S
	elif is_ready():
		lvl = 0.8 + 0.12 * sin(t * 2.2)
	elif _act_t >= 0.0:
		lvl = 1.0 - _act_t / ACT_S
	if _hover:
		lvl = minf(1.0, lvl + EYE_HOVER)
	if lvl <= 0.0:
		return
	var es := eyes()
	var mid := Vector2.ZERO
	for e: Vector2 in es:
		mid += e - BOX.position
	if not es.is_empty():
		_glow.draw_circle(mid / float(es.size()) + Vector2(0, 4), 30.0, Color(eye_col, lvl * 0.05))  # kość od środka
	for e: Vector2 in es:
		var p := e - BOX.position
		for r: float in [24.0, 18.0, 13.0]:
			_glow.draw_circle(p, r, Color(eye_col, lvl * 0.06))
		for r: float in [9.0, 6.5, 4.5]:
			_glow.draw_circle(p, r, Color(eye_col, lvl * 0.22))
		_glow.draw_circle(p, 2.5, Color(ReelFx.lit(eye_col), lvl * 0.6))


## Oczy jak źródło światła (SoftLight na warstwie addytywnej). Poziom: gotowa ~1 (puls), najechanie – mocniej
## i dłuższe snopy, użycie – rozbłysk gasnący przez ACT_S, odmowa – błysk `alarm`; niegotowa – nic (oczy ciemne).
func _draw_eye_light(col: Color, t: float) -> void:
	var eye_col := col
	var lvl := 0.0
	var reach := 1.0  # mnożnik długości snopów
	if _deny_t >= 0.0:
		eye_col = Pal.ALARM
		lvl = 0.9 * (1.0 - _deny_t / DENY_S)
		reach = 0.6
	elif _act_t >= 0.0:
		var u := _act_t / ACT_S
		lvl = 1.5 * (1.0 - u * u)
		reach = 1.9 - 0.6 * u
	elif is_ready():
		lvl = 0.86 + 0.14 * sin(t * 2.2)
		if _hover:
			lvl = 1.25 + 0.1 * sin(t * 3.0)
			reach = 1.7
	if lvl <= 0.0:
		return
	var lit := ReelFx.lit(eye_col)
	var es := eyes()
	var mid := Vector2.ZERO
	for e: Vector2 in es:
		mid += e - BOX.position
	mid /= maxf(1.0, float(es.size()))
	# kość między oczodołami i czoło – odbity blask
	SoftLight.disc(_glow, mid + Vector2(0, -4), 44.0 * minf(reach, 1.4), Color(eye_col, 0.07 * minf(lvl, 1.3)),
		Vector2(1.0, 0.8))
	var ray_col := eye_col.lerp(lit, 0.45)
	for k in es.size():
		var p := es[k] - BOX.position
		var out := Vector2(-1.0 if p.x < mid.x else 1.0, 0.0)
		# snopy: krótkie stożki z oczodołu na zewnątrz, każdy migocze osobno
		for i in EYE_RAYS.size():
			var a: float = EYE_RAYS[i]
			var h := ReelFx._hash(i, k + 3)
			var fl := 1.0 if Settings.reduce_motion else 0.72 + 0.28 * sin(t * (5.0 + 3.0 * h) + float(i) * 2.1) \
				* sin(t * (2.3 + h) + float(k) * 1.7)
			var d := out.rotated(a * out.x)
			var ln := (22.0 + 20.0 * h) * reach * (0.75 + 0.25 * fl) * (1.0 - 0.2 * absf(a) / 1.5)
			SoftLight.ray(_glow, p + d * 6.0, d, ln, 6.0, 13.0 + 5.0 * reach, Color(ray_col, 0.46 * minf(lvl, 1.3) * fl))
		# oczodół wypełniony światłem, poświata na kości, jasne jądro
		SoftLight.disc(_glow, p, 24.0 * minf(reach, 1.5), Color(eye_col, 0.12 * lvl))
		SoftLight.disc(_glow, p, 14.0, Color(eye_col, 0.75 * minf(lvl, 1.3)), Vector2(1.0, 0.85))
		SoftLight.disc(_glow, p + Vector2(0, 1), 7.0 + (2.0 if lvl > 1.0 else 0.0), Color(lit, 0.75 * minf(lvl, 1.3)))
		SoftLight.disc(_glow, p + Vector2(0, 1), 3.5, Color(Pal.BONE, 0.55 * minf(lvl, 1.4)))


## Płomienny pierścień wokół czaszki: miękka aureola + języki ognia (dłuższe u góry), iskry unoszące się w górę.
func _draw_flames(c: Vector2, t: float, col: Color) -> void:
	var lit := ReelFx.lit(col)
	for k in 7:
		_glow.draw_circle(c, 70.0 - float(k) * 5.0, Color(col, 0.04))
	_glow.draw_arc(c, 54.0, 0.0, TAU, 64, Color(col, 0.35 + 0.15 * sin(t * 4.0)), 3.0)
	var rx := 50.0
	var ry := 58.0
	for i in FLAMES:
		var a := float(i) / FLAMES * TAU + t * 0.5
		var dir := Vector2(cos(a), sin(a))
		var base := c + Vector2(dir.x * rx, dir.y * ry)
		var up := clampf(0.55 - dir.y * 0.45, 0.25, 1.0)  # u góry dłuższe
		var fl := 0.5 + 0.5 * sin(t * 7.0 + float(i) * 2.3) * sin(t * 3.1 + float(i) * 1.7)
		var ln := (12.0 + 24.0 * fl) * up
		var perp := Vector2(-dir.y, dir.x)
		var tip := base + (dir * 0.6 + Vector2(0, -0.8)).normalized() * ln + perp * sin(t * 5.0 + float(i)) * 3.0
		var w := 6.0
		_tri(base - perp * w, tip, base + perp * w, Color(col, 0.42))
		_tri(base - perp * w, base + perp * w, base - dir * 4.0, Color(col, 0.42))
		_tri(base - perp * w * 0.45, base.lerp(tip, 0.6), base + perp * w * 0.45, Color(lit, 0.5))
	for j in EMBERS:
		var ph := fmod(t * 0.55 + float(j) * 0.618, 1.0)
		var a := float(j) * 2.39996
		var start := c + Vector2(cos(a) * rx, sin(a) * ry * 0.6)
		var p := start + Vector2(sin(t * 2.0 + float(j)) * 6.0, -ph * 52.0)
		var al := (1.0 - ph) * 0.9
		_glow.draw_circle(p, 1.8, Color(lit, al))
		_glow.draw_circle(p, 4.0, Color(col, al * 0.3))


## Użycie: fala uderzeniowa, rozbłysk czaszki, kropki pękają w iskry.
func _draw_burst(c: Vector2, col: Color) -> void:
	var u := _act_t / ACT_S
	var lit := ReelFx.lit(col)
	_glow.draw_texture_rect(_skull_tex, Rect2(SKULL.position - BOX.position, SKULL.size), false,
		Color(lit, 0.9 * (1.0 - u) * (1.0 - u)))
	for k in 2:
		var uk := clampf(u * 1.4 - float(k) * 0.25, 0.0, 1.0)
		if uk > 0.0 and uk < 1.0:
			_glow.draw_arc(c, 40.0 + 150.0 * uk, 0.0, TAU, 48, Color(col, 0.9 * (1.0 - uk)), 6.0 * (1.0 - uk) + 1.0)
	var n := _act_pips
	var w := n * PIP + (n - 1) * PIP_GAP
	for i in n:
		var p := Vector2(SKULL_C.x - w * 0.5 + i * (PIP + PIP_GAP) + PIP * 0.5, PIP_Y + PIP * 0.5) - BOX.position
		for q in 5:
			var a := -PI * 0.5 + (float(q) - 2.0) * 0.5 + float(i) * 0.3
			var v := Vector2(cos(a), sin(a)) * (60.0 + 25.0 * float(q % 2))
			var pp := p + v * u + Vector2(0, 90.0 * u * u)
			_glow.draw_circle(pp, 2.2 * (1.0 - u) + 0.6, Color(lit, 1.0 - u))


## Trójkąt bez triangulacji (języki ognia bywają zdegenerowane).
func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_glow.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())
