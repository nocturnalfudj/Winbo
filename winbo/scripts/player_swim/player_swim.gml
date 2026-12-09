/// Swimming shares the move/dash states so hazards, damage and room transitions
/// continue through the normal player collision path.
function player_swim_setup(){
	swim_active = false;
	swim_previous_x = x;
	swim_previous_y = y;
	liquid_surface_previous_x = x;
	liquid_surface_previous_y = bbox_bottom;
	swim_dash_visual = false;
	swim_dash_direction = 0;
	swim_dash_face_horizontal = 1;
	swim_direction_previous = -1;
	swim_dash_input_previous = 0;
	swim_dash_input_pressed = false;
	swim_dash_input_direction = 0;
	swim_bubble_countdown = 0;
	// spr_player_swim_dash finishes its main torpedo spin at frame 12, with
	// frames 12-16 settling back to neutral. Gate the next dash on frame 12 and
	// buffer a tap only in the final two frames of the spin (frames 10-11).
	swim_dash_ready_frame = 12;
	swim_dash_buffer_frame = 10;
	swim_dash_chain_pending = false;
	swim_dash_chain_direction = 0;
	swim_acceleration = 1.8;
	swim_drag = 0.88;
	swim_dash_factor = 0.55;
}

function player_swim_contact_update(){
	var _can_swim = state == PlayerState.move || state == PlayerState.dash
		|| state == PlayerState.float || state == PlayerState.dive_spring;
	var _liquid = liquid_volume_at(x, y);
	player_liquid_surface_crossing_update();
	var _submerged = _can_swim && (_liquid != noone);
	var _surface_jump = swim_active && _can_swim && _liquid == noone
		&& player_liquid_surface_find(swim_previous_x, swim_previous_y, x, y, true) != undefined;
	var _continuous = _submerged && swim_active
		&& liquid_segment_submerged(_liquid.liquid_body, swim_previous_x, swim_previous_y, x, y);
	swim_previous_x = x;
	swim_previous_y = y;
	if(_submerged == swim_active && (!_submerged || _continuous)) return;
	swim_active = _submerged;
	swim_direction_previous = -1;
	swim_dash_visual = false;
	swim_dash_chain_pending = false;
	if(swim_active){
		jump_face_locked = false;
		jump_float_requested = false;
		player_look_cancel(true);
		player_secret_idle_cancel(false);
		player_frolic_clear();
		player_air_spin_clear();
		player_dive_spring_reset();
		if(state != PlayerState.dash) state = PlayerState.move;
		landing_smoke_armed = false;
		jump_hold_allow_countdown = 0;
		velocity.MultiplyFactor(0.65);
		dash_stamina = dash_stamina_max;
		dash_stamina_depleted = false;
		image_system_setup(spr_player_swim, 15, true, true, 5, IMAGE_LOOP_FULL);
		image_set_frame(image, 0);
		if(state == PlayerState.dash){
			swim_dash_direction = input_move_direction;
			swim_dash_face_horizontal = face_horizontal;
			swim_dash_visual = true;
			image_system_setup(spr_player_swim_dash, 15, true, false, 0, IMAGE_LOOP_FULL);
			image_set_frame(image, 0);
		}
		player_swim_bubbles(false, 90, true);
	}
	else{
		if(_surface_jump){
			player_swim_surface_jump();
		}
		else if(_can_swim){
			image_system_setup(state == PlayerState.dash ? sprite_dash : sprite_fall,
				ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
		}
	}
}

/// Give an upward surface crossing a normal jump without needing a button edge
/// or wall bump. Keep horizontal steering and any faster upward dash momentum.
function player_swim_surface_jump(){
	player_jump_face_begin();
	jump_float_requested = false;
	state = PlayerState.move;
	move_grounded = false;
	move_grounded_instance = noone;
	move_grounded_close = false;
	move_grounded_close_instance = noone;
	velocity.y = min(velocity.y, -input_move_acceleration_jump);
	acceleration.y = 0;
	move_gravity.Copy(move_gravity_rise);
	velocity_retention = velocity_retention_default;
	speed_stretch_enable = false;
	jump_hold_allow_countdown = jump_hold_allow_countdown_max;
	float_countdown = float_countdown_max;
	dash_stamina = dash_stamina_max;
	dash_stamina_depleted = false;
	image_system_setup(abs(velocity.x) > 5 ? sprite_jump_sideways : sprite_jump,
		ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
	with(o_camera){
		if(follow_jump_dampening_enable) follow_jump_dampening_factor = 0;
	}
}

function player_swim_bubbles(_fast, _direction, _entry = false){
	var _scale = random_range(0.75, 1.25);
	var _px = x, _py = y;
	var _sprite = _fast ? spr_fx_bubbles_fast : spr_fx_bubbles_slow;
	// Slow artwork ascends; fast artwork trails left of its right-hand origin.
	var _angle = _fast ? _direction : _direction + 90;
	if(_entry){
		// Bottom-origin artwork rises through the submerged part of the body.
		_py = bbox_bottom;
		_angle = 0;
	}
	else{
		_px -= lengthdir_x(width * 0.3, _direction);
		_py -= lengthdir_y(height * 0.3, _direction);
	}
	var _fx = fx_spawn_sprite_once(_px, _py, "lyr_pfx_foreground", _sprite, _scale, _scale, _angle, 15);
	liquid_bubbles_clip(_fx, liquid_volume_at(x, y));
}

function player_swim_tick(){
	var _dt = global.delta_time_factor_scaled;
	swim_bubble_countdown = max(0, swim_bubble_countdown - _dt);
	if(state != PlayerState.dash){
		dash_stamina = dash_stamina_max;
		dash_stamina_depleted = false;
	}
}

function player_swim_integrate(){
	// Restore every movement option after the actual integrator, including
	// the grounded case, so exiting water cannot leak altered land physics.
	var _gravity = move_gravity_enable;
	var _retention = velocity_retention;
	var _aerial_retention = velocity_retention_aerial;
	var _retention_y = velocity_retention_enable.y;
	move_gravity_enable = false;
	velocity_retention = swim_drag;
	velocity_retention_aerial = power(swim_drag, global.delta_time_factor_scaled);
	velocity_retention_enable.y = true;
	player_movement_update();
	move_gravity_enable = _gravity;
	velocity_retention = _retention;
	velocity_retention_aerial = _aerial_retention;
	velocity_retention_enable.y = _retention_y;
}

function player_swim_move(){
	character_health();
	if(state != PlayerState.move){
		swim_dash_chain_pending = false;
		return;
	}
	player_swim_tick();
	if(input_move_magnitude > 0.15){
		var _direction = (round(input_move_direction / 90) * 90) mod 360;
		if(swim_direction_previous >= 0 && _direction != swim_direction_previous && swim_bubble_countdown <= 0){
			player_swim_bubbles(false, input_move_direction);
			swim_bubble_countdown = SECOND * 0.2;
		}
		swim_direction_previous = _direction;
		dash_no_input_direction = input_move_direction;
		acceleration.AddMagnitudeDirection(swim_acceleration * min(1, input_move_magnitude), input_move_direction);
	}
	character_face(false);
	// A submerged floor is still swimmable, including the dash input.
	var _grounded = move_grounded;
	move_grounded = false;
	var _dash_current = input_current[UserControl.dash];
	var _dash_previous = input_previous[UserControl.dash];
	var _dash_pressed = _dash_current && !_dash_previous;
	var _dash_locked = swim_dash_visual
		&& (sprite_current == spr_player_swim_dash)
		&& (image != noone)
		&& image.animate
		&& (image.position < swim_dash_ready_frame);
	if(_dash_locked){
		// Buffer only taps near the end of the main spin so early mashing
		// cannot queue a delayed dash, while timed chains still fire on frame 12.
		if((image.position >= swim_dash_buffer_frame) && (swim_dash_input_pressed || _dash_pressed)){
			swim_dash_chain_pending = true;
			swim_dash_chain_direction = swim_dash_input_pressed ? swim_dash_input_direction
				: ((input_move_magnitude > 0.15) ? input_move_direction : swim_dash_direction);
		}
		input_current[UserControl.dash] = false;
	}
	else if(swim_dash_input_pressed){
		swim_dash_chain_pending = false;
		input_move_direction = swim_dash_input_direction;
		input_aim_direction = swim_dash_input_direction;
		input_move_magnitude = 1;
		input_current[UserControl.dash] = true;
		input_previous[UserControl.dash] = false;
	}
	else if(_dash_pressed){
		swim_dash_chain_pending = false;
	}
	else if(swim_dash_chain_pending){
		swim_dash_chain_pending = false;
		input_move_direction = swim_dash_chain_direction;
		input_aim_direction = swim_dash_chain_direction;
		input_move_magnitude = 1;
		input_current[UserControl.dash] = true;
		input_previous[UserControl.dash] = false;
	}
	character_dash();
	// The generated edge belongs only to swimming; keep the real button history.
	input_current[UserControl.dash] = _dash_current;
	input_previous[UserControl.dash] = _dash_previous;
	move_grounded = _grounded;
	if(state == PlayerState.dash){
		// No burst movement has run yet. The previous swim step may still
		// report floor contact, which mustn't turn this new dash into a bump.
		collision.Set(0, 0);
		swim_dash_direction = input_move_direction;
		swim_dash_face_horizontal = face_horizontal;
		swim_dash_visual = true;
		speed_stretch_enable = false;
		image_system_setup(spr_player_swim_dash, 15, true, false, 0, IMAGE_LOOP_FULL);
		image_set_frame(image, 0);
		player_swim_bubbles(true, input_move_direction);
	}
	player_collisions();
	player_swim_integrate();
	if(x < 0 || x > room_width || y < 0 || y > room_height) character_kill();
}

function player_swim_dash(){
	player_input();
	// Dash direction stays locked through the impulse; input polling still
	// consumes button edges so holding dash never repeats automatically.
	input_move_direction = swim_dash_direction;
	input_aim_direction = swim_dash_direction;
	character_health();
	if(state != PlayerState.dash){
		swim_dash_chain_pending = false;
		return;
	}
	player_swim_tick();
	bump_allow_countdown = bump_allow_countdown_max;
	dash_countdown -= global.delta_time_factor_scaled;
	if(dash_countdown > 0){
		acceleration.AddMagnitudeDirection(dash_acceleration * swim_dash_factor, swim_dash_direction);
	}
	else{
		state = PlayerState.move;
		velocity_retention = velocity_retention_default;
		speed_stretch_enable = false;
		// Swimming gates the next dash on the dash animation rather than dash_cooldown.
		dash_cooldown = 0;
	}
	character_face(false);
	player_collisions();
	player_swim_integrate();
}

function player_swim_visual_update(){
	if(!swim_active || (state != PlayerState.move && state != PlayerState.dash)) return;
	if(swim_dash_visual){
		if(sprite_current == spr_player_swim_dash && image.animate) return;
		swim_dash_visual = false;
		if(sprite_current != spr_player_swim_dash) swim_dash_chain_pending = false;
		character_face(false);
	}
	if(sprite_current != spr_player_swim){
		image_system_setup(spr_player_swim, 15, true, true, 5, IMAGE_LOOP_FULL);
		image_set_frame(image, 5);
	}
}

function liquid_bubbles_update(){
	if(!ambient_bubbles_enable || global.game_state != GameState.play) return;
	ambient_bubbles_countdown -= global.delta_time_factor_scaled;
	if(ambient_bubbles_countdown > 0) return;
	ambient_bubbles_countdown = random_range(SECOND * 0.6, SECOND * 1.4);
	// Sample the actual union rather than the body's enclosing rectangle.
	var _cell = liquid_body.cells[irandom(array_length(liquid_body.cells) - 1)];
	var _scale = random_range(0.75, 1.25);
	var _margin = min(90, (_cell.bottom - _cell.top) * 0.25);
	var _fx = fx_spawn_sprite_once(random_range(_cell.left, _cell.right),
		random_range(_cell.top + _margin, _cell.bottom),
		"lyr_pfx_foreground", spr_fx_bubbles_slow, _scale, _scale, 0, 15, 0.5);
	liquid_bubbles_clip(_fx, id);
}

// Disjoint scalar-only cells survive room changes without retaining instances.
// A bubble can cross any internal seam while staying clipped to the wet union.
function liquid_bubbles_clip(_fx, _liquid){
	if(_liquid == noone) return;
	_fx.fx_liquid_clip_enable = true;
	_fx.fx_liquid_clip_cells = _liquid.liquid_body.cells;
}

function player_liquid_surface_find(_x0, _y0, _x1, _y1, _up){
	var _result = undefined, _distance = infinity;
	for(var _i = 0; _i < instance_number(o_volume_liquid); _i++){
		var _v = instance_find(o_volume_liquid, _i);
		if(_v.liquid_body.owner != _v) continue;
		var _crossing = liquid_surface_crossing(_v.liquid_body, _x0, _y0, _x1, _y1, _up);
		if(_crossing == undefined) continue;
		var _d = abs(_crossing.surface.top - _y0);
		if(_d < _distance){
			_distance = _d;
			_result = _crossing;
		}
	}
	return _result;
}

/// Geometry owns effects, independent of state or which rectangle contains the
/// player. Side crossings and fully submerged seams have no exposed top to hit.
function player_liquid_surface_crossing_update(){
	var _up = bbox_bottom < liquid_surface_previous_y;
	var _crossing = player_liquid_surface_find(liquid_surface_previous_x,
		liquid_surface_previous_y, x, bbox_bottom, _up);
	if(_crossing != undefined){
		var _owner = _crossing.body.owner;
		var _surface = _crossing.surface;
		player_liquid_splash(_crossing.x, _surface.left, _surface.right,
			_surface.top, _owner.splash_colour);
		if((_owner.object_index == o_volume_water) || object_is_ancestor(_owner.object_index, o_volume_water)){
			var _water_sound = _up
				? choose(snd_water_leave_1, snd_water_leave_2)
				: choose(snd_water_enter_1, snd_water_enter_2);
			audio_sound_play(_water_sound, AudioChannel.sfx, false, 0, 0, true, 1, 1);
		}
		with(_owner) liquid_impulse(_crossing.x, _surface.top, 3, 128, !_up);
	}
	liquid_surface_previous_x = x;
	liquid_surface_previous_y = bbox_bottom;
}

function player_liquid_splash(_x, _left, _right, _top, _colour){
	var _spread = (bbox_right - bbox_left) * 0.45;
	var _count = irandom_range(12, 18);
	for(var _i = 0; _i < _count; _i++){
		part_particles_create_colour(o_pfx.part_system_foreground,
			clamp(_x + random_range(-_spread, _spread), _left, _right), _top,
			o_pfx.pfx_type_liquid_splash, _colour, 1);
	}
}

/// Arrow-key edges are independent of WASD and controller movement.
function player_swim_dash_input_update(_input_x, _input_y){
	var _previous = swim_dash_input_previous;
	var _left = _input_x < 0;
	var _right = _input_x > 0;
	var _up = _input_y < 0;
	var _down = _input_y > 0;
	var _current = (_left ? 1 : 0) | (_right ? 2 : 0) | (_up ? 4 : 0) | (_down ? 8 : 0);
	swim_dash_input_pressed = swim_active && ((_current & ~_previous) != 0);
	swim_dash_input_direction = point_direction(0, 0, _input_x, _input_y);
	swim_dash_input_previous = _current;
}
