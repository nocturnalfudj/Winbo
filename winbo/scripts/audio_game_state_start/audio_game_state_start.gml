/// @desc Stops menu music and clears SFX buffers when entering gameplay
function audio_game_state_start() {
	#region Music
		#region Menu
			audio_stop_sound(music_snd_id_menu);
			music_snd_id_menu = noone;
			music_menu_skip_intro = true;
		#endregion
	#endregion

	sound_list_clear_alarm_time = sound_list_clear_alarm_time_play;

	#region Clear SFX Channel Sound List
		var _lst,_gain_lst,_num;
		_num = channel[AudioChannel.sfx][AudioChannelProperty.sound_num];

		if(_num > 0){
			_lst = channel[AudioChannel.sfx][AudioChannelProperty.sound_list];
			_gain_lst = channel[AudioChannel.sfx][AudioChannelProperty.sound_gain_list];
		
			ds_list_clear(_lst);
			ds_list_clear(_gain_lst);

			channel[AudioChannel.sfx][AudioChannelProperty.sound_num] = 0;
		}
	#endregion
}

/// @desc Remove a sound instance from a channel tracking list if present.
function audio_sound_channel_remove(_channel, _sound_id) {
	if(_sound_id == noone){
		return;
	}

	var _lst = channel[_channel][AudioChannelProperty.sound_list];
	var _gain_lst = channel[_channel][AudioChannelProperty.sound_gain_list];
	var _idx = ds_list_find_index(_lst, _sound_id);
	if(_idx != -1){
		ds_list_delete(_lst, _idx);
		ds_list_delete(_gain_lst, _idx);
		channel[_channel][AudioChannelProperty.sound_num] = ds_list_size(_lst);
	}
}

/// @desc Update the per-sound gain multiplier for a tracked channel sound.
function audio_sound_channel_gain_multiplier_set(_channel, _sound_id, _gain_multiplier, _fade_ms = 0) {
	if(_sound_id == noone){
		return;
	}

	var _lst = channel[_channel][AudioChannelProperty.sound_list];
	var _gain_lst = channel[_channel][AudioChannelProperty.sound_gain_list];
	var _idx = ds_list_find_index(_lst, _sound_id);
	if(_idx != -1){
		_gain_lst[| _idx] = _gain_multiplier;
	}

	var _vol = channel[_channel][AudioChannelProperty.volume] * volume_master;
	if(_channel == AudioChannel.sfx){
		_vol *= sfx_multiplier;
	}
	audio_sound_gain(_sound_id, _vol * _gain_multiplier, _fade_ms);
}

/// @desc True while an active player instance is swimming underwater.
function audio_gameplay_player_underwater() {
	var _underwater = false;
	with(o_player){
		if(swim_active){
			_underwater = true;
		}
	}
	return _underwater;
}

/// @desc Stop active gameplay dry and underwater music stem instances.
function audio_gameplay_music_stop_instances() {
	if(music_snd_id_game != noone){
		audio_stop_sound(music_snd_id_game);
		audio_sound_channel_remove(AudioChannel.music, music_snd_id_game);
		music_snd_id_game = noone;
	}

	if(music_snd_id_game_underwater != noone){
		audio_stop_sound(music_snd_id_game_underwater);
		audio_sound_channel_remove(AudioChannel.music, music_snd_id_game_underwater);
		music_snd_id_game_underwater = noone;
	}

	music_underwater_blend = 0;
}

/// @desc Smoothly crossfade between dry and underwater gameplay music stems.
function audio_gameplay_underwater_music_update() {
	if(music_snd_id_game == noone || music_snd_id_game_underwater == noone){
		return;
	}

	var _target = audio_gameplay_player_underwater() ? 1 : 0;
	var _prev = music_underwater_blend;
	var _step = (music_underwater_fade_duration > 0)
		? (global.delta_time_factor / music_underwater_fade_duration)
		: 1;

	if(music_underwater_blend < _target){
		music_underwater_blend = min(_target, music_underwater_blend + _step);
	}
	else if(music_underwater_blend > _target){
		music_underwater_blend = max(_target, music_underwater_blend - _step);
	}

	if(music_underwater_blend != _prev){
		audio_sound_channel_gain_multiplier_set(AudioChannel.music, music_snd_id_game, 1 - music_underwater_blend, 0);
		audio_sound_channel_gain_multiplier_set(AudioChannel.music, music_snd_id_game_underwater, music_underwater_blend, 0);
	}

	if(audio_is_playing(music_snd_id_game) && audio_is_playing(music_snd_id_game_underwater)){
		var _dry_pos = audio_sound_get_track_position(music_snd_id_game);
		var _uw_pos = audio_sound_get_track_position(music_snd_id_game_underwater);
		var _dry_len = audio_sound_length(music_game);
		if((_dry_pos > 0.1) && ((_dry_len <= 0) || (_dry_pos < _dry_len - 0.1)) && (abs(_dry_pos - _uw_pos) > 0.05)){
			audio_sound_set_track_position(music_snd_id_game_underwater, _dry_pos);
		}
	}
}

