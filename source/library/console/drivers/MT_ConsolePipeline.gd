# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsolePipeline
extends Functor

const MANUAL: Array = [
	["systems", "systems", "the pipeline in order: family, system, cassette, subscribers"],
	["cassettes", "cassettes", "mounted cassettes with their references"],
	["count", "count", "living entities"],
	["query", "query <Component…>", "entities that have all these components"],
	["inspect", "inspect <id>", "every component of an entity"],
	["find", "find <Component>", "the value a system holds"]
]


func needs() -> Array: return [MT_Command]

func owns() -> Array: return [MT_ConsoleWire, MT_Usage, MT_Deck]


func enter(event: int) -> void:
	var command: Array = tables[MT_Command][event]
	if MT_ConsoleWire.handles(tables[MT_Usage][id], command[1]): call("run_" + command[1], command[0], command[2])

func say(client: int, text: String) -> void: MT_ConsoleWire.reply(tables[MT_ConsoleWire][id], client, text)

func deck() -> Scheduler: return tables[MT_Deck][id].get_ref()


func run_systems(client: int, _words: Array) -> void:
	var scheduler: Scheduler = deck()
	var owners: Dictionary = {}
	for cassette in scheduler.mounted:
		for position in scheduler.mounted[cassette].positions: owners[position] = cassette
	var lines: Array = []
	for position in scheduler.pipeline.positions:
		var system: Functor = scheduler.pipeline.systems[scheduler.pipeline.positions[position]]
		lines.append([scheduler.pipeline.positions[position], "%3d %-22s %-22s %-14s %d" % [scheduler.pipeline.positions[position], MT_ConsoleWire.title(position), MT_ConsoleWire.title(system.get_script()), MT_ConsoleWire.title(owners.get(position)), system.subscribers.size()]])
	lines.sort()
	var text: Array = []
	for line in lines: text.append(line[1])
	say(client, PoolStringArray(text).join("\n"))

func run_cassettes(client: int, _words: Array) -> void:
	var scheduler: Scheduler = deck()
	var lines: Array = []
	for cassette in scheduler.mounted: lines.append("%s ×%d, %d systems" % [MT_ConsoleWire.title(cassette), scheduler.mounted[cassette].references, scheduler.mounted[cassette].positions.size()])
	say(client, PoolStringArray(lines).join("\n"))

func run_count(client: int, _words: Array) -> void:
	var components: Components = deck().composer.components
	say(client, str(components.count - components.free.size()))

func run_query(client: int, words: Array) -> void:
	var components: Components = deck().composer.components
	var found: Array = []
	for entity in components.count:
		if components.free.has(entity): continue
		var all: bool = not words.empty()
		for word in words:
			var key: GDScript = MT_ConsoleWire.resolve(word)
			if key == null or not components.tables.has(key) or components.tables[key][entity] == null: all = false
		if all: found.append(entity)
	say(client, "%d: %s" % [found.size(), found.slice(0, 49) if found.size() > 50 else found])

func run_inspect(client: int, words: Array) -> void:
	var tables: Dictionary = deck().composer.components.tables
	var entity: int = int(words[0]) if not words.empty() else -1
	var lines: Array = []
	for key in tables:
		if entity >= 0 and entity < tables[key].size() and tables[key][entity] != null: lines.append("%s = %s" % [MT_ConsoleWire.title(key), tables[key][entity]])
	say(client, PoolStringArray(lines).join("\n") if not lines.empty() else "nothing at %d" % entity)

func run_find(client: int, words: Array) -> void:
	var key: GDScript = MT_ConsoleWire.resolve(words[0]) if not words.empty() else null
	say(client, str(deck().find(key)) if key != null else "find <Component>")
