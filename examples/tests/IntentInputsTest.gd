# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

const DEFAULTS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const INTENTS: Dictionary = {"forward": 0, "back": 1, "left": 2, "right": 3, "fire": 4, "aim": 5, "look": 6, "up": 7, "down": 8, "closer": 9, "farther": 10}
const USER: String = "user://tests/bindings.blueprint"

class Test_Recorder:
	extends Scheduler
	var heard: Array = []
	func input(channel: int, intent: int, value) -> void: heard.append([channel, intent, value])


func press(inputs: MT_IntentInputs, scancode: int) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.scancode = scancode
	key.pressed = true
	inputs.capture(key)

func click(inputs: MT_IntentInputs, button: int) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	inputs.capture(event)




func test_one_stream_becomes_intents() -> bool:
	Directory.new().remove(USER)
	var recorder: Test_Recorder = Test_Recorder.new()
	var inputs: MT_IntentInputs = MT_IntentInputs.new(recorder, INTENTS, DEFAULTS, USER, 3)
	press(inputs, KEY_W)
	press(inputs, KEY_UP)
	var echo: InputEventKey = InputEventKey.new()
	echo.scancode = KEY_W
	echo.pressed = true
	echo.echo = true
	inputs.capture(echo)
	click(inputs, BUTTON_LEFT)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = Vector2(3, -1)
	inputs.capture(motion)
	press(inputs, KEY_Z)
	return recorder.heard == [[3, 0, true], [3, 0, true], [3, 4, true], [3, 6, Vector2(3, -1)]]

func test_user_layer_overrides_one_intent() -> bool:
	var user: MT_Blueprint = MT_Blueprint.new()
	user.carriers = [MT_Bindings.new({"fire": ["Space"]})]
	ResourceSaver.save(USER, user)
	var recorder: Test_Recorder = Test_Recorder.new()
	var inputs: MT_IntentInputs = MT_IntentInputs.new(recorder, INTENTS, DEFAULTS, USER)
	click(inputs, BUTTON_LEFT)
	press(inputs, KEY_SPACE)
	press(inputs, KEY_S)
	Directory.new().remove(USER)
	return recorder.heard == [[0, 4, true], [0, 1, true]]

func test_input_queues_intents_for_the_tick() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.input(0, 6, true)
	scheduler.input(2, 1, Vector2(1, 0))
	return scheduler.composer.requests.inputs == [[0, 6, true], [2, 1, Vector2(1, 0)]]

func test_blueprint_writes_and_reads_back() -> bool:
	var path: String = "user://tests/roundtrip.blueprint"
	var written: MT_Blueprint = MT_Blueprint.new()
	written.carriers = [MT_Position.new(Vector3(1, 2, 3)), MT_Lifetime.new(0.5), MT_Target.new(7), MT_Scene.new(preload("res://addons/MT-godot363-ecs-toolchain/examples/dispenser/crate.tscn"))]
	ResourceSaver.save(path, written)
	var read: MT_Blueprint = ResourceLoader.load(path, "", true)
	var values: Array = []
	for carrier in read: values.append(carrier.value)
	Directory.new().remove(path)
	return values[0] == Vector3(1, 2, 3) and values[1] == 0.5 and values[2] == 7 and values[3].resource_path.ends_with("crate.tscn")


func finger(inputs: MT_IntentInputs, index: int, at: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	inputs.capture(event)

func slide(inputs: MT_IntentInputs, index: int, at: Vector2, relative: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = at
	event.relative = relative
	inputs.capture(event)

func touchscreen() -> Array:
	var recorder: Test_Recorder = Test_Recorder.new()
	var inputs: MT_IntentInputs = MT_IntentInputs.new(recorder, INTENTS, DEFAULTS, "user://tests/none.blueprint")
	inputs.screen = Vector2(1000, 500)
	return [recorder, inputs]

func test_touch_button_presses_while_held() -> bool:
	var pair: Array = touchscreen()
	finger(pair[1], 0, Vector2(950, 450), true)
	finger(pair[1], 0, Vector2(950, 450), false)
	return pair[0].heard == [[0, 4, true], [0, 4, false]]

func test_touch_stick_presses_by_direction() -> bool:
	var pair: Array = touchscreen()
	finger(pair[1], 1, Vector2(100, 400), true)
	slide(pair[1], 1, Vector2(100, 360), Vector2(0, -40))
	slide(pair[1], 1, Vector2(140, 360), Vector2(40, 0))
	slide(pair[1], 1, Vector2(100, 400), Vector2(-40, 40))
	finger(pair[1], 1, Vector2(100, 400), false)
	return pair[0].heard == [[0, 0, true], [0, 3, true], [0, 0, false], [0, 3, false]]

func test_touch_drag_gives_look_motion() -> bool:
	var pair: Array = touchscreen()
	finger(pair[1], 2, Vector2(800, 100), true)
	slide(pair[1], 2, Vector2(810, 95), Vector2(10, -5))
	return pair[0].heard == [[0, 6, Vector2(10, -5)]]

func test_two_fingers_keep_their_zones() -> bool:
	var pair: Array = touchscreen()
	finger(pair[1], 0, Vector2(100, 400), true)
	finger(pair[1], 1, Vector2(800, 100), true)
	slide(pair[1], 0, Vector2(100, 350), Vector2(0, -50))
	slide(pair[1], 1, Vector2(100, 350), Vector2(5, 0))
	finger(pair[1], 0, Vector2(100, 350), false)
	return pair[0].heard == [[0, 0, true], [0, 6, Vector2(5, 0)], [0, 0, false]]

func test_emulated_mouse_counts_only_in_point_zone() -> bool:
	var pair: Array = touchscreen()
	for at in [Vector2(950, 450), Vector2(500, 100)]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.device = MT_IntentInputs.TOUCH_MOUSE
		event.button_index = BUTTON_LEFT
		event.pressed = true
		event.position = at
		pair[1].capture(event)
	return pair[0].heard == [[0, 4, true]]

func test_inputs_reach_every_sink() -> bool:
	var one: Test_Recorder = Test_Recorder.new()
	var two: Test_Recorder = Test_Recorder.new()
	var inputs: MT_IntentInputs = MT_IntentInputs.new([one, two], INTENTS, DEFAULTS, "user://tests/none.blueprint")
	click(inputs, BUTTON_LEFT)
	inputs.push(7, true)
	return one.heard == two.heard and one.heard.size() == 2

func test_chords_bind_modifiers() -> bool:
	return MT_IntentInputs.chord("Control+Z") == KEY_MASK_CTRL | KEY_Z and MT_IntentInputs.chord("Shift+Control+Z") == KEY_MASK_SHIFT | KEY_MASK_CTRL | KEY_Z and MT_IntentInputs.chord("W") == KEY_W
