# Oferta obcej korporacji (przystanek `event` na trasie piętra), postać po lewej, druk po prawej: kantorek
# firmy na całym ekranie, przedstawiciel z kwestią, druki umów. Dwa kroki: drzwi (SideDealDoors, gdy logika je daje),
# potem 2–3 druki i PODPISZ na każdym. Odmowa = przejście dalej (route/go_next.gd): klik w następny przystanek
# na pasku trasy. Na górze sztandar i pasek trasy,
# na dole wskaźnik Podejrzenia – wskazany druk pokazuje na nim, o ile wzrośnie.
# Podpis: pieczęć spada na druk, przedstawiciel komentuje, ekran gaśnie i dopiero wtedy idzie `side_deal_accept`
# (jak PhaseOfferFlow – sala nie rusza pod spodem); odmowa tak samo z `side_deal_decline`. Zegar trzyma logika.
# Woła go PhaseOfferFlow: `sync(snap)` co klatkę. Klawiatura / pad: strzałki – fokus, Enter – wybór, 1–3 – druk albo
# drzwi; Esc – menu pauzy (jak w całej grze). „Ogranicz ruch”: bez przenikania, od razu odcisk.
extends Control

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const Paper := preload("res://scripts/ui/side_deal/side_deal_paper.gd")
const Doors := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const SuspicionMeter := preload("res://scripts/ui/side_deal/side_deal_meter.gd")
const ROUTE_BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")

const FIELD := Rect2(608, 0, 1296, 1080)  # prawa część: kwestia, druki, stopka
const PAPERS_Y := 312.0
const PAPER_GAP := 18.0
const SPEECH := Rect2(626, 138, 1262, 146)
const METER_AT := Vector2(626, 892)
const OUT := Rect2(1500, 892, 388, 84)  # zdanie o pasku trasy
const RULE := Rect2(1500, 984, 388, 72)
const SIGNED := Rect2(32, 892, 578, 166)  # stopka drzwi: podpisane umowy (przy drukach stoi tu przedstawiciel)
const ROUTE_LEFT := 470.0  # za sztandarem; tyle samo wolnego z prawej
const REP := Vector2(520, 640)
const REP_AT := {"nimbus": Vector2(50, 272), "sulphur": Vector2(50, 212)}
const BOOTH := Vector2(1400, 1080)
const BOOTH_X := {"nimbus": 0.0, "sulphur": -390.0}  # Siarka: ciemny środek boazerii za postacią
# Ilustracja autora z postacią na całym ekranie (zamiast kantorka i wycinanej postaci). Kadr powiększony tak, żeby
# głowa i ręce stały w wolnej lewej części, a blat kończył się nad stopką.
const SCENE_BG := {"sulphur": &"deal_hell_bg"}
const SCENE_AT := {"sulphur": Rect2(-237, -106, 2157, 1214)}
const DESK := Rect2(0, 884, 626, 196)  # lada wycięta z kantorka: stoi przed ilustracją firmy (Bits.SKY)
const NOTES := Rect2(1488, 892, 408, 166)  # tabliczka pod zdaniami stopki, gdy tło jest jasne
const NOTES_DY := 16.0  # o tyle niżej stoi wtedy pierwsze zdanie
const FADE_S := 0.2
const REST_S := 1.7  # po pieczęci: czas na przeczytanie kwestii
const REST_NO_S := 1.4
const SOUND_DOOR := "trans_room_gate_open"

var doors: Doors
var papers: Array[Paper] = []
var meter: SuspicionMeter
var decline: Control  # wyjście bez podpisu: przystanek na pasku trasy
var _stage: Control
var _out: Label  # zdanie o pasku trasy; po decyzji ekran wychodzi sam, więc znika
var _route: ROUTE
var _rep: TextureRect
var _speech: Label
var _head: Label
var _deals: Dictionary = {}
var _sig := ""
var _firm := ""
var _t := 0.0
var _leaving := false
var _decision: Dictionary = {}
var _tween: Tween


func _init() -> void:
	name = "SideDealScreen"
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)


