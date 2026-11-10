extends GutTest

const TMP := preload("res://tests/tmp_paths.gd")

var log_path: String = TMP.path("test_event_bus.jsonl")

var _got: Array = []


func before_each() -> void:
	_got.clear()
	EventBus.disable_log()


func after_each() -> void:
	EventBus.disable_log()
	if EventBus.action.is_connected(_on_action):
		EventBus.action.disconnect(_on_action)


func _on_action(payload: Dictionary) -> void:
	_got.append(payload)


func test_emit_calls_signal() -> void:
	EventBus.action.connect(_on_action)
	EventBus.emit(&"action", {"id": "noop", "ok": true})
	assert_eq(_got.size(), 1)
	assert_eq(_got[0]["id"], "noop")


func test_log_writes_jsonl() -> void:
	assert_true(EventBus.enable_log(log_path))
	EventBus.emit(&"action", {"id": "a"})
	EventBus.emit(&"action", {"id": "b"})
	EventBus.disable_log()
	var lines := EventLog.read(log_path)
	assert_eq(lines.size(), 2)
	for key in ["t", "sand", "life", "seed", "e", "p"]:
		assert_true(lines[0].has(key), "linia ma pole %s" % key)
	assert_eq(lines[1]["e"], "action")
	assert_eq(lines[1]["p"]["id"], "b")


func test_unknown_signal_warns_not_crashes() -> void:
	assert_true(EventBus.enable_log(log_path))
	EventBus.emit(&"no_such_event_for_test", {"x": 1})
	EventBus.disable_log()
	var lines := EventLog.read(log_path)
	assert_eq(EventLog.count(lines, "no_such_event_for_test"), 1, "zdarzenie bez sygnalu trafia do dziennika")


func test_no_log_when_disabled() -> void:
	assert_false(EventBus.is_logging())
	EventBus.emit(&"action", {"id": "x"})
	assert_false(EventBus.is_logging())
