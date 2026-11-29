# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Workbench
extends Reference

signal focused(entity)
signal assigned(path)

const STEP: float = 0.25

var deck: Scheduler
var stage: Spatial
var tabs: Array = []
var current: int = -1


func _init(_deck: Scheduler) -> void:
	deck = _deck
	stage = Spatial.new()
	stage.name = "stage"
	deck.ambient[Root].add_child(stage)


func part(name: String, components: Array, path: String = "") -> int:
	var proxy: Spatial = Spatial.new()
	proxy.name = name
	stage.add_child(proxy)
	var made: Array = components.duplicate()
	var kinds: Array = []
	for component in made: kinds.append(component.get_script())
	if not MT_Cells in kinds: made.append(MT_Cells.new([]))
	if not MT_Pins in kinds: made.append(MT_Pins.new([]))
	made.append(Proxy.new(proxy))
	for component in made:
		if component is MT_Scene and component.value != null: proxy.add_child(component.value.instance())
	var entity: int = deck.composer.spawn(made)
	tabs.append({"name": name, "entity": entity, "path": path, "deck": null, "undo": [], "redo": [], "last": {}, "stamp": 0})
	focus(tabs.size() - 1)
	return entity

func create() -> int: return part("part %d" % (tabs.size() + 1), [])

func open(path: String) -> int:
	var resource: Resource = ResourceLoader.load(path, "", true)
	if resource is MT_Blueprint:
		var components: Array = []
		for carrier in resource: components.append(carrier)
		return part(path.get_file().get_basename(), components, path)
	if resource is Mesh: return part(path.get_file().get_basename(), [MT_Mesh.new(resource), MT_Materials.new([]), MT_Fitting.new([0, 0, 0, 0, 0, 0, 1])])
	if resource is GDScript and resource.can_instance() and resource.new() is Cassette: return sandbox(path, resource)
	return -1

func sandbox(path: String, cassette: GDScript) -> int:
	var proxy: Spatial = Spatial.new()
	proxy.name = path.get_file().get_basename()
	stage.add_child(proxy)
	var inner: Scheduler = Scheduler.new(proxy)
	var names: Array = deck.intents.keys()
	names.sort_custom(self, "by_number")
	inner.declare(names)
	inner.include(cassette)
	var entity: int = deck.composer.spawn([Proxy.new(proxy)])
	tabs.append({"name": proxy.name, "entity": entity, "path": path, "deck": inner, "undo": [], "redo": [], "last": {}, "stamp": 0})
	focus(tabs.size() - 1)
	return entity

func by_number(a: String, b: String) -> bool: return deck.intents[a] < deck.intents[b]

func tick(delta: float) -> void:
	if current == -1: return
	if tabs[current].deck != null: tabs[current].deck.update(delta)
	record(current)

func record(index: int) -> void:
	if index < 0 or index >= tabs.size(): return
	var tab: Dictionary = tabs[index]
	var now: Dictionary = snapshot(tab.entity)
	var stamp: int = now.hash()
	if stamp == tab.stamp: return
	if tab.stamp != 0:
		tab.undo.append(tab.last)
		tab.redo.clear()
	tab.last = now
	tab.stamp = stamp

func snapshot(target: int) -> Dictionary:
	var made: Dictionary = {}
	var tables: Dictionary = deck.composer.components.tables
	for key in tables:
		var value = tables[key][target]
		if value != null and persistent(value): made[key] = value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value
	return made

func restore(state: Dictionary) -> void:
	var target: int = entity()
	var tables: Dictionary = deck.composer.components.tables
	for key in tables.keys():
		var value = tables[key][target]
		if value != null and persistent(value) and not state.has(key): deck.composer.remove(target, key)
	for key in state:
		var value = state[key].duplicate(true) if typeof(state[key]) in [TYPE_ARRAY, TYPE_DICTIONARY] else state[key]
		if not tables.has(key) or tables[key][target] == null: deck.composer.add(target, key.new(value))
		else: tables[key][target] = value
	tabs[current].last = state
	tabs[current].stamp = state.hash()

func undo() -> bool:
	if current == -1 or tabs[current].undo.empty(): return false
	tabs[current].redo.append(tabs[current].last)
	restore(tabs[current].undo.pop_back())
	return true

func redo() -> bool:
	if current == -1 or tabs[current].redo.empty(): return false
	tabs[current].undo.append(tabs[current].last)
	restore(tabs[current].redo.pop_back())
	return true

func nudge(shift: Vector3, turn: Vector3 = Vector3.ZERO) -> void:
	var target: int = entity()
	var tables: Dictionary = deck.composer.components.tables
	if target == -1 or not tables.has(MT_Fitting) or tables[MT_Fitting][target] == null: return
	var fitting: Array = tables[MT_Fitting][target].duplicate()
	for axis in 3:
		fitting[axis]+= shift[axis]
		fitting[3 + axis] = fmod(fitting[3 + axis] + turn[axis], 360.0)
	tables[MT_Fitting][target] = fitting

func inner() -> Scheduler: return tabs[current].deck if current != -1 else null

func focus(index: int) -> void:
	if index < 0 or index >= tabs.size(): return
	record(current)
	current = index
	for i in tabs.size(): deck.composer.components.table(Proxy)[tabs[i].entity].visible = i == index
	setting(MT_Focus, tabs[index].entity)
	emit_signal("focused", tabs[index].entity)

func close(index: int) -> void:
	if index < 0 or index >= tabs.size(): return
	var entity: int = tabs[index].entity
	deck.composer.components.table(Proxy)[entity].queue_free()
	deck.composer.kill(entity)
	tabs.remove(index)
	if tabs.empty(): current = -1
	else: focus(min(index, tabs.size() - 1))

func choose(path: String) -> void:
	var resource: Resource = ResourceLoader.load(path, "", true)
	if resource is MT_Blueprint or resource is Mesh or resource is GDScript: open(path)
	elif resource is Material or resource is Shader: emit_signal("assigned", path)

func entity() -> int: return tabs[current].entity if current != -1 else -1


func blueprint(target: int) -> MT_Blueprint:
	var made: MT_Blueprint = MT_Blueprint.new()
	var tables: Dictionary = deck.composer.components.tables
	clean(target)
	for key in tables:
		var value = tables[key][target]
		if value == null or not persistent(value): continue
		made.carriers.append(key.new(value))
	return made

func persistent(value) -> bool: return typeof(value) != TYPE_OBJECT or value is Resource

func clean(target: int) -> void:
	var tables: Dictionary = deck.composer.components.tables
	if tables.has(MT_Pins) and tables[MT_Pins][target] != null: tables[MT_Pins][target] = MT_Cells.reachable(tables[MT_Cells][target], tables[MT_Pins][target])

func save(path: String) -> int:
	var target: int = entity()
	if target == -1: return ERR_DOES_NOT_EXIST
	Directory.new().make_dir_recursive(path.get_base_dir())
	var error: int = ResourceSaver.save(path, blueprint(target))
	if error == OK:
		tabs[current].path = path
		tabs[current].name = path.get_file().get_basename()
	return error

func collision(path: String) -> int:
	var target: int = entity()
	if target == -1: return ERR_DOES_NOT_EXIST
	clean(target)
	var tables: Dictionary = deck.composer.components.tables
	Directory.new().make_dir_recursive(path.get_base_dir())
	return ResourceSaver.save(path, MT_Cells.shape(tables[MT_Cells][target], STEP))

func setting(component: GDScript, value) -> void:
	for system in deck.pipeline.systems:
		if component in system.owns(): system.tables[component][system.id] = value

func read(component: GDScript): return deck.find(component)
