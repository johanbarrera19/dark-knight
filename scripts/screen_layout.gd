extends RefCounted


static func mobile_hud() -> bool:
	return OS.has_feature("android") or (OS.is_debug_build() and "--preview-mobile-hud" in OS.get_cmdline_user_args())


static func safe_rect(viewport: Viewport, bounds: Rect2) -> Rect2:
	if not OS.has_feature("android"):
		return bounds
	var screen_area := Rect2(DisplayServer.get_display_safe_area())
	if not screen_area.has_area():
		return bounds
	var local_area := (viewport.get_screen_transform().affine_inverse() * screen_area).intersection(bounds)
	return local_area if local_area.has_area() else bounds
