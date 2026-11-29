# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Scheduler
extends Reference

var pipeline: Pipeline = Pipeline.new()
var composer: Composer = Composer.new(pipeline)
var ambient: Dictionary = {}
var mounted: Dictionary = {}
var mounting: Array = []
var intents: Dictionary = {}
var later: Array = []
var paused: bool = false
var steps: int = 0


func _init(root: Node = null) -> void:
	if root != null: ambient[Root] = root


func update(delta: float) -> void:
	pipeline.update(delta, halted())
	composer.flush()
	settle()

func halted() -> bool:
	if not paused: return false
	if steps == 0: return true
	steps-= 1
	return false

func defer(target: Object, method: String, arguments: Array) -> void: later.append([target, method, arguments])

func settle() -> void:
	var queue: Array = later
	later = []
	for call in queue: call[0].callv(call[1], call[2])

func input(channel: int, intent: int, value) -> void: composer.requests.inputs.append([channel, intent, value])


func open(kind: GDScript, values: Array) -> Functor:
	var position: GDScript = family(kind)
	var system: Functor = kind.new()
	system.id = composer.components.spawn()
	own(system)
	for component in values: system.tables[component.get_script()][system.id] = component.value
	for component in ambient:
		if system.tables.has(component) and system.tables[component][system.id] == null: system.tables[component][system.id] = ambient[component]
	bind(system)
	composer.adopt(system)
	pipeline.open(position, system)
	if not mounting.empty(): mounting[-1].positions.append(position)
	return system

func swap(kind: GDScript) -> Functor:
	var system: Functor = kind.new()
	var old: Functor = pipeline.swap(family(kind), system)
	system.id = old.id
	system.subscribers = old.subscribers
	bind(system)
	return system

func close(position: GDScript) -> void:
	var system: Functor = pipeline.close(position)
	for subscriber in system.subscribers.duplicate(): composer.unsubscribe(system, subscriber)
	for component in system.owns(): system.tables[component][system.id] = null
	composer.components.release(system.id)

func family(kind: GDScript) -> GDScript:
	var base: GDScript = kind.get_base_script()
	return kind if base == null or base == Functor else base

func own(system: Functor) -> void:
	for component in system.owns(): system.tables[component] = composer.components.declare(component)

func bind(system: Functor) -> void:
	own(system)
	for component in system.needs() + system.uses(): system.tables[component] = composer.components.declare(component)
	system.requests = composer.requests


func declare(names: Array) -> void:
	for name in names:
		if not intents.has(name): intents[name] = intents.size()

func intent(name):
	if typeof(name) == TYPE_ARRAY:
		var numbers: Array = []
		for each in name: numbers.append(intent(each))
		return numbers
	if not intents.has(name): push_error("intent %s is not declared" % name)
	return intents.get(name, -1)

func mask(names: Array) -> int:
	var bits: int = 0
	for name in names: bits|= 1 << intent(name)
	return bits


func include(cassette: GDScript) -> void:
	if not mounting.empty(): mounting[-1].children.append(cassette)
	if mounted.has(cassette):
		mounted[cassette].references+= 1
		return
	var record: Dictionary = {"positions": [], "children": [], "references": 1}
	mounted[cassette] = record
	mounting.append(record)
	cassette.new().pipeline(self)
	mounting.pop_back()

func exclude(cassette: GDScript) -> void:
	var record: Dictionary = mounted[cassette]
	record.references-= 1
	if record.references > 0: return
	mounted.erase(cassette)
	var positions: Array = record.positions.duplicate()
	positions.invert()
	for position in positions: close(position)
	var children: Array = record.children.duplicate()
	children.invert()
	for child in children: exclude(child)

func find(component: GDScript):
	for system in pipeline.systems:
		if system.tables.has(component) and system.tables[component][system.id] != null: return system.tables[component][system.id]
	return null
