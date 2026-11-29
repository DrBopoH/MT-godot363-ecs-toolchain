# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Editor
extends Cassette


func providers(deck: Scheduler) -> void:
	deck.declare(["orbit", "closer", "farther", "add", "remove"])
	deck.open(MT_Latch, [])
	deck.open(MT_VoxelBrush, [MT_Intents.new(deck.intent(["add", "remove"])), MT_Step.new(MT_Workbench.STEP), MT_Symmetry.new(Vector3.ZERO), MT_Tool.new(MT_VoxelBrush.NONE)])

func drivers(deck: Scheduler) -> void:
	deck.open(MT_RelativeEuler, [MT_Trigger.new(deck.intent("orbit")), MT_Sensitivity.new(0.006), MT_PitchLimits.new(Vector2(-89, 89))])
	deck.include(MT_ChaseCamera)

func actuators(deck: Scheduler) -> void:
	deck.open(MT_VoxelMesh, [MT_Distance.new(0.1), MT_Step.new(MT_Workbench.STEP)])
	deck.open(MT_MeshSkin, [])
	deck.open(MT_DirectTranslator, [])
	deck.open(MT_DirectRotator, [])
	deck.include(MT_Debug)
	deck.open(OneTick, [])
