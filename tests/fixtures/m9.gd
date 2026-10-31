# Wspolne przygotowanie testow M9 (nie jest testem). Systemy M9 dzialaja z autoloadem (/root/<Nazwa>)
# albo – zanim Rezyser dopisze je do project.godot – jako instancja dodana do testu.
extends RefCounted


## Autoload o nazwie name, a gdy go brak – nowa instancja skryptu dodana jako dziecko testu (autofree).
static func system(test: GutTest, name: String, script_path: String) -> Node:
	var n := test.get_node_or_null(NodePath("/root/" + name))
	if n != null:
		return n
	var inst: Node = (load(script_path) as GDScript).new()
	inst.name = "Test" + name
	test.add_child_autofree(inst)
	return inst


static func audio(test: GutTest) -> Node:
	return system(test, "Audio", "res://scripts/autoload/audio.gd")


static func tutorials(test: GutTest) -> Node:
	var ts := system(test, "TutorialSystem", "res://scripts/systems/tutorial_system.gd")
	ts.call(&"_connect_triggers")
	return ts


static func flow(test: GutTest) -> Node:
	return system(test, "GameFlow", "res://scripts/autoload/game_flow.gd")
