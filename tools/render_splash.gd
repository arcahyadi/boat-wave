extends SceneTree

# Render our title control at native size for Godot's startup screen.
func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	await process_frame
	var target := SubViewport.new()
	target.size = Vector2i(352,278)
	target.transparent_bg = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	var logo := Masthead.new()
	logo.size = target.size
	logo.center = Vector2(target.size)*.5
	logo.mark = .92
	target.add_child(logo)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := target.get_texture().get_image().save_png("res://art/splash.png")
	target.queue_free()
	await process_frame
	quit(0 if result==OK else 1)
