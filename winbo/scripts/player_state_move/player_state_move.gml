function player_state_move(){
	var _delta_time_scaled;
	_delta_time_scaled = global.delta_time_factor_scaled;

	//Input
	player_input();
	if(swim_active){
		player_swim_move();
		return;
	}
	player_drop_through_input_update();
	player_post_dash_update();

	var _bump_block, _landing_block;
	_bump_block = (sprite_current == sprite_bump) && (sprite_current_frame < (image.sprite_number - 1));
	_landing_block = player_landing_playing();

	player_look_update(_bump_block, _landing_block);

	var _secret_idle_gate_open, _secret_idle_gameplay_input;
	_secret_idle_gate_open = player_secret_idle_gate_open(_bump_block, _landing_block);
	_secret_idle_gameplay_input = player_look_active() || player_secret_idle_has_gameplay_input();

	if(secret_idle_phase != PLAYER_SECRET_IDLE_PHASE_INACTIVE){
		if(_secret_idle_gameplay_input || !_secret_idle_gate_open){
			player_secret_idle_cancel(true);
		}
		else{
			switch(secret_idle_phase){
				case PLAYER_SECRET_IDLE_PHASE_SITDOWN:
					if(sprite_current != sprite_sitdown){
						image_system_setup(sprite_sitdown, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
						image_set_frame(image, 0);
					}

					if(sprite_current_frame >= (image.sprite_number - 1)){
						player_secret_idle_begin_body();
					}
				break;

				case PLAYER_SECRET_IDLE_PHASE_INTRO:
					if(sprite_current != sprite_secret_idle){
						player_secret_idle_begin_body();
					}
					else if(sprite_current_frame >= 7){
						player_secret_idle_begin_loop();
					}
				break;

				case PLAYER_SECRET_IDLE_PHASE_LOOP:
					if(sprite_current != sprite_secret_idle){
						image_system_setup(sprite_secret_idle, ANIMATION_FPS_DEFAULT, true, true, 7, 17);
						image_set_frame(image, 7);
					}
				break;
			}
		}
	}
	else if(_secret_idle_gate_open && !_secret_idle_gameplay_input){
		secret_idle_inputless_time += _delta_time_scaled;

		if(secret_idle_inputless_time >= secret_idle_activation_time){
			player_secret_idle_start();
		}
	}
	else{
		secret_idle_inputless_time = 0;
	}

	var _frolic_allowed;
	_frolic_allowed = player_frolic_can_activate(_bump_block, _landing_block);
	player_frolic_update(_frolic_allowed);

	var _air_spin_playing;
	_air_spin_playing = player_air_spin_update_state();

	#region Sprite Update
		if(!player_look_active() && !_bump_block && !_landing_block && !image.is_playing_queued && !jump_startup_active){
			if(move_grounded){
				switch(secret_idle_phase){
					case PLAYER_SECRET_IDLE_PHASE_SITDOWN:
						if(sprite_current != sprite_sitdown){
							image_system_setup(sprite_sitdown, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
							image_set_frame(image, 0);
						}
					break;

					case PLAYER_SECRET_IDLE_PHASE_INTRO:
						if(sprite_current != sprite_secret_idle){
							player_secret_idle_begin_body();
						}
					break;

					case PLAYER_SECRET_IDLE_PHASE_LOOP:
						if(sprite_current != sprite_secret_idle){
							image_system_setup(sprite_secret_idle, ANIMATION_FPS_DEFAULT, true, true, 7, 17);
							image_set_frame(image, 7);
						}
					break;

					default:
						if(stationary){
							// Settle a released walk through the march-into-idle frames. It is a
							// plain sprite, not a queue, so any input or launch replaces it at once.
							if((sprite_current == sprite_walk) && (input_move_magnitude <= 0)){
								image_system_setup(sprite_transition_walk_to_idle, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
								image_set_frame(image, 0);
							}
							// Stationary still reflects last step here, so fresh input resumes the
							// walk cycle at once unless a wall blocks it (that case stays idle).
							else if((sprite_current == sprite_transition_walk_to_idle) && (input_move_magnitude > 0)
							&& (abs(lengthdir_x(1, input_move_direction)) > 0.1)
							&& !place_meeting(x + sign(lengthdir_x(1, input_move_direction)), y, move_collision_object)){
								image_system_setup(sprite_walk, ANIMATION_FPS_DEFAULT, true, true, 4, IMAGE_LOOP_FULL);
								image_set_frame(image, 4);
							}
							else if((sprite_current != sprite_idle) && ((sprite_current != sprite_transition_walk_to_idle) || !image.animate)){
								image_system_setup(sprite_idle, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
							}
						}
						else if(frolic_active){
							if(sprite_current != sprite_frolic){
								player_frolic_begin_sprite();
							}
							player_frolic_step_audio_update();
						}
						else{
							if(sprite_current != sprite_walk){
								if(sprite_current == sprite_land_sideways || sprite_current == sprite_land_second_sideways || sprite_current == sprite_land_frolic){
									image_system_setup(sprite_walk, ANIMATION_FPS_DEFAULT, true, true, 4, IMAGE_LOOP_FULL);
									image_set_frame(image, 1);
								}
								else if(sprite_current == sprite_frolic){
									player_frolic_end_to_walk();
								}
								else{
									image_system_setup(sprite_walk, ANIMATION_FPS_DEFAULT, true, true, 4, IMAGE_LOOP_FULL);
								}
							}
						}
					break;
				}
			}
			else{
				player_frolic_clear();

				if(_air_spin_playing){
					if(sprite_current != sprite_air_spin){
						player_air_spin_begin_sprite();
					}
				}
				// Post-dash owns the whole flight, so a rising dash exit never replays a jump.
				else if(post_dash_phase != PLAYER_POST_DASH_PHASE_INACTIVE){
					player_post_dash_sprite_update();
				}
				else{
					if((acceleration.y < 0) || (velocity.y < 0)){
						var _sideways = player_air_sideways();
						var _target = second_jump_active
							? (_sideways ? sprite_jump_second_sideways : sprite_jump_second)
							: (jump_frolic_active ? sprite_jump_frolic : (_sideways ? sprite_jump_sideways : sprite_jump));
						if(sprite_current != _target){
							image_system_setup(_target, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
						}
					}
					else{
						if(((sprite_current == sprite_jump_second) && image.animate)
						|| (((sprite_current == sprite_jump) || (sprite_current == sprite_jump_sideways) || (sprite_current == sprite_jump_second_sideways) || (sprite_current == sprite_jump_frolic)) && (sprite_current_frame < image.sprite_number - 1))){
						}
						else{
							if((sprite_current != sprite_fall) && (sprite_current != sprite_fall_sideways)){
								var _use_sideways_fall, _target_fall_sprite;
								_use_sideways_fall = player_air_sideways();
								_target_fall_sprite = _use_sideways_fall ? sprite_fall_sideways : sprite_fall;

								if(sprite_current == sprite_float){
									if(!image.is_playing_queued){
										var _float_transition_sprite;
										_float_transition_sprite = _use_sideways_fall ? sprite_transition_float_to_fall_sideways : sprite_transition_float_to_fall;
										image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
										image_system_queue_add_to_front(_float_transition_sprite, ANIMATION_FPS_DEFAULT);
									}
								}
								else if(sprite_current == sprite_bump){
									if(!image.is_playing_queued){
										var _bump_transition_sprite;
										_bump_transition_sprite = _use_sideways_fall ? sprite_transition_bump_to_fall_sideways : sprite_transition_bump_to_fall;
										image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
										image_system_queue_add_to_front(_bump_transition_sprite, ANIMATION_FPS_DEFAULT);
									}
								}
								else if((sprite_current == sprite_jump_sideways) && _use_sideways_fall){
									if(!image.is_playing_queued){
										image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
										image_system_queue_add_to_front(sprite_transition_jump_sideways_to_fall_sideways, ANIMATION_FPS_DEFAULT);
									}
								}
								else{
									image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
								}
							}
							else{
								var _should_use_sideways_fall, _current_fall_is_sideways;
								_should_use_sideways_fall = player_air_sideways();
								_current_fall_is_sideways = (sprite_current == sprite_fall_sideways);

								// The dive cancel spin finishes before Winbo turns sideways.
								if((_should_use_sideways_fall != _current_fall_is_sideways) && !player_dive_spring_cancel_playing()){
									var _target_fall_sprite;
									_target_fall_sprite = _should_use_sideways_fall ? sprite_fall_sideways : sprite_fall;
									// Turning out of the front fall after a dive spring passes
									// through the front-to-side in-between.
									if(dive_spring_fall_front_active && _should_use_sideways_fall){
										image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
										image_system_queue_add_to_front(sprite_transition_bump_to_fall_sideways, ANIMATION_FPS_DEFAULT);
									}
									else{
										image_set_sprite(image, _target_fall_sprite, false);
									}
								}
							}
						}
					}
				}
			}
		}
	#endregion

	//Update Health
	character_health();

	acceleration.AddMagnitudeDirection(INPUT_MOVE_ACCELERATION * input_move_magnitude, input_move_direction);

	#region Arrow Input
		if(win_arrow(vk_up)){
			input_current[UserControl.jump] = true;
		}

		if(!player_look_arrow_keys_captured() && win_arrow(vk_down,true)){
			input_current[UserControl.down] = true;
		}

		var _left_key, _right_key;
		_left_key = !player_look_arrow_keys_captured() && win_arrow(vk_left,true);
		_right_key = !player_look_arrow_keys_captured() && win_arrow(vk_right,true);

		if(_left_key || _right_key){
			input_current[UserControl.dash] = true;

			if(_left_key){
				input_move_direction = 180;
			}
			else if(_right_key){
				input_move_direction = 0;
			}

			input_move_magnitude = 1;
			input_aim_direction = input_move_direction;
		}

		// Jump and Float share W on keyboard. Work out whether this press belongs
		// to a real ground/bounce jump before allowing Float to consume it.
		var _jump_pressed_now, _jump_available_now;
		_jump_pressed_now = input_current[UserControl.jump] && !input_previous[UserControl.jump];
		_jump_available_now = (bump_jump_count > 0) || player_jump_grounded();

		player_jump_float_input_update(_jump_pressed_now && _jump_available_now);

		if(jump_float_requested && player_jump_float_active() && !(_jump_pressed_now && _jump_available_now)){
			if((float_countdown > 0) && (!move_grounded) && !player_ground_within(float_ground_clearance)){
				var _wind_float_ready = player_flower_wind_rising_float_ready();
				if((((acceleration.y >= 0) && (velocity.y >= 0)) || _wind_float_ready) && !player_flourish_cancel_locked()){
					player_frolic_clear();
					player_landing_context_clear();
					player_float_begin_from_flourish();
					state = PlayerState.float;
				}
			}
		}
	#endregion

	if(!player_look_arrow_keys_captured() && player_dive_spring_try_start()){
		return;
	}

	if(input_move_magnitude > 0){
		dash_no_input_direction = input_move_direction;
	}

	#region Jump
		if(jump_startup_active){
			player_jump_startup_update();
		}
		else if(_jump_pressed_now && _jump_available_now){
			// Read Frolic before clearing it so the flight keeps its run-jump artwork.
			var _jump_from_frolic = frolic_active;
			player_frolic_clear();
			character_jump(_jump_from_frolic);
		}
	#endregion

	#region Jump Hold (Variable Jump Height)
		if(state == PlayerState.move && jump_hold_enable && !move_grounded){
			if(!input_current[UserControl.jump]){
				jump_hold_allow_countdown = 0;
			}

			if(input_current[UserControl.jump] && jump_hold_allow_countdown > 0){
				acceleration.AddMagnitudeDirection(input_move_acceleration_jump * 0.08, 90);
			}
		}
	#endregion

	#region Grounded
		if(move_grounded){
			dash_stamina = dash_stamina_max;
			dash_stamina_depleted = false;
			float_countdown = float_countdown_max;
		}
	#endregion

	#region Drop Through
		player_drop_through_update();
	#endregion

	var _face_horizontal_prev;
	_face_horizontal_prev = face_horizontal;
	if(!player_look_active()) character_face(false);

	if(move_grounded && !stationary && !frolic_active && !jump_startup_active && (secret_idle_phase == PLAYER_SECRET_IDLE_PHASE_INACTIVE) && (_face_horizontal_prev != face_horizontal)){
		image_system_queue_add_to_front(sprite_transition_walk_to_walk_other_direction, ANIMATION_FPS_DEFAULT);

		if(quick_smoke_fx_enable){
			fx_spawn_sprite_once(x, bbox_bottom, "lyr_pfx_foreground", spr_smoke_sharp_movement, face_horizontal, 1, 0, ANIMATION_FPS_DEFAULT);
		}
	}

	character_dash();

	#region Out of Room
		if((x < 0) || (x > room_width) || (y < 0) || (y > room_height)){
			character_kill();
		}
	#endregion

	player_collisions();
	var _air_spin_launch_step;
	_air_spin_launch_step = player_air_spin_movement_begin();
	var _movement_start_x = x, _movement_start_y = y;
	player_flower_wind_movement_update();
	player_air_spin_movement_end(_air_spin_launch_step);
	player_mushroom_collisions_post_movement(_movement_start_x, _movement_start_y);
	player_landing_smoke_update();

	if(move_grounded){
		player_air_spin_clear();
	}

	if(!move_grounded){
		player_frolic_clear();
	}

	if(!move_grounded || !stationary || state != PlayerState.move) player_look_cancel(true);

	if((secret_idle_phase != PLAYER_SECRET_IDLE_PHASE_INACTIVE) && (!move_grounded || !stationary)){
		player_secret_idle_cancel(true);
	}
}

function player_secret_idle_has_gameplay_input(){
	if(input_move_magnitude > 0){
		return true;
	}

	if(
		input_current[UserControl.up] ||
		input_current[UserControl.down] ||
		input_current[UserControl.left] ||
		input_current[UserControl.right] ||
		input_current[UserControl.jump] ||
		input_current[UserControl.dash] ||
		input_current[UserControl.attack] ||
		input_current[UserControl.interact] ||
		input_current[UserControl.interact_equip] ||
		input_current[UserControl.float] ||
		input_current[UserControl.run]
	){
		return true;
	}

	return win_arrow(vk_up)
		|| win_arrow(vk_down,true)
		|| win_arrow(vk_left,true)
		|| win_arrow(vk_right,true);
}

function player_landing_smoke_update(){
	if(!move_grounded){
		landing_smoke_armed = true;
		return;
	}

	if(landing_smoke_armed){
		landing_smoke_armed = false;
		player_landing_smoke_spawn();
	}
}

/// The landing puff stays where Winbo touched down. On a platform it rides that
/// platform, so it neither trails a moving one nor follows Winbo's next jump.
function player_landing_smoke_spawn(){
	if(move_grounded_instance == noone){
		fx_spawn_sprite_once(x, bbox_bottom, "lyr_pfx_foreground", spr_fx_smoke_landing, 1, 1, 0, 18);
		return;
	}
	fx_spawn_sprite_follow_once(move_grounded_instance, x - move_grounded_instance.x, bbox_bottom - move_grounded_instance.y, "lyr_pfx_foreground", spr_fx_smoke_landing, 1, 1, 0, 18);
}

function player_secret_idle_gate_open(_bump_block, _landing_block){
	return (global.game_state == GameState.play)
		&& (state == PlayerState.move)
		&& move_grounded
		&& stationary
		&& !_bump_block
		&& !_landing_block
		&& !image.is_playing_queued;
}

function player_secret_idle_start(){
	player_frolic_clear();

	if(secret_idle_thought_fx != noone){
		with(secret_idle_thought_fx){
			instance_destroy();
		}

		secret_idle_thought_fx = noone;
	}

	secret_idle_inputless_time = secret_idle_activation_time;
	secret_idle_phase = PLAYER_SECRET_IDLE_PHASE_SITDOWN;
	secret_idle_thought_index = -1;

	image_system_setup(sprite_sitdown, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
	image_set_frame(image, 0);
}

function player_secret_idle_begin_body(){
	secret_idle_phase = PLAYER_SECRET_IDLE_PHASE_INTRO;
	image_system_setup(sprite_secret_idle, ANIMATION_FPS_DEFAULT, true, true, 7, 17);
	image_set_frame(image, 0);
}

function player_secret_idle_begin_loop(){
	if(secret_idle_phase == PLAYER_SECRET_IDLE_PHASE_LOOP){
		return;
	}

	secret_idle_phase = PLAYER_SECRET_IDLE_PHASE_LOOP;

	if(secret_idle_thought_index < 0){
		var _thought_count;
		_thought_count = array_length(secret_idle_thought_sprites);
		secret_idle_thought_index = irandom(_thought_count - 1);

		if((_thought_count > 1) && (secret_idle_thought_index == secret_idle_thought_previous_index)){
			secret_idle_thought_index = (secret_idle_thought_index + 1 + irandom(_thought_count - 2)) mod _thought_count;
		}
	}

	secret_idle_thought_previous_index = secret_idle_thought_index;

	if(secret_idle_thought_fx != noone){
		with(secret_idle_thought_fx){
			instance_destroy();
		}
	}

	secret_idle_thought_fx = instance_create_layer(x + secret_idle_thought_offset_x, y + secret_idle_thought_offset_y, secret_idle_fx_layer, o_fx_player_secret_idle);

	with(secret_idle_thought_fx){
		fx_sprite = other.secret_idle_thought_sprites[other.secret_idle_thought_index];
		fx_fps = ANIMATION_FPS_DEFAULT;
		fx_owner = other.id;
		fx_offset_x = other.secret_idle_thought_offset_x;
		fx_offset_y = other.secret_idle_thought_offset_y;
		fx_follow_owner = true;
		fx_destroy_on_end = false;
		fx_fade_target = 1;
		fx_fade_speed = other.secret_idle_thought_fade_speed;
		image_alpha = 0;
	}
}

function player_secret_idle_cancel(_spawn_bubble_out = true){
	var _bubble_visible, _bubble_x, _bubble_y;
	_bubble_visible = (secret_idle_phase == PLAYER_SECRET_IDLE_PHASE_LOOP) || (secret_idle_thought_fx != noone);
	_bubble_x = x + secret_idle_thought_offset_x;
	_bubble_y = y + secret_idle_thought_offset_y;

	if(secret_idle_thought_fx != noone){
		_bubble_x = secret_idle_thought_fx.x;
		_bubble_y = secret_idle_thought_fx.y;

		with(secret_idle_thought_fx){
			instance_destroy();
		}

		secret_idle_thought_fx = noone;
	}

	if(_spawn_bubble_out && _bubble_visible){
		with(instance_create_layer(_bubble_x, _bubble_y, secret_idle_fx_layer, o_fx_player_secret_idle)){
			fx_sprite = other.sprite_secret_idle_bubble_out;
			fx_fps = ANIMATION_FPS_DEFAULT;
			fx_destroy_on_end = true;
			image_alpha = 1;
		}
	}

	secret_idle_inputless_time = 0;
	secret_idle_phase = PLAYER_SECRET_IDLE_PHASE_INACTIVE;
	secret_idle_thought_index = -1;
}

function player_frolic_can_activate(_bump_block, _landing_block){
	return (state == PlayerState.move)
		&& !jump_startup_active
		&& (secret_idle_phase == PLAYER_SECRET_IDLE_PHASE_INACTIVE)
		&& move_grounded
		&& (input_move_magnitude > 0)
		&& !stationary
		&& input_current[UserControl.run]
		&& !_bump_block
		&& !_landing_block
		&& !image.is_playing_queued;
}

function player_frolic_clear(){
	frolic_active = false;
	frolic_ramp_time = 0;
	frolic_step_frame_last = -1;
	movement_input_move_acceleration_factor_set(1);
}

function player_frolic_step_audio_update(){
	if(!frolic_active || !move_grounded || (sprite_current != sprite_frolic) || image.is_playing_queued){
		frolic_step_frame_last = -1;
		return;
	}

	var _frame = floor(image.position);
	if(_frame == frolic_step_frame_last){
		return;
	}

	// Foot-contact squash frames in the 20-frame frolic loop are frames 4 and 14.
	var _prev = frolic_step_frame_last;
	var _hit_contact = (_frame == 4) || (_frame == 14)
		|| ((_prev >= 0) && (_prev < 4) && (_frame > 4))
		|| ((_prev >= 0) && (_prev < 14) && (_frame > 14));
	frolic_step_frame_last = _frame;

	if(!_hit_contact){
		return;
	}

	var _count = array_length(frolic_step_sounds);
	if(_count <= 0){
		return;
	}

	var _sound = frolic_step_sounds[irandom(_count - 1)];
	if((_count > 1) && (_sound == frolic_step_sound_last)){
		_sound = frolic_step_sounds[(array_get_index(frolic_step_sounds, _sound) + 1 + irandom(_count - 2)) mod _count];
	}
	frolic_step_sound_last = _sound;
	audio_sound_play(_sound, AudioChannel.sfx, false, 0, 0, true, 1, 1);
}

function player_frolic_update(_frolic_allowed){
	if(!_frolic_allowed){
		player_frolic_clear();
		return;
	}

	if(!frolic_active){
		frolic_active = true;
		frolic_ramp_time = 0;
	}

	if(frolic_ramp_time < frolic_ramp_time_max){
		frolic_ramp_time = min(frolic_ramp_time_max, frolic_ramp_time + global.delta_time_factor_scaled);
	}

	var _frolic_progress, _frolic_factor;
	_frolic_progress = 1;
	if(frolic_ramp_time_max > 0){
		_frolic_progress = clamp(frolic_ramp_time / frolic_ramp_time_max, 0, 1);
	}

	_frolic_factor = lerp(1, frolic_acceleration_factor, _frolic_progress);
	movement_input_move_acceleration_factor_set(_frolic_factor);
}

function player_air_spin_start(){
	flower_wind_source = noone;
	flower_wind_coast = 0;
	air_spin_active = true;
	air_spin_apex_seen = false;
	air_spin_launch_pending = true;
	player_frolic_clear();
	player_landing_context_clear();
	player_air_spin_begin_sprite();
}

function player_air_spin_clear(){
	air_spin_active = false;
	air_spin_apex_seen = false;
	air_spin_launch_pending = false;
}

function player_air_spin_movement_begin(){
	if(!air_spin_active){
		return false;
	}

	var _delta_time_scaled;
	_delta_time_scaled = max(global.delta_time_factor_scaled, 0.0001);
	air_spin_movement_override_active = true;
	air_spin_velocity_retention_aerial_previous = velocity_retention_aerial;
	velocity_retention_aerial = power(air_spin_velocity_retention_aerial_previous, _delta_time_scaled);

	if(!air_spin_launch_pending){
		return false;
	}

	air_spin_launch_pending = false;
	air_spin_move_grounded_check_previous = move_grounded_check;
	air_spin_velocity_retention_previous = velocity_retention;
	acceleration.y /= _delta_time_scaled;
	move_grounded = false;
	move_grounded_instance = noone;
	move_grounded_check = false;
	velocity_retention = air_spin_velocity_retention_aerial_previous;
	return true;
}

function player_air_spin_movement_end(_launch_step){
	if(air_spin_movement_override_active){
		velocity_retention_aerial = air_spin_velocity_retention_aerial_previous;
		air_spin_movement_override_active = false;
	}

	if(!_launch_step){
		return;
	}

	move_grounded_check = air_spin_move_grounded_check_previous;
	velocity_retention = air_spin_velocity_retention_previous;
	move_grounded = false;
	move_grounded_instance = noone;
}

function player_air_spin_update_state(){
	if(!air_spin_active){
		return false;
	}

	if(move_grounded){
		player_air_spin_clear();
		return false;
	}

	// The bounce animation must finish and remain visible through the apex.
	// Clearing on its last frame made the normal jump sprite appear while Winbo
	// was still rising from the now-equal mushroom/enemy impulse.
	var _air_spin_animation_complete, _air_spin_at_or_past_apex;
	_air_spin_animation_complete = (sprite_current == sprite_air_spin)
		&& (sprite_current_frame >= (image.sprite_number - 1));
	_air_spin_at_or_past_apex = (velocity.y >= 0) && (acceleration.y >= 0);

	if(!air_spin_apex_seen && _air_spin_at_or_past_apex){
		air_spin_apex_seen = true;
		return true;
	}

	if(_air_spin_animation_complete && air_spin_apex_seen){
		player_air_spin_clear();
		return false;
	}

	return true;
}

function player_air_spin_begin_sprite(){
	image_system_setup(sprite_air_spin, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
	image_set_frame(image, 0);
}

function player_dive_spring_try_start(){
	if(!o_director.dive_spring_unlocked){
		return false;
	}

	var _down_pressed;
	_down_pressed = (input_current[UserControl.down] && !input_previous[UserControl.down]) || win_arrow(vk_down,true);

	if(!_down_pressed || move_grounded || player_flourish_cancel_locked()){
		return false;
	}

	var _from_flourish = (sprite_current == sprite_jump_second_sideways);
	player_secret_idle_cancel(false);
	player_frolic_clear();
	player_air_spin_clear();
	player_landing_context_clear();

	state = PlayerState.dive_spring;
	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_impact_timer = 0;
	dive_spring_move_input_previous = input_move_magnitude;
	dive_spring_dive_timer = 0;
	dive_spring_enemy_impact = false;
	dive_spring_float_cancel_requested = false;
	dive_spring_dash_cancel_requested = false;
	dive_spring_apex_reached = false;
	dive_spring_launch_impulse_pending = false;
	dive_spring_momentum_x = velocity.x;
	dive_spring_velocity_retention_aerial_previous = velocity_retention_aerial;
	dive_spring_movement_override_active = true;
	velocity_retention_aerial = dive_spring_velocity_retention_aerial;

	dive_spring_start_speed = clamp(max(velocity.y, dive_spring_initial_speed), 0, dive_spring_max_speed);
	velocity.y = dive_spring_start_speed;

	dive_spring_startup_animation_active = true;
	image_system_setup(sprite_dive_spring, dive_spring_startup_fps, true, true, dive_spring_descent_loop_start_frame, dive_spring_descent_loop_end_frame);
	image_set_frame(image, 0);
	if(_from_flourish) player_flourish_cancel_transition(sprite_transition_flourish_jump_to_dive);
	with(o_dive_spring_tutorial){
		dive_spring_tutorial_on_dive_started();
	}
	return true;
}

function player_state_dive_spring(){
	player_input();
	character_health();

	// A deep pit keeps the rotor loop instead of forcing an early transition,
	// so the spring phases need the same room-exit kill as the move state.
	if((x < 0) || (x > room_width) || (y < 0) || (y > room_height)){
		character_kill();
		return;
	}

	switch(dive_spring_phase){
		case DiveSpringPhase.dive:
			player_dive_spring_state_dive();
		break;

		case DiveSpringPhase.impact:
			player_dive_spring_state_impact();
		break;

		case DiveSpringPhase.spring:
			player_dive_spring_state_spring();
		break;

		case DiveSpringPhase.transition:
			player_dive_spring_state_transition();
		break;

		case DiveSpringPhase.fail:
			player_dive_spring_state_fail();
		break;
	}
}

function player_dive_spring_state_dive(){
	var _delta_time_scaled, _gravity_enable_previous, _dive_progress;
	_delta_time_scaled = global.delta_time_factor_scaled;
	dive_spring_dive_timer += _delta_time_scaled;
	dive_spring_enemy_impact = false;

	// A flourish in-between leads into the dive and must not restart it.
	if((sprite_current != sprite_dive_spring) && !image.is_playing_queued){
		dive_spring_startup_animation_active = true;
		image_system_setup(sprite_dive_spring, dive_spring_startup_fps, true, true, dive_spring_descent_loop_start_frame, dive_spring_descent_loop_end_frame);
		image_set_frame(image, 0);
	}
	if(dive_spring_startup_animation_active && !image.is_playing_queued && (image.position >= dive_spring_descent_loop_start_frame)){
		image_set_fps(image, ANIMATION_FPS_DEFAULT);
		dive_spring_startup_animation_active = false;
		// The dive is heard once the wind-up ends and Winbo plunges.
		audio_player_dive_play();
	}

	if(player_dive_spring_cancel_try()){
		return;
	}

	velocity.x = dive_spring_momentum_x;
	acceleration.x = 0;

	_dive_progress = clamp(dive_spring_dive_timer, 0, dive_spring_acceleration_time);
	velocity.y = ease_quad_in(dive_spring_start_speed, dive_spring_max_speed, false, _dive_progress, dive_spring_acceleration_time);
	acceleration.y = 0;

	_gravity_enable_previous = move_gravity_enable;
	move_gravity_enable = false;
	var _movement_start_x = x, _movement_start_y = y;
	player_movement_update();
	move_gravity_enable = _gravity_enable_previous;
	velocity.y = min(velocity.y, dive_spring_max_speed);
	player_mushroom_collisions_post_movement(_movement_start_x, _movement_start_y);

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.dive)){
		return;
	}

	player_collisions();

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.dive)){
		return;
	}

	if(dive_spring_enemy_impact || move_grounded || (collision.x != 0) || (collision.y != 0)){
		player_dive_spring_begin_impact();
	}
}

/// Up mirrors the Down that started the dive: once the wind-up reaches its last
/// frame, a fresh Up press flips Winbo upright and hands him back to a normal fall.
function player_dive_spring_cancel_try(){
	var _up_pressed;
	_up_pressed = (input_current[UserControl.up] && !input_previous[UserControl.up]) || win_arrow(vk_up,true);

	if(!_up_pressed || move_grounded || (sprite_current != sprite_dive_spring) || image.is_playing_queued
	|| (image.position < dive_spring_cancel_start_frame)){
		return false;
	}

	player_dive_spring_restore_movement();
	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_startup_animation_active = false;
	state = PlayerState.move;
	jump_face_locked = false;
	jump_float_requested = false;
	// The arrow key counts as Jump in the move state; mark it held so the same
	// press cannot also start a float on the next step.
	if(win_arrow(vk_up)){
		input_current[UserControl.jump] = true;
	}
	move_gravity.Copy(move_gravity_fall);
	acceleration.Set(0, 0);

	// The cancel spin ends facing front, so the front fall follows it and a held
	// direction turns Winbo sideways once the spin has finished.
	dive_spring_fall_front_active = true;
	image_system_setup(sprite_fall, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
	image_system_queue_add_to_front(sprite_dive_spring_cancel, ANIMATION_FPS_DEFAULT);
	return true;
}

function player_dive_spring_cancel_playing(){
	return image.is_playing_queued && (image.sprite_current == sprite_dive_spring_cancel);
}

function player_dive_spring_state_impact(){
	var _delta_time_scaled, _jump_pressed, _wrong_input_pressed;
	_delta_time_scaled = global.delta_time_factor_scaled;
	_jump_pressed = player_dive_spring_jump_pressed();
	_wrong_input_pressed = player_dive_spring_wrong_input_pressed();

	if(!player_dive_spring_planted_update()){
		return;
	}
	dive_spring_impact_timer += _delta_time_scaled;

	if(sprite_current != sprite_dive_spring){
		image_system_setup(sprite_dive_spring, ANIMATION_FPS_DEFAULT, true, true, dive_spring_impact_loop_start_frame, dive_spring_impact_loop_end_frame);
		image_set_frame(image, dive_spring_impact_start_frame);
	}

	if(_wrong_input_pressed){
		player_dive_spring_begin_fail();
		return;
	}

	if(_jump_pressed){
		player_dive_spring_resolve_jump_timing();
		return;
	}

	if(dive_spring_impact_timer >= player_dive_spring_success_window_end()){
		player_dive_spring_begin_fail();
	}
}

function player_dive_spring_jump_pressed(){
	return ((input_current[UserControl.jump] && !input_previous[UserControl.jump])
		|| (input_current[UserControl.up] && !input_previous[UserControl.up])
		|| win_arrow(vk_up,true));
}

function player_dive_spring_jump_active(){
	return input_current[UserControl.jump]
		|| input_current[UserControl.up]
		|| win_arrow(vk_up);
}

function player_dive_spring_success_window_end(){
	return dive_spring_fail_window_max + dive_spring_success_window_max;
}

function player_dive_spring_resolve_jump_timing(){
	if((dive_spring_impact_timer >= dive_spring_fail_window_max) && (dive_spring_impact_timer < player_dive_spring_success_window_end())){
		player_dive_spring_begin_spring();
	}
	else{
		player_dive_spring_begin_fail();
	}
}

// A single physical button can represent Jump and another action. Ignore
// only that button, never a second mistimed press on either input device.
function player_dive_spring_unrelated_press(_action){
	if(!input_current[_action] || input_previous[_action]) return false;
	if(!player_dive_spring_jump_pressed()) return true;

	var _binding = user.control[_action].input;
	var _key = _binding[Input.mouse_and_keyboard][InputProperty.key];
	var _button = _binding[Input.gamepad][InputProperty.key];
	var _keys = global.win_saved.keys;
	var _pad = global.win_saved.pad;
	if(_key != _keys[5] && _key != _keys[0] && input_check_keyboard_mouse(_key)) return true;
	return user.input_device >= 0 && _button != _pad[5] && _button != _pad[0]
		&& input_check_gamepad(user.input_device,_button);
}

function player_dive_spring_wrong_input_pressed(){
	var _move_input_active, _move_input_previous_active;
	_move_input_active = input_move_magnitude > dive_spring_move_input_threshold;
	_move_input_previous_active = dive_spring_move_input_previous > dive_spring_move_input_threshold;
	dive_spring_move_input_previous = input_move_magnitude;

	if(_move_input_active && !_move_input_previous_active){
		return true;
	}

	if((input_current[UserControl.down] && !input_previous[UserControl.down]) || win_arrow(vk_down,true)){
		return true;
	}

	if((input_current[UserControl.left] && !input_previous[UserControl.left]) || win_arrow(vk_left,true)){
		return true;
	}

	if((input_current[UserControl.right] && !input_previous[UserControl.right]) || win_arrow(vk_right,true)){
		return true;
	}

	if(input_current[UserControl.dash] && !input_previous[UserControl.dash]){
		return true;
	}

	if((input_current[UserControl.float] && !input_previous[UserControl.float]) && !player_dive_spring_jump_active()){
		return true;
	}

	return player_dive_spring_unrelated_press(UserControl.attack)
		|| player_dive_spring_unrelated_press(UserControl.interact)
		|| player_dive_spring_unrelated_press(UserControl.interact_equip)
		|| player_dive_spring_unrelated_press(UserControl.run);
}

function player_dive_spring_state_spring(){
	var _delta_time_scaled;
	_delta_time_scaled = max(global.delta_time_factor_scaled, 0.0001);

	if(dive_spring_launch_hold_time > 0){
		dive_spring_launch_hold_time = max(0, dive_spring_launch_hold_time - _delta_time_scaled);
	}

	// The launch sound leads the takeoff slightly so it lands with the jump.
	if(dive_spring_jump_sound_pending && (dive_spring_launch_hold_time <= dive_spring_jump_sound_lead_time)){
		dive_spring_jump_sound_pending = false;
		audio_player_dive_spring_jump_play();
	}

	// The launch frame is the grounded in-between before the launch: while the hold
	// runs, Winbo stays on the surface the impact landed on (riding it if it moves)
	// and the pending impulse must not be applied or integrated.
	if(dive_spring_launch_hold_time > 0){
		// Remember a dash pressed during the grounded pose so it fires on
		// the first airborne step instead of being lost.
		player_dive_spring_dash_cancel_update();

		if(sprite_current != sprite_dive_spring){
			image_system_setup(sprite_dive_spring, 0, false, false, 0, IMAGE_LOOP_FULL);
		}

		image_set_frame(image, dive_spring_launch_frame);
		player_dive_spring_planted_update();
		return;
	}

	if(sprite_current != sprite_dive_spring || !image.animate || image.loop_start != dive_spring_rotor_loop_start_frame){
		image_system_setup(sprite_dive_spring, dive_spring_rotor_fps, true, true, dive_spring_rotor_loop_start_frame, dive_spring_rotor_loop_end_frame);
		image_set_frame(image, dive_spring_rotor_loop_start_frame);
	}
	player_dive_spring_flight_update();

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.spring)){
		return;
	}

	player_collisions();

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.spring)){
		return;
	}

	player_dive_spring_float_cancel_update();
	player_dive_spring_dash_cancel_update();

	// An explicit cancel interrupts the rotor arc promptly; uninterrupted
	// flight keeps the rotor loop and then plays the full upright spin ending.
	if(!move_grounded && player_dive_spring_dash_interrupt_try()){
		return;
	}

	if(!move_grounded && player_dive_spring_float_interrupt_try()){
		return;
	}

	// The rotor keeps looping until the upright spin ending would just finish on
	// touchdown, which on a launch-height landing begins shortly before the
	// apex. Over a deep pit no ground is predicted and the rotor keeps looping.
	var _apex_this_step;
	_apex_this_step = player_dive_spring_apex_update();
	if((dive_spring_apex_reached && !_apex_this_step && move_grounded) || player_dive_spring_ending_landing_due()){
		dive_spring_phase = DiveSpringPhase.transition;
		acceleration.Set(0, 0);
		image_system_setup(sprite_dive_spring, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
		image_set_frame(image, dive_spring_transition_start_frame);
	}
}

/// One spring flight step: rise or fall physics follow the apex, never the
/// animation, so starting the ending before the apex keeps the same arc.
function player_dive_spring_flight_update(){
	var _delta_time_scaled;
	_delta_time_scaled = max(global.delta_time_factor_scaled, 0.0001);
	var _launch_impulse_this_step, _move_grounded_check_previous, _velocity_retention_previous;
	_launch_impulse_this_step = false;
	_move_grounded_check_previous = move_grounded_check;
	_velocity_retention_previous = velocity_retention;

	// The holding-right reference gains horizontal distance immediately rather
	// than waiting for an apex dash. Neutral input leaves x acceleration at zero.
	var _horizontal_acceleration_factor;
	_horizontal_acceleration_factor = dive_spring_apex_reached
		? dive_spring_horizontal_acceleration_factor_fall
		: dive_spring_horizontal_acceleration_factor_rise;
	acceleration.AddMagnitudeDirection(INPUT_MOVE_ACCELERATION * _horizontal_acceleration_factor * input_move_magnitude, input_move_direction);
	if(dive_spring_launch_impulse_pending){
		// Apply the launch as a fixed impulse. Dividing its one-step acceleration
		// by delta keeps the mockup trajectory stable when the runner drops frames.
		acceleration.AddMagnitudeDirection(input_move_acceleration_jump * dive_spring_jump_acceleration_factor / _delta_time_scaled, 90);
		dive_spring_launch_impulse_pending = false;
		_launch_impulse_this_step = true;
		// The collision ground probe can still report contact on the first upward
		// step. Force this one integration step to use the spring's aerial drag.
		move_grounded = false;
		move_grounded_instance = noone;
		move_grounded_check = false;
		velocity_retention = dive_spring_velocity_retention_aerial;
	}

	var _retention_base;
	_retention_base = dive_spring_apex_reached
		? dive_spring_velocity_retention_aerial_previous
		: dive_spring_velocity_retention_aerial;
	velocity_retention_aerial = power(_retention_base, _delta_time_scaled);
	if(dive_spring_apex_reached){
		// The descent copies fall gravity each step, so this factor scales it exactly.
		move_gravity_factor = dive_spring_fall_gravity_factor;
		move_gravity.Copy(move_gravity_fall);
	}
	else{
		move_gravity_factor = dive_spring_rise_gravity_factor;
		move_gravity.Copy(move_gravity_rise);
	}
	var _movement_start_x = x, _movement_start_y = y;
	player_movement_update();
	if(_launch_impulse_this_step){
		move_grounded_check = _move_grounded_check_previous;
		velocity_retention = _velocity_retention_previous;
		move_grounded = false;
		move_grounded_instance = noone;
	}
	player_mushroom_collisions_post_movement(_movement_start_x, _movement_start_y);
}

function player_dive_spring_apex_update(){
	if(dive_spring_apex_reached || (velocity.y < 0)){
		return false;
	}

	dive_spring_apex_reached = true;
	velocity.y = 0;
	acceleration.Set(0, 0);
	return true;
}

/// Whether touchdown falls within the time the upright spin ending still
/// needs. The rotor's extra frames come out of the short front fall that used
/// to follow the ending, so the arc and air time stay as they were. Mirrors
/// player_dive_spring_flight_update's vertical integration (rise, apex snap,
/// fall) at this frame's step size, then sweeps that drop below the feet so
/// thin floors cannot be skipped.
function player_dive_spring_ending_landing_due(){
	var _steps, _delta, _velocity_y, _apex, _drop, _gravity, _retention;
	// The player image animates on unscaled time while movement uses scaled
	// time. One extra step covers the frame on which the finished image is seen.
	_steps = ceil(((dive_spring_transition_end_frame + 1 - dive_spring_transition_start_frame) * SECOND / ANIMATION_FPS_DEFAULT
		+ dive_spring_transition_fall_lead_time - dive_spring_rotor_extra_frames * SECOND / dive_spring_rotor_fps) / max(global.delta_time_factor, 0.0001)) + 1;
	_delta = global.delta_time_factor_scaled;
	_velocity_y = velocity.y;
	_apex = dive_spring_apex_reached;
	_drop = 0;

	for(var _i = 0; _i < _steps; _i++){
		_gravity = _apex ? (move_gravity_fall.y * dive_spring_fall_gravity_factor) : (move_gravity_rise.y * dive_spring_rise_gravity_factor);
		_retention = _apex ? dive_spring_velocity_retention_aerial_previous : dive_spring_velocity_retention_aerial;
		_drop += (_velocity_y + _gravity * 0.5 * _delta) * _delta;
		_velocity_y = (_velocity_y + _gravity * _delta) * power(_retention, _delta);
		if(!_apex && (_velocity_y >= 0)){
			_apex = true;
			_velocity_y = 0;
		}
	}

	return (_drop > 0) && player_ground_within(_drop);
}

function player_dive_spring_state_transition(){
	if(sprite_current != sprite_dive_spring){
		image_system_setup(sprite_dive_spring, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
		image_set_frame(image, dive_spring_transition_start_frame);
	}

	player_dive_spring_float_cancel_update();
	player_dive_spring_dash_cancel_update();
	player_dive_spring_flight_update();

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.transition)){
		return;
	}

	player_collisions();

	if((state != PlayerState.dive_spring) || (dive_spring_phase != DiveSpringPhase.transition)){
		return;
	}

	player_dive_spring_apex_update();

	// The upright spin ending can start before the apex, so it stays cancellable on
	// every airborne frame rather than only once the animation has finished.
	if(!move_grounded && player_dive_spring_dash_interrupt_try()){
		return;
	}

	if(!move_grounded && player_dive_spring_float_interrupt_try()){
		return;
	}

	// The non-looping image rewinds onto its last frame once it overruns, so a
	// stopped image also counts as finished after a long frame.
	if(move_grounded || !image.animate || (image.position >= (dive_spring_transition_end_frame + 1))){
		// The upright spin ends facing front; only a held direction turns Winbo sideways.
		var _target_fall_sprite;
		_target_fall_sprite = player_dive_spring_direction_held() ? sprite_fall_sideways : sprite_fall;

		player_dive_spring_restore_movement();
		// The front fall starts at the lighter descent gravity and eases back to normal.
		move_gravity.Copy(move_gravity_fall);
		move_gravity.MultiplyFactor(dive_spring_fall_gravity_factor);
		dive_spring_phase = DiveSpringPhase.dive;
		state = PlayerState.move;
		jump_face_locked = false;
		dive_spring_fall_front_active = !move_grounded;

		if(move_grounded){
			if(stationary){
				image_system_setup(sprite_idle, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
			}
			else{
				image_system_setup(sprite_walk, ANIMATION_FPS_DEFAULT, true, true, 4, IMAGE_LOOP_FULL);
			}
		}
		else{
			image_system_setup(_target_fall_sprite, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
			if(_target_fall_sprite == sprite_fall_sideways){
				image_system_queue_add_to_front(sprite_transition_bump_to_fall_sideways, ANIMATION_FPS_DEFAULT);
			}
		}
	}
}

function player_dive_spring_float_cancel_update(){
	// Only a fresh press counts as a cancel request: the launch key is usually
	// still held during spring flight, and a stale hold must not interrupt the
	// rotor arc now that cancels execute promptly.
	if((input_current[UserControl.float] && !input_previous[UserControl.float]) || win_arrow(vk_up,true)){
		dive_spring_float_cancel_requested = !move_grounded && !player_ground_within(float_ground_clearance);
	}
}

function player_dive_spring_dash_cancel_update(){
	var _left_key, _right_key;
	_left_key = win_arrow(vk_left,true);
	_right_key = win_arrow(vk_right,true);

	if(_left_key || _right_key){
		input_current[UserControl.dash] = true;
		input_move_direction = _left_key ? 180 : 0;
		input_move_magnitude = 1;
		input_aim_direction = input_move_direction;
	}

	if((input_current[UserControl.dash] && !input_previous[UserControl.dash]) || _left_key || _right_key){
		dive_spring_dash_cancel_requested = true;

		if(input_move_magnitude > 0){
			dash_no_input_direction = input_move_direction;
		}
	}
}

function player_dive_spring_dash_interrupt_try(){
	if(!dive_spring_dash_cancel_requested || !dash_enable || dash_stamina_depleted || (dash_cooldown > 0) || (dash_stamina < dash_stamina_cost) || !camera_visible){
		return false;
	}

	player_dive_spring_restore_movement();
	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_dash_cancel_requested = false;

	state = dash_state;
	dash_countdown = dash_countdown_max;
	dash_cooldown = dash_cooldown_max;
	dash_stamina -= dash_stamina_cost;

	if(dash_stamina < dash_stamina_cost){
		dash_stamina_depleted = true;
		dash_icon_animation_start = dash_icon_scale;
		dash_icon_animation_target = 1;
		dash_icon_animation_time_current = 0;
	}

	dash_hold_check_countdown = dash_hold_check_countdown_max;
	dash_hold_allow_countdown = dash_hold_allow_countdown_max;

	velocity.MultiplyFactor(0.5);
	acceleration.Set(0, 0);
	velocity_retention = dash_velocity_retention;

	if(input_move_magnitude <= 0){
		input_move_direction = dash_no_input_direction;
		input_aim_direction = input_move_direction;
	}

	face_horizontal = ((input_aim_direction > 90) && (input_aim_direction < 270)) ? -1 : 1;

	speed_stretch_enable = true;
	bump_triggered = false;
	bump_jump_count = 0;
	bump_allow = true;
	bump_allow_countdown = bump_allow_countdown_max;
	image_system_setup(sprite_dash, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
	// Cancelling the dive spring passes through the extreme pose into the dash.
	image_system_queue_add_to_front(sprite_transition_extreme_pose_to_dash, ANIMATION_FPS_DEFAULT);
	audio_player_air_dash_play();

	camera_shake(0.1 * SECOND, 2);
	game_freeze(1);
	return true;
}

function player_dive_spring_float_interrupt_try(){
	if(!dive_spring_float_cancel_requested){
		return false;
	}
	if(move_grounded || player_ground_within(float_ground_clearance)){
		dive_spring_float_cancel_requested = false;
		return false;
	}

	// Float never engages while rising, matching the move-state float rule: a
	// request made during the rise is honored at the apex.
	if((float_countdown <= 0) || move_grounded || (velocity.y < 0)){
		return false;
	}

	player_dive_spring_restore_movement();
	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_float_cancel_requested = false;
	state = PlayerState.float;
	image_system_setup(sprite_float, ANIMATION_FPS_DEFAULT, true, true, 5, IMAGE_LOOP_FULL);
	return true;
}

function player_dive_spring_state_fail(){
	if(!player_dive_spring_planted_update()){
		return;
	}

	if(sprite_current != sprite_dive_spring_fail){
		image_system_setup(sprite_dive_spring_fail, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
		image_set_frame(image, dive_spring_fail_start_frame);
	}

	if(!image.animate){
		player_dive_spring_restore_movement();
		state = PlayerState.move;
		if(move_grounded){
			image_system_setup(sprite_idle, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
		}
		else{
			image_system_setup(sprite_fall, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);
		}
	}
}

function player_dive_spring_begin_impact(){
	dive_spring_phase = DiveSpringPhase.impact;
	dive_spring_impact_timer = 0;
	dive_spring_move_input_previous = input_move_magnitude;
	dive_spring_dive_timer = 0;
	dive_spring_planted = move_grounded;
	velocity.Set(0, 0);
	acceleration.Set(0, 0);
	image_system_setup(sprite_dive_spring, ANIMATION_FPS_DEFAULT, true, true, dive_spring_impact_loop_start_frame, dive_spring_impact_loop_end_frame);
	image_set_frame(image, dive_spring_impact_start_frame);
	fx_spawn_sprite_once(x, y, "lyr_pfx_foreground", sprite_dive_spring_effect_lines, image_xscale, image_yscale, 0, ANIMATION_FPS_DEFAULT);
	if(move_grounded || (collision.y != 0)){
		landing_smoke_armed = false;
		player_landing_smoke_spawn();
	}

	// Diving into an enemy springs Winbo off it with no further input.
	if(dive_spring_enemy_impact){
		player_dive_spring_begin_spring();
		return;
	}

	if(player_dive_spring_jump_pressed()){
		player_dive_spring_resolve_jump_timing();
	}
}

function player_dive_spring_begin_spring(){
	dive_spring_phase = DiveSpringPhase.spring;
	dive_spring_impact_timer = 0;
	dive_spring_move_input_previous = 0;
	dive_spring_dive_timer = 0;
	dive_spring_launch_hold_time = dive_spring_launch_hold_time_max;
	dive_spring_launch_impulse_pending = true;
	// The launch sound waits for the grounded hold, playing just before Winbo leaves the ground.
	dive_spring_jump_sound_pending = true;
	dive_spring_apex_reached = false;
	move_gravity_factor = 1;
	velocity.Set(0, 0);
	acceleration.Set(0, 0);
	move_gravity.Copy(move_gravity_rise);
	jump_hold_allow_countdown = 0;
	dash_stamina = dash_stamina_max;
	dash_stamina_depleted = false;
	float_countdown = float_countdown_max;
	with(o_camera){
		if(follow_jump_dampening_enable){
			follow_jump_dampening_factor = 1;
		}
	}
	image_system_setup(sprite_dive_spring, 0, false, false, 0, IMAGE_LOOP_FULL);
	image_set_frame(image, dive_spring_launch_frame);
	with(o_dive_spring_tutorial){
		dive_spring_tutorial_on_jump_succeeded();
	}
}

function player_dive_spring_begin_fail(){
	dive_spring_phase = DiveSpringPhase.fail;
	dive_spring_jump_sound_pending = false;
	dive_spring_move_input_previous = 0;
	dive_spring_dive_timer = 0;
	dive_spring_startup_animation_active = false;
	dive_spring_launch_hold_time = 0;
	dive_spring_launch_impulse_pending = false;
	dive_spring_apex_reached = false;
	dive_spring_float_cancel_requested = false;
	dive_spring_dash_cancel_requested = false;
	velocity.Set(0, 0);
	acceleration.Set(0, 0);
	image_system_setup(sprite_dive_spring_fail, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
	image_set_frame(image, dive_spring_fail_start_frame);
}

function player_dive_spring_register_impact(){
	dive_spring_enemy_impact = true;
}

/// Planted Dive Spring poses (impact, launch hold, fail) ride the surface under
/// Winbo: a moving platform carries him up or down with it and a conveyor belt
/// keeps its traction. A midair impact (an enemy or a wall) holds still.
/// @returns Whether the dive spring still owns this step in the same phase.
function player_dive_spring_planted_update(){
	var _phase = dive_spring_phase;
	velocity.x = 0;
	acceleration.Set(0, 0);
	if(!dive_spring_planted){
		velocity.y = 0;
		return true;
	}

	// Gravity keeps the feet seated; a belt carried off its end falls normally.
	if(move_grounded){
		velocity.y = 0;
	}
	player_movement_update();
	velocity.x = 0;
	if((state != PlayerState.dive_spring) || (dive_spring_phase != _phase)){
		return false;
	}

	// Riding a surface can carry Winbo into hazards, pickups or checkpoints.
	player_collisions();
	return (state == PlayerState.dive_spring) && (dive_spring_phase == _phase);
}

function player_dive_spring_restore_movement(){
	move_gravity_factor = 1;
	if(dive_spring_movement_override_active){
		velocity_retention_aerial = dive_spring_velocity_retention_aerial_previous;
		dive_spring_movement_override_active = false;
	}
}

function player_dive_spring_reset(){
	// Pause and hit-stop freezes resume the same move, so a live dive spring
	// keeps its phase rather than restarting as a dive. Every other caller
	// leaves the dive spring state, which still clears it.
	if((state == PlayerState.dive_spring)
	&& ((global.game_state == GameState.pause) || (global.game_state == GameState.os_paused)
	|| (global.game_state == GameState.freeze))){
		return;
	}

	// Dialogue still moves and lands Winbo, so a held flight falls with normal
	// gravity and drag; the spring step re-applies its own on resume. Landing
	// during dialogue ends the move rather than resuming the rotor on the ground.
	if((state == PlayerState.dive_spring) && (global.game_state == GameState.dialogue)){
		var _flight_held;
		_flight_held = (dive_spring_phase == DiveSpringPhase.transition)
			|| ((dive_spring_phase == DiveSpringPhase.spring) && !dive_spring_launch_impulse_pending);
		if(!_flight_held || !move_grounded){
			if(_flight_held && (velocity.y >= 0)){
				dive_spring_apex_reached = true;
			}
			move_gravity_factor = 1;
			if(dive_spring_movement_override_active){
				velocity_retention_aerial = dive_spring_velocity_retention_aerial_previous;
			}
			return;
		}
		state = PlayerState.move;
	}

	player_dive_spring_restore_movement();
	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_impact_timer = 0;
	dive_spring_move_input_previous = 0;
	dive_spring_dive_timer = 0;
	dive_spring_startup_animation_active = false;
	dive_spring_launch_hold_time = 0;
	dive_spring_launch_impulse_pending = false;
	dive_spring_apex_reached = false;
	dive_spring_enemy_impact = false;
	dive_spring_planted = false;
	dive_spring_float_cancel_requested = false;
	dive_spring_dash_cancel_requested = false;
}

function player_dive_spring_direction_held(){
	return (input_move_magnitude > 0.1) && (abs(lengthdir_x(1, input_move_direction)) > 0.1);
}

function player_dive_spring_float_input_active(){
	return input_current[UserControl.float] || win_arrow(vk_up);
}

function player_animation_frame_transfer(_target_sprite){
	var _source_sprite, _source_frame_max, _target_frame_max;
	_source_sprite = sprite_current;

	if((_source_sprite == noone) || (_target_sprite == noone)){
		return 0;
	}

	_source_frame_max = max(1, sprite_get_number(_source_sprite) - 1);
	_target_frame_max = max(1, sprite_get_number(_target_sprite) - 1);

	return round(clamp(floor(sprite_current_frame), 0, _source_frame_max) / _source_frame_max * _target_frame_max);
}

function player_frolic_begin_sprite(){
	var _transition_sprite;
	_transition_sprite = noone;
	var _transition_sprite_followup;
	_transition_sprite_followup = noone;

	if(sprite_current == sprite_walk){
		_transition_sprite = sprite_transition_walk_to_frolic;
	}
	else if(sprite_current == sprite_idle){
		_transition_sprite = sprite_transition_idle_to_frolic;
		_transition_sprite_followup = sprite_transition_walk_to_frolic;
	}

	image_system_setup(sprite_frolic, ANIMATION_FPS_DEFAULT, true, true, 0, IMAGE_LOOP_FULL);

	if(_transition_sprite != noone){
		image_system_queue_add_to_front(_transition_sprite, ANIMATION_FPS_DEFAULT);
	}
	if(_transition_sprite_followup != noone){
		image_system_queue_add_to_back(_transition_sprite_followup, ANIMATION_FPS_DEFAULT);
	}
}

function player_frolic_end_to_walk(){
	var _target_frame;
	_target_frame = 0;

	if(sprite_current == sprite_frolic){
		_target_frame = player_animation_frame_transfer(sprite_walk);
	}

	image_system_setup(sprite_walk, ANIMATION_FPS_DEFAULT, true, true, 4, IMAGE_LOOP_FULL);
	image_set_frame(image, _target_frame);
}

#macro PLAYER_SECRET_IDLE_PHASE_INACTIVE 0
#macro PLAYER_SECRET_IDLE_PHASE_SITDOWN 1
#macro PLAYER_SECRET_IDLE_PHASE_INTRO 2
#macro PLAYER_SECRET_IDLE_PHASE_LOOP 3

/// Share ground and earned bump jumps across move and float.
function character_jump(_from_frolic = false){
	var _grounded = player_jump_grounded();
	var _second = _grounded && second_jump_landing_age >= 0
		&& second_jump_landing_age <= second_jump_landing_window;
	player_second_jump_reset();
	player_landing_context_clear();
	// The timed higher jump outranks the Frolic artwork.
	jump_frolic_active = _from_frolic && !_second;
	player_jump_face_begin();
	jump_float_requested = false;
	// Only a normal jump can lead into a timed higher jump.
	second_jump_landing_armed = !_second;
	second_jump_active = _second;
	// A stationary neutral takeoff plays the second jump's squash on the ground and
	// commits once it ends: still pressed, the second jump leaves exactly like the
	// landing-window one; released during the squash, the normal jump leaves instead.
	// Nothing is promoted in the air, so a held jump never reads as a double jump.
	var _second_choice = !_second && _grounded && !jump_face_sideways && !jump_frolic_active
		&& (abs(velocity.x) <= 0.05);
	state = PlayerState.move;
	// A fresh jump interrupts landing immediately, including within the ten-frame window.
	var _jump_sprite = (_second || _second_choice)
		? (jump_face_sideways ? sprite_jump_second_sideways : sprite_jump_second)
		: (jump_frolic_active ? sprite_jump_frolic : (jump_face_sideways ? sprite_jump_sideways : sprite_jump));
	image_system_setup(_jump_sprite, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);

	// Squash frames are the jump's anticipation: play them on the ground and
	// launch on the first takeoff frame. Off the ground they are skipped.
	var _startup_frames = player_jump_startup_frames(_jump_sprite);
	if(_startup_frames > 0){
		if(_grounded){
			jump_startup_active = true;
			jump_startup_frames = _startup_frames;
			jump_startup_sprite = _jump_sprite;
			jump_startup_second = _second;
			jump_startup_second_choice = _second_choice;
			return;
		}
		image_set_frame(image, _startup_frames);
	}
	player_jump_launch(_second, _grounded);
}

/// How many leading squash frames a jump sprite has before takeoff.
function player_jump_startup_frames(_sprite){
	if(_sprite == sprite_jump_second_sideways) return 2;
	if((_sprite == sprite_jump_second) || (_sprite == sprite_jump_frolic)) return 1;
	return 0;
}

/// Hold the grounded squash until the takeoff frame is shown. Leaving the
/// ground, or anything else taking over the sprite, launches at once.
function player_jump_startup_update(){
	// Released during a stationary squash: the normal neutral jump leaves now.
	if(jump_startup_second_choice && !input_current[UserControl.jump]){
		jump_startup_active = false;
		jump_startup_second_choice = false;
		image_system_setup(sprite_jump, ANIMATION_FPS_DEFAULT, true, false, 0, IMAGE_LOOP_FULL);
		player_jump_launch(false, true);
		return;
	}
	if(move_grounded && (sprite_current == jump_startup_sprite) && (image.frame < jump_startup_frames)){
		return;
	}
	jump_startup_active = false;
	if(sprite_current == jump_startup_sprite){
		image_set_frame(image, max(image.frame, jump_startup_frames));
	}
	// Pressed through the whole squash: the second jump owns this flight.
	if(jump_startup_second_choice){
		jump_startup_second_choice = false;
		jump_startup_second = true;
		second_jump_active = true;
		second_jump_landing_armed = false;
	}
	// The squash only plays on the ground, so this jump left a solid surface.
	player_jump_launch(jump_startup_second, true);
}

function player_jump_startup_clear(){
	jump_startup_active = false;
	jump_startup_second_choice = false;
}

/// Damage, swimming, dashes and other states abandon an unlaunched jump.
function player_jump_startup_validate(){
	if(jump_startup_active && (swim_active || air_spin_active || (state != PlayerState.move))){
		player_jump_startup_clear();
	}
}

/// @param _second Whether this is the timed higher jump.
/// @param _grounded Whether the jump left a solid surface; mid-air bounce jumps stay silent.
function player_jump_launch(_second, _grounded){
	if(_second){
		// Always the same tier; never accumulate the preceding jump's velocity.
		velocity.y = 0;
		acceleration.y = 0;
	}
	if(move_grounded){
		jump_takeoff_x = x + draw_adjustment_x;
		jump_takeoff_y = y + draw_adjustment_y;
		if(_second) player_flourish_ground_fx_spawn();
	}
	acceleration.AddMagnitudeDirection(_second ? second_jump_impulse : input_move_acceleration_jump, 90);
	jump_hold_allow_countdown = _second ? 0 : jump_hold_allow_countdown_max;
	if(_second) audio_player_second_jump_play();
	else if(_grounded) audio_player_jump_play();
	move_gravity.Copy(move_gravity_rise);
	if(bump_jump_count > 0) bump_jump_count--;
	with(o_camera){
		if(follow_jump_dampening_enable) follow_jump_dampening_factor = 0;
	}
	if(jump_smoke_fx_enable && move_grounded){
		var _sideways = input_move_magnitude > 0.1;
		var _sprite = _sideways ? spr_smoke_jump_diagonal : spr_smoke_jump_upward;
		var _scale = _sideways && !((input_move_direction > 90) && (input_move_direction < 270)) ? -1 : 1;
		fx_spawn_sprite_once(x, bbox_bottom, "lyr_pfx_midground", _sprite, _scale, 1, 0, ANIMATION_FPS_DEFAULT);
	}
}

function player_jump_face_begin(){
	// A bounce during an existing jump does not undo the original commitment.
	if(jump_face_locked) return;
	jump_face_locked = true;
	jump_face_sideways = (input_move_magnitude > 0.1) && (abs(lengthdir_x(1, input_move_direction)) > 0.1);
	if(jump_face_sideways){
		face_horizontal = lengthdir_x(1, input_move_direction) < 0 ? -1 : 1;
	}
	jump_face_horizontal = face_horizontal;
}

function player_jump_face_update(){
	if((move_grounded && velocity.y >= 0 && !jump_startup_active) || swim_active || state == PlayerState.hit || state == PlayerState.death){
		jump_face_locked = false;
		jump_float_requested = false;
		dive_spring_fall_front_active = false;
	}
	// The front fall after a dive spring ending lasts only for that fall.
	if(state != PlayerState.move){
		dive_spring_fall_front_active = false;
	}
}

/// Airborne artwork choice: a committed jump facing wins, then the front fall
/// after a dive spring ending (turned only by held input), then drift.
function player_air_sideways(){
	if(jump_face_locked){
		return jump_face_sideways;
	}
	if(dive_spring_fall_front_active){
		return player_dive_spring_direction_held();
	}
	return abs(velocity.x) > 5;
}

function player_jump_float_active(){
	return input_current[UserControl.jump] || input_current[UserControl.float] || win_arrow(vk_up);
}

/// Query support below the feet, excluding side walls and a dropped platform.
function player_ground_within(_distance){
	var _contacts = global.collision_list_player_ground;
	ds_list_clear(_contacts);
	var _count = collision_rectangle_list(bbox_left, bbox_bottom, bbox_right, bbox_bottom + _distance,
		move_collision_object, false, true, _contacts, false);
	var _supported = false;
	for(var _i = 0; _i < _count; _i++){
		var _solid = _contacts[| _i];
		if(_solid != move_drop_through_instance && bbox_bottom <= _solid.bbox_top + 1
		&& _solid.bbox_top - bbox_bottom <= _distance){
			_supported = true;
			break;
		}
	}
	return _supported;
}

function player_jump_grounded(){
	if(!move_grounded || velocity.y != 0) return false;
	// After movement, the solved feet already touch the current surface.
	// Prefer that contact so platform displacement is never applied twice.
	if(movement_ground_support_at(x, y, 2) != noone) return true;
	// Moving platforms advance in Begin Step, before this frame's jump input.
	// Until the solver carries the rider, test the same known support at the
	// carried position. A nearby unrelated platform cannot grant a ground jump.
	if(move_grounded_instance == noone) return false;
	var _support = move_grounded_instance;
	var _carry_x = _support.x - _support.xprevious;
	var _carry_y = _support.y - _support.yprevious;
	return movement_ground_support_at(x + _carry_x, y + _carry_y, 2) == _support;
}

function player_drop_through_available(){
	return move_grounded && move_grounded_instance != noone
		&& move_grounded_instance.drop_through_enabled;
}

function player_drop_through_input_update(){
	// Read the keyboard edge before Look; controller Down already comes from player_input.
	if(player_drop_through_available() && player_look_keyboard_enabled() && win_arrow(vk_down,true)){
		input_current[UserControl.down] = true;
	}
}

function player_drop_through_update(){
	if(!input_current[UserControl.down] || !player_drop_through_available()) return false;
	player_frolic_clear();
	move_drop_through_instance = move_grounded_instance;
	move_grounded = false;
	move_grounded_instance = noone;
	y += 10;
	transform_set(transform[TransformType.anchor], TransformValue.y, 10, true);
	return true;
}

function player_jump_float_input_update(_ground_jump){
	var _clear = !move_grounded && !swim_active && !player_ground_within(float_ground_clearance);
	if(!player_jump_float_active() || !_clear){
		jump_float_requested = false;
	}
	var _pressed = (input_current[UserControl.jump] && !input_previous[UserControl.jump])
		|| (input_current[UserControl.float] && !input_previous[UserControl.float])
		|| win_arrow(vk_up,true);
	// An early second press can be held through the apex. Holding takeoff never arms float.
	if(_pressed && !_ground_jump && _clear){
		jump_float_requested = true;
	}
}

/// Andy's ground sparkle for a flourish (second) jump. It stays where the
/// jump left the ground rather than following Winbo up.
function player_flourish_ground_fx_spawn(){
	fx_spawn_sprite_once(jump_takeoff_x, jump_takeoff_y, "lyr_pfx_midground", spr_fx_flourish_jump_ground, face_horizontal * image_xscale, image_yscale, 0, ANIMATION_FPS_DEFAULT);
}

/// Floating out of the sideways flourish jump passes through its in-between poses.
function player_float_begin_from_flourish(){
	if(sprite_current != sprite_jump_second_sideways) return;
	image_system_setup(sprite_float, ANIMATION_FPS_DEFAULT, true, true, 5, IMAGE_LOOP_FULL);
	player_flourish_cancel_transition(sprite_transition_flourish_jump_to_float);
}
