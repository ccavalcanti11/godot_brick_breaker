extends SceneTree
## Prints the value of every exported variable in the scenes of a game. build.sh compares the project with the
## finished app, because Godot can lose a value while it builds without saying so.
##   godot --headless --path GAME -s list_scenes.gd -- OUTPUT.txt

const EXPORTED := PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_STORAGE

func _initialize() -> void:
	await process_frame # The autoloads have to be there first
	var lines := PackedStringArray()
	_read("res://scenes", lines)
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	quit()

func _read(folder: String, lines: PackedStringArray) -> void:
	for file in ResourceLoader.list_directory(folder):
		var path := folder.path_join(file)
		if file.ends_with("/"):
			_read(path.trim_suffix("/"), lines)
		elif file.ends_with(".tscn"):
			var scene: Node = load(path).instantiate()
			for node in [scene] + scene.find_children("*", "", true, false):
				for property in node.get_property_list():
					if property["usage"] & EXPORTED == EXPORTED:
						var value: Variant = node.get(property["name"])
						lines.append("%s %s %s = %s" % [path, scene.get_path_to(node), property["name"],
								value.get_class() if value is Object else var_to_str(value).replace("\n", "|")])
			scene.free()
