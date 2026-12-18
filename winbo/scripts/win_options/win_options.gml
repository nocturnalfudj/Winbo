/// The menu edits a snapshot. Bindings and display mode take effect only at
/// Apply so a reassigned confirm key cannot strand the player inside Settings.
function win_pref(_map, _key, _default, _max) {
    var _v = _map[? _key];
    return is_real(_v) && _v >= 0 && _v <= _max && floor(_v) == _v ? _v : _default;
}

function win_control(_index) {
    switch (_index) {
        case 0: return o_input.user[0].control[UserControl.up];
        case 1: return o_input.user[0].control[UserControl.down];
        case 2: return o_input.user[0].control[UserControl.left];
        case 3: return o_input.user[0].control[UserControl.right];
        case 4: return o_input.user[0].control[UserControl.dash];
        case 5: return o_input.user[0].control[UserControl.jump];
        case 6: return o_input.user[0].control[UserControl.interact];
        case 7: return o_input.app_control[AppControl.pause_stop];
        case 8: return o_input.app_control[AppControl.pause];
    }
}

function win_options_init() {
    var _cam = o_camera;
    var _audio = o_audio;
    var _kb = [], _pad = [];
    global.win_pad_keys = [gp_face1, gp_face2, gp_face3, gp_face4,
        gp_shoulderl, gp_shoulderr, gp_shoulderlb, gp_shoulderrb, gp_select, gp_start,
        gp_stickl, gp_stickr, gp_padu, gp_padd, gp_padl, gp_padr];
    global.win_pad_names = ["A","B","X","Y","LB","RB","LT","RT","View","Start",
        "LS","RS","D-pad Up","D-pad Down","D-pad Left","D-pad Right"];
    global.win_defaults = {
        gameplay: [100, 0, 1, 1],
        video: [_cam.resolution_slot_display, os_type == os_macosx ? 1 : 0, 1, 50, 0, 0],
        mix: [100,100,100,80,0],
        keys: [ord("W"),ord("S"),ord("A"),ord("D"),vk_shift,ord("W"),ord("E"),ord("X"),vk_escape],
        pad: [gp_padu,gp_padd,gp_padl,gp_padr,gp_face2,gp_face1,gp_face3,gp_select,gp_start]
    };
    for (var _i = 0; _i < 9; _i++) {
        var _control = win_control(_i);
        _kb[_i] = _control.input[Input.mouse_and_keyboard][InputProperty.key];
        _pad[_i] = _control.input[Input.gamepad][InputProperty.key];
    }
    // Older input maps used B for both pause-stop and dash.
    if (_pad[7] == _pad[4]) _pad[7] = gp_select;
    var _game = [clamp(round(_cam.shake_magnitude_factor * 100),0,100),
        win_pref(_cam.save_map,"reduce_motion",0,1),
        win_pref(o_input.save_map,"vibration",1,1),
        win_pref(o_input.save_map,"tutorial_prompts",1,1)];
    var _display = [_cam.resolution_slot_current,
        _cam.fullscreen ? 1 : win_pref(_cam.save_map,"borderless",0,1)*2,
        win_pref(_cam.save_map,"ui_size",1,2),
        clamp(round((_cam.filter_setting[CameraFilter.brightness] - 0.5)*100),0,100),
        _cam.vsync ? 1 : 0, win_pref(_cam.save_map,"colour_mode",0,3)];
    var _mix = [round(_audio.volume_master * 100),
        round(_audio.channel[AudioChannel.sfx][AudioChannelProperty.volume]*100),
        round(_audio.channel[AudioChannel.music][AudioChannelProperty.volume]*100),
        round(_audio.channel[AudioChannel.ui][AudioChannelProperty.volume]*100),
        win_pref(_audio.save_map,"headphones",0,1)];
    global.win_saved = {gameplay:_game,video:_display,mix:_mix,keys:_kb,pad:_pad};
    global.win_gamepad = false;
    global.win_stick = -1;
    global.win_stick_edge = -1;
    global.win_mouse_x = window_mouse_get_x();
    global.win_mouse_y = window_mouse_get_y();
    global.win_capture = -1;
    global.win_capture_pad = false;
    global.win_capture_device = -1;
    global.win_capture_time = 0;
    win_options_open();
    win_options_preview();
    win_bind_commit();
    win_display_commit();
    global.win_saved.video[0] = global.win_edit.video[0];
}

