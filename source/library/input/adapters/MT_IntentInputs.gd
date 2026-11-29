# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_IntentInputs
extends Reference

const TOUCH_MOUSE: int = -1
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

var sinks: Array
var bindings: Dictionary = {}
var keys_of: Dictionary = {}
var channel: int
var zones: Array = []
var screen: Vector2 = OS.window_size
var claims: Dictionary = {}
var origins: Dictionary = {}
var pushed: Dictionary = {}


func _init(_sink, intents: Dictionary, defaults: MT_Blueprint, overrides: String, _channel: int = 0) -> void:
	sinks = _sink if typeof(_sink) == TYPE_ARRAY else [_sink]
	channel = _channel
	var keys: Dictionary = layer(defaults)
	if ResourceLoader.exists(overrides):
		var user: Dictionary = layer(ResourceLoader.load(overrides, "", true))
		for intent in user: keys[intent] = user[intent]
	for intent in keys:
		for key in keys[intent]:
			var code: int = MOUSE[key] if MOUSE.has(key) else chord(key)
			bindings[code] = bindings.get(code, []) + [intents[intent]]
			if not MOUSE.has(key):
				var base: int = code & KEY_CODE_MASK
				keys_of[base] = keys_of.get(base, []) + [intents[intent]]
	for carrier in defaults:
		if not carrier is MT_Zones: continue
		for zone in carrier.value:
			var numbers: Array = []
			for intent in zone.intents: numbers.append(intents[intent])
			var rect: Array = zone.rect
			zones.append({"kind": zone.kind, "rect": Rect2(rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1]), "intents": numbers})

static func chord(name: String) -> int:
	var parts: PoolStringArray = name.split("+")
	var made: int = OS.find_scancode_from_string(parts[parts.size() - 1])
	for i in parts.size() - 1: made|= {"Shift": KEY_MASK_SHIFT, "Alt": KEY_MASK_ALT, "Control": KEY_MASK_CTRL, "Ctrl": KEY_MASK_CTRL, "Meta": KEY_MASK_META}.get(parts[i], 0)
	return made

func layer(blueprint: MT_Blueprint) -> Dictionary:
	for carrier in blueprint:
		if carrier is MT_Bindings: return carrier.value.duplicate()
	return {}


func capture(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == TOUCH_MOUSE and zone_at(event.position).get("kind") != "point": return
	if event is InputEventMouseMotion:
		for intent in bindings.get(MOTION, []): push(intent, event.relative)
	elif event is InputEventKey and not event.echo:
		if not event.pressed:
			for intent in keys_of.get(event.scancode, []): push(intent, false)
			return
		var chord: int = event.get_scancode_with_modifiers()
		for intent in bindings.get(chord, []): push(intent, true)
		if chord != event.scancode:
			for intent in bindings.get(event.scancode, []): push(intent, true)
	elif event is InputEventMouseButton:
		for intent in bindings.get(event.button_index, []): push(intent, event.pressed)
	elif event is InputEventScreenTouch:
		if event.pressed: touch(event.index, event.position)
		elif claims.has(event.index): lift(event.index)
	elif event is InputEventScreenDrag and claims.has(event.index):
		drag(event.index, event.position, event.relative)


func zone_at(position: Vector2) -> Dictionary:
	for zone in zones:
		if zone.rect.has_point(position/screen): return zone
	return {}

func touch(index: int, position: Vector2) -> void:
	var zone: Dictionary = zone_at(position)
	if zone.empty(): return
	claims[index] = zone
	origins[index] = position
	pushed[index] = {}
	if zone.kind == "button":
		for intent in zone.intents: push(intent, true)

func lift(index: int) -> void:
	var zone: Dictionary = claims[index]
	match zone.kind:
		"button":
			for intent in zone.intents: push(intent, false)
		"stick":
			for intent in pushed[index]: push(intent, false)
	claims.erase(index)
	origins.erase(index)
	pushed.erase(index)

func drag(index: int, position: Vector2, relative: Vector2) -> void:
	var zone: Dictionary = claims[index]
	match zone.kind:
		"drag":
			for intent in zone.intents: push(intent, relative)
		"stick": steer(index, zone.intents, (position - origins[index])/(min(screen.x, screen.y)*RADIUS))

func steer(index: int, intents: Array, stick: Vector2) -> void:
	var wanted: Array = [stick.y < -DEADZONE, stick.y > DEADZONE, stick.x < -DEADZONE, stick.x > DEADZONE]
	for i in intents.size():
		if wanted[i] == pushed[index].has(intents[i]): continue
		if wanted[i]: pushed[index][intents[i]] = true
		else: pushed[index].erase(intents[i])
		push(intents[i], wanted[i])

func push(intent: int, value) -> void:
	for sink in sinks: sink.input(channel, intent, value)
