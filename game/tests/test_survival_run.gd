extends SceneTree
## Opt-in repeatable Survival endurance & M3/M4 balance probe on real main.tscn.
## Isolated .tools/qa storage, fixed 60 Hz, NOT part of default tools/test.ps1.
## Usage:
##   godot --headless --path game --fixed-fps 60 --script res://tests/test_survival_run.gd
##   godot --headless --path game --fixed-fps 60 --script res://tests/test_survival_run.gd -- --long
##   godot --headless --path game --fixed-fps 60 --script res://tests/test_survival_run.gd -- --long --seed=5819 --auto-pickup
##
## Measurement assumptions:
## - Real Survival slot 1, fixed seed (default 5819), offline (no HarborServices provider),
##   no weather override, no free resources, no state cheats, no automated fishing.
## - Active unpaused play steps: 18000 (5m default) or 144000 (40m --long) at 60 Hz.
## - Simple helmsman sails north, avoids close obstacles ahead, steers toward nearby visible
##   supplies (preferring fuel drums when fuel < 60%) or needed traders/unvisited islands,
##   and turns briefly if wedged. Normal pickup uses E; --auto-pickup opts into 'Ambil otomatis'.
## - Persediaan ('hold') opens only on actionable Survival thresholds (eat/drink <= 35%, repair
##   hull <= 52% or motor <= 50%, upright bail >= 38%, assist when stalled and guard <= 0);
##   menus are never polled per tick. Low energy (<= 15%) coasts until >= 45%. No upgrades are
##   installed (Tier-0 baseline); affordability logs both total wallet and net voyage-earned timing.

const DEFAULT_SEED := 5819
const DEFAULT_STEPS := 18000
const LONG_STEPS := 144000
const MIN_UPG_PARTS := 2
const METERS := ["hull", "motor", "water", "food", "drink", "energy"]
const COUNTS := ["cash", "parts", "xp", "rations", "bottles", "kits", "sunk"]
const IGNORE_KINDS := ["ghost", "beacon", "shadow", "whale"]

var app
var failed := 0
var checked := 0
var seed_value := DEFAULT_SEED
var long_mode := false
var want_auto_pickup := false
var helm_ahead := false
var helm_steer := 0
var hold_cd := 0
var engine_cd := 0
var last_used := 0
var last_sunk := 0
var resting := false
var visited_stops := {}
var c := {
	"menu_visits": 0, "menu_frames": 0, "manual": 0, "auto": 0,
	"eat": 0, "drink": 0, "repair": 0, "bail": 0, "refuel": 0, "buy": 0,
	"rest": 0, "assist": 0, "sink": 0, "fuel_stalls": 0, "motor_stalls": 0,
}

func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

