# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")

var deck: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs


func _ready() -> void:
	deck.include(Controls)
	inputs = MT_IntentInputs.new(deck, deck.intents, BINDINGS, "user://settings/bindings.blueprint")
	deck.open(MT_Latch, [])
	deck.open(MT_RelativeEuler, [MT_Trigger.new(deck.intent("look")), MT_Sensitivity.new(0.005), MT_PitchLimits.new(Vector2(0, 0))])
	deck.open(MT_DirectionFromIntents, [MT_Directions.new(deck.intent(["right", "left", "up", "down", "forward", "back"]))])
	deck.open(MT_LocalThrust, [])
	deck.open(MT_LinearMovement, [])
	deck.include(MT_ChaseCamera)
	deck.open(MT_DirectTranslator, [])
	deck.open(MT_DirectRotator, [])
	var pilot: int = deck.composer.spawn(controls() + [MT_Direction.new(Vector3.ZERO), MT_Speed.new(5.0), MT_Velocity.new(Vector3.ZERO), MT_Position.new(Vector3(0, 0.5, 0)), MT_Orientation.new(Vector3.ZERO), Proxy.new($pilot)])
	deck.composer.spawn(controls() + [MT_Increments.new(0), MT_Range.new(Vector2(2, 15)), MT_Distance.new(6.0), MT_Offset.new(Vector3(0, 0.4, 1)), MT_Target.new(pilot), MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3.ZERO), Proxy.new($camera)])
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	$hud.text = "WASD walk, mouse look, wheel distance, Esc mouse"


func controls() -> Array: return [MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({})]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.scancode == KEY_ESCAPE: Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)
	inputs.capture(event)

func _physics_process(delta: float) -> void: deck.update(delta)
