# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const FREECAM = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/freecam.blueprint")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const RATES: Array = [60, 30, 20]

var scheduler: Scheduler = Scheduler.new(self)
var inputs: IntentInputs
var rate: int = 0


func _ready() -> void:
	scheduler.include(Controls)
	inputs = IntentInputs.new(scheduler, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
	scheduler.open(Latch, [])
	scheduler.open(RelativeEuler, [Trigger.new(scheduler.intent("look")), Sensitivity.new(0.005), PitchLimits.new(Vector2(-86, 86))])
	scheduler.open(DirectionFromIntents, [Directions.new(scheduler.intent(["right", "left", "up", "down", "forward", "back"]))])
	scheduler.open(LocalThrust, [])
	scheduler.open(LinearMovement, [])
	scheduler.open(DirectTranslator, [])
	scheduler.open(DirectRotator, [])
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