function win_options_open() {
    win_display_refresh();
    global.win_edit = variable_clone(global.win_saved);
}

function win_options_dirty() {
    var _edit=global.win_edit, _saved=global.win_saved;
    return !array_equals(_edit.gameplay,_saved.gameplay) || !array_equals(_edit.video,_saved.video)
        || !array_equals(_edit.mix,_saved.mix) || !array_equals(_edit.keys,_saved.keys)
        || !array_equals(_edit.pad,_saved.pad);
}

function win_options_preview() {
    var _g = global.win_edit.gameplay, _d = global.win_edit.video, _m = global.win_edit.mix;
    global.win_motion = !_g[1];
    global.win_scale = (_d[2] == 0 ? 0.85 : (_d[2] == 2 ? 1.15 : 1));
    o_camera.shake_magnitude_factor = _g[0] / 100;
    o_camera.reduce_motion = _g[1];
    o_camera.filter_setting[CameraFilter.brightness] = 0.5 + _d[3]/100;
    o_camera.colour_mode = _d[5];
    o_input.tutorial_prompts = _g[3];
    if (o_input.vibration && !_g[2]) {
        for (var _i = 0; _i < GAMEPAD_DEVICE_MAX; _i++) {
            if (o_input.gamepad[_i].connected) gamepad_set_vibration(_i,0,0);
        }
    }
    o_input.vibration = _g[2];
    // Headphone mix tames close transients, keeping both music stems at
    // their authored balance. The multipliers are shared by new and live SFX.
    o_audio.sfx_multiplier = _m[4] ? 1.35 : 2;
    o_audio.volume_master = _m[0]/100;
    audio_channel_set_vol(AudioChannel.sfx,_m[1]/100,35);
    audio_channel_set_vol(AudioChannel.music,_m[2]/100,35);
    audio_channel_set_vol(AudioChannel.ui,_m[3]/100,35);
}

function win_options_cancel() {
    win_options_open();
    win_options_preview();
    global.win_capture = -1;
}

function win_options_group(_obj, _tab, _pad) {
    switch (_tab) {
        case 0: return _obj.gameplay;
        case 1: return _obj.video;
        case 2: return _obj.mix;
        case 3: return _pad ? _obj.pad : _obj.keys;
    }
}

function win_options_defaults(_tab, _pad = false) {
    if (_tab == 1) win_display_refresh();
    var _values = variable_clone(win_options_group(global.win_defaults,_tab,_pad));
    switch (_tab) {
        case 0: global.win_edit.gameplay = _values; break;
        case 1: global.win_edit.video = _values; break;
        case 2: global.win_edit.mix = _values; break;
        case 3:
            if (_pad) global.win_edit.pad = _values;
            else global.win_edit.keys = _values;
            break;
    }
    win_options_preview();
}

function win_opt_row(_label, _kind, _value, _fraction = 0, _action = -1, _glyph = noone) {
    return {label:_label,kind:_kind,value:_value,fraction:_fraction,action:_action,glyph:_glyph};
}

function win_opt_toggle(_label, _enabled, _action) {
    return win_opt_row(_label,"toggle",_enabled ? "On" : "Off",_enabled,_action);
}

function win_opt_slider(_label,_level,_action) {
    return win_opt_row(_label,"slider",string(_level),_level/100,_action);
}

