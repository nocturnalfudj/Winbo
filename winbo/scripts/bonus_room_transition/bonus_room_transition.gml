/// @function bonus_room_transition
/// @summary Handle direct room transition for bonus rooms (bypasses presence room)
/// @param {asset.GMRoom} _target_room The room to transition to
/// @returns {bool} True if the transition request was accepted.
function bonus_room_transition(_target_room) {
	var _was_bonus_room_active;
	_was_bonus_room_active = o_director.bonus_room_active;
	
	var _bonus_room_origin;
	_bonus_room_origin = o_director.bonus_room_origin;
	
	var _is_bonus_return;
	_is_bonus_return = _was_bonus_room_active && (_target_room == _bonus_room_origin);

	var _spawn_context;
	_spawn_context = _is_bonus_return
		? PlayerSpawnContext.bonus_return
		: PlayerSpawnContext.bonus_start;
	
	// Bonus-room arrivals and returns spawn cleanly at full scale without the
	// level-entry sequence or grow-in scale animation.
	if(!director_gameplay_transition_request(
		_target_room,
		director_gameplay_transition_options_build(_target_room, false, false, false, GameState.play, _spawn_context)
	)){
		return false;
	}
	
	// If we're NOT currently in a bonus room, store origin
	if (!_was_bonus_room_active) {
		bonus_parent_capture();
		// Store current room as origin (for return trip)
		o_director.bonus_room_origin = room;
		o_director.bonus_room_active = true;
		
		// Store player's current position (to restore when returning)
		with (o_player) {
			o_director.bonus_room_entry_x = x;
			o_director.bonus_room_entry_y = y;
		}
		
		sdm("Entering bonus room from: " + room_get_name(room), LOG_COLOUR_COMMAND_SUCCESS);
	}
	else {
		// We're leaving a bonus room
		// Check if target is our origin (returning to main level)
		if (_target_room == _bonus_room_origin) {
			o_director.bonus_room_origin = noone;
			o_director.bonus_room_active = false;
			// Keep entry position - cleared after player spawns
			
			sdm("Returning to main level from bonus room", LOG_COLOUR_COMMAND_SUCCESS);
		}
		// Otherwise we're going to another bonus room (nested)
		else {
			sdm("Transitioning between bonus rooms", LOG_COLOUR_COMMAND_SUCCESS);
		}
	}
	
	// DO NOT reset level timer (bonus room is part of the level)
	return true;
}

/// Keep the current attempt intact while the nonpersistent parent room is
/// unloaded. Room instance IDs change, but authored placements stay fixed.
function bonus_parent_capture() {
	var _remaining = {};
	with (o_pickup) {
		if (state == PickupState.create || state == PickupState.idle) {
			_remaining[$ bonus_placement_key()] = true;
		}
	}
	var _checkpoint = "";
	with (o_checkpoint) {
		if (checkpoint_active) _checkpoint = bonus_placement_key();
	}
	o_director.bonus_parent_state = {origin:room, remaining:_remaining, checkpoint:_checkpoint};
}

function bonus_placement_key() {
	return object_get_name(object_index) + "/" + string(xstart) + "/" + string(ystart);
}

function bonus_parent_restore() {
	var _parent = o_director.bonus_parent_state;
	if (is_undefined(_parent) || _parent.origin != room) return;
	with (o_pickup) {
		if (is_undefined(_parent.remaining[$ bonus_placement_key()])) instance_destroy();
	}
	with (o_checkpoint) {
		if (_parent.checkpoint == bonus_placement_key()) {
			checkpoint_active = true;
			image_system_setup(sprite_jump,ANIMATION_FPS_DEFAULT,true,true,16,IMAGE_LOOP_FULL);
			sprite_current_frame = 0;
		}
	}
}

