# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name ConsoleLog
extends Functor

const LEVELS: Array = ["INFO", "WARN", "ERROR"]


func needs() -> Array: return [Note]

func owns() -> Array: return [ConsoleWire]


func enter(entity: int) -> void:
	var note: Array = tables[Note][entity]
	var wire: Array = tables[ConsoleWire][id]
	for client in wire[ConsoleWire.LOGS]:
		if note[0] >= wire[ConsoleWire.LOGS][client]: ConsoleWire.reply(wire, client, "%s %s" % [LEVELS[note[0]], note[1]])
