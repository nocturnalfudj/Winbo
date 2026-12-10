/// @function sldr_camera_shake_setting_active_main
/// @summary Apply camera shake slider adjustments (saved on release).
function sldr_camera_shake_setting_active_main() {
	if(value_current != value_previous){
		var _value_current;
		_value_current = value_current;
	
		with(o_camera){
			//Update Camera Shake Factor Value
			shake_magnitude_factor = _value_current;
		}
	}
}