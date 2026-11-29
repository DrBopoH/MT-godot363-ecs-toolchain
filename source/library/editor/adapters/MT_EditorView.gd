# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_EditorView
extends Control

const HINT: String = "Select MT_Cells or MT_Pins above: LMB adds, RMB removes, drag fills a box · wheel distance, hold wheel to orbit · Ctrl+Z / Ctrl+Shift+Z · Tab console · Alt+N tab"

var intents: Dictionary

var bench: MT_Workbench
var console: MT_ConsoleView
var inspector: MT_Inspector
var content: MT_ContentTree
var bar: Tabs = Tabs.new()


func _init(deck: Scheduler, root: String = "res://") -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = MOUSE_FILTER_IGNORE
	bench = MT_Workbench.new(deck)
	intents = deck.intents
	console = MT_ConsoleView.new(deck.find(MT_ConsoleWire))
	console.anchor_bottom = 1.0
	console.margin_top = 36
	console.margin_right = 420
	console.hide()
	add_child(console)
	bar.anchor_right = 1.0
	bar.margin_right = -380
	bar.tab_close_display_policy = Tabs.CLOSE_BUTTON_SHOW_ACTIVE_ONLY
	bar.connect("tab_changed", bench, "focus")
	bar.connect("tab_close", self, "close")
	add_child(bar)
	var add: Button = Button.new()
	add.text = "+"
	add.anchor_left = 1.0
	add.anchor_right = 1.0
	add.margin_left = -376
	add.margin_right = -344
	add.connect("pressed", bench, "create")
	add_child(add)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.margin_left = -340
	var side: TabContainer = TabContainer.new()
	side.size_flags_vertical = SIZE_EXPAND_FILL
	inspector = MT_Inspector.new(bench)
	inspector.name = "Entity"
	content = MT_ContentTree.new(root)
	content.name = "Content"
	content.connect("chosen", bench, "choose")
	bench.connect("assigned", inspector, "assign")
	bench.connect("focused", self, "retab")
	side.add_child(inspector)
	side.add_child(content)
	var hint: Label = Label.new()
	hint.autowrap = true
	hint.text = HINT
	panel.add_child(side)
	panel.add_child(hint)
	add_child(panel)
	bench.create()


func retab(_entity: int) -> void:
	while bar.get_tab_count() < bench.tabs.size(): bar.add_tab("")
	while bar.get_tab_count() > bench.tabs.size(): bar.remove_tab(bar.get_tab_count() - 1)
	for i in bench.tabs.size(): bar.set_tab_title(i, "%d %s" % [i + 1, bench.tabs[i].name])
	if bar.current_tab != bench.current: bar.current_tab = bench.current

func close(index: int) -> void:
	bench.close(index)
	retab(-1)

func pump() -> void: console.pump()

func tick(delta: float) -> void: bench.tick(delta)

func input(_channel: int, intent: int, value) -> void:
	if not value is bool or not value: return
	if intent == intents.get("console", -1):
		console.visible = not console.visible
		if console.visible: console.line.call_deferred("grab_focus")
	for i in 9:
		if intent == intents.get("tab%d" % (i + 1), -1): bench.focus(i)
