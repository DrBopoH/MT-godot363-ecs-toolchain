# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_DirectThrust
extends MT_Thrust


func update(_delta: float) -> void:
	var directions: Array = tables[MT_Direction]
	var speeds: Array = tables[MT_Speed]
	var velocities: Array = tables[MT_Velocity]
	for subscriber in subscribers: velocities[subscriber] = directions[subscriber].normalized()*speeds[subscriber]
