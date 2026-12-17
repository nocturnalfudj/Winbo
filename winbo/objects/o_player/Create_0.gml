// Inherit the parent event
event_inherited();

conveyor_carry_speed = 0;
conveyor_reversal_hold = 0;

#region State
	enum PlayerState{
		create,
		stage_entrance,
		bonus_room_enter,
		idle,
		move,
		dash,
		float,
		dive_spring,
		hit,
		death,
		destroy
	}

	state = PlayerState.create;
	
	//States
	move_state = PlayerState.move;
	death_state = PlayerState.death;
	float_state = PlayerState.float;
#endregion

//Character Name
character_name = "PLAYER";

//Team
team = Team.player;
is_player = true;

#region Image
	sprite_idle				= spr_player_idle;			//director_get_custom_sprite(spr_player_idle);
	sprite_walk				= spr_player_walk;			//director_get_custom_sprite(spr_player_idle);
	sprite_dash				= spr_player_dash;			//director_get_custom_sprite(spr_player_dash);
	sprite_fall				= spr_player_fall;			//director_get_custom_sprite(spr_player_fall);
	sprite_fall_sideways	= spr_player_fall_sideways;	//director_get_custom_sprite(sprite_fall_sideways);
	sprite_jump				= spr_player_jump;			//director_get_custom_sprite(spr_player_jump);
	sprite_jump_sideways	= spr_player_jump_sideways;	//director_get_custom_sprite(spr_player_jump_sideways);
	sprite_air_spin			= spr_player_air_spin;
	sprite_jump_second = spr_player_jump_second;
	sprite_land_second = spr_player_land_second;
	sprite_jump_second_sideways = spr_player_jump_second_sideways;
	sprite_land_second_sideways = spr_player_land_second_sideways;
	sprite_land				= spr_player_land;			//director_get_custom_sprite(spr_player_land);
	sprite_land_sideways	= spr_player_land_sideways;	//director_get_custom_sprite(spr_player_land_sideways);
	sprite_jump_frolic		= spr_player_jump_frolic;
	sprite_land_frolic		= spr_player_land_frolic;
	sprite_fall_post_dash_sideways = spr_player_fall_post_dash_sideways;
	sprite_land_post_dash	= spr_player_land_post_dash;
	sprite_float			= spr_player_float;			//director_get_custom_sprite(spr_player_float);
	sprite_bump				= spr_player_bump;			//director_get_custom_sprite(spr_player_bump);
	sprite_dive_spring		= spr_player_dive_spring;
	sprite_dive_spring_fail	= spr_player_dive_spring_fail;
	sprite_dive_spring_cancel = spr_player_dive_spring_cancel;
	sprite_dive_spring_effect_lines = spr_player_dive_spring_effect_lines;
	sprite_sitdown			= spr_player_sitdown;		//director_get_custom_sprite(spr_player_sitdown);
	sprite_dialogue_idle	= spr_player_dialogue_idle;
	sprite_stage_entrance	= spr_player_stage_entrance;
	sprite_bonus_room_enter	= spr_player_bonus_room_enter;
	sprite_frolic			= spr_player_frolic;
	sprite_secret_idle		= spr_player_secret_idle;
	sprite_secret_idle_bubble_out = spr_player_secret_idle_bubble_out;
	sprite_take_damage_0	= spr_player_take_damage_0;	//director_get_custom_sprite(spr_player_take_damage_0);
	sprite_take_damage_1	= spr_player_take_damage_1;	//director_get_custom_sprite(spr_player_take_damage_1);
	sprite_death			= spr_player_death;			//director_get_custom_sprite(spr_player_death);

	secret_idle_thought_sprites = [
		spr_player_secret_idle_thought_1,
		spr_player_secret_idle_thought_2,
		spr_player_secret_idle_thought_3,
		spr_player_secret_idle_thought_4,
		spr_player_secret_idle_thought_6,
		spr_player_secret_idle_thought_7,
		spr_player_secret_idle_thought_8,
		spr_player_secret_idle_thought_9,
		spr_player_secret_idle_thought_10
	];
	
	//Transition Sprites
	sprite_transition_walk_to_walk_other_direction		= spr_player_transition_walk_to_walk_other_direction;
	sprite_transition_walk_to_idle						= spr_player_transition_walk_to_idle;
	sprite_transition_flourish_jump_to_float			= spr_player_transition_flourish_jump_to_float;
	sprite_transition_flourish_jump_to_dash				= spr_player_transition_flourish_jump_to_dash;
	sprite_transition_flourish_jump_to_dive				= spr_player_transition_flourish_jump_to_dive;
	sprite_transition_extreme_pose_to_dash				= spr_player_transition_extreme_pose_to_dash;
	sprite_transition_walk_to_frolic					= spr_player_transition_walk_to_frolic;
	sprite_transition_idle_to_frolic					= spr_player_transition_idle_to_frolic;
	sprite_transition_float_to_fall						= spr_player_transition_float_to_fall;
	sprite_transition_float_to_fall_sideways			= spr_player_transition_float_to_fall_sideways;
	sprite_transition_bump_to_fall						= spr_player_transition_bump_to_fall;
	sprite_transition_bump_to_fall_sideways				= spr_player_transition_bump_to_fall_sideways;
	sprite_transition_jump_sideways_to_fall_sideways	= spr_player_transition_jump_sideways_to_fall_sideways;
	
	//Idle Sprite
	image_system_setup(sprite_idle,ANIMATION_FPS_DEFAULT,true,true,0,IMAGE_LOOP_FULL);
