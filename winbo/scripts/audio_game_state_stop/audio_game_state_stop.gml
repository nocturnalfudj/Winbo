/// @desc Stops game music and cleans channel lists when leaving gameplay
function audio_game_state_stop() {
	audio_gameplay_music_stop_instances();
	music_game = noone;
	music_game_underwater = noone;
	music_game_loop_start = 0;

	#region Clear Music Channel Sound List
		var _lst,_gain_lst,_num;
		_num = channel[AudioChannel.music][AudioChannelProperty.sound_num];

		if(_num > 0){
			_lst = channel[AudioChannel.music][AudioChannelProperty.sound_list];
			_gain_lst = channel[AudioChannel.music][AudioChannelProperty.sound_gain_list];
	
			ds_list_clear(_lst);
			ds_list_clear(_gain_lst);
			channel[AudioChannel.music][AudioChannelProperty.sound_num] = 0;
		}
	#endregion

	sound_list_clear_alarm_time = sound_list_clear_alarm_time_menu;
}