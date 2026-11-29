# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_AnchorFollow
extends MT_Attachment


func update(_delta: float) -> void:
	var positions: Array = tables[MT_Position]
	var targets: Array = tables[MT_Target]
	var offsets: Array = tables[MT_Offset]
	for subscriber in subscribers: positions[subscriber] = positions[targets[subscriber]] + offsets[subscriber]
