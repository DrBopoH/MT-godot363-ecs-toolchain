# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const PILOT = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/pilot.blueprint")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const Walk = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Walk.gd")

var scheduler: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs


func _ready() -> void:
	scheduler.include(Controls)
	inputs = MT_IntentInputs.new(scheduler, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
	scheduler.open(MT_Latch, [])
	scheduler.include(Walk)
	scheduler.open(MT_DirectTranslator, [])
	var pilot: int = scheduler.composer.spawn(PILOT)
	scheduler.composer.add(pilot, Proxy.new($craft))

func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _physics_process(delta: float) -> void: scheduler.update(delta)
