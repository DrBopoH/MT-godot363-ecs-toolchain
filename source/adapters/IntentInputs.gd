# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name IntentInputs
extends Reference

const MOTION: int = -1
const MOUSE: Dictionary = {
	"Mouse_L": BUTTON_LEFT,
	"Mouse_R": BUTTON_RIGHT,
	"Mouse_M": BUTTON_MIDDLE,
	"Wheel_Up": BUTTON_WHEEL_UP,
	"Wheel_Down": BUTTON_WHEEL_DOWN,
	"Motion": MOTION
}

const DEADZONE: float = 0.3
const RADIUS: float = 0.1

var sink: Object
var bindings: Dictionary = {}
var channel: int
var zones: Array = []
var screen: Vector2 = OS.window_size
var claims: Dictionary = {}
var origins: Dictionary = {}
var pushed: Dictionary = {}


func _init(_sink: Object, intents: Dictionary, defaults: Blueprint, overrides: String, _channel: int = 0) -> void:
	sink = _sink
	channel = _channel
	var keys: Dictionary = layer(defaults)
	if ResourceLoader.exists(overrides):
		var user: Dictionary = layer(ResourceLoader.load(overrides, "", true))
		for intent in user: keys[intent] = user[intent]
	for intent in keys:
		for key in keys[intent]:
			var code: int = MOUSE[key] if MOUSE.has(key) else OS.find_scancode_from_string(key)
			bindings[code] = bindings.get(code, []) + [intents[intent]]
	for carrier in defaults:
		if not carrier is Zones: continue
		for zone in carrier.value:
			var numbers: Array = []
			for intent in zone.intents: numbers.append(intents[intent])
			var rect: Array = zone.rect
			zones.append({"kind": zone.kind, "rect": Rect2(rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1]), "intents": numbers})

func layer(blueprint: Blueprint) -> Dictionary:
	for carrier in blueprint:
		if carrier is Bindings: return carrier.value.duplicate()
	return {}


func capture(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		for intent in bindings.get(MOTION, []): sink.input(channel, intent, event.relative)
	elif (event is InputEventKey and not event.echo) or event is InputEventMouseButton:
		var code: int = event.button_index if event is InputEventMouseButton else event.scancode
		for intent in bindings.get(code, []): sink.input(channel, intent, event.pressed)
	elif event is InputEventScreenTouch:
		if event.pressed: touch(event.index, event.position)
		elif claims.has(event.index): lift(event.index, event.position)
	elif event is InputEventScreenDrag and claims.has(event.index):
		drag(event.index, event.position, event.relative)


func touch(index: int, position: Vector2) -> void:
	for zone in zones:
		if not zone.rect.has_point(position/screen): continue
		claims[index] = zone
		origins[index] = position
		pushed[index] = {}
		match zone.kind:
			"button":
				for intent in zone.intents: sink.input(channel, intent, true)
			"point": point(position, true)
		return

func lift(index: int, position: Vector2) -> void:
	var zone: Dictionary = claims[index]
	match zone.kind:
		"button":
			for intent in zone.intents: sink.input(channel, intent, false)
		"stick":
			for intent in pushed[index]: sink.input(channel, intent, false)
		"point": point(position, false)
	claims.erase(index)
	origins.erase(index)
	pushed.erase(index)

func drag(index: int, position: Vector2, relative: Vector2) -> void:
	var zone: Dictionary = claims[index]
	match zone.kind:
		"drag":
			for intent in zone.intents: sink.input(channel, intent, relative)
		"stick": steer(index, zone.intents, (position - origins[index])/(min(screen.x, screen.y)*RADIUS))
		"point":
			var motion: InputEventMouseMotion = InputEventMouseMotion.new()
			motion.position = position
			motion.global_position = position
			motion.relative = relative
			Input.parse_input_event(motion)

func steer(index: int, intents: Array, stick: Vector2) -> void:
	var wanted: Array = [stick.y < -DEADZONE, stick.y > DEADZONE, stick.x < -DEADZONE, stick.x > DEADZONE]
	for i in intents.size():
		if wanted[i] == pushed[index].has(intents[i]): continue
		if wanted[i]: pushed[index][intents[i]] = true
		else: pushed[index].erase(intents[i])
		sink.input(channel, intents[i], wanted[i])

func point(position: Vector2, pressed: bool) -> void:
	var button: InputEventMouseButton = InputEventMouseButton.new()
	button.button_index = BUTTON_LEFT
	button.pressed = pressed
	button.position = position
	button.global_position = position
	Input.parse_input_event(button)