/// @function bonus_room_exit_to_origin
/// @summary Leave the current bonus room and come back out of its Bonus Room Door in the parent level.
/// @returns {bool} True if the transition request was accepted.
function bonus_room_exit_to_origin() {
	// Entered through a Bonus Room Door: return to where Winbo went in.
	if(o_director.bonus_room_active && (o_director.bonus_room_origin != noone)){
		return bonus_room_transition(o_director.bonus_room_origin);
	}

	// Started straight from Level Select or the room editor, so no door was used.
	// Bonus rooms are registered with their parent level as the next level.
	var _bonus_room;
	_bonus_room = room;
	if(director_environment_resolve_room(_bonus_room) != Environment.bonus_room_environment){
		return false;
	}

	var _parent_level;
	_parent_level = level_select_get_next_level(_bonus_room);
	if(is_undefined(_parent_level)){
		return false;
	}

	var _parent_room;
	_parent_room = _parent_level.level_room;

	var _options;
	_options = director_gameplay_transition_options_build(_parent_room, false, false, false, GameState.play, PlayerSpawnContext.bonus_return);
	_options.setup_script = bonus_room_return_setup_outside_door;

	if(!director_gameplay_transition_request(_parent_room, _options)){
		return false;
	}

	o_director.bonus_room_origin = noone;
	o_director.bonus_room_active = false;
	o_director.bonus_room_entry_x = 0;
	o_director.bonus_room_entry_y = 0;
	o_director.bonus_room_return_door_target = _bonus_room;

	sdm("Returning to " + room_get_name(_parent_room) + " from directly started bonus room " + room_get_name(_bonus_room), LOG_COLOUR_COMMAND_SUCCESS);
	return true;
}

/// @function bonus_room_return_setup_outside_door
/// @summary Gameplay transition setup that spawns Winbo on the floor at the parent level's door into the bonus room.
/// @param {struct} _request Active gameplay transition request.
/// @returns {bool} True to continue the transition.
function bonus_room_return_setup_outside_door(_request) {
	var _bonus_room;
	_bonus_room = o_director.bonus_room_return_door_target;
	o_director.bonus_room_return_door_target = noone;

	var _door_found, _door_x, _door_y;
	_door_found = false;
	_door_x = 0;
	_door_y = 0;
	with(o_door_bonus){
		if(!_door_found && (room_target == _bonus_room)){
			_door_found = true;
			_door_x = x;
			_door_y = y;
		}
	}

	if(_door_found){
		// director_spawn_player uses these once the bonus room is no longer active.
		o_director.bonus_room_entry_x = _door_x;
		o_director.bonus_room_entry_y = _door_y;
	}
	else{
		sdm("No Bonus Room Door in " + room_get_name(room) + " leads to " + room_get_name(_bonus_room) + "; using the level start", LOG_COLOUR_COMMAND_ERROR);
	}

	director_room_enter_gameplay(_request);

	if(_door_found){
		// The door is placed by its centre, so settle Winbo onto the floor beneath it.
		// Actors spawn at zero scale, so probe with the full-size mask Winbo arrives at.
		with(o_player){
			var _xscale_spawn, _yscale_spawn;
			_xscale_spawn = image_xscale;
			_yscale_spawn = image_yscale;
			image_xscale = 1;
			image_yscale = 1;

			var _settle_limit;
			_settle_limit = 1024;
			while((_settle_limit > 0) && place_meeting(x, y, move_collision_object)){
				y -= 1;
				_settle_limit -= 1;
			}

			var _y_clear;
			_y_clear = y;
			_settle_limit = 1024;
			while((_settle_limit > 0) && !place_meeting(x, y + 1, move_collision_object)){
				y += 1;
				_settle_limit -= 1;
			}
			if(_settle_limit <= 0){
				// No floor below the door: leave Winbo clear of walls and let gravity act.
				y = _y_clear;
			}

			image_xscale = _xscale_spawn;
			image_yscale = _yscale_spawn;

			// The anchor transform drives position, so it must match the settled spot.
			transform_set(transform[TransformType.anchor], TransformValue.y, y, false);
		}
	}

	return true;
}