/// @desc Resolve the gameplay music configuration for a room.
function audio_gameplay_music_resolve(_room) {
	var _music = noone;
	var _underwater_music = noone;
	var _loop_start = 0;

	switch(_room){
		case r_tutorial:
			_music = music_tutorial;
		break;
		case r_game_level_1:
			_music = music_level_test;
			_underwater_music = music_level_1_underwater;
			_loop_start = 3.00;
		break;

		case r_game_level_2:
			_music = music_level_2;
			_underwater_music = music_level_2_underwater;
			_loop_start = 0;
		break;

		case r_game_level_presence:
			_music = music_presence_ambience;
			_loop_start = 0;
		break;

		case r_game_level_0_bonus_a:
		case r_game_level_0_bonus_b:
		case r_game_level_1_bonus_a:
		case r_game_level_1_bonus_b:
			_music = music_bonus_room;
			_loop_start = 0;
		break;
	}

	return {
		music: _music,
		underwater_music: _underwater_music,
		loop_start: _loop_start
	};
}

/// @desc Apply gameplay music for a transition destination room.
function audio_gameplay_music_apply(_room) {
	var _config = audio_gameplay_music_resolve(_room);
	var _new_music = _config.music;
	var _new_underwater_music = _config.underwater_music;
	var _new_loop_start = _config.loop_start;
	var _has_active_music = false;

	if(music_snd_id_game != noone){
		var _dry_active = audio_is_playing(music_snd_id_game) || audio_is_paused(music_snd_id_game);
		var _uw_active = (music_game_underwater == noone)
			|| ((music_snd_id_game_underwater != noone)
				&& (audio_is_playing(music_snd_id_game_underwater) || audio_is_paused(music_snd_id_game_underwater)));
		_has_active_music = _dry_active && _uw_active;
	}

	if(_new_music == noone){
		audio_gameplay_music_stop_instances();
		music_game = noone;
		music_game_underwater = noone;
		music_game_loop_start = 0;
		return;
	}

	var _track_changed = (music_game != _new_music)
		|| (music_game_underwater != _new_underwater_music)
		|| (music_game_loop_start != _new_loop_start);

	if(_track_changed || !_has_active_music){
		audio_gameplay_music_stop_instances();
		_has_active_music = false;
	}

	music_game = _new_music;
	music_game_underwater = _new_underwater_music;
	music_game_loop_start = _new_loop_start;

	if(!_track_changed && _has_active_music){
		return;
	}

	music_underwater_blend = (music_game_underwater != noone && audio_gameplay_player_underwater()) ? 1 : 0;

	// Native loop points preserve the full tail and play the intro only once.
	audio_sound_loop_start(music_game, music_game_loop_start);
	audio_sound_loop_end(music_game, 0);
	music_snd_id_game = audio_sound_play(music_game, AudioChannel.music, true, 0, 1, false, 1, 1, 1 - music_underwater_blend);

	if(music_game_underwater != noone){
		audio_sound_loop_start(music_game_underwater, music_game_loop_start);
		audio_sound_loop_end(music_game_underwater, 0);
		music_snd_id_game_underwater = audio_sound_play(music_game_underwater, AudioChannel.music, true, 0, 1, false, 1, 1, music_underwater_blend);
		if(music_snd_id_game != noone && music_snd_id_game_underwater != noone){
			audio_sound_set_track_position(music_snd_id_game_underwater, audio_sound_get_track_position(music_snd_id_game));
		}
	}
}
