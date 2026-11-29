# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Debug
extends Cassette


func pipeline(deck: Scheduler) -> void:
	deck.include(MT_Console)
	deck.open(MT_ConsoleDebug, [MT_ConsoleWire.new(deck.find(MT_ConsoleWire)), MT_Usage.new(MT_ConsoleDebug.MANUAL), MT_Deck.new(weakref(deck))])
