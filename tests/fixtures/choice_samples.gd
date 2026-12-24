# Przykładowe oferty wspólnego wyboru na cały ekran (makieta ChoiceFullscreen, 24.12.2026) – TYLKO do oceny układu.
# Nazwy, opisy perków i Ocalonych, ikony i straty rozporządzeń są z gry; zyski rozporządzeń, zawartość pięter
# i hasła kolumn to przykłady (nie ma ich jeszcze w danych). Teksty: [EN, PL].
extends RefCounted

const KINDS: Array[String] = ["perk", "ocalony", "rozporzadzenie", "pietro"]
const HEAD := {
	"perk": [["DISCRETIONARY BONUS", "PREMIA UZNANIOWA"],
		["Good results. Sign for one benefit.", "Dobre wyniki. Proszę podpisać odbiór jednego świadczenia."]],
	"ocalony": [["SURVIVOR!", "OCALONY!"],
		["He lived through it. Assign him somewhere.", "Przeżył. Trzeba go gdzieś przydzielić."]],
	"rozporzadzenie": [["IRREGULARITIES!", "NIEPRAWIDŁOWOŚCI!"],
		["Oversight imposes a sanction. Select the directive you will comply with.",
			"Nadzór nakłada sankcję. Proszę wskazać rozporządzenie, do którego się zastosujecie."]],
	"pietro": [["NEXT FLOOR", "NASTĘPNE PIĘTRO"],
		["The lift is waiting. Sign one order.", "Winda czeka. Proszę podpisać jedno zlecenie."]],
}
const DECREE_CUT := Rect2(0.07, 0.07, 0.86, 0.86)  # ikona bez czerwonej ramki
const PHOTO_CUT := Rect2(0.03, 0.03, 0.94, 0.94)  # odbitka bez białej ramki
const LOSE: Array[String] = ["YOU LOSE", "TRACISZ"]
const GAIN: Array[String] = ["YOU GAIN", "ZYSKUJESZ"]
const GOES: Array[String] = ["GOES TO", "TRAFIA DO"]
const GET: Array[String] = ["YOU GET", "DOSTAJESZ"]
const ON_IT: Array[String] = ["ON THIS FLOOR", "NA PIĘTRZE"]
const SIGN: Array[String] = ["YOU SIGN FOR", "PODPISUJESZ"]
const NEW: Array[String] = ["NEW PERK", "NOWY PERK"]


static func _s(t: Array) -> String:
	return t[1] if TranslationServer.get_locale().begins_with("pl") else t[0]


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


static func _col(label: Array, big: Array, text: Array, bad := false) -> Dictionary:
	return {"label": _s(label), "big": _s(big), "text": _s(text), "bad": bad}


static func head(kind: String, banner: bool) -> Dictionary:
	return {"title": _s(HEAD[kind][0]), "line": _s(HEAD[kind][1]), "banner": banner}


static func offers(kind: String) -> Array:
	match kind:
		"perk":
			return _perks()
		"ocalony":
			return _survivor()
		"rozporzadzenie":
			return _decrees()
	return _floors()


static func _perks() -> Array:
	var cols := {
		"quick_recruit": [_col(NEW, ["+10%", "+10%"], ["speed of every Machine worked by a helper.",
			"szybkości każdej Maszyny, przy której stoi pomocnik."])],
		"sand_reserve": [_col(["LEVEL 1", "POZIOM 1"], ["+0:30", "+0:30"], ["sand at the start of a job.",
			"piasku na start zlecenia."]), _col(["LEVEL 2", "POZIOM 2"], ["+1:00", "+1:00"],
			["sand at the start of a job.", "piasku na start zlecenia."])],
		"third_hand": [_col(NEW, ["1 CONFESSOR", "1 SPOWIEDNIK"], ["at work from the first wave of every job.",
			"przy pracy od pierwszej fali każdego zlecenia."])],
	}
	var out: Array = []
	for id: String in cols:
		var def := load("res://data/perks/%s.tres" % id) as PerkDef
		out.append({"doc": _t("UI_PERK_PICK_DOC_FMT").format({"n": out.size() + 1}), "name": _t(def.name_key),
			"desc": TextFmt.text(def), "photo": "perk_pick_icon_" + id, "pixel": true, "cols": cols[id]})
	return out


