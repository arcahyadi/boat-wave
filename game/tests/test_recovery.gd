extends SceneTree
## Headless integration tests for recovery, service isolation, save failure UI,
## assist guard feedback, and photo mode pause/gamepad cancellation.
## Only test-owned directories under .tools/qa are touched.

class FakeProvider extends RefCounted:
	signal verified(id: String, transaction: String)
	signal cancelled
	signal availability_changed
	var enabled := true
	var completed := 0
	func online() -> bool: return enabled
	func ad_ready() -> bool: return true
	func price(_id: String) -> String: return "TEST"
	func request(_id: String) -> void: pass
	func acknowledge(_transaction_id: String) -> void: completed += 1
	func resolve(id: String, t: String) -> void: verified.emit(id, t)
	func reject() -> void: cancelled.emit()

class FlakyStore extends SlotStore:
	var fail_slot_writes := 0
	var fail_profile_writes := 0
	var slot_attempts := 0
	var write_calls := 0

	func write(slot: int, data: Dictionary) -> bool:
		write_calls += 1
		return super.write(slot, data)

	func _atomic(path: String, state: Dictionary, is_slot: bool) -> bool:
		if is_slot:
			slot_attempts += 1
			if fail_slot_writes > 0:
				fail_slot_writes -= 1
				return false
		elif fail_profile_writes > 0:
			fail_profile_writes -= 1
			return false
		return super._atomic(path, state, is_slot)

var failed := 0
var checked := 0
var quit_calls := 0
var app
var flaky: FlakyStore
var provider: FakeProvider

func _on_test_quit() -> void:
	quit_calls += 1

func check(value: bool, label: String) -> void:
	checked += 1
	if not value:
		failed += 1
		printerr("FAIL ", label)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func physics_frames(n := 4) -> void:
	for i in n:
		await physics_frame

func press(key: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	await frames(2)

func tap(key: Key) -> void:
	await press(key)
	await press(key, false)

func tap_pad(button: JoyButton, device := 0) -> void:
	var down := InputEventJoypadButton.new()
	down.device = device
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	await frames(2)
	var up := InputEventJoypadButton.new()
	up.device = device
	up.button_index = button
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)

func send_key_instant(key: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)

func send_go_back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)

func list_notes() -> String:
	if not is_instance_valid(app.ui.list):
		return ""
	var lines: PackedStringArray = []
	for child in app.ui.list.get_children():
		if child is Label:
			lines.append((child as Label).text)
	return "\n".join(lines)

func find_button(command: String) -> DeckButton:
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command:
			return btn
	return null

func choose(command: String) -> void:
	await frames(3)
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command and not btn.disabled:
			btn.grab_focus()
			await frames(2)
			await tap(KEY_ENTER)
			await frames(2)
			return
	check(false, "button missing " + command + " from " + str(app.page))

func write_raw(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()

func remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _initialize() -> void:
	await process_frame
	check(not bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)), "project setting disables quit_on_go_back")
	check(not quit_on_go_back, "SceneTree boots with quit_on_go_back false")
	var base_dir := ProjectSettings.globalize_path("res://../.tools/qa/recovery-" + str(Time.get_ticks_usec()))
	flaky = FlakyStore.new(base_dir)
	app = load("res://main.tscn").instantiate()
	app.saves = flaky
	root.add_child(app)
	await frames(4)
	check(not quit_on_go_back and not auto_accept_quit, "initialized app keeps quit_on_go_back and auto_accept_quit false")
	provider = FakeProvider.new()
	app.harbor.install(provider)
	app.harbor._mobile = true
	if await run_all() != true:
		check(false, "recovery suite did not finish")
	if is_instance_valid(app):
		app.queue_free()
	await frames(3)
	print("Recovery: ", checked, " checks, ", failed, " failures")
	quit(1 if failed else 0)

