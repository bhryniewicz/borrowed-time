# Zapis zycia w toku (D29, M12): generyczny koder stanu obiektow (systemy RefCounted, Run, Hourglass) do drzewa
# wartosci Godota bez obiektow, potem JSON.from_native (zachowuje int/float, StringName, tablice typowane).
# Spec: docs/mechaniki/ustawienia_i_zapis.md §3.
#
# Reguly:
#  - pola = zmienne skryptu (PROPERTY_USAGE_SCRIPT_VARIABLE); stala SAVE_SKIP: Array[StringName] w klasie pomija pola
#    (np. rejestr statow, podlaczenia); pole z Callable/Signal w srodku jest pomijane samo (to okablowanie z _init);
#  - obiekt z `roots` (system zycia) -> {"__sys": nazwa}; Resource z plikiem -> {"__res": sciezka}; inny obiekt
#    RefCounted -> {"__obj": id, "cls": klasa, "f": {pola}} (pierwsze wystapienie) / {"__ref": id} (kolejne –
#    tozsamosc zachowana); klasa = sciezka skryptu albo "sciezka::Wewnetrzna";
#  - dekodowanie nakłada pola na istniejace obiekty (swieze systemy z Run.start – ich podlaczenia z _init zostaja),
#    brakujace obiekty tworzy .new(); tablice/slowniki typowane odtwarza wg typu biezacej wartosci pola;
#  - po wszystkim wola after_load() kazdego obiektu, ktory ja ma (np. EffectSystem podlacza hooki).
class_name SaveCodec
extends RefCounted

const KEY_SYS := "__sys"
const KEY_RES := "__res"
const KEY_OBJ := "__obj"
const KEY_REF := "__ref"
const KEY_CLS := "cls"
const KEY_FIELDS := "f"
const SKIP_CONST := "SAVE_SKIP"
const INNER_SEP := "::"

## Nazwa -> obiekt (systemy zycia; dekodowanie: te same nazwy -> nowe instancje).
var roots: Dictionary = {}
## Bledy kodowania/dekodowania (pusty = OK).
var errors: PackedStringArray = PackedStringArray()

var _ids: Dictionary = {}  # instance_id -> int
var _objs: Dictionary = {}  # int -> Object (dekodowanie)
var _next: int = 0
var _inner_keys: Dictionary = {}  # Script -> "sciezka::Nazwa"
var _loaded: Array[Object] = []


func _init(root_objects: Dictionary = {}) -> void:
	roots = root_objects
	for name: Variant in roots:
		var o: Variant = roots[name]
		if o is Object and (o as Object).get_script() != null:
			_index_inner((o as Object).get_script())


# --- kodowanie ------------------------------------------------------------------------------------------------

## Pola obiektu jako slownik wartosci bez obiektow (do JSON.from_native).
func encode_fields(obj: Object) -> Dictionary:
	var out := {}
	var skip := _skip_list(obj)
	for p: Dictionary in obj.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name := StringName(str(p["name"]))
		if skip.has(name):
			continue
		var bad := [false]
		var v: Variant = _enc(obj.get(name), bad)
		if bad[0]:
			continue
		out[String(name)] = v
	return out


func _enc(v: Variant, bad: Array) -> Variant:
	match typeof(v):
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			bad[0] = true
			return null
		TYPE_ARRAY:
			var a: Array = v
			var out: Array = []
			if a.is_typed() and _is_plain(a.get_typed_builtin()):
				out = Array([], a.get_typed_builtin(), &"", null)
			for item: Variant in a:
				out.append(_enc(item, bad))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var out2 := {}
			for k: Variant in d:
				out2[k] = _enc(d[k], bad)
			if d.is_typed() and _is_plain(d.get_typed_value_builtin()):
				var typed := d.duplicate(true)
				typed.assign(out2)
				return typed
			return out2
		TYPE_OBJECT:
			return _enc_obj(v as Object, bad)
	return v


func _enc_obj(o: Object, bad: Array) -> Variant:
	if o == null:
		return null
	for name: Variant in roots:
		if roots[name] == o:
			return {KEY_SYS: str(name)}
	if o is Resource and (o as Resource).resource_path != "" and not o is Script:
		return {KEY_RES: (o as Resource).resource_path}
	if o is Node or o.get_script() == null:
		errors.append("SaveCodec: obiekt bez zapisu (%s)" % o.get_class())
		bad[0] = true
		return null
	var iid := o.get_instance_id()
	if _ids.has(iid):
		return {KEY_REF: int(_ids[iid])}
	_next += 1
	_ids[iid] = _next
	var my_id := _next
	return {KEY_OBJ: my_id, KEY_CLS: _class_key(o.get_script()), KEY_FIELDS: encode_fields(o)}