// Rows follow the design. Their actions refer to stable preference fields,
// which need not have the same order as the visible rows.
function win_options_rows(_tab, _pad = false) {
    var _v = win_options_group(global.win_edit,_tab,_pad);
    switch (_tab) {
        case 0:
            return [
                win_opt_slider("Camera shake",_v[0],0),
                win_opt_toggle("Reduced motion",_v[1],1),
                win_opt_toggle("Controller vibration",_v[2],2),
                win_opt_toggle("Tutorial prompts",_v[3],3)
            ];
        case 1:
            var _size = o_camera.resolution[_v[0]];
            var _modes = ["Windowed","Fullscreen","Borderless"];
            var _scales = ["Small","Default (medium)","Large"];
            var _colours = ["Off","Protanopia","Deuteranopia","Tritanopia"];
            return [
                win_opt_row("Resolution","choice",string(_size[RES_W])+" x "+string(_size[RES_H]),0,0),
                win_opt_slider("Brightness",_v[3],3),
                win_opt_row("Window mode","choice",_modes[_v[1]],0,1),
                win_opt_toggle("Vsync",_v[4],4),
                win_opt_row("Colour blind mode","choice",_colours[_v[5]],0,5),
                win_opt_row("UI Scaling","choice",_scales[_v[2]],0,2)
            ];
        case 2:
            return [
                win_opt_row("Audio output configuration","choice",_v[4] ? "Headphones" : "Speakers",0,4),
                win_opt_slider("Master volume",_v[0],0),
                win_opt_slider("Sound effects volume",_v[1],1),
                win_opt_slider("Music volume",_v[2],2),
                win_opt_slider("UI / Menus volume",_v[3],3)
            ];
        case 3:
            var _names = ["Up","Down","Left","Right","Dash / Bump","Jump / Float",
                "Confirm / Interact","Back / Deselect","Pause game"];
            var _rows = [];
            for (var _i = 0; _i < array_length(_names); _i++) {
                _rows[_i] = win_opt_row(_names[_i],"binding",win_binding_name(_i,_pad),
                    0,_i,win_binding_glyph(_i,_pad));
            }
            return _rows;
    }
    return [];
}

function win_options_update(_tab,_index,_value) {
    switch (_tab) {
        case 0: global.win_edit.gameplay[_index] = _value; break;
        case 1: global.win_edit.video[_index] = _value; break;
        case 2: global.win_edit.mix[_index] = _value; break;
    }
    win_options_preview();
}

function win_options_set(_tab,_index,_fraction) {
    var _row = win_options_rows(_tab)[_index];
    if (_row.kind == "slider") {
        win_options_update(_tab,_row.action,round(clamp(_fraction,0,1)*100));
    }
}

function win_options_change(_tab,_index,_delta) {
    if (_tab == 3 || _delta == 0) return;
    if (_tab == 1 && _index == 0) win_display_refresh();
    var _v = win_options_group(global.win_edit,_tab,false);
    var _row = win_options_rows(_tab)[_index];
    _index = _row.action;
    if (_row.kind == "slider") {
        win_options_update(_tab,_index,clamp(_v[_index]+5*sign(_delta),0,100));
        return;
    }
    var _count = 2;
    if (_tab == 1) {
        var _counts = [o_camera.resolution_slot_count,3,3,101,2,4];
        _count = _counts[_index];
    }
    var _next = (_v[_index] + sign(_delta) + _count) mod _count;
    if (_tab == 1 && _index == 0) {
        // Only offer render sizes supported by the current desktop.
        for (var _i = 0; _i < _count; _i++) {
            if (win_display_supported(_next)) break;
            _next = (_next + sign(_delta) + _count) mod _count;
        }
    }
    win_options_update(_tab,_index,_next);
}

function win_display_supported(_index) {
    var _res = o_camera.resolution[_index];
    return _res[RES_W] <= o_camera.display_width && _res[RES_H] <= o_camera.display_height;
}

/// Moving to another display can invalidate the launch-time native slot.
/// Register custom desktop sizes once and reuse them after a switch back.
function win_display_refresh() {
    if (IS_MOBILE || global.win_review || os_type == os_macosx) return;
    win_display_register(display_get_width(),display_get_height());
}

function win_display_register(_width,_height) {
    if (_width <= 0 || _height <= 0) return;
    with (o_camera) {
        if (display_width != _width || display_height != _height) {
            display_width = _width;
            display_height = _height;
            resolution_slot_display = -1;
            for (var _i = 0; _i < resolution_slot_count; _i++) {
                if (resolution[_i][RES_W] == _width && resolution[_i][RES_H] == _height) {
                    resolution_slot_display = _i;
                    break;
                }
            }
            if (resolution_slot_display < 0) camera_add_resolution(_width,_height);
            global.win_defaults.video[0] = resolution_slot_display;
        }
    }
}

