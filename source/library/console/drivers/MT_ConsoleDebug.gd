# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleDebug
extends Functor

const MANUAL: Array = [
	["include", "include <Cassette>", "mount a cassette after this tick"],
	["exclude", "exclude <Cassette>", "unmount a cassette after this tick"],
	["open", "open <System> [Component=value…]", "open a system after this tick"],
	["close", "close <Family>", "remove a system after this tick"],
	["swap", "swap <System>", "replace the system of its family after this tick"],
	["param", "param <Family> <Component> <value>", "change a system's data"],
	["pause", "pause", "stop the tick, the console keeps working"],
	["resume", "resume", "run the tick again"],
	["step", "step [n]", "run n ticks while paused"],
	["get", "get <id> <Component>", "a component value"],
	["set", "set <id> <Component> <value>", "change a component value"],
	["add", "add <id> <Component> <value>", "add a component"],
	["remove", "remove <id> <Component>", "remove a component after this tick"],
	["spawn", "spawn <path.blueprint> [Component=value…]", "create an entity"],
	["kill", "kill <id>", "remove an entity"]
]


func needs() -> Array: return [MT_Command]

func owns() -> Array: return [MT_ConsoleWire, MT_Usage, MT_Deck]


func enter(event: int) -> void:
	var command: Array = tables[MT_Command][event]
	if MT_ConsoleWire.handles(tables[MT_Usage][id], command[1]): call("run_" + command[1], command[0], command[2])

func say(client: int, text: String) -> void: MT_ConsoleWire.reply(tables[MT_ConsoleWire][id], client, text)

func deck() -> Scheduler: return tables[MT_Deck][id].get_ref()

func script(client: int, words: Array, at: int) -> GDScript:
	var found: GDScript = MT_ConsoleWire.resolve(words[at]) if words.size() > at else null
	if found == null: say(client, "unknown class %s" % (words[at] if words.size() > at else ""))
	return found

func entity(client: int, words: Array) -> int:
	var components: Components = deck().composer.components
	var found: int = int(words[0]) if not words.empty() and words[0].is_valid_integer() else -1
	if found < 0 or found >= components.count or components.free.has(found):
		say(client, "no entity %s" % (words[0] if not words.empty() else ""))
		return -1
	return found

func fits(client: int, old, new) -> bool:
	if old == null or typeof(old) == typeof(new) or typeof(old) in [TYPE_INT, TYPE_REAL] and typeof(new) in [TYPE_INT, TYPE_REAL]: return true
	say(client, "expected a value like %s" % JSON.print(old))
	return false


func run_include(client: int, words: Array) -> void:
	var cassette: GDScript = script(client, words, 0)
	if cassette == null: return
	deck().defer(deck(), "include", [cassette])
	say(client, "include %s after this tick" % words[0])

func run_exclude(client: int, words: Array) -> void:
	var cassette: GDScript = script(client, words, 0)
	if cassette == null: return
	if not deck().mounted.has(cassette):
		say(client, "%s is not mounted" % words[0])
		return
	deck().defer(deck(), "exclude", [cassette])
	say(client, "exclude %s after this tick" % words[0])

func run_open(client: int, words: Array) -> void:
	var system: GDScript = script(client, words, 0)
	if system == null: return
	deck().defer(deck(), "open", [system, MT_ConsoleWire.values(MT_ConsoleWire.after(words, 1))])
	say(client, "open %s after this tick" % words[0])

func run_close(client: int, words: Array) -> void:
	var family: GDScript = script(client, words, 0)
	if family == null: return
	if not deck().pipeline.positions.has(family):
		say(client, "no system in %s" % words[0])
		return
	deck().defer(deck(), "close", [family])
	say(client, "close %s after this tick" % words[0])

func run_swap(client: int, words: Array) -> void:
	var system: GDScript = script(client, words, 0)
	if system == null: return
	deck().defer(deck(), "swap", [system])
	say(client, "swap to %s after this tick" % words[0])

func run_param(client: int, words: Array) -> void:
	var family: GDScript = script(client, words, 0)
	var component: GDScript = script(client, words, 1)
	if family == null or component == null or words.size() < 3: return
	var scheduler: Scheduler = deck()
	if not scheduler.pipeline.positions.has(family):
		say(client, "no system in %s" % words[0])
		return
	var system: Functor = scheduler.pipeline.systems[scheduler.pipeline.positions[family]]
	if not system.tables.has(component):
		say(client, "%s does not hold %s" % [words[0], words[1]])
		return
	var value = MT_ConsoleWire.decode(component, MT_ConsoleWire.text(words, 2))
	if not fits(client, system.tables[component][system.id], value): return
	system.tables[component][system.id] = value
	say(client, "%s %s = %s" % [words[0], words[1], system.tables[component][system.id]])

func run_pause(client: int, _words: Array) -> void:
	deck().paused = true
	say(client, "paused")

func run_resume(client: int, _words: Array) -> void:
	deck().paused = false
	deck().steps = 0
	say(client, "resumed")

func run_step(client: int, words: Array) -> void:
	deck().steps+= int(words[0]) if not words.empty() else 1
	say(client, "%d ticks to run" % deck().steps)

func run_get(client: int, words: Array) -> void:
	var target: int = entity(client, words)
	var component: GDScript = script(client, words, 1) if target >= 0 else null
	if component == null: return
	say(client, str(deck().composer.components.declare(component)[target]))

func run_set(client: int, words: Array) -> void:
	var target: int = entity(client, words)
	var component: GDScript = script(client, words, 1) if target >= 0 else null
	if component == null or words.size() < 3: return
	var table: Array = deck().composer.components.declare(component)
	if table[target] == null:
		say(client, "%d has no %s, use add" % [target, words[1]])
		return
	var value = MT_ConsoleWire.decode(component, MT_ConsoleWire.text(words, 2))
	if not fits(client, table[target], value): return
	table[target] = value
	say(client, "%d %s = %s" % [target, words[1], table[target]])

func run_add(client: int, words: Array) -> void:
	var target: int = entity(client, words)
	var component: GDScript = script(client, words, 1) if target >= 0 else null
	if component == null or words.size() < 3: return
	requests.appearing.append([target, component.new(MT_ConsoleWire.decode(component, MT_ConsoleWire.text(words, 2)))])
	say(client, "add %s to %s" % [words[1], words[0]])

func run_remove(client: int, words: Array) -> void:
	var target: int = entity(client, words)
	var component: GDScript = script(client, words, 1) if target >= 0 else null
	if component == null: return
	deck().defer(deck().composer, "remove", [target, component])
	say(client, "remove %s from %s after this tick" % [words[1], words[0]])

func run_spawn(client: int, words: Array) -> void:
	if words.empty() or not ResourceLoader.exists(words[0]):
		say(client, "spawn <path.blueprint>")
		return
	var made: Array = []
	for carrier in load(words[0]): made.append(carrier)
	made+= MT_ConsoleWire.values(MT_ConsoleWire.after(words, 1))
	requests.spawning.append(made)
	say(client, "spawn %s" % words[0])

func run_kill(client: int, words: Array) -> void:
	if entity(client, words) < 0: return
	requests.dying.append(int(words[0]))
	say(client, "kill %s" % words[0])
