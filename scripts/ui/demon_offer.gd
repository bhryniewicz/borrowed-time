# Oferta Gry z Demonem w Piwnicy (M7): pasek pod dymkiem demona, gdy Events.demon_game_offered. Piasek NIE stoi
# (oferta bez pauzy) – licznik z GambleSystem.offer_left. Szansa wygranej i najwyzszy kurs widoczne juz w ofercie
# (demon_game_odds). Intencje: GambleSystem.open_demon_game() / decline_demon_game(). Znika na demon_game_expired
# i gamble_opened. Nakladka CanvasLayer (warstwa 4 – pod oknami 10). Bramka (M7, Mechanik):
# GambleSystem.demon_offer_block_reason() – przy otwartym oknie decyzji oferta wisi dalej z licznikiem, ZAGRAJ
# wyszarzone, w miejscu tytulu powod (GAMBLE_BLOCK_*). Okna pelnoekranowe z wolnym dolnym lewym rogiem (Ruletka,
# Proba) – pasek idzie nad okno (warstwa 12, RAISED_POS), zeby byl widoczny; pod reszta okien zostaje przykryty.
# Specyfikacja: docs/grafika/ekrany/gamble.md.
extends CanvasLayer

const POS := Vector2(72, 52)
const SIZE := Vector2(248, 34)
## Nad oknem Ruletki / Proby: lewy dolny rog sceny (462 px) – wolny w obu oknach.
const RAISED_POS := Vector2(14, 318)
const LAYER_CELLAR := 4
const LAYER_RAISED := 12

var _panel: Panel
var _title: Label
var _odds: Label
var _timer: Label
var _play: Button
var _decline: Button
var _die: TextureRect


func _ready() -> void:
	layer = LAYER_CELLAR
	visible = false
	_panel = Panel.new()
	_panel.name = "Offer"
	_panel.position = POS
	_panel.size = SIZE
	var sb := UiUtil.box(Pal.VOID_2, Pal.BLOOD, 1)
	sb.shadow_color = Color(0, 0, 0, 1)
	sb.shadow_offset = Vector2(2, 2)
	sb.shadow_size = 1
	_panel.add_theme_stylebox_override(&"panel", sb)
	add_child(_panel)
	_die = UiUtil.sprite(GambleUi.die_face(6), 1)
	_die.position = Vector2(5, 9)
	_panel.add_child(_die)
	_title = UiUtil.caption(tr("DEMON_OFFER_TITLE"), Pal.BONE)
	_title.position = Vector2(26, 5)
	_panel.add_child(_title)
	_odds = UiUtil.caption("", Pal.SAND)
	_odds.position = Vector2(26, 20)
	_panel.add_child(_odds)
	_timer = UiUtil.caption("", Pal.SAND)
	_timer.position = Vector2(SIZE.x - 92, 20)
	_timer.size = Vector2(36, 8)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_timer)
	# Przyciski jeden pod drugim przy prawej krawedzi (opis i szanse maja caly wiersz).
	_play = GambleUi.button(tr("DEMON_OFFER_PLAY"))
	_play.position = Vector2(SIZE.x - 52, 3)
	_play.size = Vector2(48, 13)
	_play.pressed.connect(func() -> void: GambleSystem.open_demon_game())
	_panel.add_child(_play)
	_decline = GambleUi.button(tr("DEMON_OFFER_DECLINE"))
	GambleUi.style_plain(_decline, 1)
	_decline.position = Vector2(SIZE.x - 52, 18)
	_decline.size = Vector2(48, 13)
	_decline.pressed.connect(func() -> void: GambleSystem.decline_demon_game())
	_panel.add_child(_decline)
	Events.demon_game_offered.connect(func(_s: float) -> void: _refresh())
	Events.demon_game_expired.connect(_refresh)
	Events.gamble_opened.connect(func(_k: StringName, _c: Dictionary) -> void: _refresh())
	Events.gamble_closed.connect(func(_k: StringName) -> void: _refresh())
	Events.life_started.connect(_refresh)
	Events.life_ended.connect(_refresh)
	# Okna decyzji innych systemow (bramka window_open).
	for sig: Signal in [Events.trial_opened, Events.trial_closed, Events.build_opened, Events.build_closed]:
		sig.connect(func(_id: Variant = null) -> void: _refresh())
	Events.envelope_opened.connect(func(_id: StringName, _n: int) -> void: _refresh())
	Events.envelope_closed.connect(func(_id: StringName) -> void: _refresh())
	_refresh()


func _process(_delta: float) -> void:
	if visible:
		_update_timer()


func _refresh() -> void:
	if not is_inside_tree():
		return
	# Oferta wisi takze przy otwartym innym oknie decyzji (bramka); znika przy oknie samego GambleSystem.
	visible = GambleSystem.has_offer() and not GambleSystem.is_open()
	if not visible:
		return
	var raised := ResolveSystem.is_roulette_open() or ResolveSystem.is_trial_open()
	layer = LAYER_RAISED if raised else LAYER_CELLAR
	_panel.position = RAISED_POS if raised else POS
	var odds := GambleSystem.demon_game_odds()
	_odds.text = tr("DEMON_OFFER_ODDS") % [GambleUi.pct(float(odds.get("chance", 0.0))),
		GambleUi.mult(float(odds.get("mult", 0.0)))]
	_update_timer()


func _update_timer() -> void:
	if not GambleSystem.has_offer():
		visible = false
		return
	_timer.text = UiUtil.format_time(GambleSystem.offer_left)
	var reason := GambleSystem.demon_offer_block_reason()
	_play.disabled = reason != &""
	_play.tooltip_text = GambleUi.block_text(reason)
	# Powod blokady w miejscu tytulu (szanse zostaja w drugim wierszu).
	_title.text = GambleUi.block_text(reason) if reason != &"" else tr("DEMON_OFFER_TITLE")
	_title.add_theme_color_override(&"font_color", Pal.BONE_SHADE if reason != &"" else Pal.BONE)
	if _title.text.length() > 22:
		_title.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	else:
		_title.remove_theme_font_override(&"font")