#endregion

#region Info Bar
	//Disable for player
	info_bar_enable = false;
#endregion

#region Transform
	var _transform;
	_transform = transform[TransformType.anchor];
	// o_actor starts at zero scale. Spawn probes need the real mask even
	// before the first transform update, while the body is still invisible.
	image_xscale = 1;
	image_yscale = 1;
	image_alpha = 0;
	transform_set(_transform,TransformValue.xscale,1,false);
	transform_set(_transform,TransformValue.yscale,1,false);
	transform_set(_transform,TransformValue.alpha,0,false);
#endregion

#region Input
	//User
	player_user_setup(0);
	
	//Create Input Control System
	input_control_system_create();
	
	#region Mobile
		//Device
		input_mobile_mouse_device = 0;
		
		//Thumbstick
		input_mobile_thumbstick_start_x = 0;
		input_mobile_thumbstick_start_y = 0;
		
		//Mobile Landscape Mode
		if((IS_MOBILE) && (o_camera.orientation == Orientation.landscape)){
			mobile_landscape_input = true;
		}
		else{
			mobile_landscape_input = false;
		}
	#endregion
#endregion

#region Movement
	#macro PLAYER_INPUT_ACCELERATION_DEFAULT 3

	movement_velocity_retention_and_acceleration_max_set(0.7,5000);
	movement_input_move_acceleration_default_set(PLAYER_INPUT_ACCELERATION_DEFAULT);
	
	move_trapped_check = false;
	
	//Jump
	input_move_acceleration_jump = PLAYER_INPUT_ACCELERATION_DEFAULT * 15;
	
	// Keep both the artwork and its facing committed to the takeoff input.
	jump_face_locked = false;
	jump_face_horizontal = face_horizontal;
	jump_face_sideways = false;
	jump_float_requested = false;
	jump_grounded = false;
	float_ground_clearance = 20;

	// One higher tier: jump again just after landing, or keep Jump pressed through
	// a stationary takeoff's squash. Both take off from the ground the same way.
	second_jump_landing_window = 10;
	second_jump_impulse = 94;
	second_jump_active = false;
	second_jump_landing_age = -1;
	second_jump_landing_armed = false;
	second_jump_airborne_seen = false;
	// The sideways flourish commits Winbo to its wind-up; float, dash and dive
	// can only cancel it from this frame on, which is the takeoff frame.
	second_jump_cancel_frame = 2;

	// Grounded anticipation: a jump with squash frames launches on its takeoff frame.
	jump_startup_active = false;
	jump_startup_frames = 0;
	jump_startup_sprite = noone;
	jump_startup_second = false;
	// A stationary takeoff is decided on the ground: Jump still pressed when the
	// squash ends gives the second jump, a release during it the normal jump.
	jump_startup_second_choice = false;
	jump_takeoff_x = x;
	jump_takeoff_y = y;

	// Presentation context for the current flight; physics are unaffected.
	jump_frolic_active = false;
	post_dash_phase = PLAYER_POST_DASH_PHASE_INACTIVE;
	post_dash_fall_time = 0;
	post_dash_fall_time_max = SECOND * 2;
	post_dash_loop_frames = 3;

	//Jump Hold
	jump_hold_enable = true;
	jump_hold_allow_countdown_max = SECOND * 0.2;
	jump_hold_allow_countdown = jump_hold_allow_countdown_max;
	
	//Movement Effects
	wobble_enable = false;
	speed_stretch_enable = false;
	acceleration_sway_enable = false;
	acceleration_sway_max = 5;
	acceleration_sway_lerp_val = 0.3;
	// Keep the retired walk/bump smoke disabled while enabling the newly
	// supplied jump and landing effects independently.
	quick_smoke_fx_enable = false;
	jump_smoke_fx_enable = true;
	bump_smoke_fx_enable = true;
	landing_smoke_armed = false;
	
	//Float
	float_countdown_max = SECOND * 1;
	float_countdown = float_countdown_max;
	
	//Liquid Collision
	liquid_collision_instance = noone;

	//Idle
	stationary = true;
	stationary_time = 0;
	spawn_context = PlayerSpawnContext.none;
	stage_entrance_hp_vulnerable_previous = true;
	stage_entrance_user_hp_vulnerable_previous = true;
	stage_entrance_draw_adjustment_y = 0;
	stage_entrance_landing_smoke_pending = false;
	tutorial_continue_countdown = 0;
	bonus_room_enter_target_room = noone;
	bonus_room_enter_start_x = 0;
	bonus_room_enter_start_y = 0;
	bonus_room_enter_target_x = 0;
	bonus_room_enter_target_y = 0;
	bonus_room_enter_hold_countdown = 0;
	bonus_room_enter_transition_requested = false;
	bonus_room_enter_hp_vulnerable_previous = true;
	bonus_room_enter_user_hp_vulnerable_previous = true;

	secret_idle_inputless_time = 0;
	secret_idle_phase = 0;
	secret_idle_thought_fx = noone;
	secret_idle_thought_index = -1;
	secret_idle_thought_previous_index = -1;
	secret_idle_activation_time = SECOND * 5;
	secret_idle_thought_fade_speed = 1 / (SECOND * 0.2);
	secret_idle_fx_layer = "lyr_pfx_foreground";
	secret_idle_thought_offset_x = 4;
	secret_idle_thought_offset_y = -430;

	//Run
	frolic_active = false;
	frolic_ramp_time = 0;
	frolic_ramp_time_max = SECOND;
	frolic_acceleration_factor = 2;
	frolic_step_frame_last = -1;
	frolic_step_sound_last = noone;
	frolic_step_sounds = [
		snd_player_frolic_1,
		snd_player_frolic_2,
		snd_player_frolic_3,
		snd_player_frolic_4,
		snd_player_frolic_5,
		snd_player_frolic_6,
		snd_player_frolic_7,
		snd_player_frolic_8,
		snd_player_frolic_9,
		snd_player_frolic_10
	];
	enemy_bounce_acceleration_factor = 2;

	//Air Spin
	air_spin_active = false;
	air_spin_apex_seen = false;
	air_spin_launch_pending = false;
	air_spin_movement_override_active = false;
	air_spin_move_grounded_check_previous = move_grounded_check;
	air_spin_velocity_retention_previous = velocity_retention;
	air_spin_velocity_retention_aerial_previous = velocity_retention_aerial;

	//Dive Spring
	enum DiveSpringPhase{
		dive,
		impact,
		spring,
		transition,
		fail
	}

	dive_spring_phase = DiveSpringPhase.dive;
	dive_spring_impact_timer = 0;
	dive_spring_fail_window_max = SECOND * 0.2;
	dive_spring_success_window_max = SECOND * 0.2;
	dive_spring_move_input_threshold = 0.2;
	dive_spring_move_input_previous = 0;
	dive_spring_dive_timer = 0;
	dive_spring_initial_speed = 12;
	dive_spring_max_speed = 50;
	dive_spring_acceleration_time = SECOND * 0.375;
	dive_spring_start_speed = 0;
	dive_spring_startup_fps = ANIMATION_FPS_DEFAULT * 1.25;
	dive_spring_startup_animation_active = false;
	// Calibrated on the production integrator: position updates add the
	// half-step acceleration term, and the launch step starts from 0.825 base
	// gravity because the rise vector lerps toward fall while velocity.y is 0.
	// A neutral launch rises about 848px (the mockup anchor), peaking by the
	// 29th 60fps engine step and touching down at launch height on about the 66th
	// with the lighter descent gravity (61st at full gravity);
	// held right it gains about +241px at the apex and about +488px one step
	// into the landing transition.
	// Pair this calibrated impulse with the spring-only rise gravity and aerial
	// retention below so the same height is reached sooner.
	dive_spring_jump_acceleration_factor = 2.376;
	dive_spring_rise_gravity_factor = 1.2;
	// Lighter gravity after the apex so the spring descent floats down a little slower.
	dive_spring_fall_gravity_factor = 0.85;
	dive_spring_descent_loop_start_frame = 3;
	dive_spring_descent_loop_end_frame = 5;
	// Up cancels the dive from the last wind-up frame onward.
	dive_spring_cancel_start_frame = 2;
	dive_spring_impact_start_frame = 5;
	dive_spring_impact_loop_start_frame = 6;
	dive_spring_impact_loop_end_frame = 7;
	dive_spring_launch_frame = 7;
	// Frames 8-11 are the upside-down spin loop.
	dive_spring_rotor_loop_start_frame = 8;
	dive_spring_rotor_loop_end_frame = 12;
	dive_spring_transition_start_frame = 12;
	// Frames 12-22 spin Winbo upright; it finishes facing front.
	dive_spring_transition_end_frame = 22;
	// Unscaled time the front fall shows between the upright spin ending and touchdown.
	dive_spring_transition_fall_lead_time = SECOND * 0.15;
	dive_spring_fail_start_frame = 7;
	dive_spring_launch_hold_time_max = SECOND * 0.18;
	dive_spring_launch_hold_time = 0;
	dive_spring_launch_impulse_pending = false;
	dive_spring_jump_sound_pending = false;
	// The launch sound leads the takeoff by three 60fps frames.
	dive_spring_jump_sound_lead_time = SECOND * 3 / 60;
	// Whether the impact landed on a surface. Planted poses ride moving
	// platforms and conveyor belts; a midair impact holds still.
	dive_spring_planted = false;
	dive_spring_rotor_fps = ANIMATION_FPS_DEFAULT;
	// Extra rotor frames before the upright spin ending, taken from the front
	// fall that follows it so the jump's arc and air time do not change.
	dive_spring_rotor_extra_frames = 2;
	dive_spring_momentum_x = 0;
	dive_spring_horizontal_acceleration_factor_rise = 0.424;
	dive_spring_horizontal_acceleration_factor_fall = 0.9152;
	dive_spring_velocity_retention_aerial = 0.9;
	dive_spring_velocity_retention_aerial_previous = velocity_retention_aerial;
	dive_spring_movement_override_active = false;
	dive_spring_apex_reached = false;
	dive_spring_fall_front_active = false;
	dive_spring_enemy_impact = false;
	dive_spring_float_cancel_requested = false;
	dive_spring_dash_cancel_requested = false;
