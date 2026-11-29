# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name ConsoleCommands
extends Interpretation


func update(_delta: float) -> void:
	var inbox: Array = tables[ConsoleWire][id][ConsoleWire.INBOX]
	for entry in inbox:
		var words: Array = Array(entry[1].split(" ", false))
		var name: String = words.pop_front()
		requests.spawning.append([Command.new([entry[0], name, words, entry[1]]), Transient.new(true)])
	inbox.clear()