func run_all() -> bool:
	# 1. Reset pending transaction on returning to title and reject late callbacks.
	check(app.page == "title", "boot title")
	quit_calls = 0
	app._quit_callback = _on_test_quit
	await send_go_back()
	check(app.page == "title" and not app.playing and not app.quitting and app.initialized and quit_calls == 0, "WM_GO_BACK_REQUEST on title does not quit")
	app._quit_callback = Callable()
	await choose("new")
	await choose("mode:survival")
	await choose("start:1")
	await physics_frames(6)
	check(app.playing and app.voyage.slot == 1, "slot 1 started")
	await tap(KEY_ESCAPE)
	await choose("shop")
	await choose("offer:" + HarborServices.BOOST)
	check(app.harbor.pending == HarborServices.BOOST, "shop offer pending")
	await tap(KEY_ESCAPE)
	await choose("leave")
	check(app.page == "title" and not app.playing, "returned to title")
	check(app.harbor.pending == "" and app.harbor.pending_slot == 0 and app.harbor.pending_world == -1, "title resets pending transaction")
	provider.resolve(HarborServices.BOOST, "late_title_1")
	check(provider.completed == 0 and int(flaky.read(1).parts) == 2, "late callback rejected on title")
	await choose("continue")
	await choose("load:1")
	await physics_frames(6)
	provider.resolve(HarborServices.BOOST, "late_reload_1")
	check(int(app.voyage.d.parts) == 2 and provider.completed == 0, "late callback rejected after reloading same slot")

	# 2. Rollback preserves world.used reference & profile failure prevents cross-slot duplicate reward.
	check(is_same(app.world.used, app.voyage.d.used), "world.used shared with voyage.d.used")
	await tap(KEY_ESCAPE)
	await choose("shop")
	flaky.fail_slot_writes = 1
	await choose("offer:" + HarborServices.BOOST)
	provider.resolve(HarborServices.BOOST, "scene_rollback_1")
	check(int(app.voyage.d.parts) == 2 and app.harbor.pending == "", "failed slot write rolled back reward")
	check(is_same(app.world.used, app.voyage.d.used), "rollback preserved world.used reference")
	check(app.voyage.salvage({"id": "probe_item", "kind": "part"}) and app.world.used.has("probe_item"), "world.used still tracks salvaged items after rollback")
	check(app.save_game(false), "save succeeds once disk recovers")

	flaky.fail_profile_writes = 1
	await choose("offer:" + HarborServices.BOOST)
	provider.resolve(HarborServices.BOOST, "scene_cross_1")
	check(int(app.voyage.d.parts) == 7 and int(flaky.read(1).parts) == 7 and provider.completed == 0, "slot 1 grant persisted despite profile write failure")
	await tap(KEY_ESCAPE)
	await choose("leave")
	await choose("new")
	await choose("mode:survival")
	await choose("start:2")
	await physics_frames(6)
	check(app.playing and app.voyage.slot == 2 and int(app.voyage.d.parts) == 2, "slot 2 started")
	await tap(KEY_ESCAPE)
	await choose("shop")
	await choose("offer:" + HarborServices.BOOST)
	provider.resolve(HarborServices.BOOST, "scene_cross_1")
	check(int(app.voyage.d.parts) == 2 and app.voyage.d.ad_claims.is_empty() and provider.completed == 1, "slot 2 blocked duplicate reward from slot 1 ad_claims")
	await tap(KEY_ESCAPE)
	await choose("resume")
	await physics_frames(6)

	# 3a. Save failure retries with exponential backoff during gameplay.
	app.boat.engine = false
	flaky.slot_attempts = 0
	flaky.fail_slot_writes = 2
	app.needs_save = true
	await physics_frames(3)
	check(flaky.slot_attempts == 1 and app.needs_save and app.save_fail_count == 1, "first save failure recorded and kept dirty")
	check(app.save_retry_delay > 1.5 and app.save_retry_delay <= 2.0, "first backoff ~2s")
	await physics_frames(60)
	check(flaky.slot_attempts == 1, "no disk spam during first backoff")
	await physics_frames(70)
	check(flaky.slot_attempts == 2 and app.needs_save and app.save_fail_count == 2, "second retry ran after ~2s")
	check(app.save_retry_delay > 3.0 and app.save_retry_delay <= 4.0, "second backoff doubled to ~4s")
	await physics_frames(180)
	check(flaky.slot_attempts == 2, "no disk spam during second backoff")
	await physics_frames(75)
	check(flaky.slot_attempts == 3 and not app.needs_save and app.save_fail_count == 0 and is_equal_approx(app.save_retry_delay, 0.0), "third retry succeeded and cleared backoff")

	# 3b. Explicit retry / cancel / exit-without-saving confirmation on leave, quit, and manual save.
	await tap(KEY_ESCAPE)
	flaky.fail_slot_writes = 1
	await choose("leave")
	await frames(3)
	check(app.page == "save_fail" and app.save_failed_action == "leave", "leave failure opens save_fail confirmation")
	var leave_btn := find_button("discard_exit")
	check(find_button("retry_save") != null and find_button("cancel") != null and leave_btn != null, "leave save_fail shows retry/cancel/discard buttons")
	var leave_discard_title: String = L10n.t("menu.save_fail.leave_discard")
	check(leave_btn != null and leave_btn.title == leave_discard_title and leave_discard_title != "menu.save_fail.leave_discard" and leave_btn.caution, "leave confirmation uses explicit destructive title")
	check(root.gui_get_focus_owner() == find_button("retry_save"), "retry_save gets initial focus")
	var stale_leave_discard := leave_btn
	var writes_before_stale := flaky.write_calls
	app.pressed("cancel")
	check(app.page == "pause" and app.save_failed_action == "" and app.save_failed_reason == "" and app.playing, "cancel returns to pause")
	check(is_instance_valid(stale_leave_discard), "detached discard button still alive same frame")
	if is_instance_valid(stale_leave_discard):
		stale_leave_discard.pressed.emit()
	app.pressed("discard_exit")
	app.pressed("retry_save")
	await frames(2)
	check(app.page == "pause" and app.playing and flaky.write_calls == writes_before_stale, "stale detached button and discard_exit/retry_save ignored after cancel")

	flaky.fail_slot_writes = 1
	await choose("leave")
	check(app.page == "save_fail", "leave failure reopens save_fail")
	await choose("retry_save")
	check(app.page == "title" and not app.playing and app.save_failed_action == "", "retry_save completes leave once disk recovers")

	await choose("continue")
	await choose("load:2")
	await physics_frames(6)
	flaky.fail_slot_writes = 1
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await frames(4)
	check(app.page == "save_fail" and app.save_failed_action == "quit" and app.initialized, "close request failure opens save_fail for quit")
	var quit_btn := find_button("discard_exit")
	var quit_discard_title: String = L10n.t("menu.save_fail.quit_discard")
	check(quit_btn != null and quit_btn.title == quit_discard_title and quit_discard_title != "menu.save_fail.quit_discard" and quit_btn.caution, "quit confirmation uses explicit exit label")
	await choose("cancel")
	check(app.page == "" and app.save_failed_action == "" and app.save_failed_reason == "" and app.initialized and not paused, "cancel close request resumes without quitting")

	# Real F5 manual save failure: only retry/cancel (never discard_exit), guarded against stale input & focus loss.
	flaky.slot_attempts = 0
	flaky.fail_slot_writes = 1
	await tap(KEY_F5)
	await frames(3)
	check(app.page == "save_fail" and app.save_failed_action == "save" and app.playing and paused, "F5 manual save failure opens save_fail")
	check(find_button("retry_save") != null and find_button("cancel") != null and find_button("discard_exit") == null, "F5 save_fail offers only retry and cancel, never discard_exit")
	var stay_note: String = L10n.t("menu.save_fail.note_stay")
	var exit_note: String = L10n.t("menu.save_fail.note_exit")
	check(stay_note != "menu.save_fail.note_stay" and list_notes().contains(stay_note) and not list_notes().contains(exit_note), "F5 save_fail note does not mention exiting without saving")
	check(root.gui_get_focus_owner() == find_button("retry_save"), "F5 save_fail focuses retry_save")
	app.pressed("discard_exit")
	app.pressed("leave")
	app.pressed("resume")
	await frames(2)
	check(app.page == "save_fail" and app.save_failed_action == "save" and app.playing, "discard_exit/leave/resume blocked on F5 save_fail")
	var f5_reason: String = app.save_failed_reason
	check(not f5_reason.is_empty(), "F5 save_fail captures failure reason")
	app._mobile = true
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(3)
	app._mobile = OS.has_feature("mobile")
	check(flaky.slot_attempts == 1 and app.needs_save, "focus loss does not silently save behind F5 save_fail")
	check(app.page == "save_fail" and app.save_failed_action == "save" and app.save_failed_reason == f5_reason, "focus loss keeps F5 save_fail open and preserves failure reason")
	app.ui.refresh()
	await frames(3)
	check(list_notes().contains(f5_reason), "refresh keeps F5 failure reason displayed")
	await choose("cancel")
	check(app.page == "" and app.save_failed_action == "" and app.save_failed_reason == "" and app.playing and not paused, "cancel F5 save_fail resumes gameplay")
	app.pressed("discard_exit")
	app.pressed("retry_save")
	await frames(2)
	check(app.page == "" and app.playing and flaky.slot_attempts == 1, "stale discard_exit/retry_save ignored after F5 cancel")

	flaky.fail_slot_writes = 1
	await tap(KEY_F5)
	await frames(3)
	check(app.page == "save_fail" and app.save_failed_action == "save" and find_button("discard_exit") == null, "second F5 failure opens non-destructive save_fail")
	await choose("retry_save")
	check(app.page == "" and app.save_failed_action == "" and not app.needs_save and not paused, "F5 retry_save succeeds and resumes gameplay")

	# Real Pause -> Save failure: only retry/cancel, guarded against discard_exit and focus loss, returns to pause.
	await tap(KEY_ESCAPE)
	check(app.page == "pause" and paused, "pause opened for manual Save test")
	flaky.slot_attempts = 0
	flaky.fail_slot_writes = 1
	await choose("save")
	await frames(3)
	check(app.page == "save_fail" and app.save_failed_action == "save" and app.playing and paused, "pause Save failure opens save_fail")
	check(find_button("retry_save") != null and find_button("cancel") != null and find_button("discard_exit") == null, "pause Save failure offers only retry and cancel")
	app.pressed("discard_exit")
	await frames(2)
	check(app.page == "save_fail" and app.save_failed_action == "save" and app.playing, "discard_exit rejected during pause Save failure")
	var pause_reason: String = app.save_failed_reason
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(3)
	check(flaky.slot_attempts == 1 and app.page == "save_fail" and app.save_failed_reason == pause_reason, "focus loss does not save behind pause Save failure")
	await choose("cancel")
	check(app.page == "pause" and app.save_failed_action == "" and app.playing and paused, "cancel pause Save failure returns to pause")
	flaky.fail_slot_writes = 1
	await choose("save")
	await frames(3)
	check(app.page == "save_fail" and find_button("discard_exit") == null, "pause Save failure reopens without discard_exit")
	await choose("retry_save")
	check(app.page == "pause" and app.save_failed_action == "" and not app.needs_save and app.playing and paused, "pause Save retry succeeds and returns to pause")
	await choose("resume")
	check(app.page == "" and not paused, "resume after pause Save test")

	# 3c. Damaged save and newer save are never overwritten, and exit-without-saving leaves them intact.
	var slot2_path := flaky.path_for(2)
	remove_if_exists(slot2_path + ".bak")
	write_raw(slot2_path, "{")
	await tap(KEY_ESCAPE)
	var damaged_writes := flaky.write_calls
	var damaged_attempts := flaky.slot_attempts
	await choose("save")
	await frames(3)
	var corrupt_msg: String = L10n.t("app.save.corrupt")
	check(corrupt_msg != "app.save.corrupt" and app.page == "save_fail" and app.save_failed_action == "save" and app.save_failed_reason == corrupt_msg and find_button("discard_exit") == null, "damaged save pause Save opens non-destructive save_fail with damaged reason")
	flaky.message = L10n.t("app.save.saved_slot") % 2
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	app.ui.refresh()
	await frames(3)
	check(flaky.write_calls == damaged_writes + 1 and flaky.slot_attempts == damaged_attempts and app.save_failed_reason == corrupt_msg and list_notes().contains(corrupt_msg), "focus loss and refresh preserve damaged failure reason without extra writes")
	check(FileAccess.get_file_as_string(slot2_path) == "{", "damaged save untouched across focus loss")
	await choose("cancel")
	check(app.page == "pause" and app.playing, "cancel damaged pause Save returns to pause")
	await choose("leave")
	check(app.page == "save_fail" and flaky.message == corrupt_msg, "damaged save blocks leave with damaged notice")
	await choose("retry_save")
	check(app.page == "save_fail" and FileAccess.get_file_as_string(slot2_path) == "{", "retry refuses to overwrite damaged save")
	await choose("discard_exit")
	check(app.page == "title" and not app.playing and FileAccess.get_file_as_string(slot2_path) == "{", "exit without saving preserves damaged save")

	await choose("new")
	await choose("mode:survival")
	await choose("start:3")
	await physics_frames(6)
	var slot3_path := flaky.path_for(3)
	remove_if_exists(slot3_path + ".bak")
	var newer_json := JSON.stringify({"version": 999})
	write_raw(slot3_path, newer_json)
	await tap(KEY_ESCAPE)
	await choose("leave")
	var newer_msg: String = L10n.t("app.save.newer_version")
	check(newer_msg != "app.save.newer_version" and app.page == "save_fail" and flaky.message == newer_msg, "newer save blocks leave with newer notice")
	await choose("retry_save")
	check(app.page == "save_fail" and FileAccess.get_file_as_string(slot3_path) == newer_json, "retry refuses to overwrite newer save")
	await choose("discard_exit")
	check(app.page == "title" and not app.playing and FileAccess.get_file_as_string(slot3_path) == newer_json, "exit without saving preserves newer save")

	# Newer .bak also blocks read and write without overwriting .bak.
	write_raw(slot3_path, JSON.stringify(Voyage.new(444).d))
	write_raw(slot3_path + ".bak", newer_json)
	check(flaky.read(3).is_empty() and not flaky.write(3, Voyage.new(444).d), "newer backup blocks read and write")
	check(FileAccess.get_file_as_string(slot3_path + ".bak") == newer_json, "newer backup preserved intact")

	# 4. Positive assist guard shows notice instead of closing menu.
	await choose("continue")
	await choose("load:1")
	await physics_frames(6)
	app.voyage.d.fuel = 0.0
	app.voyage.guard = 5.0
	app.voyage.d.sunk = 0
	app.ui.show_page("hold", false)
	await frames(3)
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	await choose("assist")
	check(app.page == "hold", "assist with positive guard keeps hold menu open")
	check(app.hud.toast_time > 0.0 and not app.hud.toast.is_empty(), "assist with positive guard shows notice")
	check(int(app.voyage.d.sunk) == 0, "assist with positive guard applies no penalty")
	app.voyage.guard = 0.0
	await choose("assist")
	check(app.page == "" and app.voyage.guard > 0.0 and int(app.voyage.d.sunk) == 1, "assist with zero guard recovers and closes menu")

	app.voyage.d.creative = true
	app.voyage.guard = 4.0
	app.ui.show_page("nav", false)
	await frames(3)
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	await choose("assist")
	check(app.page == "nav" and app.hud.toast_time > 0.0, "creative nav assist with positive guard stays open with notice")
	app.voyage.d.creative = false
	app.ui.show_page("", false)
	await frames(3)

	# 5. Exit photo mode on mobile pause so Resume works, and allow gamepad B to cancel photo.
	app._mobile = true
	app.pressed("photo")
	await frames(3)
	check(app.hud.photo and app.page == "" and paused, "photo mode active before mobile pause")
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(3)
	check(not app.hud.photo and app.page == "pause" and paused, "mobile pause exits photo mode and opens pause")
	await choose("resume")
	check(app.page == "" and not app.hud.photo and not paused, "resume after mobile pause unpauses cleanly")

	app.pressed("photo")
	await frames(3)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(3)
	check(not app.hud.photo and app.page == "pause" and paused, "mobile focus out exits photo mode and opens pause")
	await tap(KEY_ESCAPE)
	check(app.page == "" and not app.hud.photo and not paused, "back from mobile pause resumes cleanly")
	app._mobile = OS.has_feature("mobile")

	var probe_b := InputEventJoypadButton.new()
	probe_b.device = 1
	probe_b.button_index = JOY_BUTTON_B
	probe_b.pressed = true
	check(probe_b.is_action_pressed("ui_cancel") and probe_b.is_action_pressed("engine"), "ui_cancel and engine match gamepad B across devices")

	app.controls.pad = false
	app.boat.engine = true
	app.pressed("photo")
	await frames(3)
	check(app.hud.photo and app.page == "" and paused, "photo mode active before gamepad B")
	await tap_pad(JOY_BUTTON_B, 0)
	check(app.controls.pad, "gamepad B press reached input handler on device 0")
	check(not app.hud.photo and app.page == "" and not paused, "gamepad B cancels photo mode and unpauses")
	check(app.boat.engine, "gamepad B cancel in photo mode does not toggle engine")
	await tap_pad(JOY_BUTTON_B, 0)
	check(not app.boat.engine and not app.hud.photo and app.page == "" and not paused, "gamepad B outside photo mode still toggles engine")

	app.controls.pad = false
	app.boat.engine = true
	app.pressed("photo")
	await frames(3)
	check(app.hud.photo and app.page == "" and paused, "photo mode active before gamepad B on device 1")
	await tap_pad(JOY_BUTTON_B, 1)
	check(app.controls.pad and not app.hud.photo and app.page == "" and not paused, "gamepad B on device 1 cancels photo mode and unpauses")
	check(app.boat.engine, "gamepad B cancel on device 1 does not toggle engine")
	await tap_pad(JOY_BUTTON_B, 1)
	check(not app.boat.engine and not app.hud.photo and app.page == "" and not paused, "gamepad B on device 1 outside photo mode still toggles engine")

	app.boat.engine = true
	await tap(KEY_ESCAPE)
	check(app.page == "pause" and paused, "pause opened before gamepad B cancel")
	await tap_pad(JOY_BUTTON_B, 1)
	check(app.page == "" and not paused and app.boat.engine, "gamepad B closes pause without toggling engine")

	# 5b. Android Back pauses/resumes sailing, steps nested menus, handles hidden HUD/photo/save_fail without quitting.
	quit_calls = 0
	app._quit_callback = _on_test_quit
	var prev_touch: bool = bool(app.prefs.touch)
	app.prefs.touch = true
	app.hud.toast_time = 0.0
	app.hud.toast = ""
	app.world.nearest = {}
	app.hud.compute_layout()
	var sc: Vector2 = app.hud.stick_center
	var hud_safe: Rect2 = app.hud.safe
	var open_water: Vector2 = Vector2(hud_safe.end.x - 140.0, hud_safe.get_center().y)
	app.hud.tap(31, sc + Vector2(0.0, -40.0), true)
	app.hud.tap(32, open_water, true)
	app.boat.command = Vector2(0.4, 0.9)
	check(app.hud.stick_id == 31 and not app.controls.virtual.is_zero_approx() and not app.hud.view_touches.is_empty(), "active touch input armed before WM_GO_BACK_REQUEST")
	await send_go_back()
	check(app.page == "pause" and app.ui.active_page == "pause" and app.ui.visible and paused and not app.quitting and app.initialized and quit_calls == 0, "first WM_GO_BACK_REQUEST pauses sailing without quitting")
	check(app.hud.stick_id == -42 and app.hud.view_touches.is_empty() and app.controls.virtual.is_zero_approx() and app.boat.command.is_zero_approx(), "WM_GO_BACK_REQUEST releases touch and boat input on pause")
	await send_go_back()
	check(app.page == "" and app.ui.active_page == "" and not app.ui.visible and not paused and app.playing and not app.quitting and quit_calls == 0, "second WM_GO_BACK_REQUEST resumes sailing without quitting")

	await send_go_back()
	check(app.page == "pause" and paused, "WM_GO_BACK_REQUEST reopens pause for nested menu check")
	await choose("settings")
	check(app.page == "settings" and paused, "entered settings from pause")
	await choose("language")
	check(app.page == "language" and paused, "entered nested language from settings")
	await send_go_back()
	check(app.page == "settings" and paused and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST steps back from language to settings")
	await send_go_back()
	check(app.page == "pause" and paused and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST steps back from settings to pause")
	await send_go_back()
	check(app.page == "" and not paused and app.playing and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST exits pause back to sailing")

	await tap(KEY_TAB)
	app.hud.compute_layout()
	check(app.hud.clean_mode and app.page == "" and not paused, "Tab enables hidden HUD while sailing")
	app.hud.tap(33, open_water, true)
	app.boat.command = Vector2(-0.5, 0.8)
	check(not app.hud.view_touches.is_empty(), "hidden HUD touch drag armed before WM_GO_BACK_REQUEST")
	await send_go_back()
	check(app.page == "pause" and paused and not app.hud.clean_mode and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST from hidden HUD pauses and restores HUD without quitting")
	check(app.hud.stick_id == -42 and app.hud.view_touches.is_empty() and app.controls.virtual.is_zero_approx() and app.boat.command.is_zero_approx(), "WM_GO_BACK_REQUEST from hidden HUD releases input")
	await send_go_back()
	check(app.page == "" and not paused and not app.hud.clean_mode and not app.quitting and quit_calls == 0, "second WM_GO_BACK_REQUEST after hidden HUD pause resumes sailing")

	app.pressed("photo")
	await frames(3)
	check(app.hud.photo and app.page == "" and paused, "photo mode active before WM_GO_BACK_REQUEST")
	await send_go_back()
	check(not app.hud.photo and app.page == "" and not paused and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST exits photo mode without quitting")

	flaky.fail_slot_writes = 1
	await tap(KEY_F5)
	await frames(3)
	check(app.page == "save_fail" and app.save_failed_action == "save" and paused, "save_fail active before WM_GO_BACK_REQUEST")
	await send_go_back()
	check(app.page == "" and app.save_failed_action == "" and app.save_failed_reason == "" and not paused and not app.quitting and quit_calls == 0, "WM_GO_BACK_REQUEST dismisses save_fail without quitting")
	check(app.save_game(false), "save succeeds after WM_GO_BACK_REQUEST clears save_fail")

	app.prefs.touch = prev_touch
	app._quit_callback = Callable()

	# 6. Layout sweep for save_fail across portrait, landscape, tablet, square, and ultrawide viewports.
	for action: String in ["save", "leave", "quit"]:
		app.save_failed_action = action
		app.save_failed_reason = L10n.t("app.save.corrupt")
		flaky.message = L10n.t("app.save.corrupt")
		for wh: Vector2i in [Vector2i(1280, 720), Vector2i(2560, 1080), Vector2i(1080, 2340), Vector2i(768, 1024), Vector2i(600, 600)]:
			root.size = wh
			await process_frame
			app._fit_view()
			await process_frame
			var areas: Rect2 = app.safe_rect()
			app.ui.show_page("save_fail", false)
			await frames(4)
			var owner_node := root.gui_get_focus_owner()
			check(owner_node != null and owner_node.is_visible_in_tree(), "save_fail(" + action + ") has focus at " + str(wh))
			check((find_button("discard_exit") != null) == (action != "save"), "save_fail(" + action + ") discard button presence at " + str(wh))
			for b: DeckButton in app.ui.buttons:
				var r: Rect2 = b.get_global_rect()
				check(r.size.x >= 44.0 and r.size.y >= 44.0, "save_fail(" + action + ") button size >=44 " + b.key + " at " + str(wh))
				if not app.ui.scroll or not app.ui.scroll.is_ancestor_of(b):
					check(areas.grow(2.0).encloses(r), "save_fail(" + action + ") button inside safe " + b.key + " at " + str(wh))
				else:
					var outer: Rect2 = app.ui.scroll.get_global_rect()
					check(r.position.x >= outer.position.x - 1.0 and r.end.x <= outer.end.x + 1.0, "save_fail(" + action + ") scroll button fits " + b.key + " at " + str(wh))
				for other: DeckButton in app.ui.buttons:
					if other != b:
						check(not r.grow(-1.0).intersects(other.get_global_rect()), "save_fail(" + action + ") no overlap " + b.key + "/" + other.key + " at " + str(wh))
	root.size = Vector2i(1280, 720)
	await process_frame
	app._fit_view()
	app.ui.show_page("", false)
	await frames(3)

	# 7a. _quit_now during 0.16s audio fade blocks simulation, auto-pickup, services callbacks, and UI mutations.
	app.prefs.auto_pickup = false
	await tap(KEY_ESCAPE)
	await choose("shop")
	await choose("offer:" + HarborServices.BOOST)
	check(app.harbor.pending == HarborServices.BOOST, "pending shop offer armed before quit fade")
	await tap(KEY_ESCAPE)
	await choose("resume")
	app.boat.engine = false
	await physics_frames(4)
	var crate_x: float = float(app.voyage.field.offset_x) + app.boat.position.x
	var crate_z: float = float(app.voyage.field.offset_z) + app.boat.position.z - 2.0
	app.world.spawn({"id": "sandbox_quit_crate", "kind": "crate", "x": crate_x, "z": crate_z})
	await physics_frames(2)
	check(app.world.active.has("sandbox_quit_crate") and float(app.world.active["sandbox_quit_crate"].dist) <= 5.0, "crate positioned within auto-pickup range before quit")
	app.prefs.auto_pickup = true
	app.boat.engine = true
	app.boat.command = Vector2(0.0, 1.0)
	app.boat.linear_velocity = Vector3(0.0, 0.0, -4.0)
	var sky_before: float = app.voyage.sky.time
	var metres_before: float = app.voyage.d.metres
	var pose_before: Transform3D = app.boat.transform
	var parts_before: int = app.voyage.d.parts
	var crates_before: int = app.voyage.d.crates
	var ack_before := provider.completed
	var toast_before: String = app.hud.toast
	var quit_attempts_before := flaky.slot_attempts
	quit_calls = 0
	app._quit_callback = _on_test_quit
	check(app.audio.loops["ocean"].stream != null, "ocean audio stream present before quit fade")
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(app.quitting and not app.initialized and paused, "WM_CLOSE_REQUEST enters quitting freeze")
	check(app.audio.paused_for_exit and app.audio.loops["ocean"].stream == null, "quit stops audio for 0.16s fade")
	check(app.harbor.pending == "" and app.harbor.pending_slot == 0 and app.harbor.pending_world == -1, "quit clears pending harbor transaction")
	check(quit_calls == 0 and flaky.slot_attempts == quit_attempts_before + 1, "quit waits for 0.16s audio fade after final save")
	provider.resolve(HarborServices.BOOST, "quit_fade_tx")
	provider.reject()
	provider.availability_changed.emit()
	check(not app.harbor.offer(HarborServices.BOOST), "harbor.offer blocked during quit fade")
	app._auto_pickup()
	app.pressed("pause")
	app.pressed("collect")
	app.pressed("save")
	app.pressed("photo")
	app.ui.show_page("pause")
	app.ui.refresh()
	app.ui.back()
	app._resize()
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	send_key_instant(KEY_ESCAPE, true)
	send_key_instant(KEY_ESCAPE, false)
	send_key_instant(KEY_E, true)
	send_key_instant(KEY_E, false)
	send_key_instant(KEY_F5, true)
	send_key_instant(KEY_F5, false)
	await physics_frames(3)
	check(quit_calls == 0, "still inside 0.16s audio fade after 3 physics frames")
	check(is_equal_approx(float(app.voyage.sky.time), sky_before) and is_equal_approx(float(app.voyage.d.metres), metres_before) and app.boat.transform.is_equal_approx(pose_before), "simulation and boat physics frozen during quit fade")
	check(app.world.active.has("sandbox_quit_crate") and not app.voyage.d.used.has("sandbox_quit_crate") and int(app.voyage.d.crates) == crates_before, "auto-pickup blocked during quit fade")
	check(int(app.voyage.d.parts) == parts_before and provider.completed == ack_before, "services callbacks blocked during quit fade")
	check(flaky.slot_attempts == quit_attempts_before + 1, "no extra disk writes during quit fade")
	check(app.page == "" and not app.ui.visible and app.hud.toast == toast_before and not app.hud.photo, "UI and HUD mutations blocked during quit fade")
	await create_timer(0.22, true, false, true).timeout
	check(quit_calls == 1, "quit completes once after 0.16s audio fade")
	app._quit_callback = Callable()
	app.queue_free()
	await frames(4)
	paused = false

	# 7b. _quit_now from save_fail discard_exit blocks stale UI clicks and mutations during 0.16s fade.
	flaky.fail_slot_writes = 0
	flaky.fail_profile_writes = 0
	app = load("res://main.tscn").instantiate()
	app.saves = flaky
	quit_on_go_back = true
	root.add_child(app)
	await frames(4)
	check(not quit_on_go_back, "app _ready enforces quit_on_go_back false")
	provider = FakeProvider.new()
	app.harbor.install(provider)
	app.harbor._mobile = true
	await choose("continue")
	await choose("load:1")
	await physics_frames(6)
	flaky.fail_slot_writes = 1
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await frames(4)
	check(app.page == "save_fail" and app.save_failed_action == "quit", "save_fail opened for discard_exit quit fade test")
	var holder_before: Control = app.ui.holder
	var cancel_btn := find_button("cancel")
	var discard_btn := find_button("discard_exit")
	quit_calls = 0
	app._quit_callback = _on_test_quit
	discard_btn.grab_focus()
	await frames(2)
	send_key_instant(KEY_ENTER, true)
	await frames(1)
	send_key_instant(KEY_ENTER, false)
	await frames(1)
	check(app.quitting and not app.initialized and paused and quit_calls == 0, "discard_exit enters 0.16s quit fade")
	check(app.audio.paused_for_exit and app.audio.loops["ocean"].stream == null, "discard_exit quit stops audio for fade")
	if is_instance_valid(cancel_btn):
		cancel_btn.pressed.emit()
	if is_instance_valid(discard_btn):
		discard_btn.pressed.emit()
	app.pressed("cancel")
	app.pressed("discard_exit")
	app.pressed("back")
	app.ui.show_page("title", false)
	app.ui.refresh()
	app.ui.back()
	app._resize()
	send_key_instant(KEY_ESCAPE, true)
	send_key_instant(KEY_ESCAPE, false)
	await frames(2)
	check(quit_calls == 0, "discard_exit quit still waiting for 0.16s fade")
	check(app.page == "save_fail" and app.ui.active_page == "save_fail" and is_same(app.ui.holder, holder_before) and app.playing, "save_fail UI frozen without mutations during quit fade")
	await create_timer(0.22, true, false, true).timeout
	check(quit_calls == 1, "discard_exit quit completes once after 0.16s audio fade")
	app._quit_callback = Callable()
	paused = false
	return true
