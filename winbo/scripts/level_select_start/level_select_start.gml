/// Direct level-select starts are sandboxed from the player's active file.
function level_select_start(_level_id, _next_room_override = noone) {
    var _level = level_select_get_data(_level_id);
    if (is_undefined(_level) || !_level.unlocked) {
        sdm("Level unavailable: " + _level_id, LOG_COLOUR_COMMAND_ERROR);
        return false;
    }
    var _target = _level.level_room;
    var _options = director_gameplay_transition_options_build(_target, true, true);
    if (!win_files_flush()) return false;
    if (!director_gameplay_transition_request(_target, _options)) return false;
    win_files_detach();
    director_game_session_start_prepare();
    var _next = level_select_get_next_level(_level_id);
    o_director.next_level = is_undefined(_next) ? _target : _next.level_room;
    if (_next_room_override != noone) o_director.next_level = _next_room_override;
    sdm("Starting level: " + _level.name + " (" + _level_id + ")", LOG_COLOUR_COMMAND_SUCCESS);
    return true;
}
