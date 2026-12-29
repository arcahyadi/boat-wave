class_name HelmInput
extends RefCounted

const KEYS := {
	"port":[KEY_A,KEY_LEFT], "starboard":[KEY_D,KEY_RIGHT],
	"ahead":[KEY_W,KEY_UP], "astern":[KEY_S,KEY_DOWN],
	"camera":[KEY_C], "engine":[KEY_X], "horn":[KEY_H],
	"lamps":[KEY_L], "wipe":[KEY_V], "glass":[KEY_G], "cast":[KEY_F], "collect":[KEY_E],
	"journal":[KEY_J], "upgrade":[KEY_U], "radio":[KEY_R], "photo":[KEY_P],
	"pilot":[KEY_T], "save":[KEY_F5], "menu":[KEY_ESCAPE], "hide_ui":[KEY_TAB],
	"wave":[KEY_1],"cross_wave":[KEY_2],"weather":[KEY_3],"rescue":[KEY_0],
	"markers":[KEY_F3], "hold":[KEY_SPACE]
}
const PAD := {"camera":JOY_BUTTON_RIGHT_SHOULDER,"menu":JOY_BUTTON_START,
	"glass":JOY_BUTTON_LEFT_STICK,"wipe":JOY_BUTTON_RIGHT_STICK,
	"cast":JOY_BUTTON_X,"collect":JOY_BUTTON_A,"engine":JOY_BUTTON_B,
	"upgrade":JOY_BUTTON_Y,"radio":JOY_BUTTON_DPAD_LEFT,"lamps":JOY_BUTTON_DPAD_UP,
	"horn":JOY_BUTTON_DPAD_DOWN,"pilot":JOY_BUTTON_DPAD_RIGHT,
	"journal":JOY_BUTTON_LEFT_SHOULDER,"photo":JOY_BUTTON_BACK}
var virtual := Vector2.ZERO
var pad := false

func _init() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action,.19)
		for key: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action,ev)
		if PAD.has(action):
			var pb := InputEventJoypadButton.new()
			pb.button_index = PAD[action]
			pb.device = -1
			InputMap.action_add_event(action,pb)
	for i in 8:
		var name: String = ["port","starboard","ahead","astern","look_l","look_r","look_u","look_d"][i]
		if not InputMap.has_action(name):
			InputMap.add_action(name,.18)
		var stick := InputEventJoypadMotion.new()
		stick.axis = i/2
		stick.axis_value = -1.0 if i%2==0 else 1.0
		stick.device = -1
		if not InputMap.action_has_event(name,stick):
			InputMap.action_add_event(name,stick)
	if InputMap.has_action("ui_cancel"):
		var has_cancel_b := false
		for ev: InputEvent in InputMap.action_get_events("ui_cancel"):
			var jb := ev as InputEventJoypadButton
			if jb != null and jb.button_index == JOY_BUTTON_B and jb.device == -1:
				has_cancel_b = true
				break
		if not has_cancel_b:
			var cancel_b := InputEventJoypadButton.new()
			cancel_b.button_index = JOY_BUTTON_B
			cancel_b.device = -1
			InputMap.action_add_event("ui_cancel",cancel_b)

func steer_touch(offset: Vector2) -> void:
	var strength := clampf(inverse_lerp(10., 55., offset.length()), 0., 1.)
	virtual = offset.normalized() * strength

func move() -> Vector2:
	var axis := Input.get_vector("port","starboard","astern","ahead",.18)
	# The screen's positive Y points down. The boat's positive throttle is ahead.
	return Vector2(virtual.x,-virtual.y) if virtual.length_squared()>0.001 else axis

func release() -> void:
	virtual = Vector2.ZERO