## Co klatkę: snapshot `run`. Otwiera się od razu, gdy logika czeka na decyzję w pokoju.
func sync(snap: Dictionary) -> void:
	if GameAPI.overlay() != Hourglass.PAUSE_SIDE_DEAL:
		if visible or _sig != "":
			drop()
		return
	if GameAPI.menu_open:
		visible = false  # menu pauzy jest na niższej warstwie
		return
	visible = true
	if _leaving:
		return
	_deals = snap.get("side_deals", {})
	var sig := str([_deals.get("doors", []), _deals.get("offer", {}), TranslationServer.get_locale()])
	if sig != _sig:
		_sig = sig
		_build(snap.get("phase", {}))


## Koniec życia, wczytanie, sprzątanie.
func drop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_leaving = false
	_decision = {}
	_sig = ""
	_clear()
	visible = false
	modulate.a = 1.0
	set_process(false)


func at_doors() -> bool:
	return doors != null


func locked() -> bool:
	return _leaving


func rep_line() -> String:
	return _speech.text if _speech != null else ""


func _clear() -> void:
	doors = null
	papers = []
	meter = null
	decline = null
	_route = null
	_rep = null
	_speech = null
	if _stage != null:
		_stage.queue_free()
		_stage = null


# --- budowa ---

func _build(phase: Dictionary) -> void:
	_clear()
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.VOID_DEEP))
	var list: Array = _deals.get("doors", [])
	if not list.is_empty():
		_build_doors(list)
	else:
		_build_offer(_deals["offer"])
	ScreenBanner.attach(_stage, "SIDE_DOOR_TITLE" if at_doors() else "SIDE_UI_TITLE")
	_route = ROUTE_BAR.instantiate()
	_stage.add_child(_route)
	_route.pressed.connect(refuse)
	decline = _route.gate
	_sync_route(phase, 0.0)
	ScreenFit.mark(_route, &"skip", &"start")  # środek ekranu liczy _sync_route
	ScreenFit.attach(_stage)
	set_process(true)
	AudioHub.play("papyrus_unroll")
	if _tween != null:
		_tween.kill()
	_stage.modulate.a = 1.0
	if not Settings.reduce_motion:
		_stage.modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(_stage, "modulate:a", 1.0, FADE_S)


func _build_doors(list: Array) -> void:
	for t in Doors.backdrop(str(list[0]["firm"])):
		_stage.add_child(t)
	doors = Doors.new()
	doors.setup(list)
	doors.entered.connect(_enter)
	_stage.add_child(doors)
	_build_signed()
	_build_foot(str(list[0]["firm"]))


## Stopka obu kroków, w tych samych miejscach: wskaźnik Podejrzenia, wyjście i zasada jednego podpisu.
func _build_foot(firm: String) -> void:
	meter = SuspicionMeter.new()
	meter.position = METER_AT
	_stage.add_child(meter)
	meter.show_deals(_deals)
	var to := _stage  # na jasnym tle zdania leżą na tabliczce i przesuwają się razem z nią (ScreenFit)
	var at := Vector2.ZERO
	if Bits.SKY.has(firm):
		to = _board("Notes", NOTES)
		at = -NOTES.position
	_out = Bits.typed(tr("SIDE_UI_GO_ROUTE"), 22, Pal.BONE,
		Rect2(OUT.position + at + Vector2(0, NOTES_DY if to != _stage else 0.0), OUT.size))
	to.add_child(_out)
	to.add_child(Bits.typed(tr("SIDE_UI_RULE"), 20, Pal.BONE_SHADE, Rect2(RULE.position + at, RULE.size)))


## Tabliczka jak wskaźnik obok: umowy, które już obowiązują.
func _build_signed() -> void:
	var box := _board("Signed", SIGNED)
	box.add_child(LevelPaper.ink(tr("SIDE_UI_SIGNED_LIST"), 24, Pal.BONE, Rect2(20, 14, SIGNED.size.x - 40, 32)))
	var names: Array = (_deals.get("signed", []) as Array).map(func(s: Dictionary) -> String:
		return tr(str(s["name_key"])))
	box.add_child(Bits.typed(tr("SIDE_UI_SIGNED_NONE") if names.is_empty() else ", ".join(names), 22, Pal.BONE_SHADE,
		Rect2(20, 54, SIGNED.size.x - 40, 96)))


## Ciemna tabliczka stopki pod napisy.
func _board(id: String, r: Rect2) -> Control:
	var box := Control.new()
	box.name = id
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void: SuspicionMeter.draw_board(box))
	_stage.add_child(box)
	return box


