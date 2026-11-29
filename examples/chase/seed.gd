# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")

var deck: Scheduler = Scheduler.new(self)
var inputs: IntentInputs


func _ready() -> void:
	deck.include(Controls)
	inputs = IntentInputs.new(deck, deck.intents, BINDINGS, "user://settings/bindings.blueprint")
	deck.open(Latch, [])
	deck.open(RelativeEuler, [Trigger.new(deck.intent("look")), Sensitivity.new(0.005), PitchLimits.new(Vector2(0, 0))])
	deck.open(DirectionFromIntents, [Directions.new(deck.intent(["right", "left", "up", "down", "forward", "back"]))])
	deck.open(LocalThrust, [])
	deck.open(LinearMovement, [])
	deck.include(ChaseCamera)
	deck.open(DirectTranslator, [])
	deck.open(DirectRotator, [])
	var pilot: int = deck.composer.spawn(controls() + [Direction.new(Vector3.ZERO), Speed.new(5.0), Velocity.new(Vector3.ZERO), Position.new(Vector3(0, 0.5, 0)), Orientation.new(Vector3.ZERO), Proxy.new($pilot)])
	deck.composer.spawn(controls() + [Increments.new(0), Bounds.new(Vector2(2, 15)), Distance.new(6.0), Offset.new(Vector3(0, 0.4, 1)), Target.new(pilot), Position.new(Vector3.ZERO), Orientation.new(Vector3.ZERO), Proxy.new($camera)])
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	$hud.text = "WASD walk, mouse look, wheel distance, Esc mouse"


func controls() -> Array: return [Controlled.new(0), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({})]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.scancode == KEY_ESCAPE: Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)
	inputs.capture(event)

func _physics_process(delta: float) -> void: deck.update(delta)
