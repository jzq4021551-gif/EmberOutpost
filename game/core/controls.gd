extends RefCounted

# InputMap is installed at runtime so tests and play use the same physical keys.
const KEYS := {
	"walk_forward": [KEY_W], "walk_back": [KEY_S], "walk_left": [KEY_A], "walk_right": [KEY_D],
	"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "jump": [KEY_SPACE],
	"reload": [KEY_R], "pistol": [KEY_1], "rifle": [KEY_2], "swap": [KEY_Q],
	"bash": [KEY_V], "advance": [KEY_F], "interact": [KEY_E],
	"heal": [KEY_H], "eat": [KEY_G]
}
const MOUSE := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}

static func install(device := 0) -> void:
	for id: String in KEYS:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id)
		for code: int in KEYS[id]:
			var event := InputEventKey.new()
			event.device = device
			event.physical_keycode = code
			InputMap.action_add_event(id, event)
	for id: String in MOUSE:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id)
		var event := InputEventMouseButton.new()
		event.device = device
		event.button_index = MOUSE[id]
		InputMap.action_add_event(id, event)
