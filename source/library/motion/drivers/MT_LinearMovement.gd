# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_LinearMovement
extends MT_Movement


func update(delta: float) -> void:
	var positions: Array = tables[MT_Position]
	var velocities: Array = tables[MT_Velocity]
	for subscriber in subscribers: positions[subscriber]+= velocities[subscriber]*delta