#endregion

#region Dash
	dash_enable = true;
	dash_state = PlayerState.dash;

	//Duration
	dash_countdown = 0;
	dash_countdown_max = 0.11 * SECOND;
	
	//Cooldown
	dash_cooldown = 0;
	dash_cooldown_max = 0.1 * SECOND;
	
	//Movement
	dash_acceleration = 16.5;
	dash_velocity_retention = 0.85;
	
	//Combat
	#macro PLAYER_DASH_DAMAGE_DEFAULT 6
	dash_damage = PLAYER_DASH_DAMAGE_DEFAULT;
	dash_range = 300;
	
	//Stamina
	dash_stamina_cost = 10;
	dash_stamina_max = dash_stamina_cost * 1;
	dash_stamina = dash_stamina_max;
	dash_stamina_recovery_rate = 0;//dash_stamina_cost / (SECOND * 0.7);
	dash_stamina_depleted = false;
	
	//Icon
	dash_icon_enable = false;
	dash_icon_light = lighting_light_create_track(spr_light_circular,c_white,"lyr_lighting",1,1,0,0,0,0);
	
	//Hold
	dash_hold_enable = true;
	dash_hold_check_countdown_max = SECOND*0.1;
	dash_hold_check_countdown = dash_hold_check_countdown_max;
	dash_hold_allow_countdown_max = SECOND*0.05;
	dash_hold_allow_countdown = dash_hold_allow_countdown_max;
	
	//No Input Direction
	dash_no_input_direction = 0;
	
	//Bump
	bump_triggered = false;
	bump_jump_count = 0;
	bump_allow = false;
	bump_allow_countdown = 0;
	bump_allow_countdown_max = 0.1 * SECOND;