/// Cocoa reports the desktop in points but the drawable in physical pixels.
/// Wait out the asynchronous Space transition and use the actual drawable,
/// which also excludes the camera notch on MacBook displays.
function win_display_sync_mac() {
    var _w = window_get_width(), _h = window_get_height();
    with (o_camera) {
        if (_w <= 0 || _h <= 0) return;
        if (window_get_fullscreen() != fullscreen) {
            // A mode change requested by Apply is still in flight. Otherwise
            // the player used macOS's own fullscreen control.
            if (backing_stable < 3) return;
            fullscreen = window_get_fullscreen();
            var _mode = fullscreen ? 1 : (borderless ? 2 : 0);
            if (global.win_edit.video[1] == global.win_saved.video[1]) global.win_edit.video[1] = _mode;
            global.win_saved.video[1] = _mode;
            backing_stable = 0;
        }
        if (_w != backing_width || _h != backing_height) {
            backing_width = _w;
            backing_height = _h;
            backing_stable = 0;
        }
        if (backing_stable >= 3) return;
        if (++backing_stable < 3) return;
        var _old = resolution_slot_display;
        win_display_register(_w,_h);
        if (resolution_slot_current == _old || !win_display_supported(resolution_slot_current)) {
            if (global.win_edit.video[0] == resolution_slot_current) global.win_edit.video[0] = resolution_slot_display;
            global.win_saved.video[0] = resolution_slot_display;
            resolution_slot_current = resolution_slot_display;
            resolution_slot_next = resolution_slot_display;
            alarm[CameraAlarm.apply_resolution_current] = 1;
        }
    }
}

function win_display_commit() {
    win_display_refresh();
    var _d = global.win_edit.video;
    with (o_camera) {
        if (!IS_MOBILE && !global.win_review && (os_type != os_macosx || backing_stable >= 3)
            && !win_display_supported(_d[0])) {
            _d[0] = resolution_slot_display;
            global.win_edit.video[0] = _d[0];
        }
        var _fullscreen = _d[1] == 1;
        var _borderless = _d[1] == 2;
        var _resize = resolution_slot_current != _d[0] || fullscreen != _fullscreen
            || borderless != _borderless || (!IS_MOBILE && window_get_fullscreen() != _fullscreen);
        if (_resize) {
            backing_stable = 0;
            resolution_slot_current = _d[0];
            resolution_slot_next = _d[0];
            fullscreen = _fullscreen;
            borderless = _borderless;
            if (!IS_MOBILE) {
                if (window_get_fullscreen() && !fullscreen) window_set_fullscreen(false);
                window_set_showborder(!borderless);
                if (fullscreen && !window_get_fullscreen()) window_set_fullscreen(true);
            }
            alarm[CameraAlarm.apply_resolution_current] = 1;
        }
        if (vsync != _d[4]) {
            vsync = _d[4];
            display_reset(anti_aliasing,vsync);
        }
    }
}

function win_bind_assign(_control,_index) {
    var _key = global.win_edit.keys[_index];
    var _button = global.win_edit.pad[_index];
    var _glyph = win_binding_glyph(_index,false);
    _control.input[Input.mouse_and_keyboard] = [_key,_glyph];
    _control.input[Input.keyboard] = [_key,_glyph];
    _control.input[Input.gamepad] = [_button,ds_list_find_value(global.gamepad_sprite_list,_button)];
}

function win_bind_commit() {
    for (var _i = 0; _i < 9; _i++) win_bind_assign(win_control(_i),_i);
    var _float = o_input.user[0].control[UserControl.float];
    win_bind_assign(_float,5);
    // The original controller layout uses A to jump and D-pad Up to
    // float. A custom Jump / Float binding replaces both together.
    if (global.win_edit.pad[5] == gp_face1 && global.win_edit.pad[0] == gp_padu) {
        _float.input[Input.gamepad] = [gp_padu,ds_list_find_value(global.gamepad_sprite_list,gp_padu)];
    }
    win_bind_assign(o_input.app_control[AppControl.pause_continue],6);
}

function win_settings_check(_file,_revision) {
    var _disk = load_json(_file);
    if (_disk == -1) return false;
    var _ok = _disk[? "revision"] == _revision;
    ds_map_destroy(_disk);
    return _ok;
}