func _build_offer(offer: Dictionary) -> void:
	var list: Array = offer.get("deals", [])
	_firm = str(list[0]["firm"])
	_build_back()
	_rep = LevelPaper.art(null, Rect2(REP_AT[_firm], REP))
	_rep.name = "Rep"
	_rep.visible = not SCENE_BG.has(_firm)  # na ilustracji postać już siedzi za biurkiem
	if Bits.SKY.has(_firm):
		ScreenFit.mark(_rep, &"start", &"end")  # przy swojej ladzie
	_stage.add_child(_rep)
	_build_speech()
	_talk(Bits.line(_firm, "GREET", _pick()) + "\n" + Bits.line(_firm, "PITCH", _pick() + 1))
	var w := list.size() * Paper.SIZE.x + (list.size() - 1) * PAPER_GAP
	var left := roundf(FIELD.get_center().x - w * 0.5)
	for i in list.size():
		var p := Paper.new()
		p.setup(list[i])
		p.position = Vector2(left + i * (Paper.SIZE.x + PAPER_GAP), PAPERS_Y)
		p.sign_pressed.connect(sign_deal)
		p.hovered.connect(func(_on: bool) -> void: _preview())
		_stage.add_child(p)
		papers.append(p)
	_build_foot(_firm)


## Tło pod drukami: ilustracja z postacią, ilustracja świata firmy z ladą na dole albo kantorek firmy.
func _build_back() -> void:
	if SCENE_BG.has(_firm):
		var bg := LevelPaper.art(UiAssets.texture(SCENE_BG[_firm]), SCENE_AT[_firm])
		bg.name = "SceneBg"
		_stage.add_child(bg)
		return
	var booth := UiAssets.texture(Bits.art(_firm, "booth"))
	var sky := Bits.sky(_firm, Rect2(0, 0, 1920, 1080))
	if sky != null:
		_stage.add_child(sky)
		var desk := AtlasTexture.new()
		desk.atlas = booth
		desk.region = DESK
		_stage.add_child(LevelPaper.art(desk, DESK))
		return
	var x := float(BOOTH_X[_firm])
	_stage.add_child(LevelPaper.art(booth, Rect2(Vector2(x, 0), BOOTH)))
	if x < 0.0:  # ściana ciągnie się dalej w prawo odbiciem tego samego kantorka
		var more := LevelPaper.art(booth, Rect2(Vector2(x + BOOTH.x, 0), BOOTH))
		more.flip_h = true
		_stage.add_child(more)


## Karteczka z kwestią; klin wskazuje mówiącego.
func _build_speech() -> void:
	var box := Control.new()
	box.name = "Speech"
	box.position = SPEECH.position
	box.size = SPEECH.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, SPEECH.size)
		box.draw_rect(Rect2(Vector2(6, 6), r.size), Pal.INK)
		box.draw_rect(r, Pal.VOID)
		box.draw_colored_polygon(PackedVector2Array([Vector2(4, 96), Vector2(-34, 128), Vector2(4, 134)]), Pal.VOID)
		box.draw_rect(r.grow(-3), Pal.BONE)
		box.draw_colored_polygon(PackedVector2Array([Vector2(4, 102), Vector2(-24, 125), Vector2(4, 129)]), Pal.BONE)
		box.draw_rect(Rect2(3, 3, r.size.x - 6, 10), Bits.accent(_firm)))
	_stage.add_child(box)
	var f: Dictionary = Run.side_deals.firm_def(_firm)
	_head = Bits.typed("%s · %s" % [tr(str(f["rep_key"])), tr(str(f["name_key"]))], 20, Bits.accent(_firm),
		Rect2(24, 24, SPEECH.size.x - 48, 28), true)
	box.add_child(_head)
	_speech = Bits.typed("", 28, Pal.INK, Rect2(24, 60, SPEECH.size.x - 48, 84))
	box.add_child(_speech)


func _talk(line: String, mood := Bits.POLITE) -> void:
	_speech.text = line
	_rep.texture = Bits.frame(Bits.art(_firm, "rep"), mood)


## Która wersja kwestii: zmienia się z piętrem i liczbą umów, bez losowania w UI.
func _pick() -> int:
	return int((_deals.get("offer", {}) as Dictionary).get("depth", 1)) + (_deals.get("signed", []) as Array).size()


# --- decyzje ---

