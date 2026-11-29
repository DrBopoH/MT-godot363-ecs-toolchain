# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Inspector
extends VBoxContainer

const SPATIAL: Array = ["albedo_color", "albedo_texture", "metallic", "roughness", "normal_enabled", "normal_texture", "normal_scale", "emission_enabled", "emission", "emission_energy", "flags_transparent"]

var bench: MT_Workbench
var rows: VBoxContainer = VBoxContainer.new()
var kinds: OptionButton = OptionButton.new()
var fresh: LineEdit = LineEdit.new()
var path: LineEdit = LineEdit.new()
var surfaces: OptionButton = OptionButton.new()
var material_path: LineEdit = LineEdit.new()
var properties: VBoxContainer = VBoxContainer.new()
var status: Label = Label.new()
var scripts: Array = []
var opened: Dictionary = {}
var fields: Array = []
var since: float = 0.0
var selected = null
var shown_kinds: Array = []
var spatial: Array = SPATIAL


func _init(_bench: MT_Workbench) -> void:
	bench = _bench
	bench.connect("focused", self, "show_entity")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	add_child(scroll)
	add_child(status)
	var mirror: HBoxContainer = HBoxContainer.new()
	mirror.add_child(title("Mirror"))
	for axis in ["X", "Y", "Z"]:
		var check: CheckBox = CheckBox.new()
		check.text = axis
		check.connect("toggled", self, "mirror", [axis])
		mirror.add_child(check)
	body.add_child(mirror)
	body.add_child(title("Mesh fit"))
	var fit: HBoxContainer = HBoxContainer.new()
	for entry in [["−X", Vector3(-1, 0, 0), Vector3.ZERO], ["+X", Vector3(1, 0, 0), Vector3.ZERO], ["−Y", Vector3(0, -1, 0), Vector3.ZERO], ["+Y", Vector3(0, 1, 0), Vector3.ZERO], ["−Z", Vector3(0, 0, -1), Vector3.ZERO], ["+Z", Vector3(0, 0, 1), Vector3.ZERO], ["⟳Y", Vector3.ZERO, Vector3(0, 90, 0)], ["⟳X", Vector3.ZERO, Vector3(90, 0, 0)]]:
		fit.add_child(button(entry[0], "fit", [entry[1], entry[2]]))
	body.add_child(fit)
	body.add_child(title("Components"))
	body.add_child(rows)
	var named: Array = []
	for entry in ProjectSettings.get_setting("_global_script_classes"):
		if "/components/" in entry["path"]: named.append(entry["class"] + "|" + entry["path"])
	named.sort()
	for entry in named:
		scripts.append(entry.split("|")[1])
		kinds.add_item(entry.split("|")[0])
	fresh.placeholder_text = "value (JSON)"
	fresh.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(line([kinds, fresh, button("Add", "add_component")]))
	path.placeholder_text = "res://content/blueprints/part.blueprint"
	path.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(line([path, button("Save blueprint", "save_blueprint"), button("Save collision", "save_collision")]))
	body.add_child(title("Material"))
	surfaces.connect("item_selected", self, "show_material")
	material_path.placeholder_text = "res://content/materials/part.material"
	material_path.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(line([surfaces, material_path]))
	body.add_child(line([button("Load", "load_material"), button("New spatial", "new_spatial"), button("New shader", "new_shader"), button("Save", "save_material")]))
	body.add_child(properties)


func title(text: String) -> Label:
	var made: Label = Label.new()
	made.text = text
	return made

func button(text: String, method: String, arguments: Array = []) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.connect("pressed", self, method, arguments)
	return made

func line(nodes: Array) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	for node in nodes: made.add_child(node)
	return made

func say(text: String) -> void: status.text = text

func select(on: bool, key: GDScript) -> void:
	if not on and selected != key: return
	selected = key if on else null
	bench.setting(MT_Tool, MT_VoxelBrush.NONE if not on else MT_VoxelBrush.CELLS if key == MT_Cells else MT_VoxelBrush.PINS)
	for entry in fields:
		if entry[4] != null and entry[2] != key: entry[4].pressed = false
	say("%s: LMB adds, RMB removes, drag fills a box" % MT_ConsoleWire.title(key) if on else "mouse off")

func mirror(on: bool, axis: String) -> void:
	var axes = bench.read(MT_Symmetry)
	if axes == null: axes = Vector3.ZERO
	axes[["X", "Y", "Z"].find(axis)] = 1.0 if on else 0.0
	bench.setting(MT_Symmetry, axes)

