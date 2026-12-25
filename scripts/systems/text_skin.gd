# TextSkin – slownik tekstow skorki waluty (25.12.2026, decyzja autora: Krew -> monety z mozliwoscia powrotu).
# locale/strings.csv trzyma oryginaly; locale/skins/<skorka>.csv (key,en,pl) – tylko klucze nadpisywane.
# Skorka: balance.json -> ui.blood_skin ("coins" | "blood" = same oryginaly). Wola DB._ready raz przy starcie.
# Zaimportowane tlumaczenia to OptimizedTranslation (ignoruje add_message), wiec nadpisania sa wlasnymi obiektami
# Translation. Kolejnosc w domenie: przy dokladnym jezyku ("pl") wygrywa pierwszy obiekt z kluczem, przy podobnym
# ("pl_PL" z systemu) ostatni – dlatego nadpisania stoja przed oryginalem i (kopia) za nim. Test: test_text_skin.gd.
class_name TextSkin
extends RefCounted

const SKIN_PATH := "ui.blood_skin"
const DEFAULT := "coins"
const ORIGINAL := "blood"
const DIR := "res://locale/skins"

## Obiekty dolozone przez apply (do zdjecia przy zmianie skorki).
static var _added: Array[Translation] = []


static func path_of(skin: String) -> String:
	return "%s/%s.csv" % [DIR, skin]


## Naklada skorke (poprzednia zdejmuje). Zwraca liczbe nadpisanych kluczy; 0 = oryginaly (blood albo brak pliku).
static func apply(skin: String) -> int:
	var domain := TranslationServer.get_or_add_domain(&"")
	for t in _added:
		domain.remove_translation(t)
	_added.clear()
	if skin == ORIGINAL:
		return 0
	var rows := read(path_of(skin))
	if rows.is_empty():
		push_warning("TextSkin: brak tekstow skorki %s – zostaja oryginaly" % path_of(skin))
		return 0
	var before: Array[Translation] = []
	var after: Array[Translation] = []
	var first: Dictionary = rows.values()[0]
	for loc: String in first:
		var t := Translation.new()
		t.locale = loc
		for key: String in rows:
			t.add_message(key, rows[key][loc])
		before.append(t)
		after.append(t.duplicate() as Translation)
	var base := domain.get_translations()
	for t: Translation in base:
		domain.remove_translation(t)
	for t: Translation in before + base + after:
		domain.add_translation(t)
	_added = before + after
	return rows.size()


## CSV skorki -> {klucz: {jezyk: tekst}} (jezyki z naglowka; "\n" rozwijane jak w imporcie strings.csv).
## Brak pliku albo niepelny wiersz nie wywala gry.
static func read(path: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var header := f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() == 1 and row[0] == "":
			continue
		if row.size() != header.size():
			push_warning("TextSkin: %s – zly wiersz '%s'" % [path, row[0]])
			continue
		var texts := {}
		for i in range(1, header.size()):
			texts[header[i]] = row[i].c_unescape()
		out[row[0]] = texts
	return out
