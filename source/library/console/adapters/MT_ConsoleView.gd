# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleView
extends VBoxContainer

const CLIENT: int = -1

var wire: Array
var history: RichTextLabel = RichTextLabel.new()
var line: LineEdit = LineEdit.new()
var said: Array = []
var back: int = 0


func _init(_wire: Array) -> void:
	wire = MT_ConsoleWire.fill(_wire)
	wire[MT_ConsoleWire.CLIENTS][CLIENT] = true
	history.scroll_following = true
	history.size_flags_vertical = SIZE_EXPAND_FILL
	history.selection_enabled = true
	line.placeholder_text = "help"
	line.connect("text_entered", self, "entered")
	line.connect("gui_input", self, "recall")
	add_child(history)
	add_child(line)


func pump() -> void:
	var others: Array = []
	for message in wire[MT_ConsoleWire.OUTBOX]:
		if message[0] != CLIENT: others.append(message)
		elif message[1] == null: hide()
		else: history.add_text(message[1] + "\n")
	wire[MT_ConsoleWire.OUTBOX] = others

func entered(text: String) -> void:
	line.clear()
	if text.strip_edges().empty(): return
	said.append(text)
	back = said.size()
	history.add_text("> %s\n" % text)
	wire[MT_ConsoleWire.INBOX].append([CLIENT, text])

func recall(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed: return
	if event.scancode == KEY_TAB:
		hide()
		line.release_focus()
		line.accept_event()
		return
	if said.empty(): return
	if event.scancode == KEY_UP: back = max(back - 1, 0)
	elif event.scancode == KEY_DOWN: back = min(back + 1, said.size())
	else: return
	line.text = said[back] if back < said.size() else ""
	line.caret_position = line.text.length()
	line.accept_event()
