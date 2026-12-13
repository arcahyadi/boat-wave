extends SceneTree

var errors := 0
var checked := 0

func problem(desc: String) -> void:
	errors += 1
	printerr("LAYOUT: ",desc)

func _initialize() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/layout-%s"%Time.get_ticks_usec()))
	root.add_child(app)
	for wh in [Vector2i(1280,720),Vector2i(2560,1080),Vector2i(1080,2340),Vector2i(768,1024),Vector2i(600,600)]:
		root.size = wh
		await process_frame
		app._fit_view()
		await process_frame
		var areas: Rect2 = app.safe_rect()
		print("size ",wh," UI ",areas)
		app.ui.picked_upgrade = "engine"
		app.partner = {"kind":"merchant","id":"test"}
		for name in ["title","continue","credit","settings","new","manual","slots","pause","gear","fleet","buy","hold","nav","journal","sandbox","trade","island","radio","job","fish","species","badges","log","shop","photos","skin","creatures","erase"]:
			app.ui.show_page(name,false)
			for i in 4:
				await process_frame
			var focus := root.gui_get_focus_owner()
			if focus==null or not focus.is_visible_in_tree():
				problem(name+" has no focus")
			for b in app.ui.buttons:
				var r: Rect2 = b.get_global_rect()
				checked += 1
				if r.size.x<44 or r.size.y<44:
					problem(name+" small "+b.key)
				if not areas.grow(2).encloses(r) and (not app.ui.scroll or not app.ui.scroll.is_ancestor_of(b)):
					problem(name+" outside "+b.key+str(r))
				if app.ui.scroll and app.ui.scroll.is_ancestor_of(b):
					var outer: Rect2 = app.ui.scroll.get_global_rect()
					if r.position.x<outer.position.x-1. or r.end.x>outer.end.x+1.:
						problem(name+" too wide "+b.key)
				for other in app.ui.buttons:
					if other!=b and r.grow(-1.).intersects(other.get_global_rect()):
						problem(name+" overlap "+b.key+" / "+other.key)
	app.queue_free()
	await process_frame
	print("UI sizes swept, ",checked," button checks, ",errors," issues")
	quit(1 if errors>0 or checked<300 else 0)