#endregion

#region Hit
	var _hit_countdown_time = SECOND * 1;
	hit_countdown = new Countdown(_hit_countdown_time,_hit_countdown_time,true,COUNTDOWN_RESET_COUNT_NEVER);
	
	hit_state_previous = PlayerState.idle;

	// Damage reads a rectangle slightly inside the solid mask, so a graze of a
	// saw, spike, mine or shot misses. Walls and floors keep the full mask.
	hurtbox_inset_x = 18;
	hurtbox_inset_top = 18;
	hurtbox_inset_bottom = 10;
#endregion

#region Health
	#macro PLAYER_HP_MAX_DEFAULT 3
	#macro PLAYER_LIVES_DEFAULT 2

	hp = PLAYER_HP_MAX_DEFAULT;
	hp_set_max(hp);
	
	hp_regen_rate =  2;
	hp_regen_remaining = 0;
	hp_regen_countdown_max = SECOND / 10;							//Regen applied 10 times a second
	hp_regen_countdown = hp_regen_countdown_max;
	
	hp_decay_rate =  1;
	hp_decay_remaining = 0;
	hp_decay_countdown_max = SECOND / 3;							//Decay applied 5 times a second
	hp_decay_limit = 1;
	
	hp_overhealth_enable = true;
	
	//States
	hp_state_count = 4;
	
	hp_state_trigger[0] = 0.6;
	hp_state_trigger[1] = 0.2;
	hp_state_trigger[2] = 0;
	hp_state_trigger[3] = -1;
	
	hp_state_update();
#endregion

#region Lighting
	tracking_light = lighting_light_create_track(spr_light_circular,c_white,"lyr_lighting",1,1,0,0,0,1);
	//torch_light = lighting_light_create(LightType.torch,"lyr_lighting",0,0,2,2,c_white,0);
#endregion

player_swim_setup();
player_look_setup();

player_flower_wind_reset();
