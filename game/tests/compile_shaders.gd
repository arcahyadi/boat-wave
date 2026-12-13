extends SceneTree

func _initialize() -> void:
	var status := visit("res://")
	print("Shader check finished")
	quit(0 if status else 1)

func visit(folder: String) -> bool:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "gdshader":
			var path := folder.path_join(file)
			print("Checking ",path)
			var shader := load(path) as Shader
			if shader == null:
				return false
			shader.get_shader_uniform_list()
	for dir in DirAccess.get_directories_at(folder):
		if not dir.begins_with(".") and not visit(folder.path_join(dir)):
			return false
	return true
