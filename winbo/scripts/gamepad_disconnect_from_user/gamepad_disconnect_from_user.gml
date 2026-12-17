/// @function gamepad_disconnect_from_user
/// @summary Remove a gamepad from its user when disconnected.
/// @param _pad_index Index of the gamepad.
/// @returns {void}
function gamepad_disconnect_from_user(_pad_index){
	//Remove Gamepad from User
	with(gamepad[_pad_index].user){
		input_device = -1;
		
		sdm("user " + string(user_id) + " input device disconnect: " + string(_pad_index));
	}
	
	//Remove User from Gamepad
	gamepad[_pad_index].user = noone;
	sdm("gamepad " + string(_pad_index) + " user disconnect");
}

/// Keep menu control and Winbo's gameplay attached to the same controller.
/// Losing an unused controller must leave the active device alone.
function gamepad_handle_loss(_pad_index){
	if (gamepad[_pad_index].user != noone) gamepad_disconnect_from_user(_pad_index);
	if (rumble_device == _pad_index) rumble_device = -1;
	if (global.gamepad_device_ui_control != _pad_index) return;

	global.gamepad_device_ui_control = -1;
	user[0].gamepad_using = false;
	for (var _i = 0; _i < GAMEPAD_DEVICE_MAX; _i++){
		if (!gamepad[_i].connected) continue;
		gamepad_connect_to_first_available_user(_i);
		global.gamepad_device_ui_control = _i;
		break;
	}
}
