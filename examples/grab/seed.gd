# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const Walk = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Walk.gd")

var scheduler: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs


func _ready() -> void:
	scheduler.include(Controls)
	inputs = MT_IntentInputs.new(scheduler, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
	scheduler.open(MT_Latch, [])
	scheduler.open(MT_RaycastPicker, [MT_Trigger.new(scheduler.intent("fire"))])
	scheduler.open(MT_CursorAnchor, [])
	scheduler.open(MT_SpringFollow, [MT_Strength.new(25.0)])
	scheduler.include(Walk)
	scheduler.open(MT_DirectTranslator, [])
	scheduler.composer.spawn([
		MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}),
		MT_Direction.new(Vector3.ZERO), MT_Speed.new(4.0), MT_Velocity.new(Vector3.ZERO),
		MT_Position.new($camera.translation), Proxy.new($camera), MT_Eye.new(true)
	])
	for body in $bodies.get_children(): scheduler.composer.spawn([Proxy.new(body)])

func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _physics_process(delta: float) -> void: scheduler.update(delta)