function win_options_store() {
    var _edit = global.win_edit;
    var _revision = string(date_current_datetime()) + "/" + string(get_timer());
    with (o_input) {
        save("revision",_revision);
        save("vibration",_edit.gameplay[2]);
        save("tutorial_prompts",_edit.gameplay[3]);
        input_save();
    }
    with (o_camera) {
        save("revision",_revision);
        save("reduce_motion",_edit.gameplay[1]);
        save("borderless",borderless ? 1 : 0);
        save("ui_size",_edit.video[2]);
        save("colour_mode",_edit.video[5]);
        camera_save();
    }
    with (o_audio) {
        save("revision",_revision);
        save("headphones",_edit.mix[4]);
        audio_save();
    }
    return win_settings_check(SAVE_FILE_CAMERA,_revision)
        && win_settings_check(SAVE_FILE_INPUT,_revision)
        && win_settings_check(SAVE_FILE_AUDIO,_revision);
}

function win_options_apply() {
    win_display_commit();
    win_bind_commit();
    if (!win_options_store()) {
        // Restore the last accepted settings and retain the draft for retry.
        var _draft = global.win_edit;
        win_options_cancel();
        win_display_commit();
        win_bind_commit();
        win_options_store();
        global.win_edit = _draft;
        win_options_preview();
        return false;
    }
    global.win_saved = variable_clone(global.win_edit);
    return true;
}

function win_ui_sound(_event) {
    // Limit rapid navigation to one cue. Remove its tracking entry as soon
    // as it is replaced instead of letting the sound lists grow indefinitely.
    with (o_audio) {
        if (ui_cue != noone) {
            if (audio_is_playing(ui_cue)) audio_stop_sound(ui_cue);
            audio_sound_channel_remove(AudioChannel.ui,ui_cue);
        }
        var _snd = snd_orb_silver_pickup_1, _pitch = 1.45, _gain = 0.18;
        switch (_event) {
            case "confirm": case "apply": case "select":
                _snd = snd_orb_silver_pickup_2;
                _pitch = 1.08; _gain = 0.28;
                break;
            case "cancel": case "back":
                _pitch = 0.83; break;
            case "error":
                _pitch = 0.57; break;
        }
        ui_cue = audio_sound_play(_snd,AudioChannel.ui,false,5,0,true,1,1,_gain);
        if (ui_cue != noone) audio_sound_pitch(ui_cue,_pitch);
    }
}

function win_key_is_mouse(_key) {
    return _key == mb_left || _key == mb_right || _key == mb_middle;
}

function win_pad_is_ps() {
    var _device = global.gamepad_device_ui_control;
    if (_device < 0) return false;
    var _desc = string_lower(gamepad_get_description(_device));
    return string_pos("playstation",_desc) > 0 || string_pos("dualshock",_desc) > 0
        || string_pos("dualsense",_desc) > 0 || string_pos("wireless controller",_desc) > 0;
}

function win_binding_glyph(_index,_pad = false,_live = false) {
    var _bindings = _live ? global.win_saved : global.win_edit;
    if (_pad) {
        var _button = _bindings.pad[_index];
        // The direction glyphs are generic. Face buttons bear PS symbols.
        if (_button == gp_padu || _button == gp_padd || _button == gp_padl || _button == gp_padr || win_pad_is_ps()) {
            return ds_list_find_value(global.gamepad_sprite_list,_button);
        }
        return noone;
    }
    var _key = _bindings.keys[_index];
    return ds_list_find_value(win_key_is_mouse(_key) ? global.mouse_sprite_list : global.keyboard_sprite_list,_key);
}

function win_binding_name(_index,_pad = false,_live = false) {
    var _bindings = _live ? global.win_saved : global.win_edit;
    if (_pad) {
        var _button = _bindings.pad[_index];
        for (var _i = 0; _i < array_length(global.win_pad_keys); _i++) {
            if (_button == global.win_pad_keys[_i]) {
                if (win_pad_is_ps()) {
                    var _ps = ["Cross","Circle","Square","Triangle","L1","R1","L2","R2","Share","Options","L3","R3"];
                    if (_i < array_length(_ps)) return _ps[_i];
                }
                return global.win_pad_names[_i];
            }
        }
        return "Unbound";
    }
    var _key = _bindings.keys[_index];
    switch (_key) {
        case mb_left: return "Mouse 1";
        case mb_right: return "Mouse 2";
        case mb_middle: return "Mouse 3";
        case vk_control: return "Ctrl";
        case vk_alt: return "Alt";
    }
    return ds_list_find_value(global.keyboard_keycode_list,_key);
}

function win_bind_start(_index,_pad) {
    global.win_capture = _index;
    global.win_capture_pad = _pad;
    global.win_capture_device = global.gamepad_device_ui_control;
    global.win_capture_time = get_timer();
}

