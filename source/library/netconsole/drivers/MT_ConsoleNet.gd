# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleNet
extends Functor

const MANUAL: Array = [
	["peers", "peers", "connected players and their avatars"],
	["kick", "kick <peer> [reason]", "close one guest"],
	["say", "say <text>", "a message to every guest"]
]


func needs() -> Array: return [MT_Command]

func owns() -> Array: return [MT_ConsoleWire, MT_Usage, MT_NetWire, MT_Seats]

func uses() -> Array: return [MT_Player]


func enter(event: int) -> void:
	var command: Array = tables[MT_Command][event]
	if MT_ConsoleWire.handles(tables[MT_Usage][id], command[1]): call("run_" + command[1], command[0], command[2])

func say(client: int, text: String) -> void: MT_ConsoleWire.reply(tables[MT_ConsoleWire][id], client, text)


func run_peers(client: int, _words: Array) -> void:
	var seats: Dictionary = tables[MT_Seats][id]
	var lines: Array = []
	for peer in seats: lines.append("%d %s → %d" % [peer, tables[MT_Player][seats[peer]], seats[peer]])
	say(client, PoolStringArray(lines).join("\n") if not lines.empty() else "no peers")

func run_kick(client: int, words: Array) -> void:
	if words.empty() or not tables[MT_Seats][id].has(int(words[0])):
		say(client, "kick <peer>, peers %s" % [tables[MT_Seats][id].keys()])
		return
	var reason: String = MT_ConsoleWire.text(words, 1) if words.size() > 1 else "kicked"
	MT_NetWire.close(tables[MT_NetWire][id], int(words[0]), reason)
	say(client, "kick %s: %s" % [words[0], reason])

func run_say(client: int, words: Array) -> void:
	MT_NetWire.message(tables[MT_NetWire][id], MT_NetWire.EVERYONE, {"say": MT_ConsoleWire.text(words, 0)})
	say(client, "said")
