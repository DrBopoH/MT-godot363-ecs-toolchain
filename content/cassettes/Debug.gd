# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Debug
extends Cassette


func pipeline(deck: Scheduler) -> void:
	deck.include(Console)
	deck.open(ConsoleDebug, [ConsoleWire.new(deck.find(ConsoleWire)), Usage.new(ConsoleDebug.MANUAL), Deck.new(weakref(deck))])
