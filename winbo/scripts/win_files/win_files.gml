/// Saved state describes the start of an attempt. Never store a checkpoint,
/// a bonus-room position or an asset index (indices change between builds).
function win_new_slot(_index) {
    var _levels = [];
    for (var _i = 0; _i < array_length(o_director.win_campaign); ++_i) {
        var _key = o_director.win_campaign[_i];
        array_push(_levels, {
            key: _key, unlocked: _key == "opening_cutscene", completed: false,
            record: -1, best_time: -1
        });
    }
    return {
        version: 2, slot: _index, generation: 0, occupied: false, damaged: false,
        seconds: 0, date: "", spares: PLAYER_LIVES_DEFAULT - 1, cash: 0,
        talismans: 0, found: array_create(o_director.talisman_count, false),
        destination: "opening_cutscene", presence_exit: "level_0", levels: _levels
    };
}

function win_files_init() {
    o_director.win_campaign = ["opening_cutscene", "tutorial", "presence", "level_0", "level_1"];
    o_director.win_active = -1;
    o_director.win_slots = [];
    o_director.win_save_failed = false;
    o_director.win_retry_slot = -1;
    o_director.win_retry_delay = 0;
    for (var _i = 0; _i < 3; ++_i) {
        array_push(o_director.win_slots, director_load(_i));
    }
}

function win_slot(_index) {
    return o_director.win_slots[_index];
}

function win_slot_complete(_slot) {
    // The demo's second level loops back through Presence on completion.
    for (var _i=0; _i<array_length(_slot.levels); ++_i) {
        var _level=_slot.levels[_i];
        if (_level.key=="level_1") return _level.completed;
    }
    return false;
}

function win_level_label(_key) {
    switch (_key) {
        case "opening_cutscene": return "Intro";
        case "level_0": return "Deforest Station";
        case "level_1": return "Base in the Basin";
    }
    return level_select_get_data(_key).name;
}

function win_file_path(_index, _bank) {
    return (global.win_review ? "review-" : "") + "winbo-" + string(_index + 1)
        + "-" + string(_bank) + ".sav";
}

function win_file_date() {
    var _today = date_current_datetime();
    var _dd = date_get_day(_today);
    var _mm = date_get_month(_today);
    return (_dd < 10 ? "0" : "") + string(_dd) + "/"
        + (_mm < 10 ? "0" : "") + string(_mm) + "/" + string(date_get_year(_today));
}

function win_slot_start(_index) {
    if (_index < 0 || _index >= 3 || o_director.win_active >= 0
        || o_director.win_save_failed || o_master.gameplay_loading_active) return false;
    var _slot = win_slot(_index);
    if (_slot.damaged) return false;

    // Reserve a new slot only once its contents have been read back.
    var _creating = !_slot.occupied;
    _slot.occupied = true;
    _slot.date = win_file_date();
    if (!director_save(_slot)) {
        o_director.win_slots[_index] = director_load(_index);
        return false;
    }
    if (_creating) win_save_boundary(_slot); // Seed the recovery generation.
    o_director.win_active = _index;
    o_director.campaign_entry_room = level_select_get_data(_slot.destination).level_room;
    game_state_set_target(GameState.start);
    return true;
}

function win_slot_delete(_index) {
    if (_index < 0 || _index >= 3 || o_director.win_active >= 0
        || o_director.win_save_failed || !win_slot(_index).occupied) return false;
    var _empty = win_new_slot(_index);
    _empty.generation = win_slot(_index).generation;
    // A verified, newer empty record makes deletion robust to interruption.
    if (!director_save(_empty)) return false;
    o_director.win_slots[_index] = _empty;
    win_save_boundary(_empty); // Retire the other bank too.
    return true;
}

function win_save_boundary(_slot) {
    var _ok = director_save(_slot);
    o_director.win_save_failed = !_ok;
    o_director.win_retry_slot = _ok ? -1 : _slot.slot;
    o_director.win_retry_delay = SECOND * 5;
    if (!_ok) show_debug_message("Could not save Winbo file " + string(_slot.slot + 1) + ". Retrying.");
    return _ok;
}

function win_files_flush() {
    var _index = o_director.win_active;
    if (_index < 0) return !o_director.win_save_failed;
    var _slot = win_slot(_index);
    _slot.date = win_file_date();
    return win_save_boundary(_slot);
}

function win_files_detach() {
    o_director.win_active = -1;
    o_director.campaign_entry_room = r_opening_cutscene;
}

function win_files_leave() {
    if (!win_files_flush()) return false;
    win_files_detach();
    return true;
}

