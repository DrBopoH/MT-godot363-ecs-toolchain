# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_WanderPilot
extends MT_Autopilot


func update(delta: float) -> void:
	var moves: Array = tables[MT_Moves][id]
	var rng: RandomNumberGenerator = tables[MT_Rng][id]
	for subscriber in subscribers:
		tables[MT_Countdown][subscriber]-= delta
		if tables[MT_Countdown][subscriber] > 0.0: continue
		tables[MT_Countdown][subscriber] = tables[MT_Interval][id]*rng.randf_range(0.5, 1.5)
		var channel: int = tables[MT_Controlled][subscriber]
		for move in moves:
			if tables[MT_Held][subscriber] & (1 << move): requests.inputs.append([channel, move, false])
		if rng.randf() < 0.7: requests.inputs.append([channel, moves[0], true])
		if rng.randf() < 0.5: requests.inputs.append([channel, moves[1 + rng.randi()%2], true])
		if rng.randf() < 0.3: requests.inputs.append([channel, moves[3], true])