func fit(shift: Vector3, turn: Vector3) -> void: bench.nudge(shift*bench.step()*0.25, turn)

func tables() -> Dictionary: return bench.deck.composer.components.tables


func kinds_of(target: int) -> Array:
	var made: Array = []
	for key in tables():
		if tables()[key][target] != null and bench.persistent(tables()[key][target]): made.append(key)
	return made

func show_entity(_entity: int = -1) -> void:
	for child in rows.get_children(): child.queue_free()
	fields = []
	var target: int = bench.entity()
	if target == -1: return
	shown_kinds = kinds_of(target)
	path.text = bench.tabs[bench.current].path
	var sandbox: Scheduler = bench.inner()
	if sandbox == null: rows_of(tables(), target, true)
	else:
		for system in sandbox.pipeline.systems:
			rows.add_child(title(MT_ConsoleWire.title(system.get_script())))
			rows_of(system.tables, system.id, false)
	show_surfaces()

func rows_of(source: Dictionary, target: int, removable: bool) -> void:
	var titles: Dictionary = {}
	for key in source: titles[MT_ConsoleWire.title(key) + "|" + str(key.get_instance_id())] = key
	var order: Array = titles.keys()
	order.sort()
	for entry in order:
		var key: GDScript = titles[entry]
		var value = source[key][target]
		if value == null or not bench.persistent(value): continue
		var field: LineEdit = LineEdit.new()
		field.text = JSON.print(MT_BlueprintSaver.encode(value))
		field.size_flags_horizontal = SIZE_EXPAND_FILL
		field.connect("text_entered", self, "edit", [fields.size()])
		var name: Control
		var toggle = null
		if removable and key in [MT_Cells, MT_Pins]:
			toggle = Button.new()
			toggle.toggle_mode = true
			toggle.text = MT_ConsoleWire.title(key)
			toggle.pressed = selected == key
			toggle.connect("toggled", self, "select", [key])
			name = toggle
		else:
			name = Label.new()
			name.text = MT_ConsoleWire.title(key)
		name.rect_min_size.x = 140
		fields.append([field, source, key, target, toggle])
		var parts: Array = [name, field]
		if removable: parts.append(button("×", "remove_component", [key]))
		rows.add_child(line(parts))

func _process(delta: float) -> void:
	since+= delta
	if since < 0.25: return
	since = 0.0
	var target: int = bench.entity()
	if target != -1 and bench.inner() == null and kinds_of(target) != shown_kinds:
		show_entity()
		return
	for entry in fields:
		if entry[0].has_focus() or entry[1][entry[2]][entry[3]] == null: continue
		var text: String = JSON.print(MT_BlueprintSaver.encode(entry[1][entry[2]][entry[3]]))
		if entry[0].text != text: entry[0].text = text

func edit(text: String, index: int) -> void:
	var entry: Array = fields[index]
	var key: GDScript = entry[2]
	var value = MT_ConsoleWire.decode(key, text)
	var old = entry[1][key][entry[3]]
	if typeof(old) != typeof(value) and not (typeof(old) in [TYPE_INT, TYPE_REAL] and typeof(value) in [TYPE_INT, TYPE_REAL]):
		say("%s expects a value like %s" % [MT_ConsoleWire.title(key), JSON.print(MT_BlueprintSaver.encode(old))])
		return
	entry[1][key][entry[3]] = value
	entry[0].release_focus()
	say("%s = %s" % [MT_ConsoleWire.title(key), text])
	show_surfaces()

func add_component() -> void:
	var target: int = bench.entity()
	if target == -1 or kinds.selected == -1: return
	var key: GDScript = load(scripts[kinds.selected])
	bench.deck.composer.add(target, key.new(MT_ConsoleWire.decode(key, fresh.text)))
	show_entity()

func remove_component(key: GDScript) -> void:
	bench.deck.composer.remove(bench.entity(), key)
	show_entity()

func save_blueprint() -> void:
	var error: int = bench.save(path.text)
	say("saved %s" % path.text if error == OK else "save failed: %d" % error)
	show_entity()

func save_collision() -> void:
	var target: String = path.text.get_basename() + ".shape.tres"
	var error: int = bench.collision(target)
	say("collision %s" % target if error == OK else "save failed: %d" % error)
	show_entity()


func mesh() -> Mesh:
	var target: int = bench.entity()
	return tables()[MT_Mesh][target] if target != -1 and tables().has(MT_Mesh) else null

