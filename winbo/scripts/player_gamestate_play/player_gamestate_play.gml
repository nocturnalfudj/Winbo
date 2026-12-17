/// @function player_gamestate_play
/// @summary Main state machine for player objects during gameplay.
function player_gamestate_play(){
	var _delta_time_scaled;
	_delta_time_scaled = global.delta_time_factor_scaled;
	
	#region Countdowns
		//Bump Allow
		if(bump_allow_countdown > 0){
			bump_allow_countdown -= _delta_time_scaled;
		}
		else{
			bump_allow = false;
		}
		
		//Spring
		if(spring_countdown > 0){
			spring_countdown -= _delta_time_scaled;
		}
		
		//Jump Hold Allow  
		if(jump_hold_allow_countdown > 0){
			jump_hold_allow_countdown -= _delta_time_scaled;
		}
	#endregion

	player_swim_contact_update();
	player_second_jump_validate();
	player_jump_startup_validate();
	player_landing_context_validate();
	if(second_jump_landing_age >= 0){
		second_jump_landing_age += _delta_time_scaled;
		if(second_jump_landing_age > second_jump_landing_window) second_jump_landing_age = -1;
	}
	player_jump_face_update();
	if(move_grounded || swim_active || state == PlayerState.hit || state == PlayerState.death){
		player_flower_wind_reset(false);
	}

	//State Switch
	switch(state){
		case PlayerState.create:
			player_state_create();
		break;

		case PlayerState.stage_entrance:
			player_state_stage_entrance();
		break;

		case PlayerState.bonus_room_enter:
			player_state_bonus_room_enter();
		break;

		case PlayerState.idle:
			player_state_idle();
		break;

		case PlayerState.move:
			player_state_move();
		break;

		case PlayerState.dash:
			player_state_dash();
		break;
		
		case PlayerState.float:
			player_state_float();
		break;

		case PlayerState.dive_spring:
			player_state_dive_spring();
		break;
		
		case PlayerState.hit:
			player_state_hit();
		break;

		case PlayerState.death:
			player_state_death();
		break;

		case PlayerState.destroy:
			player_state_destroy();
		break;
	}

	if(state != PlayerState.move || swim_active) player_look_cancel(true);

	if(state != PlayerState.move){
		player_secret_idle_cancel(false);
		player_frolic_clear();
	}

	if(state != PlayerState.dive_spring){
		player_dive_spring_restore_movement();
	}

	if((state != PlayerState.move) && (state != PlayerState.float)){
		player_air_spin_clear();
		flower_wind_source = noone;
		flower_wind_coast = 0;
		flower_wind_strength = 0;
		flower_wind_drift = false;
	}

	// A bud opens only under Winbo's feet; side and underside bumps leave it closed.
	if(collision.y == 1){
		flower_fan_land(move_collision_object_instance_y);
	}
	player_flower_wind_visual_update();

	//Status Effects
	status_effect_system_update();
	
	#region Bump
		if(bump_allow){
			//No Bump Triggered Yet for This Dash
			if(!bump_triggered){
				var _bump,_bump_acceleration,_bump_acceleration_direction,_bump_acceleration_direction_additional,_bump_dash_direction,_bump_text_poster_distance,_bump_text_poster_x,_bump_text_poster_y;
				_bump = false;
				_bump_acceleration = swim_active ? 45 : 100;
				_bump_acceleration_direction = 0;
				_bump_acceleration_direction_additional = 45;
				_bump_dash_direction = 0;
				_bump_text_poster_distance = 200;
				_bump_text_poster_x = x;
				_bump_text_poster_y = y;
				
				var _platform_crumble_dash_collision, _platform_crumble_dash_instant_instance;
				_platform_crumble_dash_collision = false;
				_platform_crumble_dash_instant_instance = noone;
				with(move_collision_object_instance){
					if(((object_index == o_platform_crumble) || object_is_ancestor(object_index, o_platform_crumble))
					&& (crumble_trigger_type == PlatformCrumbleTrigger.dash)){
						_platform_crumble_dash_collision = true;
						_bump_acceleration = 150;
						_bump_acceleration_direction_additional = 15;
						
						if(!crumble_trigger_active){
							crumble_trigger_active = true;
							break_fx_blast_direction = other.input_move_direction;
								
							if(crumble_trigger_active_instant){
								_platform_crumble_dash_instant_instance = id;
							}
						}
					}
				}
				
				// Room borders stop the dash without a bump; ordinary walls still bump.
				var _border_x, _border_y, _contact_x, _contact_y;
				_border_x = (collision.x != 0) && !_platform_crumble_dash_collision
					&& player_bump_contact_is_border(move_collision_object_instance_x, collision.x, 0);
				_border_y = (collision.y == -1) && !_platform_crumble_dash_collision
					&& player_bump_contact_is_border(move_collision_object_instance_y, 0, -1);
				_contact_x = _border_x ? 0 : collision.x;
				_contact_y = _border_y ? 0 : collision.y;

				if(_contact_x == 1){
					_bump = true;
					if(!_platform_crumble_dash_collision){
						_bump_acceleration_direction = 180 - _bump_acceleration_direction_additional;
						_bump_dash_direction = 180;
					}
					else{
						_bump_acceleration_direction = 0 + _bump_acceleration_direction_additional;
						_bump_dash_direction = 0;
					}
					_bump_text_poster_x += _bump_text_poster_distance;
				}
				else if(_contact_x == -1){
					_bump = true;
					if(!_platform_crumble_dash_collision){
						_bump_acceleration_direction = 0 + _bump_acceleration_direction_additional;
						_bump_dash_direction = 0;
					}
					else{
						_bump_acceleration_direction = 180 - _bump_acceleration_direction_additional;
						_bump_dash_direction = 180;
					}
					_bump_text_poster_x -= _bump_text_poster_distance;
				}
		
				if(_contact_y == 1){
					_bump = true;
					if(!_platform_crumble_dash_collision){
						_bump_acceleration_direction = 90;
						_bump_dash_direction = 0;
					}
					else{
						_bump_acceleration_direction = input_move_direction;
						_bump_dash_direction = 0;
					}
					_bump_text_poster_y += _bump_text_poster_distance;
				}
				else if(_contact_y == -1){
					_bump = true;
					if(!_platform_crumble_dash_collision){
						_bump_acceleration_direction = input_move_direction;
						_bump_dash_direction = 0;
					}
					else{
						_bump_acceleration_direction = 90;
						_bump_dash_direction = 0;
					}
					_bump_text_poster_y -= _bump_text_poster_distance;
				}
		
				//Bump Happened
				if(_bump){
					player_second_jump_reset();
					player_landing_context_clear();
					player_flower_wind_reset(false);
					//Trigger Bump
					bump_triggered = true;
				
					//Give Bump Jump
					bump_jump_count++;
				
					//Refill Dash Stamina
					dash_stamina = dash_stamina_max;
					dash_stamina_depleted = false;
				
					//Reset Float Countdown
					float_countdown = float_countdown_max;
				
					//End Current Dash
					dash_countdown = 0;
					dash_hold_check_countdown = 0;
				
					//Bounce Acceleration
					acceleration.AddMagnitudeDirection(_bump_acceleration,_bump_acceleration_direction);
				
					//Update Dash No Input Direction
					dash_no_input_direction = _bump_dash_direction;
					
						//Bump Sprite
						image_system_setup(sprite_bump,ANIMATION_FPS_DEFAULT,true,false,0,IMAGE_LOOP_FULL);

							if(!_platform_crumble_dash_collision){
								audio_player_bump_play();
							}
						
							if(bump_smoke_fx_enable && !swim_active){
								// The supplied sprite grows rightward from its centre-line edge.
								// Read the exact collided surface rather than Winbo's separated bbox,
								// then place the centre-line edge there and rotate/flip it inward.
								if (_contact_x == 1) {
									with(move_collision_object_instance_x){
										fx_spawn_sprite_once(bbox_left, other.y, "lyr_pfx_foreground", spr_smoke_bump_impact, -1, 1, 0, ANIMATION_FPS_DEFAULT);
									}
								}
								else if (_contact_x == -1) {
									with(move_collision_object_instance_x){
										fx_spawn_sprite_once(bbox_right, other.y, "lyr_pfx_foreground", spr_smoke_bump_impact, 1, 1, 0, ANIMATION_FPS_DEFAULT);
									}
								}
								else if (_contact_y == 1) {
									with(move_collision_object_instance_y){
										fx_spawn_sprite_once(other.x, bbox_top, "lyr_pfx_foreground", spr_smoke_bump_impact, 1, 1, 90, ANIMATION_FPS_DEFAULT);
									}
								}
								else if (_contact_y == -1) {
									with(move_collision_object_instance_y){
										fx_spawn_sprite_once(other.x, bbox_bottom, "lyr_pfx_foreground", spr_smoke_bump_impact, 1, 1, -90, ANIMATION_FPS_DEFAULT);
									}
								}
							}

							// Preserve the contacted surface until the impact effect has read its edge.
							with(_platform_crumble_dash_instant_instance){
								crumble_platform_state_crumble_active();
							}
					
						if(_platform_crumble_dash_collision){
							//Camera Shake
							camera_shake_add(0.3,700,10,7,false,false,true,1.5,,false,100,);
					
						//Freeze Frame
						game_freeze(1);
						//master_time_scale_effect_slow(0.2,SECOND * 0.1);
					}
					else{
						//Camera Shake
						camera_shake_add(0.2,500,10,5,false,false,true,1,,false,100,);
					
						//Freeze Frame
						game_freeze(1);
						//master_time_scale_effect_slow(0.2,SECOND * 0.1);
					}
			
					//Text Poster
					with(instance_create_layer(_bump_text_poster_x,_bump_text_poster_y,"lyr_pfx_foreground",o_txtPstr_bump)){
						if(_platform_crumble_dash_collision)
							text_string = "SMASH!";
					}
				}
				else if(_border_x || _border_y){
					player_dash_border_stop();
				}
			}
		}
	#endregion
	
	player_second_jump_validate();
	player_swim_visual_update();

	//Image Update
	image_system_update();

	//Transform Update
	transform_system_update();
	if(spawn_draw_scale < 1) spawn_draw_scale = image_alpha;

	//PFX System Execute
	//pfx_system_execute();
	player_jump_face_update();
}