function win_restore_attempt(_slot) {
    o_director.resource[Resource.winbo_lives][Team.player] = _slot.spares + 1;
    o_director.resource[Resource.cash][Team.player] = _slot.cash;
    o_director.next_level = level_select_get_data(_slot.presence_exit).level_room;
    for (var _i = 0; _i < array_length(_slot.found); ++_i) {
        o_director.talisman_found[_i] = _slot.found[_i];
    }
    for (var _i = 0; _i < array_length(_slot.levels); ++_i) {
        var _progress = _slot.levels[_i];
        var _data = level_select_get_data(_progress.key);
        _data.unlocked = _progress.unlocked;
        _data.completed = _progress.completed;
    }
}

/// Called once per accepted campaign exit, before entering the new room
/// resets its timer and statistics. Bonus exits and debug jumps skip this.
function win_files_advance(_target) {
    if (o_director.win_active < 0) return;
    var _slot = win_slot(o_director.win_active);
    var _current = level_select_get_data(room);
    var _next = level_select_get_data(_target);
    if (is_undefined(_current) || is_undefined(_next) || _slot.destination != _current.id
        || !array_contains(o_director.win_campaign, _next.id)) return;

    if (_target == r_game_level_presence) {
        _slot.presence_exit = level_select_get_data(o_director.next_level).id;
    }
    // The development level picker also changes the live registry. Only the
    // completed room and the actual campaign route may unlock saved levels.
    for (var _i = 0; _i < array_length(_slot.levels); ++_i) {
        var _progress = _slot.levels[_i];
        if (_progress.key == _next.id
            || (_target == r_game_level_presence && _progress.key == _slot.presence_exit)) {
            _progress.unlocked = true;
        }
        if (_progress.key != _current.id) continue;
        _progress.completed = true;
        if (room != r_game_level_presence && room != r_opening_cutscene) {
            var _score = level_score_calculate();
            _progress.record = max(_progress.record, _score.total_score);
            if (_progress.best_time < 0 || _score.time_seconds < _progress.best_time) {
                _progress.best_time = _score.time_seconds;
            }
        }
    }
    _slot.destination = _next.id;
    _slot.spares = clamp(o_director.resource[Resource.winbo_lives][Team.player] - 1, 0, 99);
    _slot.cash = o_director.resource[Resource.cash][Team.player];
    _slot.talismans = 0;
    for (var _i = 0; _i < array_length(_slot.found); ++_i) {
        _slot.found[_i] = o_director.talisman_found[_i];
        if (_slot.found[_i]) _slot.talismans += 1;
    }
    _slot.date = win_file_date();
    win_save_boundary(_slot);
}

function win_owning_room() {
    if (o_director.bonus_room_active && o_director.bonus_room_origin != noone) {
        return o_director.bonus_room_origin;
    }
    if (director_environment_resolve_room(room) == Environment.bonus_room_environment) {
        var _parent = level_select_get_next_level(room);
        if (!is_undefined(_parent)) return _parent.level_room;
    }
    return room;
}

/// A bonus room shares the attempt and timer of the level containing its
/// door. On death, let the return transition spawn Winbo at that door.
function win_respawn_locally() {
    var _returning = win_owning_room() != room;
    if (_returning && !bonus_room_exit_to_origin()) return false;
    o_director.resource[Resource.winbo_lives][Team.player] -= 1;
    level_stat_add(LevelStat.deaths);
    return !_returning;
}

/// These two rooms exit solely through a talisman pickup. Their authored
/// placements are B = 0, A = 1. Later rooms have normal exit doors.
function win_bonus_cleared(_target) {
    switch (_target) {
        case r_game_level_0_bonus_a: return o_director.talisman_found[1];
        case r_game_level_0_bonus_b: return o_director.talisman_found[0];
    }
    return false;
}

function win_level_info() {
    var _owner = win_owning_room();
    var _data = level_select_get_data(_owner);
    var _label = is_undefined(_data) ? "" : win_level_label(_data.id);
    var _icons = [];
    if (_owner == r_game_level_1) {
        _icons = [0, 1];
    }
    var _record = -1;
    if (o_director.win_active >= 0 && !is_undefined(_data)) {
        var _levels = win_slot(o_director.win_active).levels;
        for (var _i = 0; _i < array_length(_levels); ++_i) {
            if (_levels[_i].key == _data.id) _record = _levels[_i].record;
        }
    }
    return {name: _label, record: _record, talismans: _icons};
}

function win_restart(_game_over) {
    var _target = win_owning_room();
    var _options = director_gameplay_transition_options_build(_target, true, true);
    if (!director_gameplay_transition_request(_target, _options)) return false;
    if (_game_over && o_director.win_active >= 0) {
        // Continue establishes a new start-of-attempt inventory. Start Over
        // and a cold reopen must restore that same number of spare lives.
        var _slot = win_slot(o_director.win_active);
        _slot.spares = PLAYER_LIVES_DEFAULT - 1;
        _slot.date = win_file_date();
        win_save_boundary(_slot);
    }
    director_game_session_start_prepare();
    return true;
}
