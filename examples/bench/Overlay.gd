# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends CanvasLayer

const COLORS: Array = [Color(1, 1, 1), Color(1, 0.85, 0.3), Color(1, 0.35, 0.3)]
const LINES: int = 12
const LIFE: int = 10000

var box: VBoxContainer


func _init() -> void:
	layer = 5
	box = VBoxContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.margin_left = 12.0
	box.margin_right = 900.0
	box.margin_bottom = -12.0
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.alignment = BoxContainer.ALIGN_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


func show_line(entry: Array) -> void:
	var label: Label = Label.new()
	label.text = entry[2]
	label.autowrap = true
	label.add_color_override("font_color", COLORS[entry[1]])
	label.add_color_override("font_color_shadow", Color(0, 0, 0, 0.8))
	label.set_meta("born", OS.get_ticks_msec())
	box.add_child(label)
	while box.get_child_count() > LINES: box.get_child(0).free()

func _process(_delta: float) -> void:
	var now: int = OS.get_ticks_msec()
	for label in box.get_children():
		var age: int = now - label.get_meta("born")
		label.modulate.a = clamp((LIFE - age)/1000.0, 0.0, 1.0)
		if age > LIFE: label.queue_free()
