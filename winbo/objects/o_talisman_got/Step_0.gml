var _delta_time = global.delta_time_factor;

// A dash's hit-stop restores play when it ends, which would drop the freeze if
// the talisman was collected mid-dash. The sequence keeps the world frozen until
// it hands control back (exit_in_place) or the room transition replaces it.
if(global.game_state == GameState.play){
	game_state_set_target(GameState.cutscene);
}

switch(phase){
	case TalismanGotPhase.fade_to_white:
		// The world holds its frozen frame while the talisman artwork streams in.
		fade_time = min(fade_time + _delta_time, TALISMAN_GOT_FADE_TIME);
		var _loaded = texturegroup_load_ags(texture_group, true);
		if(_loaded && (fade_time >= TALISMAN_GOT_FADE_TIME)){
			// The video opens on white, so it picks up straight from the fade.
			video_open(TALISMAN_GOT_VIDEO_PATH);
			video_enable_loop(true);
			video_set_volume(0);
			video_opened = true;
			video_started = false;
			video_loop_reached = false;
			video_seek_pending = false;
			video_seek_time = 0;
			phase = TalismanGotPhase.play;
		}
	break;

	case TalismanGotPhase.play:
	case TalismanGotPhase.exit_to_door:
	case TalismanGotPhase.exit_in_place:
		var _video_status = video_get_status();
		if(_video_status == video_status_playing){
			video_started = true;

			// Loop back to the sparkle loop point once per pass; guard against
			// zero/unready durations and repeated async seeks on consecutive frames.
			var _video_duration = video_get_duration();
			var _video_position = video_get_position();
			var _loop_trigger_ms = _video_duration - video_loop_margin_ms;
			if(_video_duration > (TALISMAN_GOT_VIDEO_LOOP_MS + video_loop_margin_ms)){
				if(!video_loop_reached){
					video_loop_reached = (_video_position >= TALISMAN_GOT_VIDEO_LOOP_MS);
				}

				if(video_seek_pending){
					// The seek has landed once playback sits inside the loop again.
					if((_video_position >= TALISMAN_GOT_VIDEO_WRAP_MS) && (_video_position < (_loop_trigger_ms - 100))){
						video_seek_pending = false;
					}
					else{
						video_seek_time += _delta_time;
						if(video_seek_time >= TALISMAN_GOT_VIDEO_SEEK_RETRY_TIME){
							video_seek_to(TALISMAN_GOT_VIDEO_LOOP_MS);
							video_seek_time = 0;
						}
					}
				}
				else if((_video_position >= _loop_trigger_ms)
				|| (video_loop_reached && (_video_position < TALISMAN_GOT_VIDEO_WRAP_MS))){
					// Seek before the end, or straight away if a hitch let the decoder
					// wrap onto its white opening. Draw holds the cached frame meanwhile.
					video_seek_to(TALISMAN_GOT_VIDEO_LOOP_MS);
					video_seek_pending = true;
					video_seek_time = 0;
				}
			}
		}
		else if(_video_status == video_status_closed){
			// Never softlock if the platform decoder closes or fails to open.
			video_started = true;
		}

		if(!video_started) break;
		play_time += _delta_time;

		if(phase == TalismanGotPhase.play){
			// Continue is offered once the talisman has settled into its loop.
			if(play_time >= TALISMAN_GOT_LOOP_START * SECOND / TALISMAN_GOT_FPS){
				var _continue = false;
				with(o_player){
					player_input();
					_continue = input_control_check_pressed(UserControl.jump)
						|| input_control_check_pressed(UserControl.up)
						|| input_control_check_pressed(UserControl.interact)
						|| input_control_check_pressed(UserControl.attack)
						|| input_control_check_pressed(UserControl.dash)
						|| input_control_check_pressed(UserControl.float);
				}
				if(_continue || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)
				|| keyboard_check_pressed(vk_up) || mouse_check_button_pressed(mb_left)){
					// Fade to black on the same timing as the fade to white. The gameplay
					// transition waits for this fade before it leaves the room.
					with(o_master) master_screen_fade_begin(screen_fade_alpha, 1, TALISMAN_GOT_FADE_TIME);
					phase = bonus_room_exit_to_origin()
						? TalismanGotPhase.exit_to_door
						: TalismanGotPhase.exit_in_place;
				}
			}
		}
		else if(phase == TalismanGotPhase.exit_to_door){
			// The room change destroys this instance. If the transition gave up and
			// stayed in this room, hand control back instead of holding the cutscene.
			if(!o_master.gameplay_loading_active && (o_master.gameplay_loading_request == noone)){
				phase = TalismanGotPhase.exit_in_place;
			}
		}

		// Outside a bonus room there is no door to return to: resume where Winbo stands.
		if((phase == TalismanGotPhase.exit_in_place) && !o_master.screen_fade_active){
			game_state_set_target(GameState.play);
			with(o_master) master_screen_fade_begin(screen_fade_alpha, 0, TALISMAN_GOT_FADE_TIME);
			instance_destroy();
		}
	break;
}
