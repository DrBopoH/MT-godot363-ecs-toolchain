# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Workbench
extends Reference

signal focused(entity)

const STEP: float = 0.25

var deck: Scheduler
var stage: Spatial
var camera: int
var tabs: Array = []
var current: int = -1


func _init(_deck: Scheduler, _stage: Spatial, _camera: int) -> void:
	deck = _deck
	stage = _stage
	camera = _camera


func part(name: String, components: Array, path: String = "") -> int:
	var proxy: Spatial = Spatial.new()
	proxy.name = name
	stage.add_child(proxy)
	var made: Array = components.duplicate()
	var kinds: Array = []
	for component in made: kinds.append(component.get_script())
	if not MT_Cells in kinds: made.append(MT_Cells.new([]))
	if not MT_Pins in kinds: made.append(MT_Pins.new([]))
	if not MT_Step in kinds: made.append(MT_Step.new(STEP))
	made.append(Proxy.new(proxy))
	for component in made:
		if component is MT_Scene and component.value != null: proxy.add_child(component.value.instance())
	var entity: int = deck.composer.spawn(made)
	tabs.append({"name": name, "entity": entity, "path": path, "deck": null})
	focus(tabs.size() - 1)
	return entity

func create() -> int: return part("part %d" % (tabs.size() + 1), [])

func open(path: String) -> int:
	var resource: Resource = ResourceLoader.load(path, "", true)
	if resource is MT_Blueprint:
		var components: Array = []
		for carrier in resource: components.append(carrier)
		return part(path.get_file().get_basename(), components, path)
	if resource is Mesh: return part(path.get_file().get_basename(), [MT_Mesh.new(resource), MT_Materials.new([])])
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
	tabs.append({"name": proxy.name, "entity": entity, "path": path, "deck": inner})
	focus(tabs.size() - 1)
	return entity

func by_number(a: String, b: String) -> bool: return deck.intents[a] < deck.intents[b]

func tick(delta: float) -> void:
	if current != -1 and tabs[current].deck != null: tabs[current].deck.update(delta)

func inner() -> Scheduler: return tabs[current].deck if current != -1 else null

func focus(index: int) -> void:
	if index < 0 or index >= tabs.size(): return
	current = index
	for i in tabs.size(): deck.composer.components.table(Proxy)[tabs[i].entity].visible = i == index
	deck.composer.add(camera, MT_Focus.new(tabs[index].entity))
	emit_signal("focused", tabs[index].entity)

func close(index: int) -> void:
	if index < 0 or index >= tabs.size(): return
	var entity: int = tabs[index].entity
	deck.composer.components.table(Proxy)[entity].queue_free()
	deck.composer.kill(entity)
	tabs.remove(index)
	if tabs.empty(): current = -1
	else: focus(min(index, tabs.size() - 1))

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
	return ResourceSaver.save(path, MT_Cells.shape(tables[MT_Cells][target], tables[MT_Step][target]))
