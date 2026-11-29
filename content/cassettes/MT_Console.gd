# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Console
extends Cassette

var wire: MT_ConsoleWire = MT_ConsoleWire.new([])


func pipeline(deck: Scheduler) -> void:
	deck.open(MT_ConsoleCommands, [wire])
	deck.open(MT_ConsoleSession, [wire, MT_Usage.new(MT_ConsoleSession.MANUAL)])
	deck.open(MT_ConsolePipeline, [wire, MT_Usage.new(MT_ConsolePipeline.MANUAL), MT_Deck.new(weakref(deck))])
	deck.open(MT_ConsoleLog, [wire])
