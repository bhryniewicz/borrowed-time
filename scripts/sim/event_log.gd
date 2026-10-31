# Odczyt dziennika JSONL (testy, narzedzia). Linia: {"t", "sand", "life", "seed", "e", "p"}.
class_name EventLog
extends RefCounted


## Wszystkie linie dziennika jako slowniki (puste linie i smieci pomijane).
static func read(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			out.append(parsed)
	return out


static func count(lines: Array[Dictionary], name: String) -> int:
	var n := 0
	for l in lines:
		if str(l.get("e", "")) == name:
			n += 1
	return n


static func names(lines: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	for l in lines:
		out.append(str(l.get("e", "")))
	return out