func _enter(firm: String) -> void:
	if _leaving:
		return
	if not bool(GameAPI.decide({"id": "choose_event_door", "params": {"door": firm}}).get("ok", false)):
		AudioHub.play("ui_error")
		return
	AudioHub.play(SOUND_DOOR)


func sign_deal(id: String) -> void:
	var p := _paper(id)
	if _leaving or p == null or p.button.disabled:
		return
	_lock()
	meter.show_deals(_deals, p.deal)
	p.stamped.connect(func() -> void:
		_talk(Bits.line(str(p.deal["firm"]), "SIGN", _pick()))
		_leave({"id": "side_deal_accept", "params": {"id": id}}, REST_S))
	p.stamp()


func refuse() -> void:
	if _leaving:
		return
	var rest := 0.0
	if not at_doors():
		_talk(Bits.line(_firm, "DECLINE", _pick()), Bits.UPSET)
		rest = REST_NO_S
	_lock()
	_leave({"id": "side_deal_decline"}, rest)


func _lock() -> void:
	_leaving = true
	get_viewport().gui_release_focus()
	_route.gate.locked = true
	_out.visible = false
	for p in papers:
		p.lock()
	if at_doors():
		for b in doors.buttons:
			b.disabled = true


func _leave(decision: Dictionary, rest: float) -> void:
	_decision = decision
	if _tween != null:
		_tween.kill()
	_stage.modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_interval(maxf(rest, 0.01))
	if not Settings.reduce_motion:
		_tween.tween_property(self, "modulate:a", 0.0, FADE_S)
	_tween.tween_callback(_decide)


## Klik po odcisku – bez czekania.
func hurry() -> void:
	if _leaving and not _decision.is_empty():
		_decide()


func _decide() -> void:
	var d := _decision
	drop()
	var r := GameAPI.decide(d)
	if not bool(r.get("ok", false)):  # ekran wróci przy następnym `sync`
		push_warning("SideDealScreen: odrzucone (%s)" % r)


func _paper(id: String) -> Paper:
	for p in papers:
		if str(p.deal["id"]) == id:
			return p
	return null


func _preview() -> void:
	if _leaving or meter == null:
		return
	for p in papers:
		if p.hot():
			meter.show_deals(_deals, p.deal)
			return
	meter.show_deals(_deals)


# --- pasek trasy i wejście ---

func _process(delta: float) -> void:
	_t += delta
	if _route != null and Run.phase != null:
		_sync_route(Run.phase.to_json(), delta)


func _sync_route(phase: Dictionary, delta: float) -> void:
	_route.visible = ROUTE.enabled()
	if not _route.visible:
		return
	var w := ScreenFit.screen(self).x if is_inside_tree() else 1920.0
	_route.max_w = w - ROUTE_LEFT * 2.0
	_route.sync(phase, _t, delta)
	_route.center_in(w)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		hurry()


func _choices() -> Array[Control]:
	var out: Array[Control] = []
	if at_doors():
		out.assign(doors.buttons.filter(func(b: PlaqueButton) -> bool: return not b.disabled))
	else:
		for p in papers:
			if not p.button.disabled:
				out.append(p.button)
	if decline.visible:
		out.append(decline)
	return out


func _unhandled_input(e: InputEvent) -> void:
	if not visible or _stage == null or e.is_action_pressed(&"ui_cancel") or e.is_action_pressed(&"toggle_fullscreen"):
		return
	var key := e as InputEventKey
	if _leaving:
		if e.is_action_pressed(&"ui_accept"):
			get_viewport().set_input_as_handled()
			hurry()
		return
	var nav := false
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		nav = nav or e.is_action_pressed(a)
	if nav:
		_focus_first()
	elif key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode <= KEY_3:
		var i := int(key.keycode - KEY_1)
		if at_doors() and i < doors.buttons.size() and not doors.buttons[i].disabled:
			doors.buttons[i].pressed.emit()
		elif i < papers.size():
			sign_deal(str(papers[i].deal["id"]))
	else:
		return
	get_viewport().set_input_as_handled()


func _focus_first() -> void:
	var chain := _choices()
	for i in chain.size():
		var before := chain[posmod(i - 1, chain.size())].get_path()
		var after := chain[(i + 1) % chain.size()].get_path()
		chain[i].focus_neighbor_left = before
		chain[i].focus_neighbor_top = before
		chain[i].focus_neighbor_right = after
		chain[i].focus_neighbor_bottom = after
	chain[0].grab_focus()
