extends SceneTree


func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Specify the destination for Godot license notices")
		quit(2)
		return
	var file = FileAccess.open(args[0], FileAccess.WRITE)
	if not file:
		printerr(error_string(FileAccess.get_open_error()))
		quit(1)
		return
	file.store_line("Aurum Chess was built with the Godot Engine (https://godotengine.org).")
	file.store_line("Godot Engine " + str(Engine.get_version_info().string) + "\n")
	file.store_line(Engine.get_license_text())
	file.store_line("\n\nThird-party components and copyright notices\n")
	var components = Engine.get_copyright_info()
	for component in components:
		file.store_line("\n" + component.name)
		for part in component.parts:
			file.store_line("  Files: " + ", ".join(part.files))
			for copyright in part.copyright:
				file.store_line("  " + copyright)
			file.store_line("  License: " + part.license)
	file.store_line("\nThird-party license texts\n")
	var licenses = Engine.get_license_info()
	var ids = licenses.keys()
	ids.sort()
	for value in ids:
		file.store_line("\n" + value + "\n")
		file.store_line(licenses[value])
	file.close()
	print(str(components.size()) + " component notices, " + str(ids.size()) + " licenses")
	quit()
