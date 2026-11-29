# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Periodic
extends MT_Emission


func update(delta: float) -> void:
	tables[MT_Countdown][id]-= delta
	if tables[MT_Countdown][id] > 0.0: return
	tables[MT_Countdown][id]+= tables[MT_Interval][id]
	requests.spawning.append(MT_Template.instance(tables[MT_Template][id]))
