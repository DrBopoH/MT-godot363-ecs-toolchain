# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ControlledTally
extends MT_Tally


func enter(entity: int) -> void: tables[MT_Seats][id][tables[MT_Controlled][entity]] = entity

func exit(entity: int) -> void: tables[MT_Seats][id].erase(tables[MT_Controlled][entity])
