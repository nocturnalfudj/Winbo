function presence_dialogue_stage_get() {
	if(instance_number(o_director) <= 0) {
		return "level_1";
	}

	var _target_room;
	_target_room = o_director.next_level;

	switch(_target_room) {
		case r_game_level_1:
			return "level_1";

		case r_game_level_2:
			return o_director.presence_level_2_dialogue_done
				? "level_2_repeat"
				: "level_2";

		default:
			return "level_1";
	}
}
