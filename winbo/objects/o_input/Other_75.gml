if((!IS_MOBILE) && (GAMEPAD_ENABLE)){
	var _event_type;
	_event_type = ds_map_find_value(async_load, "event_type");

	#region Gamepad Event
		var _pad_index;
		_pad_index = ds_map_find_value(async_load, "pad_index");
		if (!is_real(_pad_index) || _pad_index < 0 || _pad_index >= GAMEPAD_DEVICE_MAX) exit;
	
		switch(_event_type){
			case "gamepad discovered":
				//Gamepad Connected
				gamepad[_pad_index].connected = true;
				sdm("gamepad discovered: " + string(_pad_index));
				
				//If No Device Set to Control UI
				if(global.gamepad_device_ui_control == -1){
					//Set the gamepad that just connected
					global.gamepad_device_ui_control = _pad_index;
					sdm("gamepad ui control set: " + string(_pad_index));
				}
				
				//Connect to First Available User (without a gamepad assigned already)
				gamepad_connect_to_first_available_user(_pad_index);
				
				sdm("");
			break;
	
			case "gamepad lost":
				//Gamepad Lost Connection
				gamepad[_pad_index].connected = false;
				sdm("gamepad lost: " + string(_pad_index));
				
				gamepad_handle_loss(_pad_index);
				
				sdm("");
			break;
		}
	#endregion
}