function win_bind_poll() {
    var _index = global.win_capture;
    var _pad = global.win_capture_pad;
    var _device = global.win_capture_device;
    if (_index < 0) return "cancel";
    if (keyboard_check_pressed(vk_escape) || get_timer()-global.win_capture_time > 15000000
        || (_pad && (_device < 0 || _device != global.gamepad_device_ui_control))) {
        global.win_capture = -1;
        return "cancel";
    }
    // Back remains available while listening, including when a mouse opened the prompt.
    if (!_pad) _device = global.gamepad_device_ui_control;
    if (_device >= 0 && (gamepad_button_check_pressed(_device,global.win_saved.pad[7])
        || (win_pad_shortcut(7) == gp_face2 && gamepad_button_check_pressed(_device,gp_face2)))) {
        global.win_capture = -1;
        return "cancel";
    }
    var _code = noone;
    if (_pad) {
        for (var _i = 0; _i < array_length(global.win_pad_keys); _i++) {
            var _button = global.win_pad_keys[_i];
            if (gamepad_button_check_pressed(_device,_button)) {
                _code = _button;
                break;
            }
        }
    } else {
        for (var _k = 8; _k <= 222; _k++) {
            if (keyboard_check_pressed(_k)) {
                _code = _k;
                break;
            }
        }
        if (mouse_check_button_pressed(mb_left)) _code = mb_left;
        if (mouse_check_button_pressed(mb_right)) _code = mb_right;
        if (mouse_check_button_pressed(mb_middle)) _code = mb_middle;
    }
    if (_code == noone) return "waiting";
    return win_bind_try(_index,_pad,_code);
}

function win_bind_try(_index,_pad,_code) {
    if (!_pad) {
        if (_code == vk_backspace || _code == vk_delete || _code == vk_escape
            || (_code == vk_enter && _index != 6) || (_code >= vk_f1 && _code <= vk_f12)
            || (_code == mb_left && _index >= 7)) return "Reserved input";
        if (_code==vk_tab || _code==vk_pageup || _code==vk_pagedown || (_code==mb_right && _index!=7)) return "Reserved input";
        if (!win_key_is_mouse(_code) && _code != vk_control && _code != vk_alt
            && ds_list_find_value(global.keyboard_sprite_list,_code) == noone) return "Unsupported key";
    }
    if (_pad && (_index<4 || _index>=6) && (_code==gp_face4 || _code==gp_shoulderl || _code==gp_shoulderr)) return "Reserved input";
    var _values = _pad ? global.win_edit.pad : global.win_edit.keys;
    for (var _i = 0; _i < array_length(_values); _i++) {
        if (_index == _i || _values[_i] != _code) continue;
        // The original keyboard scheme shares W for Up and Jump. Contextual
        // actions may also share Jump/Confirm as shown on the Xbox layout.
        if ((_index == 5 && (_i == 0 || _i == 6)) || (_i == 5 && (_index == 0 || _index == 6))) continue;
        return "Already assigned to " + win_options_rows(3,_pad)[_i].label;
    }
    // Run, Attack and Equip have no rows. Jump can share their buttons
    // during the timing challenge, and Interact shares Equip on controller.
    if (_index != 5 && _values[5] != _code) {
        var _input = _pad ? Input.gamepad : Input.mouse_and_keyboard;
        var _controls = o_input.user[0].control;
        if (_controls[UserControl.run].input[_input][InputProperty.key] == _code) return "Already assigned to Run";
        if (_index != 6) {
            if (_controls[UserControl.attack].input[_input][InputProperty.key] == _code) return "Already assigned to Attack";
            if (_controls[UserControl.interact_equip].input[_input][InputProperty.key] == _code) return "Already assigned to Equip";
        }
    }
    if (_pad) global.win_edit.pad[_index] = _code;
    else global.win_edit.keys[_index] = _code;
    global.win_capture = -1;
    return "done";
}

