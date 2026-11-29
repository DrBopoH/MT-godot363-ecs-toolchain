# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ChaseCamera
extends Cassette


func drivers(deck: Scheduler) -> void:
	deck.open(MT_ScrollStep, [MT_Intents.new(deck.intent(["closer", "farther"]))])
	deck.open(MT_ExponentialStep, [MT_Step.new(0.15), MT_Subject.new(MT_Distance)])
	deck.open(MT_OrbitLever, [])
	deck.open(MT_RaycastClamp, [MT_Offset.new(Vector3(0, 0.2, 0.3))])