func send_key(key: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap_key(key: Key) -> void:
	send_key(key, true)
	send_key(key, false)

func set_helm(ahead_on: bool, steer: int) -> void:
	if ahead_on != helm_ahead:
		if ahead_on:
			Input.action_press("ahead")
		else:
			Input.action_release("ahead")
		helm_ahead = ahead_on
	if steer != helm_steer:
		if helm_steer != 0:
			Input.action_release("port" if helm_steer < 0 else "starboard")
		if steer != 0:
			Input.action_press("port" if steer < 0 else "starboard")
		helm_steer = steer

func wait_menu(n := 2) -> void:
	for _i in n:
		if app.page == "":
			return
		await process_frame
		c.menu_frames = int(c.menu_frames) + 1

func choose(command: String) -> bool:
	await wait_menu(2)
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command and not btn.disabled:
			btn.grab_focus()
			await wait_menu(2)
			send_key(KEY_ENTER, true)
			await wait_menu(2)
			send_key(KEY_ENTER, false)
			await wait_menu(2)
			return true
	return false

func use_item(cmd: String, d: Dictionary, field: String, sign_dir: int, stat_key: String) -> bool:
	var before: float = float(d[field])
	if not await choose(cmd):
		return false
	var after: float = float(d[field])
	if (after > before) if sign_dir > 0 else (after < before):
		c[stat_key] = int(c[stat_key]) + 1
		return true
	return false

func close_menus() -> void:
	for _i in 5:
		if app.page == "":
			return
		tap_key(KEY_ESCAPE)
		if app.page == "":
			return
		await wait_menu(2)

func parse_args(args: PackedStringArray) -> bool:
	var i := 0
	while i < args.size():
		var arg: String = args[i]
		if arg == "--long":
			long_mode = true
		elif arg == "--auto-pickup":
			want_auto_pickup = true
		elif arg.begins_with("--seed=") and arg.substr(7).is_valid_int():
			seed_value = int(arg.substr(7))
		elif arg == "--seed" and i + 1 < args.size() and args[i + 1].is_valid_int():
			i += 1
			seed_value = int(args[i])
		elif arg.is_valid_int():
			seed_value = int(arg)
		else:
			check(false, "invalid or unknown argument: " + arg)
			return false
		i += 1
	if seed_value < 1 or seed_value > 2147483646:
		check(false, "seed must be in 1..2147483646, got %d" % seed_value)
		return false
	return true

func _initialize() -> void:
	await process_frame
	if parse_args(OS.get_cmdline_user_args()):
		if await run_survival() != true:
			check(false, "survival run did not finish")
	set_helm(false, 0)
	if is_instance_valid(app):
		app.queue_free()
	await process_frame
	await process_frame
	print("Survival run: %d checks, %d failures" % [checked, failed])
	quit(1 if failed > 0 else 0)

func needs_resupply(v: Voyage) -> bool:
	var d: Dictionary = v.d
	return (float(d.fuel) <= float(v.max_fuel()) - 45.0 and int(d.cash) >= 3200) \
		or (int(d.kits) < 1 and int(d.cash) >= 3500) \
		or (int(d.bottles) < 2 and int(d.cash) >= 900) \
		or (int(d.rations) < 2 and int(d.cash) >= 800)

func handle_nearest(v: Voyage, boat: Skiff, world: Encounters) -> void:
	var near: Dictionary = world.nearest
	if near.is_empty():
		return
	var nid: String = str(near.get("id", ""))
	var kind: String = str(near.get("kind", ""))
	if kind in OceanChart.SUPPLIES:
		if want_auto_pickup and (kind == "crate" or kind == "part"):
			var delta_v: Vector2 = near.get("delta", Vector2.ZERO)
			# Let main._auto_pickup() claim <= 5m crates/parts; fall back to manual E if passing abeam.
			if float(near.get("dist", 99.0)) <= 5.0 or boat.forward().dot(delta_v) >= 0.0:
				return
		var u0: int = v.d.used.size()
		tap_key(KEY_E)
		if v.d.used.size() > u0:
			c.manual = int(c.manual) + v.d.used.size() - u0
			last_used = v.d.used.size()
		return
	var is_island := kind == "island"
	if visited_stops.has(nid) or not ((is_island and (not v.d.used.has(nid) or needs_resupply(v))) or (kind in OceanChart.TRADERS and needs_resupply(v))):
		return
	visited_stops[nid] = true
	set_helm(false, 0)
	tap_key(KEY_E)
	if app.page != ("island" if is_island else "trade"):
		await close_menus()
		return
	c.menu_visits = int(c.menu_visits) + 1
	var d: Dictionary = v.d
	if is_island and not d.used.has(nid):
		var u0: int = d.used.size()
		if await choose("take") and d.used.size() > u0:
			c.manual = int(c.manual) + d.used.size() - u0
			last_used = d.used.size()
	for _i in 2:
		if float(d.fuel) > float(v.max_fuel()) - 45.0 or int(d.cash) < 3200:
			break
		if not await use_item("item:fuel", d, "fuel", 1, "refuel"):
			break
	for spec: Array in [["item:buy_kit", "kits", 1, 3500], ["item:bottle", "bottles", 2, 900], ["item:ration", "rations", 2, 800]]:
		if int(d[spec[1]]) < int(spec[2]) and int(d.cash) >= int(spec[3]):
			await use_item(str(spec[0]), d, str(spec[1]), 1, "buy")
	await close_menus()

func handle_hold(v: Voyage, boat: Skiff) -> void:
	var d: Dictionary = v.d
	var catch_arr: Array = d["catch"]
	var need_assist: bool = (float(d.fuel) <= 0.0 or (float(d.motor) <= 0.0 and int(d.kits) < 1)) and v.guard <= 0.0
	var need_repair: bool = int(d.kits) > 0 and (float(d.hull) <= 52.0 or float(d.motor) <= 50.0)
	var need_eat: bool = float(d.food) <= 35.0 and (int(d.rations) > 0 or not catch_arr.is_empty())
	var need_drink: bool = float(d.drink) <= 35.0 and int(d.bottles) > 0
	var can_bail: bool = boat.basis.y.y >= 0.25 and float(d.hull) > 0.0
	var need_bail: bool = can_bail and ((float(d.water) >= 38.0 and float(d.energy) >= 16.0) or float(d.water) >= 70.0)
	if not (need_assist or need_repair or need_eat or need_drink or need_bail):
		return
	set_helm(false, 0)
	tap_key(KEY_ESCAPE)
	if app.page != "pause" or not await choose("hold") or app.page != "hold":
		await close_menus()
		hold_cd = 180
		return
	c.menu_visits = int(c.menu_visits) + 1
	if need_assist:
		var s0: int = int(d.sunk)
		if await choose("assist") and int(d.sunk) > s0:
			c.assist = int(c.assist) + int(d.sunk) - s0
			last_sunk = int(d.sunk)
			resting = false
		await close_menus()
		hold_cd = 60
		return
	if need_repair:
		await use_item("item:repair", d, "kits", -1, "repair")
	if need_eat:
		await use_item("item:eat", d, "food", 1, "eat")
	if need_drink:
		await use_item("item:drink", d, "drink", 1, "drink")
	if can_bail and ((float(d.water) >= 38.0 and float(d.energy) >= 16.0) or float(d.water) >= 70.0):
		await use_item("item:bail", d, "water", -1, "bail")
	await close_menus()
	hold_cd = 60

func choose_steer(v: Voyage, boat: Skiff, world: Encounters) -> int:
	var fwd := boat.forward()
	var desired := Vector2.UP.angle()
	var avoid_dist := 1e6
	var avoid_side := 0.0
	var best_score := 1e6
	var best_dir := Vector2.ZERO
	var resupply := needs_resupply(v)
	var low_fuel := float(v.d.fuel) < float(v.max_fuel()) * 0.6
	for entry: Dictionary in world.active.values():
		if not entry.has("dist") or not entry.has("delta"):
			continue
		var dist: float = float(entry.dist)
		var kind: String = str(entry.get("kind", ""))
		var eid: String = str(entry.get("id", ""))
		if dist < 0.01 or dist > 95.0 or eid == "apparition" or kind in IGNORE_KINDS:
			continue
		var delta_v: Vector2 = entry.delta
		var dir := delta_v / dist
		var dot := fwd.dot(dir)
		var side := fwd.cross(delta_v)
		if kind == "island":
			if dist < 33.0 and dot > 0.1 and absf(side) < 28.0 and dist < avoid_dist:
				avoid_dist = dist
				avoid_side = side
			elif dist > 34.0 and dot > 0.4 and not visited_stops.has(eid) and (not v.d.used.has(eid) or resupply) and dist * 0.7 < best_score:
				best_score = dist * 0.7
				best_dir = dir
		elif kind in OceanChart.TRADERS:
			if dist < 13.0 and dot > 0.15 and absf(side) < 11.0 and dist < avoid_dist:
				avoid_dist = dist
				avoid_side = side
			elif resupply and dist > 14.0 and dist < 80.0 and dot > 0.45 and not visited_stops.has(eid) and dist * 0.8 < best_score:
				best_score = dist * 0.8
				best_dir = dir
		elif (kind == "log" or kind == "ice") and dist < 22.0 and dot > 0.35 and absf(side) < 7.0 and dist < avoid_dist:
			avoid_dist = dist
			avoid_side = side
		elif kind in OceanChart.SUPPLIES and dist > 4.0 and dist < 55.0 and dot > 0.45:
			var score := dist * (0.55 if kind == "drum" and low_fuel else 1.0)
			if score < best_score:
				best_score = score
				best_dir = dir
	if avoid_dist < 1e5:
		desired = fwd.angle() + (-1.05 if avoid_side >= 0.0 else 1.05)
	elif best_dir != Vector2.ZERO:
		desired = best_dir.angle()
	var err := angle_difference(fwd.angle(), desired)
	return 1 if err > 0.14 else (-1 if err < -0.14 else 0)

func valid_state(v: Voyage, boat: Skiff) -> bool:
	if not (boat.transform.is_finite() and app.camera.transform.is_finite() and boat.linear_velocity.is_finite() and boat.angular_velocity.is_finite()) or absf(boat.position.y) > 20.0:
		check(false, "vessel/camera physics state invalid (y=%.2f)" % boat.position.y)
		return false
	var d: Dictionary = v.d
	for k: String in METERS:
		var val: float = float(d[k])
		if not is_finite(val) or val < 0.0 or val > 100.01:
			check(false, "invalid survival meter %s=%.2f" % [k, val])
			return false
	var fv: float = float(d.fuel)
	var tv: float = float(d.temp)
	var mv: float = float(d.metres)
	if not is_finite(fv) or fv < 0.0 or fv > float(v.max_fuel()) + 0.01 or not is_finite(tv) or tv <= 20.0 or tv >= 50.0 or not is_finite(mv) or mv < 0.0:
		check(false, "invalid fuel/temp/distance state")
		return false
	for k: String in COUNTS:
		if int(d[k]) < 0:
			check(false, "negative survival counter %s=%d" % [k, int(d[k])])
			return false
	if v.sky.override_state != -1 or bool(d.creative):
		check(false, "unexpected weather override or creative mode")
		return false
	return true

func fmt_at(sec: float, metres: float, tag := "") -> String:
	return "none" if sec < 0.0 else "%.1fs@%.1fm%s" % [sec, metres, ("(%s)" % tag) if tag != "" else ""]

func run_survival() -> bool:
	var qa_dir := ProjectSettings.globalize_path("res://../.tools/qa/survival-" + str(Time.get_ticks_usec()))
	var packed := load("res://main.tscn") as PackedScene
	check(packed != null, "main.tscn loads")
	if packed == null:
		return false
	app = packed.instantiate()
	app.saves = SlotStore.new(qa_dir)
	root.add_child(app)
	await wait_menu(3)
	check(Engine.physics_ticks_per_second == 60, "fixed 60 Hz physics tick rate")
	check(app.page == "title" and not app.harbor.available(), "offline title without external services")
	if bool(app.prefs.get("auto_pickup", false)) != want_auto_pickup:
		var opened: bool = await choose("settings")
		var toggled: bool = opened and await choose("pref:auto_pickup")
		check(toggled, "toggle auto_pickup via settings")
		tap_key(KEY_ESCAPE)
		await wait_menu(2)
	check(bool(app.prefs.get("auto_pickup", false)) == want_auto_pickup, "auto_pickup matches run option")

	# Direct begin() matches test_crossing so the Survival seed is fixed and repeatable.
	app.new_creative = false
	app.begin(1, false, seed_value)
	await physics_frame
	await physics_frame
	c.menu_visits = 0
	c.menu_frames = 0
	var v: Voyage = app.voyage
	var boat: Skiff = app.boat
	var world: Encounters = app.world
	var f: SeaField = v.field
	check(app.playing and app.page == "" and not bool(v.d.creative) and v.slot == 1 and int(v.d.seed) == seed_value, "survival slot 1 started with fixed seed")
	check(app.saves.exists(1), "initial slot 1 saved")

	var min_upg_cents := 1 << 30
	for info: Array in Catalog.UPGRADES.values():
		min_upg_cents = mini(min_upg_cents, int(info[2]) * 100)
	var boat_tier1_cents := int(Catalog.PRICES[1]) * 100
	var tank_cap := float(v.max_fuel())
	var total_steps := LONG_STEPS if long_mode else DEFAULT_STEPS
	var steps := 0
	var frame_guard := 0
	var prev_t := v.sky.time
	var before_mem := OS.get_static_memory_usage() / 1048576.0
	var last_base := Vector2(f.offset_x, f.offset_z)
	var last_global := Vector2(boat.position.x, boat.position.z) + last_base
	var start_global := last_global
	var worst_jump := 0.0
	var shifts := 0
	var peak_sites := 0
	var weather_seen := {}
	var visited := {}
	var prev_cash: int = int(v.d.cash)
	var prev_parts: int = int(v.d.parts)
	var prev_fuel: float = float(v.d.fuel)
	var earned_cash := 0
	var earned_parts := 0
	var fuel_burned := 0.0
	var afford_s := 0.0 if (prev_parts >= MIN_UPG_PARTS or prev_cash >= min_upg_cents) else -1.0
	var afford_m := 0.0
	var afford_tag := "start" if afford_s >= 0.0 else ""
	var earned_s := -1.0
	var earned_m := 0.0
	var earned_tag := ""
	var boat_s := -1.0
	var boat_m := 0.0
	var tank_s := -1.0
	var tank_m := 0.0
	var was_fuel_empty := false
	var was_motor_dead := false
	var in_stall := false
	var stall_start_t := 0.0
	var stall_episodes := 0
	var stall_ticks := 0
	var max_resume_s := 0.0
	var seen_enc := {}
	var last_enc_t := -1.0
	var enc_gap_sum := 0.0
	var enc_gap_n := 0
	var enc_gap_max := 0.0
	var cached_steer := 0
	var stuck_ticks := 0
	var unstick_ticks := 0
	var unstick_dir := 1
	var state_ok := true
	last_used = v.d.used.size()
	last_sunk = int(v.d.sunk)

	while steps < total_steps:
		if unstick_ticks > 0:
			set_helm(not resting and boat.engine, unstick_dir)
			unstick_ticks -= 1
		else:
			if steps % 6 == 0:
				cached_steer = choose_steer(v, boat, world)
			set_helm(not resting and boat.engine, cached_steer if not resting else 0)
		await physics_frame
		frame_guard += 1
		if frame_guard > total_steps + 20000 or not app.playing or app.page != "" or app.hud.photo:
			check(false, "loop safety backstop or unexpected pause triggered")
			break
		if v.sky.time <= prev_t:
			continue
		prev_t = v.sky.time
		steps += 1
		hold_cd = maxi(0, hold_cd - 1)
		engine_cd = maxi(0, engine_cd - 1)
		if steps == 180:
			before_mem = OS.get_static_memory_usage() / 1048576.0

		var d: Dictionary = v.d
		weather_seen[v.sky.state] = true
		visited[v.sky.region] = true
		var base := Vector2(f.offset_x, f.offset_z)
		var global := Vector2(boat.position.x, boat.position.z) + base
		worst_jump = maxf(worst_jump, last_global.distance_to(global))
		if base != last_base:
			shifts += 1
		last_global = global
		last_base = base
		peak_sites = maxi(peak_sites, world.active.size())

		if int(d.sunk) > last_sunk:
			c.sink = int(c.sink) + int(d.sunk) - last_sunk
			last_sunk = int(d.sunk)
			resting = false
		if d.used.size() > last_used:
			c.auto = int(c.auto) + d.used.size() - last_used
			last_used = d.used.size()

		var cur_cash: int = int(d.cash)
		var cur_parts: int = int(d.parts)
		var cur_fuel: float = float(d.fuel)
		earned_cash += maxi(0, cur_cash - prev_cash)
		earned_parts += maxi(0, cur_parts - prev_parts)
		fuel_burned += maxf(0.0, prev_fuel - cur_fuel)
		prev_cash = cur_cash
		prev_parts = cur_parts
		prev_fuel = cur_fuel

		if afford_s < 0.0 and (cur_parts >= MIN_UPG_PARTS or cur_cash >= min_upg_cents):
			afford_s = v.sky.time
			afford_m = float(d.metres)
			afford_tag = "parts" if cur_parts >= MIN_UPG_PARTS else "cash"
		if earned_s < 0.0 and (earned_parts >= MIN_UPG_PARTS or earned_cash >= min_upg_cents):
			earned_s = v.sky.time
			earned_m = float(d.metres)
			earned_tag = "parts" if earned_parts >= MIN_UPG_PARTS else "cash"
		if boat_s < 0.0 and cur_cash >= boat_tier1_cents:
			boat_s = v.sky.time
			boat_m = float(d.metres)
		if tank_s < 0.0 and fuel_burned >= tank_cap:
			tank_s = v.sky.time
			tank_m = float(d.metres)

		var sight: Dictionary = world.sighting
		if not sight.is_empty() and float(sight.get("dist", 999.0)) < 150.0:
			var sid: String = str(sight.get("id", ""))
			if sid != "" and not seen_enc.has(sid):
				seen_enc[sid] = true
				if last_enc_t >= 0.0:
					var gap := v.sky.time - last_enc_t
					enc_gap_sum += gap
					enc_gap_n += 1
					enc_gap_max = maxf(enc_gap_max, gap)
				last_enc_t = v.sky.time

		var fuel_empty := cur_fuel <= 0.0
		var motor_dead := float(d.motor) <= 0.0
		if fuel_empty and not was_fuel_empty:
			c.fuel_stalls = int(c.fuel_stalls) + 1
		if motor_dead and not was_motor_dead:
			c.motor_stalls = int(c.motor_stalls) + 1
		was_fuel_empty = fuel_empty
		was_motor_dead = motor_dead

		if not resting and float(d.energy) <= 15.0:
			resting = true
			c.rest = int(c.rest) + 1
		elif resting and float(d.energy) >= 45.0:
			resting = false

		if (not boat.engine) or resting:
			stall_ticks += 1
			if not in_stall:
				in_stall = true
				stall_start_t = v.sky.time
				stall_episodes += 1
		elif in_stall and boat.speed >= 2.0:
			in_stall = false
			max_resume_s = maxf(max_resume_s, v.sky.time - stall_start_t)

		if boat.engine and not resting and boat.speed < 1.2:
			stuck_ticks += 1
			if stuck_ticks >= 180:
				stuck_ticks = 0
				unstick_ticks = 120
				unstick_dir = -unstick_dir
		elif boat.speed >= 1.5 or not boat.engine or resting:
			stuck_ticks = 0

		if not valid_state(v, boat):
			state_ok = false
			break
		await handle_nearest(v, boat, world)
		if hold_cd == 0:
			await handle_hold(v, boat)
		if app.page == "" and not boat.engine and float(d.fuel) > 0.0 and float(d.motor) > 0.0 and engine_cd == 0:
			tap_key(KEY_X)
			engine_cd = 30

	set_helm(false, 0)
	await close_menus()
	if in_stall:
		max_resume_s = maxf(max_resume_s, v.sky.time - stall_start_t)

	var after_mem := OS.get_static_memory_usage() / 1048576.0
	var avg_gap := enc_gap_sum / float(enc_gap_n) if enc_gap_n > 0 else 0.0
	var d_end: Dictionary = v.d
	var total_int := int(c.eat) + int(c.drink) + int(c.repair) + int(c.bail) + int(c.rest) + int(c.refuel) + int(c.buy)
	print("SURVIVAL_RUN seed=%d mode=%s auto_pickup=%s steps=%d(%.1fm) dist=%.1fm zones=%s weather=%s shifts=%d worst_jump=%.3fm peak_sites=%d mem=%.1f->%.1fMiB" % [
		seed_value, "long" if long_mode else "default", "on" if want_auto_pickup else "off",
		steps, v.sky.time / 60.0, float(d_end.metres), str(visited.keys()), str(weather_seen.keys()),
		shifts, worst_jump, peak_sites, before_mem, after_mem])
	print("SURVIVAL_BAL interventions=%d(eat=%d drink=%d repair=%d bail=%d rest=%d refuel=%d buy=%d) pickups=%d(manual=%d auto=%d) stalls=%d(fuel=%d motor=%d rest=%d stall_s=%.1f max_resume_s=%.1f) recoveries=%d(sink=%d assist=%d) menu=%d/%df" % [
		total_int, int(c.eat), int(c.drink), int(c.repair), int(c.bail), int(c.rest), int(c.refuel), int(c.buy),
		int(c.manual) + int(c.auto), int(c.manual), int(c.auto), stall_episodes, int(c.fuel_stalls), int(c.motor_stalls),
		int(c.rest), float(stall_ticks) / 60.0, max_resume_s, int(d_end.sunk), int(c.sink), int(c.assist), int(c.menu_visits), int(c.menu_frames)])
	print("SURVIVAL_PROG first_afford=%s first_earned=%s first_boat=%s first_100L=%s(burned=%.1fL) encounters=%d(avg_gap=%.1fs max_gap=%.1fs)" % [
		fmt_at(afford_s, afford_m, afford_tag), fmt_at(earned_s, earned_m, earned_tag),
		fmt_at(boat_s, boat_m), fmt_at(tank_s, tank_m), fuel_burned, seen_enc.size(), avg_gap, enc_gap_max])
	print("SURVIVAL_END cash=%s parts=%d xp=%d lv=%d fuel=%.1f/%d hull=%.0f motor=%.0f water=%.0f food=%.0f drink=%.0f energy=%.0f rations=%d bottles=%d kits=%d" % [
		Catalog.usd(int(d_end.cash)), int(d_end.parts), int(d_end.xp), v.level(), float(d_end.fuel), v.max_fuel(),
		float(d_end.hull), float(d_end.motor), float(d_end.water), float(d_end.food), float(d_end.drink), float(d_end.energy),
		int(d_end.rations), int(d_end.bottles), int(d_end.kits)])

	check(state_ok and steps == total_steps, "completed elapsed steps with valid runtime state")
	check(float(d_end.metres) > (1000.0 if long_mode else 300.0) and start_global.distance_to(last_global) > 100.0, "meaningful sustained movement")
	check(worst_jump < 1.5 and peak_sites <= 51 and after_mem < before_mem + 25.0, "origin continuity, bounded sectors and memory")
	check(app.save_fail_count == 0 and int(c.assist) + int(c.sink) == int(d_end.sunk), "clean saves and recovery accounting")
	return await verify_reload(v, boat, f)

func verify_reload(v: Voyage, boat: Skiff, f: SeaField) -> bool:
	var d: Dictionary = v.d
	var snap_pos: Vector3 = boat._placement.origin if boat._pending else boat.position
	var snap_offset := Vector2(f.offset_x, f.offset_z)
	var snap_local := Vector2(snap_pos.x, snap_pos.z)
	var snap_used_ids: Array = d.used.keys()
	var snap := {
		"cash": int(d.cash), "parts": int(d.parts), "xp": int(d.xp), "sunk": int(d.sunk),
		"metres": float(d.metres), "fuel": float(d.fuel), "hull": float(d.hull),
		"used": d.used.size(), "records": d.records.size(), "wave_h": f.height(Vector2.ZERO),
	}
	check(app.save_game(false), "end of run save succeeded")
	var saved: Dictionary = app.saves.read(1)
	var saved_offset: Array = saved.get("offset", [])
	check(not saved.is_empty() and not app.saves.recovered and int(saved.get("version", -1)) == SlotStore.VERSION and int(saved.get("seed", 0)) == seed_value and saved.get("creative", true) == false, "saved survival slot valid")
	check(saved_offset.size() == 2 and is_equal_approx(float(saved_offset[0]), snap_offset.x) and is_equal_approx(float(saved_offset[1]), snap_offset.y), "saved floating origin persisted")

	app.to_title()
	app.begin(1, true)
	# First 2 physics ticks drain lock_ticks without stepping Voyage, keeping restored state exact.
	await physics_frame
	await physics_frame
	var reloaded: Voyage = app.voyage
	var rd: Dictionary = reloaded.d
	check(app.playing and not bool(rd.creative) and reloaded.slot == 1 and int(rd.seed) == seed_value, "reloaded survival slot active")
	check(int(rd.cash) == int(snap.cash) and int(rd.parts) == int(snap.parts) and int(rd.xp) == int(snap.xp) and int(rd.sunk) == int(snap.sunk) and rd.used.size() == int(snap.used) and rd.records.size() == int(snap.records), "reloaded progress and claimed counts match")
	check(absf(float(rd.metres) - float(snap.metres)) < 0.01 and absf(float(rd.fuel) - float(snap.fuel)) < 0.01 and absf(float(rd.hull) - float(snap.hull)) < 0.01, "reloaded distance, fuel and hull match")
	check(Vector2(app.boat.position.x, app.boat.position.z).distance_to(snap_local) < 1.0 and absf(reloaded.field.height(Vector2.ZERO) - float(snap.wave_h)) < 0.001, "reloaded coordinates and wave phase match")
	# One active tick populates Encounters around the reloaded boat to verify claimed supplies stay gone.
	await physics_frame
	check(not app.world.active.is_empty(), "reloaded world populated active sectors")
	var respawned := false
	for entry: Dictionary in app.world.active.values():
		if str(entry.get("kind", "")) in OceanChart.SUPPLIES and str(entry.get("id", "")) in snap_used_ids:
			respawned = true
			break
	check(not respawned, "claimed supplies do not respawn after reload")
	return true
