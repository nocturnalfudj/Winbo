/// @function sldr_camera_shake_setting_down_stop
/// @summary Save the camera shake setting once the slider is released.
function sldr_camera_shake_setting_down_stop() {
	with(o_camera){
		//Save Camera Shake
		camera_save_shake();
	}
}