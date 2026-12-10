/// @function sldr_pfx_setting_down_stop
/// @summary Save the PFX setting once the slider is released.
function sldr_pfx_setting_down_stop() {
	with(o_pfx){
		//Save PFX Setting
		pfx_save();
	}
}