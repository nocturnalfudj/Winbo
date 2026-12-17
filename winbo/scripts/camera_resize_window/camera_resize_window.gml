/// Resize the application window and GUI to the specified dimensions.
function camera_resize_window(_width,_height){
	// Cocoa sizes windows in points. Never feed an already measured
	// drawable back into window_set_size as that would resize it again.
	var _measured = os_type == os_macosx && o_camera.backing_stable >= 3;
	if (IS_MOBILE) {
		var _scale = TESTING_MOBILE_ON_DESKTOP ? WINDOW_SCALE_X : 1;
		window_set_size(_width*_scale,_height*_scale);
	} else if (!_measured && o_camera.borderless) {
		window_set_size(display_get_width(),display_get_height());
	} else if (!_measured && !o_camera.fullscreen) {
		// Fit a windowed framebuffer inside the work area, reserving room for window chrome.
		var _fit = global.win_review && !global.win_native_review ? 1 : min(1,(display_get_width()-24)/_width,(display_get_height()-96)/_height);
		window_set_size(round(_width*_fit),round(_height*_fit));
	}

	if (!_measured && !o_camera.fullscreen) o_master.alarm[MasterAlarm.center_window] = 2;
	surface_resize(application_surface,_width,_height);
	display_set_gui_size(_width,_height);
}
