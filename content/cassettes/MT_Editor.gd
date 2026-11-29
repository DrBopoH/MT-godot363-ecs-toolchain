# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Editor
extends Cassette

const CAMERA = preload("res://addons/MT-godot363-ecs-toolchain/content/scenes/editor_camera.tscn")

var step: MT_Step = MT_Step.new(0.25)
var margin: MT_Distance = MT_Distance.new(0.1)
var limits: MT_Range = MT_Range.new(Vector2(0.5, 40))
var distance: MT_Distance = MT_Distance.new(5.0)
var turn: MT_Orientation = MT_Orientation.new(Vector3(-0.5, 0.6, 0))


func pipeline(deck: Scheduler) -> void:
	.pipeline(deck)
	var anchor: int = deck.composer.spawn(controls() + [MT_Position.new(Vector3.ZERO), turn])
	deck.composer.spawn(controls() + [MT_Increments.new(0), limits, distance, MT_Offset.new(Vector3(0, 0, 1)), MT_Target.new(anchor), MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3.ZERO), MT_Scene.new(CAMERA)])

func controls() -> Array: return [MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({})]

func providers(deck: Scheduler) -> void:
	deck.declare(["orbit", "grip", "closer", "farther", "add", "remove", "undo", "redo", "again", "console", "tab1", "tab2", "tab3", "tab4", "tab5", "tab6", "tab7", "tab8", "tab9"])
	deck.open(MT_Latch, [])
	deck.open(MT_VoxelBrush, [MT_Intents.new(deck.intent(["add", "remove"])), step, MT_Symmetry.new(Vector3.ZERO), MT_Tool.new(MT_VoxelBrush.NONE)])

func drivers(deck: Scheduler) -> void:
	deck.open(MT_Snapshots, [MT_Intents.new(deck.intent(["undo", "redo", "again"])), MT_Deck.new(weakref(deck))])
	deck.open(MT_RelativeEuler, [MT_Trigger.new(deck.intent("orbit")), MT_Sensitivity.new(0.006), MT_PitchLimits.new(Vector2(-89, 89)), MT_Mask.new(deck.mask(["grip"]))])
	deck.include(MT_ChaseCamera)

func actuators(deck: Scheduler) -> void:
	deck.open(MT_Instancer, [])
	deck.open(MT_VoxelMesh, [margin, step])
	deck.open(MT_MeshSkin, [])
	deck.open(MT_DirectTranslator, [])
	deck.open(MT_DirectRotator, [])
	deck.include(MT_Debug)
	deck.open(OneTick, [])
