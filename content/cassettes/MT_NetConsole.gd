# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetConsole
extends Cassette


func pipeline(deck: Scheduler) -> void:
	deck.include(MT_Console)
	deck.open(MT_ConsoleNet, [MT_ConsoleWire.new(deck.find(MT_ConsoleWire)), MT_Usage.new(MT_ConsoleNet.MANUAL), MT_NetWire.new(deck.find(MT_NetWire)), MT_Seats.new(deck.find(MT_Seats))])
