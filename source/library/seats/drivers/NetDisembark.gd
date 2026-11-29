# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetDisembark
extends Disembarkation


func enter(event: int) -> void:
	var seats: Dictionary = tables[Seats][id]
	var peer: int = tables[NetLeft][event][0]
	if seats.has(peer): requests.dying.append(seats[peer])
