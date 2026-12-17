/// @function character_kill
/// @summary Trigger death behavior for the controlled actor.
/// @returns {void} No return value.
function character_kill(){
	//Go to Death State
	state = death_state;
	// Falling out of a room can kill Winbo without first subtracting HP.
	if(object_index == o_player) win_hud_health(0);
}
