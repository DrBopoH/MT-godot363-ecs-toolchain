# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const FREECAM = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/freecam.blueprint")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const RATES: Array = [60, 30, 20]

var scheduler: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs
var rate: int = 0


func _ready() -> void:
	scheduler.include(Controls)
	inputs = MT_IntentInputs.new(scheduler, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
	scheduler.open(MT_Latch, [])
	scheduler.open(MT_RelativeEuler, [MT_Trigger.new(scheduler.intent("look")), MT_Sensitivity.new(0.005), MT_PitchLimits.new(Vector2(-86, 86))])
	scheduler.open(MT_DirectionFromIntents, [MT_Directions.new(scheduler.intent(["right", "left", "up", "down", "forward", "back"]))])
	scheduler.open(MT_LocalThrust, [])
	scheduler.open(MT_LinearMovement, [])
	scheduler.open(MT_DirectTranslator, [])
	scheduler.open(MT_DirectRotator, [])
	var camera: int = scheduler.composer.spawn(FREECAM)
	scheduler.composer.add(camera, Proxy.new($camera))
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	report()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.scancode:
			KEY_F1: get_tree().physics_interpolation = not get_tree().physics_interpolation
			KEY_F2:
				rate = (rate + 1)%RATES.size()
				Engine.iterations_per_second = RATES[rate]
			KEY_ESCAPE: Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)
		report()
	inputs.capture(event)

func report() -> void:
	$hud.text = "F1 interpolation: %s    F2 ticks: %d    Esc mouse" % ["on" if get_tree().physics_interpolation else "off", Engine.iterations_per_second]


func _physics_process(delta: float) -> void: scheduler.update(delta)