function win_input_tick() {
    var _mx = window_mouse_get_x(), _my = window_mouse_get_y();
    var _device = global.gamepad_device_ui_control;
    var _stick = -1;
    var _gamepad = false;
    if (_device >= 0) {
        var _h = gamepad_axis_value(_device,gp_axislh);
        var _v = gamepad_axis_value(_device,gp_axislv);
        var _threshold = global.win_stick == -1 ? 0.6 : 0.38;
        if (max(abs(_h),abs(_v)) >= _threshold) {
            _stick = abs(_h) > abs(_v) ? (_h < 0 ? 2 : 3) : (_v < 0 ? 0 : 1);
        }
        for (var _i = 0; _i < array_length(global.win_pad_keys); _i++) {
            if (gamepad_button_check_pressed(_device,global.win_pad_keys[_i])) {
                _gamepad = true;
                break;
            }
        }
    }
    global.win_stick_edge = _stick == global.win_stick ? -1 : _stick;
    global.win_stick = _stick;
    if (_gamepad || global.win_stick_edge >= 0) {
        global.win_gamepad = true;
    } else if (_device < 0 || keyboard_check_pressed(vk_anykey) || mouse_check_button_pressed(mb_any)
        || mouse_wheel_up() || mouse_wheel_down()
        || abs(_mx-global.win_mouse_x)+abs(_my-global.win_mouse_y) > 2) {
        global.win_gamepad = false;
    }
    global.win_mouse_x = _mx;
    global.win_mouse_y = _my;
    o_input.user[0].gamepad_using = global.win_gamepad;
}

function win_pad_shortcut(_index) {
    var _pad = global.win_saved.pad;
    if (_index==6 && _pad[6]==gp_face3 && _pad[5]==gp_face1 && _pad[7]!=gp_face1 && _pad[8]!=gp_face1)
        return gp_face1;
    if (_index==7 && _pad[7]==gp_select && _pad[4]==gp_face2 && _pad[6]!=gp_face2 && _pad[8]!=gp_face2)
        return gp_face2;
    return noone;
}

function win_pad_hint(_index) {
    var _shortcut = win_pad_shortcut(_index);
    return win_pad_cell(_shortcut==noone?global.win_saved.pad[_index]:_shortcut);
}

function win_action_read(_action,_edge) {
    var _index, _extra = noone;
    switch (_action) {
        case "up": _index = 0; _extra = vk_up; break;
        case "down": _index = 1; _extra = vk_down; break;
        case "left": _index = 2; _extra = vk_left; break;
        case "right": _index = 3; _extra = vk_right; break;
        case "confirm": _index = 6; _extra = vk_enter; break;
        case "back": _index = 7; _extra = vk_escape; break;
        case "pause": _index = 8; break;
        default: return false;
    }
    var _keys = global.win_saved.keys;
    var _pad = global.win_saved.pad;
    var _key = _keys[_index];
    if (_index < 4 && (_edge ? global.win_stick_edge : global.win_stick) == _index) return true;
    // Left click is handled by hit-testing the pointed control.
    if (_key != mb_left && (_edge ? input_check_keyboard_mouse_pressed(_key) : input_check_keyboard_mouse(_key))) return true;
    if (_extra != noone && (_edge ? keyboard_check_pressed(_extra) : keyboard_check(_extra))) {
        if (_index >= 4 || !array_contains(_keys,_extra)) return true;
    }
    var _device = global.gamepad_device_ui_control;
    if (_device < 0) return false;
    if (_edge ? gamepad_button_check_pressed(_device,_pad[_index]) : gamepad_button_check(_device,_pad[_index])) return true;
    // In menus, A/B are also available while the original gameplay bindings
    // are in place. Explicit menu remaps take precedence over these shortcuts.
    var _shortcut = win_pad_shortcut(_index);
    return _shortcut != noone && (_edge ? gamepad_button_check_pressed(_device,_shortcut) : gamepad_button_check(_device,_shortcut));
}

function win_action_pressed(_action) {
    return win_action_read(_action,true);
}

function win_action_held(_action) {
    return win_action_read(_action,false);
}

/// Directional arrows are dedicated shortcuts for look, dive, jump and swim
/// dash. Their shortcuts yield to assigned bindings, including mouse remaps.
function win_arrow(_key, _edge = false) {
    if (array_contains(global.win_saved.keys,_key)) return false;
    return _edge ? keyboard_check_pressed(_key) : keyboard_check(_key);
}

function win_rumble(_seconds) {
    var _device = global.gamepad_device_ui_control;
    if (_device < 0 || !o_input.vibration || !global.win_gamepad) return;
    o_input.rumble_device = _device;
    o_input.rumble_end = get_timer() + _seconds*1000000;
    gamepad_set_vibration(_device,0.42,0.28);
}

