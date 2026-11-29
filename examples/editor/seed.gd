# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/editor.blueprint")

var deck: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs
var view: MT_EditorView


func _ready() -> void:
	deck.include(MT_Editor)
	view = MT_EditorView.new(deck)
	inputs = MT_IntentInputs.new([deck, view], deck.intents, BINDINGS, "user://settings/editor.blueprint")
	$ui.add_child(view)


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _physics_process(delta: float) -> void:
	view.pump()
	deck.update(delta)
	view.tick(delta)
