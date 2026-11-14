# Pomieszczenie Zaplecza (data/rooms/*.tres) – Z3, D1, D14b. Stan w zyciu: BackroomSystem (Run.backroom).
# Liczby: liczba albo sciezka balance.json (tekst) – np. build_cost {"blood": "backroom.scrapyard_cost.blood"}.
# Specyfikacja: docs/mechaniki/08_trofea_haki_zaplecze_lada.md §2.2–2.4; kamien M4 §5–6.
class_name RoomDef
extends Resource

## start – otwarte od startu (Chor, Alembik, Hakownia, Piec, Rzeznia – D247); build – BUILD za waluty (Zlomowisko);
## key – za kluczem albo perkiem (Warsztat).
const KINDS: Array[StringName] = [&"start", &"build", &"key"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
@export var kind: StringName = &"start"
## Tylko kind build: {"blood": …, "souls": …} (× stat backroom_upgrade_price_mult, do 5).
@export var build_cost: Dictionary = {}
## Produkcja (tylko Zlomowisko): {"part": "scrap", "amount": …, "every_s": …}. Pusty = nic nie produkuje.
@export var produce: Dictionary = {}
## Efekty po otwarciu/zbudowaniu do konca zycia (typy z effects_catalog.json; "value" moze byc sciezka
## balance.json). Warsztat: [{type: stat_mod, stat: build_sand_mult, op: mult,
## value: "backroom.workshop_build_sand_mult", chip: {...}}] (D14b).
@export var on_open_effects: Array[Dictionary] = []
## Ulepszenia (M6/M7): [{id, currency, costs: [..]}] – w M4 tylko dane.
@export var upgrades: Array[Dictionary] = []
## Pozycja na mapie Zaplecza (px swiata 472×320; ekran ×3) – dana dla Grafika.
@export var map_pos: Vector2 = Vector2.ZERO
@export var art_idle: StringName = &""
@export var art_locked: StringName = &""
@export var art_work: StringName = &""
## Ekran pomieszczenia (open_room) i kamien, od ktorego dziala (M4: pawnshop, scrapyard; M6/M7: stub NOT YET).
## Pusty screen_id = bez ekranu (Warsztat – tylko plakietka, D14b).
@export var screen_id: StringName = &""
@export var screen_milestone: String = "M4"
@export var note: String = ""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not KINDS.has(kind):
		out.append("kind '%s' spoza %s" % [kind, KINDS])
	if kind == &"build" and build_cost.is_empty():
		out.append("kind build bez build_cost")
	if kind != &"build" and not build_cost.is_empty():
		out.append("build_cost tylko dla kind build")
	if not produce.is_empty():
		for k: String in ["part", "amount", "every_s"]:
			if not produce.has(k):
				out.append("produce bez pola %s" % k)
	for e in on_open_effects:
		if not e.has("type"):
			out.append("on_open_effects: efekt bez type")
	if name_key == "":
		out.append("brak name_key")
	return out
