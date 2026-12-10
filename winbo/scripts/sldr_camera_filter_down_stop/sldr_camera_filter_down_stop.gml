/// @function sldr_camera_filter_down_stop
/// @summary Save camera filter settings once the slider is released.
function sldr_camera_filter_down_stop() {
	with(o_camera){
		//Save Filters
		camera_save_filters();
	}
}