/// One file is written per boundary. If the last write was interrupted, use
/// the previous validated generation. A slot with only invalid data is locked.
function director_load(_index) {
    var _a = win_read_bank(_index, 0);
    var _b = win_read_bank(_index, 1);
    if (is_struct(_a) && is_struct(_b)) return _a.generation > _b.generation ? _a : _b;
    if (is_struct(_a) && (_a.occupied || is_undefined(_b))) return _a;
    if (is_struct(_b) && (_b.occupied || is_undefined(_a))) return _b;
    var _slot = win_new_slot(_index);
    if (!is_undefined(_a) || !is_undefined(_b)) {
        _slot.damaged = true;
        _slot.occupied = true;
        if (is_struct(_a)) _slot.generation = _a.generation;
        if (is_struct(_b)) _slot.generation = _b.generation;
    }
    return _slot;
}

/// undefined = absent, noone = found but damaged.
function win_read_bank(_index, _bank) {
    var _path = win_file_path(_index, _bank);
    var _file = -1;
    try {
        _file = file_text_open_read(_path);
        if (_file < 0) {
            var _found = file_find_first(_path, 0);
            file_find_close();
            return _found == "" ? undefined : noone;
        }
        var _raw = file_text_read_string(_file);
        file_text_close(_file);
        _file = -1;
        var _payload = string_delete(_raw, 1, 40);
        if (string_copy(_raw, 1, 40) != sha1_string_utf8(_payload)) return noone;
        var _slot = json_parse(_payload);
        // Expand only intact v1 layouts. The next verified bank write will
        // persist the upgrade, leaving the previous generation recoverable.
        if (is_struct(_slot) && _slot.version == 1 && is_array(_slot.found)
            && array_length(_slot.found) == 14) {
            array_push(_slot.found, false);
            array_push(_slot.found, false);
            _slot.version = 2;
        }
        if (!win_slot_valid(_slot, _index) || _slot.generation % 2 != _bank) return noone;
        return _slot;
    } catch (_exception) {
        if (_file >= 0) file_text_close(_file);
        return noone;
    }
}

function win_save_integer(_value, _min, _max) {
    return is_numeric(_value) && _value >= _min && _value <= _max && _value == floor(_value);
}

function win_slot_valid(_slot, _index) {
    if (!is_struct(_slot) || _slot.version != 2 || _slot.slot != _index
        || !win_save_integer(_slot.generation, 1, 2147483647)
        || !is_bool(_slot.occupied) || _slot.damaged != false
        || !is_numeric(_slot.seconds) || _slot.seconds < 0 || _slot.seconds > 10000000000
        || !is_string(_slot.date) || (_slot.occupied && string_length(_slot.date) != 10)
        || !win_save_integer(_slot.spares, 0, 99) || !win_save_integer(_slot.cash, 0, 2147483647)
        || !is_array(_slot.found) || array_length(_slot.found) != o_director.talisman_count
        || !is_array(_slot.levels) || array_length(_slot.levels) != array_length(o_director.win_campaign)
        || !array_contains(o_director.win_campaign, _slot.destination)
        || (_slot.presence_exit != "level_0" && _slot.presence_exit != "level_1")) return false;

    var _collected = 0;
    for (var _i = 0; _i < array_length(_slot.found); ++_i) {
        if (!is_bool(_slot.found[_i])) return false;
        if (_slot.found[_i]) _collected += 1;
    }
    if (_slot.talismans != _collected) return false;
    for (var _i = 0; _i < array_length(_slot.levels); ++_i) {
        var _level = _slot.levels[_i];
        if (!is_struct(_level) || _level.key != o_director.win_campaign[_i]
            || !is_bool(_level.unlocked) || !is_bool(_level.completed)
            || (_level.key == _slot.destination && !_level.unlocked)
            || !win_save_integer(_level.record, -1, 999999)
            || !is_numeric(_level.best_time) || _level.best_time < -1 || _level.best_time > 10000000000) return false;
    }
    return true;
}
