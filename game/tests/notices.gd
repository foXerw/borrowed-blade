extends SceneTree
## Ship the engine's own notices alongside a local Windows build.


func _initialize() -> void:
	var output := FileAccess.open("res://../build/M16-Win64/Godot-Notices.txt", FileAccess.WRITE)
	if output == null:
		printerr("Create build/M16-Win64/ before generating notices")
		quit(1)
		return
	output.store_line("Godot Engine " + str(Engine.get_version_info().string))
	output.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		output.store_line("\n" + component.name)
		for part in component.parts:
			output.store_line("Files: " + ", ".join(part.files))
			output.store_line("\n".join(part.copyright))
			output.store_line("License: " + part.license)
	var licenses := Engine.get_license_info()
	for title in licenses:
		output.store_line("\n" + title + "\n" + licenses[title])
	output.close()
	quit()
