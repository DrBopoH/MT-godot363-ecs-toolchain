# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleLog
extends Functor

const LEVELS: Array = ["INFO", "WARN", "ERROR"]


func needs() -> Array: return [MT_Note]

func owns() -> Array: return [MT_ConsoleWire]


func enter(entity: int) -> void:
	var note: Array = tables[MT_Note][entity]
	var wire: Array = tables[MT_ConsoleWire][id]
	for client in wire[MT_ConsoleWire.LOGS]:
		if note[0] >= wire[MT_ConsoleWire.LOGS][client]: MT_ConsoleWire.reply(wire, client, "%s %s" % [LEVELS[note[0]], note[1]])
