# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ContentTree
extends VBoxContainer

signal chosen(path)

const SHOWN: Array = ["blueprint", "tres", "res", "mesh", "material", "shader", "png", "jpg", "tscn", "obj", "gd"]

var root: LineEdit = LineEdit.new()
var tree: Tree = Tree.new()
var shown: Array = SHOWN


func _init(path: String = "res://") -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	root.text = path
	root.size_flags_horizontal = SIZE_EXPAND_FILL
	root.connect("text_entered", self, "refresh")
	var again: Button = Button.new()
	again.text = "↻"
	again.connect("pressed", self, "refresh", [""])
	bar.add_child(root)
	bar.add_child(again)
	tree.size_flags_vertical = SIZE_EXPAND_FILL
	tree.hide_root = true
	tree.connect("item_activated", self, "activated")
	add_child(bar)
	add_child(tree)
	refresh("")


func refresh(_text: String) -> void:
	tree.clear()
	fill(tree.create_item(), root.text)

func fill(parent: TreeItem, path: String) -> void:
	var folder: Directory = Directory.new()
	if folder.open(path) != OK: return
	var names: Array = []
	folder.list_dir_begin(true, true)
	var name: String = folder.get_next()
	while name != "":
		names.append(("1" if not folder.current_is_dir() else "0") + name)
		name = folder.get_next()
	folder.list_dir_end()
	names.sort()
	for entry in names:
		var name_only: String = entry.substr(1)
		var full: String = path.plus_file(name_only)
		if entry.begins_with("0"):
			var item: TreeItem = tree.create_item(parent)
			item.set_text(0, name_only + "/")
			item.collapsed = true
			fill(item, full)
		elif name_only.get_extension() in shown:
			var item: TreeItem = tree.create_item(parent)
			item.set_text(0, name_only)
			item.set_metadata(0, full)

func activated() -> void:
	var path = tree.get_selected().get_metadata(0)
	if path != null: emit_signal("chosen", path)