func materials() -> Array:
	var target: int = bench.entity()
	if not tables().has(MT_Materials) or tables()[MT_Materials][target] == null: bench.deck.composer.add(target, MT_Materials.new([]))
	return tables()[MT_Materials][target]

func show_surfaces() -> void:
	surfaces.clear()
	var shape: Mesh = mesh()
	for surface in (shape.get_surface_count() if shape != null else 0): surfaces.add_item("surface %d" % surface)
	show_material(0)

func current() -> Material:
	var list: Array = materials() if mesh() != null else []
	var at: int = surfaces.selected
	if at < 0 or at >= list.size() or not ResourceLoader.exists(list[at]): return null
	if not opened.has(list[at]): opened[list[at]] = load(list[at])
	return opened[list[at]] as Material

func show_material(_index: int) -> void:
	for child in properties.get_children(): child.queue_free()
	var shown: Material = current()
	if shown == null: return
	material_path.text = shown.resource_path
	var names: Array = []
	if shown is SpatialMaterial: names = spatial
	elif shown is ShaderMaterial:
		names = ["shader"]
		if shown.shader != null:
			for param in VisualServer.shader_get_param_list(shown.shader.get_rid()): names.append("shader_param/" + param.name)
	for name in names:
		var field: LineEdit = LineEdit.new()
		field.text = JSON.print(text_of(shown.get(name)))
		field.size_flags_horizontal = SIZE_EXPAND_FILL
		field.connect("text_entered", self, "set_property", [name])
		var label: Label = Label.new()
		label.text = name.replace("shader_param/", "")
		label.rect_min_size.x = 140
		var parts: Array = [label, field]
		var value = shown.get(name)
		if value is Texture:
			var preview: TextureRect = TextureRect.new()
			preview.texture = value
			preview.expand = true
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.rect_min_size = Vector2(40, 40)
			parts.append(preview)
		properties.add_child(line(parts))

func text_of(value):
	match typeof(value):
		TYPE_COLOR: return [value.r, value.g, value.b, value.a]
		TYPE_VECTOR2: return [value.x, value.y]
		TYPE_VECTOR3: return [value.x, value.y, value.z]
		TYPE_OBJECT: return value.resource_path if value != null else ""
	return value

func set_property(text: String, name: String) -> void:
	var shown: Material = current()
	if shown == null: return
	var raw = parse_json(text)
	if raw == null: raw = text
	var old = shown.get(name)
	var value = raw
	match typeof(old):
		TYPE_COLOR: value = Color(raw[0], raw[1], raw[2], raw[3] if raw.size() > 3 else 1.0)
		TYPE_VECTOR2: value = Vector2(raw[0], raw[1])
		TYPE_VECTOR3: value = Vector3(raw[0], raw[1], raw[2])
		TYPE_BOOL: value = bool(raw)
		TYPE_INT: value = int(raw)
		TYPE_REAL: value = float(raw)
	if typeof(old) == TYPE_OBJECT or old == null and typeof(raw) == TYPE_STRING: value = load(raw) if typeof(raw) == TYPE_STRING and ResourceLoader.exists(raw) else null
	shown.set(name, value)
	say("%s = %s" % [name, text])
	if name == "shader" or value is Texture or value == null: show_material(0)

func assign(file: String) -> void:
	if mesh() == null or surfaces.selected < 0: return
	var resource: Resource = load(file)
	if resource is Material: opened[file] = resource
	if resource is Shader and current() is ShaderMaterial:
		current().shader = resource
	elif resource is Material:
		var list: Array = materials()
		while list.size() <= surfaces.selected: list.append("")
		list[surfaces.selected] = file
	show_material(0)

func load_material() -> void:
	if ResourceLoader.exists(material_path.text): assign(material_path.text)

func new_spatial() -> void: create(SpatialMaterial.new())

func new_shader() -> void: create(ShaderMaterial.new())

func create(made: Material) -> void:
	if material_path.text.empty():
		say("material path first")
		return
	Directory.new().make_dir_recursive(material_path.text.get_base_dir())
	var error: int = ResourceSaver.save(material_path.text, made)
	made.take_over_path(material_path.text)
	opened[material_path.text] = made
	if error != OK:
		say("save failed: %d" % error)
		return
	assign(material_path.text)

func save_material() -> void:
	var shown: Material = current()
	if shown == null:
		say("no material")
		return
	var error: int = ResourceSaver.save(material_path.text if not material_path.text.empty() else shown.resource_path, shown)
	say("material saved" if error == OK else "save failed: %d" % error)
