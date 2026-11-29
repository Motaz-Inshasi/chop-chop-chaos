class_name Haptic
extends RefCounted
## Phone vibration (Android). Switched off in settings with Haptic.on = false.

static var on = true

static func buzz(ms: int) -> void:
	if on and OS.has_feature("mobile"): Input.vibrate_handheld(ms)
