# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name ControlledSeats
extends Seatkeeping


func enter(entity: int) -> void: tables[Seats][id][tables[Controlled][entity]] = entity

func exit(entity: int) -> void: tables[Seats][id].erase(tables[Controlled][entity])
