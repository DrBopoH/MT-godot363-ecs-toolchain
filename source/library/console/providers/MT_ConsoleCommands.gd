# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleCommands
extends MT_Interpretation


func update(_delta: float) -> void:
	var inbox: Array = tables[MT_ConsoleWire][id][MT_ConsoleWire.INBOX]
	for entry in inbox:
		var words: Array = Array(entry[1].split(" ", false))
		var name: String = words.pop_front()
		requests.spawning.append([MT_Command.new([entry[0], name, words, entry[1]]), Transient.new(true)])
	inbox.clear()