static func _is_plain(t: int) -> bool:
	return t != TYPE_OBJECT and t != TYPE_CALLABLE and t != TYPE_SIGNAL


# --- dekodowanie ----------------------------------------------------------------------------------------------

## Naklada pola na obiekt (pola nieobecne w obiekcie albo w SAVE_SKIP – pominiete).
func decode_fields(obj: Object, fields: Dictionary) -> void:
	var skip := _skip_list(obj)
	var props := {}
	for p: Dictionary in obj.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			props[StringName(str(p["name"]))] = true
	for key: Variant in fields:
		var name := StringName(str(key))
		if skip.has(name) or not props.has(name):
			continue
		var cur: Variant = obj.get(name)
		obj.set(name, _dec(fields[key], cur))
	if obj.has_method(&"after_load") and not _loaded.has(obj):
		_loaded.append(obj)


## Wola after_load() obiektow dekodowanych (raz, w kolejnosci dekodowania).
func finish() -> void:
	for o in _loaded:
		o.call(&"after_load")
	_loaded.clear()


func _dec(v: Variant, cur: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.has(KEY_SYS) and d.size() == 1:
				return roots.get(str(d[KEY_SYS]), null)
			if d.has(KEY_RES) and d.size() == 1:
				return ResourceLoader.load(str(d[KEY_RES]))
			if d.has(KEY_REF) and d.size() == 1:
				return _objs.get(int(d[KEY_REF]), null)
			if d.has(KEY_OBJ) and d.has(KEY_CLS):
				return _dec_obj(d, cur)
			var out: Dictionary = {}
			if cur is Dictionary and (cur as Dictionary).is_typed():
				var c: Dictionary = cur
				out = Dictionary({}, c.get_typed_key_builtin(), c.get_typed_key_class_name(), c.get_typed_key_script(),
					c.get_typed_value_builtin(), c.get_typed_value_class_name(), c.get_typed_value_script())
			for k: Variant in d:
				out[k] = _dec(d[k], null)
			return out
		TYPE_ARRAY:
			var a: Array = v
			var out_a: Array = []
			if cur is Array and (cur as Array).is_typed():
				var ca: Array = cur
				out_a = Array([], ca.get_typed_builtin(), ca.get_typed_class_name(), ca.get_typed_script())
			elif a.is_typed():
				out_a = Array([], a.get_typed_builtin(), a.get_typed_class_name(), a.get_typed_script())
			for item: Variant in a:
				out_a.append(_dec(item, null))
			return out_a
	return v


func _dec_obj(d: Dictionary, cur: Variant) -> Object:
	var cls := str(d[KEY_CLS])
	var target: Object = null
	if cur is Object and cur != null and (cur as Object).get_script() != null \
			and _class_key((cur as Object).get_script()) == cls:
		target = cur
	else:
		target = _instantiate(cls)
	if target == null:
		errors.append("SaveCodec: nie moge utworzyc '%s'" % cls)
		return null
	_objs[int(d[KEY_OBJ])] = target
	var f: Variant = d.get(KEY_FIELDS, {})
	if f is Dictionary:
		decode_fields(target, f)
	return target


func _instantiate(cls: String) -> Object:
	var parts := cls.split(INNER_SEP)
	var script: Variant = ResourceLoader.load(parts[0])
	if not script is Script:
		return null
	if parts.size() > 1:
		var inner: Variant = (script as Script).get_script_constant_map().get(parts[1], null)
		if not inner is Script:
			return null
		return (inner as Script).new()
	return (script as Script).new()


# --- klasy ----------------------------------------------------------------------------------------------------

func _class_key(s: Script) -> String:
	if s.resource_path != "" and not s.resource_path.contains(INNER_SEP):
		return s.resource_path
	if _inner_keys.has(s):
		return str(_inner_keys[s])
	errors.append("SaveCodec: klasa wewnetrzna spoza systemow (%s)" % s)
	return ""


func _index_inner(s: Script) -> void:
	var cur: Script = s
	while cur != null:
		if cur.resource_path != "":
			for name: Variant in cur.get_script_constant_map():
				var c: Variant = cur.get_script_constant_map()[name]
				if c is Script and (c as Script).resource_path == "" and not _inner_keys.has(c):
					_inner_keys[c] = cur.resource_path + INNER_SEP + str(name)
		cur = cur.get_base_script()


static func _skip_list(obj: Object) -> Array:
	var s: Variant = obj.get_script()
	if s is Script:
		var v: Variant = (s as Script).get_script_constant_map().get(SKIP_CONST, [])
		if v is Array:
			return v
	return []
