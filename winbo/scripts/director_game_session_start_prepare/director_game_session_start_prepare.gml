/// Reset transient attempt state. Campaign resources are copied explicitly so
/// pickups during play can never mutate the saved boundary by reference.
function director_game_session_start_prepare() {
    o_input.user[0].joined = true;
    o_director.bonus_room_origin = noone;
    o_director.bonus_room_active = false;
    o_director.bonus_room_entry_x = 0;
    o_director.bonus_room_entry_y = 0;
    o_director.bonus_room_return_door_target = noone;
    o_director.level_results_score_data = noone;
    if (o_director.win_active >= 0) {
        win_restore_attempt(win_slot(o_director.win_active));
    } else {
        o_director.resource[Resource.winbo_lives][Team.player] = PLAYER_LIVES_DEFAULT;
        o_director.resource[Resource.cash][Team.player] = 0;
        o_director.talisman_found = array_create(o_director.talisman_count, false);
    }
}
