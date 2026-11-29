# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name ChaseCamera
extends Cassette


func drivers(deck: Scheduler) -> void:
	deck.open(ScrollStep, [Intents.new(deck.intent(["closer", "farther"]))])
	deck.open(ExponentialStep, [Step.new(0.15), Subject.new(Distance)])
	deck.open(OrbitLever, [])
	deck.open(RaycastClamp, [Offset.new(Vector3(0, 0.2, 0.3))])
