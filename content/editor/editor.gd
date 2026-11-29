# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const BINDINGS = preload("bindings.blueprint")

var deck: Scheduler = Scheduler.new(self)
var inputs: MT_IntentInputs
var bench: MT_Workbench
var console: MT_ConsoleView
var inspector: MT_Inspector
var content: MT_ContentTree
var bar: Tabs = Tabs.new()
var stage: Spatial = Spatial.new()


func _ready() -> void:
	deck.include(MT_Editor)
	inputs = MT_IntentInputs.new(deck, deck.intents, BINDINGS, "user://settings/editor.blueprint")
	stage.name = "stage"
	add_child(stage)
	var anchor: int = deck.composer.spawn(controls() + [MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3(-0.5, 0.6, 0))])
	var camera: int = deck.composer.spawn(controls() + [MT_Increments.new(0), MT_Range.new(Vector2(0.5, 40)), MT_Distance.new(5.0), MT_Offset.new(Vector3(0, 0, 1)), MT_Target.new(anchor), MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3.ZERO), Proxy.new($camera)])
	bench = MT_Workbench.new(deck, stage, camera)
	layout()
	bench.connect("focused", self, "retab")
	bench.create()


func controls() -> Array: return [MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({})]

func layout() -> void:
	var screen: Control = $ui/screen
	console = MT_ConsoleView.new(deck.find(MT_ConsoleWire))
	console.anchor_bottom = 1.0
	console.margin_top = 36
	console.margin_right = 420
	console.hide()
	screen.add_child(console)
	bar.anchor_right = 1.0
	bar.margin_right = -380
	bar.tab_close_display_policy = Tabs.CLOSE_BUTTON_SHOW_ACTIVE_ONLY
	bar.connect("tab_changed", bench, "focus")
	bar.connect("tab_close", self, "close")
	screen.add_child(bar)
	var add: Button = Button.new()
	add.text = "+"
	add.anchor_left = 1.0
	add.anchor_right = 1.0
	add.margin_left = -376
	add.margin_right = -344
	add.connect("pressed", bench, "create")
	screen.add_child(add)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.margin_left = -340
	var side: TabContainer = TabContainer.new()
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content = MT_ContentTree.new("res://")
	content.name = "Content"
	content.connect("chosen", self, "chosen")
	inspector = MT_Inspector.new(bench)
	inspector.name = "Entity"
	side.add_child(inspector)
	side.add_child(content)
	var hint: Label = Label.new()
	hint.autowrap = true
	hint.text = "Select MT_Cells or MT_Pins above: LMB adds, RMB removes, drag fills a box · wheel distance, hold wheel to orbit · Ctrl+Z / Ctrl+Shift+Z · Tab console · Alt+N tab"
	panel.add_child(side)
	panel.add_child(hint)
	screen.add_child(panel)

func retab(_entity: int) -> void:
	while bar.get_tab_count() < bench.tabs.size(): bar.add_tab("")
	while bar.get_tab_count() > bench.tabs.size(): bar.remove_tab(bar.get_tab_count() - 1)
	for i in bench.tabs.size(): bar.set_tab_title(i, "%d %s" % [i + 1, bench.tabs[i].name])
	if bar.current_tab != bench.current: bar.current_tab = bench.current

func close(index: int) -> void:
	bench.close(index)
	retab(-1)

func chosen(path: String) -> void:
	var resource: Resource = ResourceLoader.load(path, "", true)
	if resource is MT_Blueprint or resource is Mesh or resource is GDScript: bench.open(path)
	elif resource is Material or resource is Shader: inspector.assign(path)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.scancode == KEY_TAB:
		console.visible = not console.visible
		if console.visible: console.line.grab_focus()
		get_tree().set_input_as_handled()
	elif event.control and event.scancode == KEY_Z and not get_viewport().gui_get_focus_owner() is LineEdit:
		if bench.redo() if event.shift else bench.undo(): inspector.show_entity()
		get_tree().set_input_as_handled()
	elif event.control and event.scancode == KEY_Y and not get_viewport().gui_get_focus_owner() is LineEdit:
		if bench.redo(): inspector.show_entity()
		get_tree().set_input_as_handled()
	elif event.alt and event.scancode >= KEY_1 and event.scancode <= KEY_9:
		bench.focus(event.scancode - KEY_1)
		get_tree().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not Input.is_mouse_button_pressed(BUTTON_MIDDLE): return
	inputs.capture(event)

func _physics_process(delta: float) -> void:
	console.pump()
	deck.update(delta)
	bench.tick(delta)
