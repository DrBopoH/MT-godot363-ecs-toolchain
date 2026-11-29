# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Console
extends Cassette

var wire: ConsoleWire = ConsoleWire.new([])


func pipeline(deck: Scheduler) -> void:
	deck.open(ConsoleCommands, [wire])
	deck.open(ConsoleSession, [wire, Usage.new(ConsoleSession.MANUAL)])
	deck.open(ConsolePipeline, [wire, Usage.new(ConsolePipeline.MANUAL), Deck.new(weakref(deck))])
	deck.open(ConsoleLog, [wire])