function win_binding_cell(_binding,_pad,_live) {
    var _bindings=_live?global.win_saved:global.win_edit;
    if (_pad) return win_pad_cell(_bindings.pad[_binding]);
    var _key=_bindings.keys[_binding];
    // The last eight rows hold A-Z, digits and the remaining bindable keys
    // in the same keycode order as input_kb_sprites.
    if (_key>=65 && _key<=90) return 48+_key-65;
    if (_key>=48 && _key<=57) return 74+_key-48;
    if (_key>=96 && _key<=105) return 74+_key-96;
    switch (_key) {
        case vk_enter: return 32;
        case vk_escape: return 33;
        case vk_delete: return 34;
        case vk_backspace: return 35;
        case vk_tab: return 36;
        case vk_shift: return 37;
        case vk_control: return 38;
        case vk_alt: return 39;
        case vk_space: return 40;
        case vk_up: return 41;
        case vk_down: return 42;
        case vk_left: return 43;
        case vk_right: return 44;
        case mb_left: return 45;
        case mb_right: return 46;
        case mb_middle: return 47;
        case 12: case 144: return 84;
        case 20: return 85;
        case vk_pageup: return 86;
        case vk_pagedown: return 87;
        case 35: return 88;
        case 36: return 89;
        case 45: return 90;
        case 91: return 91;
        case 106: case 356: return 92;
        case 107: return 93;
        case 109: return 94;
        case 111: case 191: return 95;
        case 186: return 96;
        case 219: return 97;
        case 220: return 98;
        case 221: return 99;
        case 350: return 100;
        case 487: return 101;
        case 488: return 102;
        case 490: return 103;
        case 491: return 104;
        case 522: return 105;
        case 160: case 161: return 37;
        case 162: case 163: return 38;
        case 164: case 165: return 39;
    }
    return -1;
}

function win_prompt_badge(_binding,_cx,_cy,_size,_alpha) {
    var _pad=global.win_gamepad && global.gamepad_device_ui_control>=0;
    var _cell=win_binding_cell(_binding,_pad,true);
    if (_cell>=0) {
        // The atlas cuts the lettering out of each key. Give gameplay
        // prompts a solid backing so scenery cannot show through the glyph.
        var _ink=draw_get_colour(), _opacity=draw_get_alpha();
        draw_set_alpha(_alpha);
        if (_cell<4) win_box(_cx-_size*0.34,_cy-_size*0.34,_size*0.68,_size*0.68,_size*0.34,WIN_DARK);
        else win_box(_cx-_size*0.46,_cy-_size*0.46,_size*0.92,_size*0.92,_size*0.18,c_white);
        draw_set_colour(_ink);
        draw_set_alpha(_opacity);
        win_prompt_cell(_cell,_cx,_cy,_size,WIN_DARK,_alpha);
        return;
    }
    var _sprite = win_binding_glyph(_binding,_pad,true);
    if (_sprite != noone) {
        var _scale = _size / max(1,sprite_get_height(_sprite),sprite_get_width(_sprite));
        draw_sprite_ext(_sprite,0,_cx,_cy,_scale,_scale,0,c_white,_alpha);
        return;
    }
    var _text = win_binding_name(_binding,_pad,true);
    var _old_font = draw_get_font(), _old_h = draw_get_halign(), _old_v = draw_get_valign();
    var _old_alpha = draw_get_alpha(), _old_colour = draw_get_colour();
    draw_set_font(fnt_presence_dialogue_43);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_alpha(_alpha);
    draw_set_colour(make_colour_rgb(38,34,61));
    var _r = _size * 0.53;
    draw_roundrect_ext(_cx-_r,_cy-_r,_cx+_r,_cy+_r,_r*0.55,_r*0.55,false);
    draw_set_colour(c_white);
    var _text_scale = _size * 0.9 / max(1,string_width(_text),string_height(_text));
    draw_text_transformed(_cx,_cy,_text,_text_scale,_text_scale,0);
    draw_set_colour(_old_colour);
    draw_set_alpha(_old_alpha);
    draw_set_font(_old_font);
    draw_set_halign(_old_h);
    draw_set_valign(_old_v);
}