static func _survivor() -> Array:
	var cols := {
		"alembic": [_col(GOES, ["FLASK", "KOLBY"], ["Takes one vessel until he is distilled.",
			"Zajmuje jedno naczynie, aż się wydestyluje."]), _col(GET, ["SOULS ×3", "DUSZE ×3"],
			["or a crystal. The odds are on the Alembic sheet.", "albo kryształ. Szanse są na druku Alembiku."])],
		"executioner": [_col(GOES, ["VERDICTS", "WYROKU"], ["Works the Verdict Machines for you.",
			"Obsługuje Maszyny Wyroku zamiast ciebie."]), _col(GET, ["BLOOD", "KREW"],
			["from every victim he drags there.", "z każdego, kogo tam zawlecze."])],
		"confessor": [_col(GOES, ["PENANCE", "POKUTY"], ["Works the Penance Machines for you.",
			"Obsługuje Maszyny Pokuty zamiast ciebie."]), _col(GET, ["SOULS", "DUSZE"],
			["from every victim he leads there.", "z każdego, kogo tam doprowadzi."])],
	}
	var out: Array = []
	for id: String in cols:
		out.append({"doc": _t("UI_FATE_NO_FMT").format({"n": out.size() + 1}),
			"name": _t("UI_FATE_" + id.to_upper()), "desc": _t("UI_FATE_%s_DESC" % id.to_upper()),
			"photo": "form_photo_" + id, "cut": PHOTO_CUT, "cols": cols[id]})
	return out


static func _decrees() -> Array:
	var rows := [
		[&"heavy_sand", "shackles.heavy_sand.value", "mult", "{v}",
			["Heavier sand goes into the hourglass. The shift ends sooner, so oversight allows a higher bonus.",
				"Do klepsydry wsypano cięższy piasek. Dniówka mija szybciej, więc nadzór dopuszcza wyższą premię."],
			["The sand falls this much faster.", "Tyle szybciej sypie się piasek."],
			["+25%", "+25%"], ["Blood from every Verdict.", "Krwi z każdego Wyroku."]],
		[&"usury", "shackles.usury.value", "over_pct", "+{v}%",
			["Procurement raises all prices. To keep the plant running, part of the fees returns after each wave.",
				"Dział zakupów podnosi wszystkie ceny. Żeby zakład nie stanął, po każdej fali wraca część opłat."],
			["The Shop costs more. Machines cost more Blood and Souls.",
				"Drożej w Sklepie. Maszyny kosztują więcej Krwi i Dusz."],
			["+0:20", "+0:20"], ["of sand at the end of every wave.", "piasku na koniec każdej fali."]],
		[&"dull_blades", "shackles.dull_blades.value", "over_pct", "+{v}%",
			["Blades are dulled by official order. A verdict takes longer, but it is recorded with twice the care.",
				"Ostrza zostają urzędowo stępione. Wyrok trwa dłużej, ale protokół zalicza go podwójnie starannie."],
			["Longer cycle of all Verdict Machines.", "Dłuższy cykl wszystkich Maszyn Wyroku."],
			["+40%", "+40%"], ["Blood per victim of Verdict Machines.", "Krwi za każdą ofiarę Maszyn Wyroku."]]]
	var out: Array = []
	for r: Array in rows:
		var def := load("res://data/shackles/%s.tres" % r[0]) as ShackleDef
		var v := str(r[3]).format({"v": TextFmt.fmt(TextFmt.value(r[1]), r[2])})
		out.append({"doc": _t("UI_DECREE_NO_FMT").format({"n": out.size() + 1}), "name": _t(def.name_key),
			"desc": _s(r[4]), "photo": def.icon, "cut": DECREE_CUT,
			"cols": [_col(LOSE, [v, v], r[5], true), _col(GAIN, r[6], r[7])]})
	return out


static func _floors() -> Array:
	var rows := [
		["1_2", ["20 WAVES", "20 FAL"], ["An ordinary floor. One inspection on the way.",
			"Piętro zwykłe. Po drodze jedna kontrola."], ["1 PERK", "1 PERK"],
			["to choose from three, once the floor is closed.", "do wyboru z trzech, po zamknięciu piętra."]],
		["2_1", ["SHOP", "SKLEP"], ["A quiet floor. No waves, the sand stands still.",
			"Piętro ciche. Bez fal, piasek stoi."], ["-20%", "-20%"],
			["prices in this Shop only.", "cen, tylko w tym Sklepie."]],
		["4_1", ["30 WAVES", "30 FAL"], ["A hard floor. The sand falls faster, the demon is watching.",
			"Piętro trudne. Piasek leci szybciej, demon patrzy."], ["SCHEMATIC", "SCHEMAT"],
			["of a new Machine and one crystal.", "nowej Maszyny i jeden kryształ."]]]
	var out: Array = []
	for r: Array in rows:
		out.append({"doc": _s(["FLOOR −{n}", "PIĘTRO −{n}"]).format({"n": out.size() + 2}),
			"name": _t("UI_LEVEL_%s_NAME" % r[0]), "desc": _t("UI_LEVEL_%s_DESC" % r[0]),
			"photo": "level_photo_" + str(r[0]), "cols": [_col(ON_IT, r[1], r[2]), _col(SIGN, r[3], r[4])]})
	return out
