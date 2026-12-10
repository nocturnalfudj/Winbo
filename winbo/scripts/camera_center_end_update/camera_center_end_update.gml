// View bounds mirrored to globals so per-instance visibility checks
// (camera_visible_check) read them without entering o_camera. NaN until the
// camera computes its first view, which those checks treat as visible.
global.camera_start_x = NaN;
global.camera_start_y = NaN;
global.camera_end_x = NaN;
global.camera_end_y = NaN;

/// Update cached start and end coordinates based on current position.
function camera_center_end_update() {
	start_x = x - width_half;
	start_y = y - height_half;
	end_x = x + width_half;
	end_y = y + height_half;
	
	global.camera_start_x = start_x;
	global.camera_start_y = start_y;
	global.camera_end_x = end_x;
	global.camera_end_y = end_y;
}