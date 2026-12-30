# SummaryFlow – układ druku raportu od góry w dół (30.12.2026): każda linia stoi `gap` pod poprzednią, a gdy całość
# nie mieści się nad polem pieczątki, wszystkie odstępy maleją w tej samej proporcji (pismo bez zmian).
# Węzły buduje LifeSummaryScreen z linią pisma w y = 0; tu dostają tylko pozycję pionową.
class_name SummaryFlow
extends RefCounted

const MOVE_S := 0.22

var _lines: Array[Dictionary] = []  # {id, gap, tail, nodes, off, y}


## `tail` – stała wysokość pod linią (kolejne linie tekstu, pola); `before` – id linii, przed którą ma stanąć.
func add(gap: float, nodes: Array, tail := 0.0, id := &"", before := &"") -> void:
	var line := {"id": id, "gap": gap, "tail": tail, "nodes": nodes, "y": 0.0,
		"off": nodes.map(func(n: Control) -> float: return n.position.y)}
	var at := _find(before) if before != &"" else -1
	if at < 0:
		_lines.append(line)
	else:
		_lines.insert(at, line)


func has(id: StringName) -> bool:
	return _find(id) >= 0


func set_tail(id: StringName, tail: float) -> void:
	_lines[_find(id)]["tail"] = tail


## Linia pisma po `lay()`.
func base(id: StringName) -> float:
	return _lines[_find(id)]["y"]


## Rozstawia linie między `from` a `end`; `mover` – płynnie, bez niego od razu.
func lay(from: float, end: float, mover: Tween = null) -> void:
	var gaps := 0.0
	var tails := 0.0
	for l in _lines:
		gaps += float(l["gap"])
		tails += float(l["tail"])
	var k := clampf((end - from - tails) / maxf(gaps, 1.0), 0.0, 1.0)
	var y := from
	for l in _lines:
		var fresh: bool = l["y"] == 0.0  # nowa linia staje od razu na miejscu, reszta się rozsuwa
		y += floorf(float(l["gap"]) * k)
		l["y"] = y
		var nodes: Array = l["nodes"]
		for i in nodes.size():
			var to := y + float(l["off"][i])
			if mover == null or fresh:
				(nodes[i] as Control).position.y = to
			else:
				mover.parallel().tween_property(nodes[i], "position:y", to, MOVE_S).set_trans(Tween.TRANS_QUAD)
		y += float(l["tail"])


func _find(id: StringName) -> int:
	return _lines.find_custom(func(l: Dictionary) -> bool: return l["id"] == id)
