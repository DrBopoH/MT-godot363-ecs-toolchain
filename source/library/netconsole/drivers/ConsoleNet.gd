# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name ConsoleNet
extends Functor

const MANUAL: Array = [
	["peers", "peers", "connected players and their avatars"],
	["kick", "kick <peer> [reason]", "close one guest"],
	["say", "say <text>", "a message to every guest"]
]


func needs() -> Array: return [Command]

func owns() -> Array: return [ConsoleWire, Usage, NetWire, Seats]

func uses() -> Array: return [Player]


func enter(event: int) -> void:
	var command: Array = tables[Command][event]
	if ConsoleWire.handles(tables[Usage][id], command[1]): call("run_" + command[1], command[0], command[2])

func say(client: int, text: String) -> void: ConsoleWire.reply(tables[ConsoleWire][id], client, text)


func run_peers(client: int, _words: Array) -> void:
	var seats: Dictionary = tables[Seats][id]
	var lines: Array = []
	for peer in seats: lines.append("%d %s → %d" % [peer, tables[Player][seats[peer]], seats[peer]])
	say(client, PoolStringArray(lines).join("\n") if not lines.empty() else "no peers")

func run_kick(client: int, words: Array) -> void:
	if words.empty() or not tables[Seats][id].has(int(words[0])):
		say(client, "kick <peer>, peers %s" % [tables[Seats][id].keys()])
		return
	var reason: String = ConsoleWire.text(words, 1) if words.size() > 1 else "kicked"
	NetWire.close(tables[NetWire][id], int(words[0]), reason)
	say(client, "kick %s: %s" % [words[0], reason])

func run_say(client: int, words: Array) -> void:
	NetWire.message(tables[NetWire][id], NetWire.EVERYONE, {"say": ConsoleWire.text(words, 0)})
	say(client, "said")
