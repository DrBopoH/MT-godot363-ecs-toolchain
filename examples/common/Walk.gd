# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Cassette


func pipeline(deck: Scheduler) -> void:
	deck.open(MT_DirectionFromIntents, [MT_Directions.new(deck.intent(["right", "left", "up", "down", "forward", "back"]))])
	deck.open(MT_DirectThrust, [])
	deck.open(MT_LinearMovement, [])
