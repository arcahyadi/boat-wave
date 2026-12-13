extends SceneTree

# Run the playable scene with a real renderer. Store captures in a caller-selected QA folder.
func _initialize() -> void:
	await process_frame
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var args := OS.get_cmdline_user_args()
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var status := img.save_png(args[0])
	print("CAPTURE ",img.get_size()," ",status)
	quit(0 if status == OK else 1)
