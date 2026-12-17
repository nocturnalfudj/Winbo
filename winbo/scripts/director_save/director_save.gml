/// Write the bank opposite the last verified snapshot. Keep that previous
/// generation intact until a fresh read validates the entire new payload.
function director_save(_slot) {
    var _generation = _slot.generation;
    _slot.generation += 1;
    var _bank = _slot.generation % 2;
    var _file = -1;
    try {
        if (win_slot_valid(_slot, _slot.slot)) {
            var _payload = json_stringify(_slot);
            _file = file_text_open_write(win_file_path(_slot.slot, _bank));
            if (_file >= 0) {
                file_text_write_string(_file, sha1_string_utf8(_payload) + _payload);
                file_text_close(_file);
                _file = -1;
                var _verified = win_read_bank(_slot.slot, _bank);
                if (is_struct(_verified) && _verified.generation == _slot.generation) return true;
            }
        }
    } catch (_exception) {
        if (_file >= 0) file_text_close(_file);
    }
    _slot.generation = _generation;
    return false;
}
