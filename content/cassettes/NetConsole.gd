# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetConsole
extends Cassette


func pipeline(deck: Scheduler) -> void:
	deck.include(Console)
	deck.open(ConsoleNet, [ConsoleWire.new(deck.find(ConsoleWire)), Usage.new(ConsoleNet.MANUAL), NetWire.new(deck.find(NetWire)), Seats.new(deck.find(Seats))])
