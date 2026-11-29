# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Overlay = preload("Overlay.gd")
const SETTINGS: String = "user://settings/bench.cfg"
const RATES: Array = [60, 30, 20]

var overlay = Overlay.new()
var config: ConfigFile = ConfigFile.new()
var ui: CanvasLayer = CanvasLayer.new()
var menu: Control
var rates: OptionButton
var address: LineEdit
var nick: LineEdit
var color: ColorPickerButton
var report: TextEdit
var leaving: Button
var modal: AcceptDialog
var scenery: Spatial
var backdrop: Scheduler
var run


func _ready() -> void:
	config.load(SETTINGS)
	add_child(overlay)
	add_child(ui)
	build()
	modal = AcceptDialog.new()
	modal.window_title = "Bench"
	ui.add_child(modal)
	leaving = button("Leave", "leave")
	leaving.anchor_left = 1.0
	leaving.anchor_right = 1.0
	leaving.margin_left = -140.0
	leaving.margin_right = -12.0
	leaving.margin_top = 12.0
	leaving.rect_min_size = Vector2(128, 64)
	leaving.visible = false
	ui.add_child(leaving)
	scene()


func button(text: String, method: String, argument = null) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.rect_min_size = Vector2(0, 64)
	made.connect("pressed", self, method, [] if argument == null else [argument])
	return made

func build() -> void:
	menu = PanelContainer.new()
	menu.anchor_left = 0.5
	menu.anchor_right = 0.5
	menu.anchor_top = 0.5
	menu.anchor_bottom = 0.5
	menu.margin_left = -320.0
	menu.margin_right = 320.0
	menu.margin_top = -300.0
	menu.margin_bottom = 300.0
	ui.add_child(menu)
	var column: VBoxContainer = VBoxContainer.new()
	menu.add_child(column)
	var title: Label = Label.new()
	title.text = "MT bench · %s" % OS.get_model_name()
	title.align = Label.ALIGN_CENTER
	column.add_child(title)
	rates = OptionButton.new()
	rates.rect_min_size = Vector2(0, 64)
	for rate in RATES: rates.add_item("%d Hz" % rate)
	rates.select(max(RATES.find(config.get_value("bench", "rate", 60)), 0))
	column.add_child(rates)
	var row: HBoxContainer = HBoxContainer.new()
	nick = LineEdit.new()
	nick.rect_min_size = Vector2(0, 64)
	nick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nick.placeholder_text = "nickname"
	nick.max_length = 24
	nick.text = config.get_value("bench", "nick", device())
	color = ColorPickerButton.new()
	color.rect_min_size = Vector2(96, 64)
	color.edit_alpha = false
	color.color = Color(config.get_value("bench", "color", "e67f33"))
	row.add_child(nick)
	row.add_child(color)
	column.add_child(row)
	column.add_child(button("Solo", "solo"))
	address = LineEdit.new()
	address.rect_min_size = Vector2(0, 64)
	address.placeholder_text = "server address"
	address.text = config.get_value("bench", "server", "127.0.0.1")
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--server="): address.text = argument.split("=")[1]
	column.add_child(address)
	column.add_child(button("Join", "join"))
	report = TextEdit.new()
	report.readonly = true
	report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	report.text = "No report yet"
	column.add_child(report)
	row = HBoxContainer.new()
	var copy: Button = button("Copy report", "copy")
	var close: Button = button("Exit", "quit")
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	row.add_child(close)
	column.add_child(row)

func device() -> String:
	var found: String = OS.get_model_name()
	if found != "GenericDevice": return found
	var file: File = File.new()
	if file.open("/etc/hostname", File.READ) == OK:
		found = file.get_line().strip_edges()
		file.close()
		if not found.empty(): return found
	return OS.get_environment("USER") if not OS.get_environment("USER").empty() else "guest"

func scene() -> void:
	scenery = Spatial.new()
	add_child(scenery)
	var polygon = Polygon.new()
	polygon.arena(scenery)
	backdrop = Scheduler.new()
	backdrop.open(Orbiting, CircleOrbit.new(), [])
	backdrop.open(Embodiment, Instancer.new(), [Root.new(scenery)])
	backdrop.open(Translator, DirectTranslator.new(), [])
	backdrop.open(Rotator, DirectRotator.new(), [])
	backdrop.composer.spawn([Scene.new(polygon.scenes[Polygon.PILOT]), Orbit.new(Vector3.ZERO), Speed.new(15.0), Position.new(Vector3(0, 14, 30)), Orientation.new(Vector3.ZERO)])


func remember() -> void:
	config.set_value("bench", "rate", RATES[rates.selected])
	config.set_value("bench", "server", address.text.strip_edges())
	config.set_value("bench", "nick", nickname())
	config.set_value("bench", "color", color.color.to_html(false))
	Directory.new().make_dir_recursive(SETTINGS.get_base_dir())
	config.save(SETTINGS)

func solo() -> void:
	var made = preload("solo.gd").new()
	made.nick = nickname()
	begin(made)

func join() -> void:
	var made = preload("guest.gd").new()
	made.address = address.text.strip_edges()
	made.nick = nickname()
	made.color = color.color
	begin(made)

func nickname() -> String: return nick.text.strip_edges() if not nick.text.strip_edges().empty() else device()

func begin(made) -> void:
	remember()
	made.rate = RATES[rates.selected]
	made.connect("noted", overlay, "show_line")
	made.connect("ended", self, "ended", [], CONNECT_DEFERRED)
	scenery.free()
	menu.visible = false
	leaving.visible = true
	run = made
	add_child(run)

func leave() -> void:
	if run: run.leave()

func ended(text: String, problem: String) -> void:
	run.free()
	run = null
	Engine.iterations_per_second = 60
	report.text = text
	menu.visible = true
	leaving.visible = false
	scene()
	if not problem.empty():
		modal.dialog_text = problem
		modal.popup_centered()

func copy() -> void: OS.clipboard = report.text

func quit() -> void: get_tree().quit()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag) or event.index != 0: return
	if run and not leaving.get_global_rect().has_point(event.position): return
	var mouse: InputEventMouse
	if event is InputEventScreenTouch:
		mouse = InputEventMouseButton.new()
		mouse.button_index = BUTTON_LEFT
		mouse.pressed = event.pressed
	else:
		mouse = InputEventMouseMotion.new()
		mouse.relative = event.relative
		mouse.button_mask = BUTTON_MASK_LEFT
	mouse.position = event.position
	mouse.global_position = event.position
	Input.parse_input_event(mouse)
	get_tree().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if not run: backdrop.update(delta)
