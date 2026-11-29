# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleSession
extends Functor

const MANUAL: Array = [
	["help", "help [command]", "list commands or describe one"],
	["who", "who", "consoles connected now"],
	["quit", "quit", "close this console"],
	["log", "log on [0|1|2] | log off", "stream the journal here from a level: 0 info, 1 warn, 2 error"],
	["tail", "tail [n]", "last journal entries"]
]


func needs() -> Array: return [MT_Command]

func owns() -> Array: return [MT_ConsoleWire, MT_Usage]

func uses() -> Array: return [MT_Journal]


func enter(event: int) -> void:
	var command: Array = tables[MT_Command][event]
	if MT_ConsoleWire.handles(tables[MT_Usage][id], command[1]): call("run_" + command[1], command[0], command[2])

func say(client: int, text: String) -> void: MT_ConsoleWire.reply(tables[MT_ConsoleWire][id], client, text)


func run_help(client: int, words: Array) -> void:
	var lines: Array = []
	for usage in tables[MT_Usage]:
		if usage == null: continue
		for entry in usage:
			if words.empty(): lines.append(entry[1])
			elif entry[0] == words[0]: lines.append("%s — %s" % [entry[1], entry[2]])
	say(client, PoolStringArray(lines).join("\n") if not lines.empty() else "no such command")

func run_who(client: int, _words: Array) -> void: say(client, "consoles %s, you are %d" % [tables[MT_ConsoleWire][id][MT_ConsoleWire.CLIENTS].keys(), client])

func run_quit(client: int, _words: Array) -> void: tables[MT_ConsoleWire][id][MT_ConsoleWire.OUTBOX].append([client, null])

func run_log(client: int, words: Array) -> void:
	var logs: Dictionary = tables[MT_ConsoleWire][id][MT_ConsoleWire.LOGS]
	if not words.empty() and words[0] == "off": logs.erase(client)
	else: logs[client] = int(words[1]) if words.size() > 1 else MT_Note.INFO
	say(client, "log %s" % ("off" if not logs.has(client) else "on from %d" % logs[client]))

func run_tail(client: int, words: Array) -> void:
	var count: int = int(words[0]) if not words.empty() else 20
	for journal in tables[MT_Journal]:
		if journal == null: continue
		var lines: Array = []
		for i in range(max(journal.size() - count, 0), journal.size()): lines.append("%d %s %s" % [journal[i][0], MT_ConsoleLog.LEVELS[journal[i][1]], journal[i][2]])
		say(client, PoolStringArray(lines).join("\n") if not lines.empty() else "journal is empty")
		return
	say(client, "no journal")
