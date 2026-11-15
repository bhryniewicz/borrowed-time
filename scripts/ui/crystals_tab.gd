# Zakładka CRYSTALS prawego panelu (M4; makieta ScreenCellar `tab==='crystals'` + CrystalTile): 4 kryształy wg
# rzadkości (pole 64×64 w ramce rzadkości `PanelGem<id>`, nazwa, `×n`), klik → lista Maszyn z wolnym gniazdem
# (akcje `insert_crystal` z available_actions) → `INSERT · <MASZYNA>` = decide. Notka: rozbiórka niszczy kryształ.
# Tooltip kafla: opisy dla trzech rodzin (`desc_key_by_family`). Nic nie liczy.
class_name CrystalsTab
extends VBoxContainer

const GEM := Vector2(64, 64)
const FAMILIES: Array[String] = ["verdict", "penance", "trial"]

var selected := &""
var _dirty := true


func _ready() -> void:
	TutorialHint.tag(self, "tab_crystals")  # samouczek modalny (D250)
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Signal in [EventBus.life_started, EventBus.crystal_gained, EventBus.crystal_inserted,
			EventBus.crystal_destroyed, EventBus.machine_built, EventBus.machine_dismantled]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(_delta: float) -> void:
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


## Liczba kryształów w zapasie (nagłówek listy `n OWNED`).
static func owned() -> int:
	var n := 0
	if Run.is_alive:
		for c: Variant in (Run.snapshot().get("crystals", {}) as Dictionary).values():
			n += int(c)
	return n


func refresh() -> void:
	UiBits.clear(self)
	if not Run.is_alive:
		return
	var stock: Dictionary = Run.snapshot().get("crystals", {})
	var defs := DB.all(&"crystals")
	defs.sort_custom(func(a: Resource, b: Resource) -> bool: return int(a.get(&"rarity")) < int(b.get(&"rarity")))
	var inserts: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"insert_crystal":
			inserts.append(a)
	for d: Resource in defs:
		var id := StringName(d.get(&"id"))
		add_child(_tile(d, int(stock.get(String(id), 0))))
		if id == selected:
			for a: Dictionary in inserts:
				if StringName(str(a["params"]["crystal"])) == id:
					add_child(_insert_button(a))
	var note := UiBits.label(tr("UI_CRYSTALS_NOTE"), &"LabelBody")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(note)


func _tile(d: Resource, n: int) -> Control:
	var id := StringName(d.get(&"id"))
	var p := UiBits.panel(&"PanelCrystalTile")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var gem := UiBits.panel(StringName("PanelGem%s" % String(id).capitalize()))
	gem.custom_minimum_size = GEM
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(UiBits.icon(StringName(d.get(&"icon_id")), 2))
	gem.add_child(cc)
	row.add_child(gem)
	var tx := UiBits.vbox(4)
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.add_child(UiBits.label(tr(str(d.get(&"name_key"))), &"LabelTitle"))
	tx.add_child(UiBits.label(tr("UI_CRYSTAL_STOCK_FMT").format({"n": n}), &"LabelMuted" if n <= 0 else &"LabelLabel"))
	row.add_child(tx)
	p.add_child(row)
	var tips: Array[String] = []
	var by_fam: Dictionary = d.get(&"desc_key_by_family")
	for f in FAMILIES:
		if by_fam.has(f):
			tips.append(tr(str(by_fam[f])))
	p.tooltip_text = "\n".join(tips)
	if selected == id:
		var sel := UiBits.panel(&"PanelSelect")
		sel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.add_child(sel)
	if n > 0:
		RoomBits.clickable(p, func() -> void:
			selected = &"" if selected == id else id
			_dirty = true)
	return p


func _insert_button(a: Dictionary) -> Button:
	var mid := int(a["params"]["machine"])
	var name := "#%d" % mid
	for m: Dictionary in Run.snapshot().get("machines", []):
		if int(m["id"]) == mid:
			var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
			if def != null:
				name = "%s #%d" % [tr(def.name_key), mid]
	var b := RoomBits.small_button(tr("UI_INSERT_FMT").format({"m": name}), bool(a.get("enabled", false)))
	b.disabled = not bool(a.get("enabled", false))
	if b.disabled:
		b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "unknown")).to_upper())
	b.pressed.connect(func() -> void:
		GameAPI.decide({"id": "insert_crystal", "params": a["params"]})
		selected = &""
		_dirty = true)
	return b
