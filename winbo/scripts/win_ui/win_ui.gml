/// Menu and pause navigation use one input owner, including while gameplay is stopped.
#macro WIN_DEMO true

function win_ui_init() {
    win_options_init();
    win = {
        host: -1, page: "", modal: "", focus: 0, prior: 0, choice: 1,
        tab: 0, rows: [], pad: false, drag: -1,
        mx: -100, my: -100, pointer: false, debug_pointer: false, hit: -1, boxes: [],
        apply_alpha: 0, apply_from: 0, tab_hover: array_create(4,0),
        credit_y: 0, credit_target: 0, credit_grab: -1,
        zoom: 1, ox: 0, oy: 0, edge: 0, bottom: 0,
        t: 0, enter: 0, pop: 0, closing: "", leave: 0,
        notice: "", notice_time: 0, hover: array_create(32,0),
        dev_ids: level_select_get_all_ids(), dev_back: 0, held: 0,
        last_pad: false, input_pinned: false, tab_transition: 1, switches: array_create(10,-1), frame: 0, snap: "", review_phase: 0, wait: 0, warmup: 0, record_frame: 0
    };
    cursor_sprite = -1;
    window_set_cursor(cr_none);
}

function win_toast(_text) {
    win.notice = _text;
    win.notice_time = 2.5;
    win_ui_sound("error");
}

function win_page(_page, _focus = 0) {
    win.page = _page;
    win.focus = _focus;
    win.enter = 0;
    win.drag = -1;
    win.modal = "";
    win.hover = array_create(32,0);
    win.hover[_focus] = 1;
    if (_page == "credits") {
        win.credit_y=0;
        win.credit_target=0;
        win.credit_grab=-1;
    }
    if (_page == "settings") {
        win.apply_alpha=0;
        win.apply_from=0;
        win.tab_hover=array_create(4,0);
        win_options_open();
        win.tab = 0;
        win.pad = global.win_gamepad;
        win.last_pad = win.pad;
        win.input_pinned = false;
        win.tab_transition = 1;
        win_settings_reset();
    }
}

function win_prompt(_type) {
    win.modal = _type;
    // Open and Apply are affirmative. Destructive actions require explicit confirmation.
    win.choice = (_type == "open" || _type == "apply") ? 0 : 1;
    win.pop = 0;
    win.drag = -1;
}

function win_back() {
    win_ui_sound("back");
    if (win.modal != "") {
        win.modal = "";
        return;
    }
    switch (win.page) {
        case "home": if (!IS_MOBILE) win_prompt("exit"); break;
        case "files": win_page("home"); break;
        case "credits": win_page("home",2); break;
        case "dev": win_page(win.host == GameState.pause ? "pause" : "home",win.dev_back); break;
        case "settings":
            if (win_options_dirty()) win_prompt("apply");
            else win_settings_leave();
            break;
        case "pause": win.closing = "resume"; break;
        case "over": win.focus = 1; break;
    }
}

function win_leave_to_menu() {
    if (win_files_leave()) win.closing = "menu";
    else win_toast("Could not save. Retrying...");
}

function win_choose() {
    var _action = win.modal;
    win.modal = "";
    if (win.choice == 1) {
        if (_action == "apply") {
            win_options_cancel();
            win_settings_leave();
        }
        win_ui_sound("back");
        return;
    }
    win_ui_sound("confirm");
    switch (_action) {
        case "exit":
        case "quit":
            if (win_files_leave()) win.closing = "exit";
            else win_toast("Could not save. Retrying...");
            break;
        case "menu": win_leave_to_menu(); break;
        case "restart": if (!win_restart(false)) win_toast("Cannot restart right now"); break;
        case "open":
            if (!win_slot_start(win.focus)) win_toast("Could not start this file");
            break;
        case "delete":
            if (!win_slot_delete(win.focus)) win_toast("Could not delete this file");
            else win.enter = 0;
            break;
        case "apply":
            if (win_options_apply()) win_settings_leave();
            else win_toast("Settings could not be saved");
            break;
    }
}

function win_activate() {
    if (win.modal != "") { win_choose(); return; }
    var _i = win.focus;
    win_ui_sound("confirm");
    switch (win.page) {
        case "home":
            switch (_i) {
                case 0: win_page("files"); break;
                case 1: win_page("settings"); break;
                case 2: win_page("credits"); break;
                case 3: win_prompt("exit"); break;
            }
            break;
        case "files":
            var _slot = win_slot(_i);
            if (_slot.damaged) win_toast("Damaged file. Delete to start again.");
            else win_prompt("open");
            break;
        case "pause":
            switch (_i) {
                case 0: win.closing = "resume"; break;
                case 1: win_prompt("restart"); break;
                case 2: win_page("settings"); break;
                case 3: win_prompt("menu"); break;
                case 4: win_prompt("quit"); break;
            }
            break;
        case "over":
            if (_i == 1) win_leave_to_menu();
            else if (!win_restart(true)) win_toast("Cannot restart right now");
            break;
        case "credits": win_back(); break;
        case "settings": win_setting_action(1); break;
        case "dev":
            if (_i == 0) level_select_unlock_all();
            else if (_i > array_length(win.dev_ids)) {
                level_select_unlock("presence");
                level_select_start("presence",r_game_level_2);
            } else {
                var _key = win.dev_ids[_i-1];
                if (!level_select_get_data(_key).unlocked) level_select_unlock(_key);
                else level_select_start(_key);
            }
            break;
    }
}

function win_rect(_x,_y,_w,_h) {
    return {xx:_x, yy:_y, ww:_w, hh:_h};
}

function win_inside(_box) {
    return point_in_rectangle(win.mx,win.my,_box.xx,_box.yy,_box.xx+_box.ww,_box.yy+_box.hh);
}

function win_measure() {
    var _w = display_get_gui_width(), _h = display_get_gui_height();
    var _fit = min(_w/1920,_h/1080);
    var _limit = win.page == "over" ? 1.03 : (win.page == "settings" ? 1.08 : 1.12);
    win.zoom = _fit * min(_limit,global.win_scale);
    win.ox = (_w - 1920*win.zoom)/2;
    win.oy = (_h - 1080*win.zoom)/2;
    win.edge = win.ox/win.zoom;
    win.bottom = win.oy/win.zoom;
    var _mx = (device_mouse_x_to_gui(0)-win.ox)/win.zoom;
    var _my = (device_mouse_y_to_gui(0)-win.oy)/win.zoom;
    var _moving = abs(_mx-win.mx)+abs(_my-win.my)>1;
    win.mx = _mx;
    win.my = _my;
    return _moving;
}

function win_pause_offset() {
    return global.win_motion ? power(win.closing=="resume" ? win.leave : 1-win.enter,3) : 0;
}

function win_short_modal() {
    return win.modal=="exit" || win.modal=="menu" || win.modal=="quit";
}

function win_modal_offset() {
    return global.win_motion ? 42*power(1-win.pop,3) : 0;
}

function win_modal_button(_index) {
    return win_rect(697,(win_short_modal()?480:552)+win_modal_offset()+168*_index,529,96);
}

function win_layout() {
    win.boxes = [];
    switch (win.page) {
        case "home":
            for (var _i=0; _i<(IS_MOBILE?3:4); ++_i) win.boxes[_i]=win_rect(768,556+96*_i,384,68);
            break;
        case "files":
            for (var _i=0; _i<3; ++_i) win.boxes[_i]=win_rect(192+528*_i,216,504,648);
            break;
        case "pause":
            for (var _i=0; _i<(IS_MOBILE?4:5); ++_i) win.boxes[_i]=win_rect(1320+win.edge+672*win_pause_offset(),360+144*_i+min(0,win.bottom)*(_i/4),529,96);
            break;
        case "over": win.boxes=[win_rect(383,492,529,96),win_rect(1008,492,529,96)]; break;
        case "credits": win.boxes=[win_rect(432,840,529,96)]; break;
        case "settings": win_settings_layout(); break;
        case "dev":
            for (var _i=0; _i<array_length(win.dev_ids)+2; ++_i)
                win.boxes[_i]=win_rect(300+(_i div 6)*696,204+(_i mod 6)*130,624,90);
            break;
    }
    win.hit = -1;
    if (win.closing!="") return;
    if (win.modal != "") {
        for (var _i=0; _i<2; ++_i) if (win_inside(win_modal_button(_i))) win.hit = _i;
    } else {
        for (var _i=0; _i<array_length(win.boxes); ++_i) {
            if (win_inside(win.boxes[_i])) win.hit=_i;
        }
    }
}

function win_move_focus(_dx,_dy) {
    var _d = _dy != 0 ? _dy : _dx;
    if (win.modal != "") win.choice = 1-win.choice;
    else if (win.page=="settings") win_settings_move(_dx,_dy);
    else {
        if (win.page=="dev" && _dx!=0) _d=6*_dx;
        var _n = array_length(win.boxes);
        win.focus = (win.focus+_n+_d) mod _n;
    }
    win_ui_sound("move");
}

function win_pad_press(_key) {
    return global.gamepad_device_ui_control >= 0 && gamepad_button_check_pressed(global.gamepad_device_ui_control,_key);
}

function win_credits_input(_click,_dt) {
    var _device=global.gamepad_device_ui_control;
    var _stick=_device<0?0:gamepad_axis_value(_device,gp_axisrv);
    var _dir=win_action_held("down")-win_action_held("up");
    if (abs(_stick)>0.22) _dir=_stick;
    var _delta=(mouse_wheel_down()-mouse_wheel_up())*88+_dir*510*_dt;
    if (keyboard_check_pressed(vk_pagedown)) _delta=454;
    if (keyboard_check_pressed(vk_pageup)) _delta=-454;
    var _track=588+2*win.bottom;
    var _mouse=win.my-48+win.bottom;
    if (_click && win.mx+win.edge<72) {
        var _offset=_mouse-_track*win.credit_y/454;
        win.credit_grab=(_offset>=0 && _offset<=396)?_offset:198;
    }
    if (!mouse_check_button(mb_left)) win.credit_grab=-1;
    if (win.credit_grab>=0) win.credit_target=(_mouse-win.credit_grab)*454/_track;
    else win.credit_target+=_delta;
    win.credit_target=clamp(win.credit_target,0,454);
    win.credit_y=lerp(win.credit_y,win.credit_target,global.win_motion?1-exp(-18*_dt):1);
}

function win_dispatch(_moving,_dt) {
    var _click = mouse_check_button_pressed(mb_left);
    if (win.modal == "binding") {
        var _result = win_bind_poll();
        if (_result == "waiting") return;
        if (_result == "cancel" || _result == "done") {
            win.modal = "";
            win_ui_sound(_result == "done" ? "confirm" : "back");
        } else win_toast(_result);
        return;
    }
    var _dx = win_action_pressed("right") - win_action_pressed("left");
    var _dy = win_action_pressed("down") - win_action_pressed("up");
    var _accept = win_action_pressed("confirm");
    var _back = win_action_pressed("back") || mouse_check_button_pressed(mb_right);
    var _hold = win_action_held("right") - win_action_held("left");
    if (_hold==0 || _dx!=0) win.held=0;
    if (_hold!=0 && win.page=="settings" && win.modal=="" && win.focus<array_length(win.rows) && win.rows[win.focus].kind=="slider") {
        win.held += _dt;
        if (win.held>0.3) { _dx=sign(_hold); win.held-=0.055; }
    }
    if (_dx || _dy || _accept || _back || global.win_gamepad) win.pointer=false;
    else if (_moving || _click) win.pointer=true;
    if (win.pointer && win.hit>=0 && win.drag<0) {
        var _old = win.modal=="" ? win.focus : win.choice;
        if (_old!=win.hit && (_moving || _click)) {
            if (win.modal!="") win.choice=win.hit;
            else {
                if (win.page=="settings" && win.hit==array_length(win.rows)) win.apply_from=win.focus;
                win.focus=win.hit;
            }
            win_ui_sound("move");
        }
    }
    if (_back || (win.host==GameState.pause && win_action_pressed("pause"))) { win_back(); return; }
    if (win.modal=="") {
        if (BUILD_TYPE_DEV && keyboard_check_pressed(vk_f2)) {
            if (win.page=="dev") win_back();
            else if (win.page=="home" || win.page=="pause") { win.dev_back=win.focus; win_page("dev"); }
            return;
        }
        if (win.page=="settings" && win_settings_input(_click)) return;
        if (win.page=="credits") {
            win_credits_input(_click, _dt);
            if (_accept || (_click && win.hit==0)) win_back();
            return;
        }
        if (win.page=="files") {
            if (keyboard_check_pressed(vk_delete) || win_pad_press(gp_face4) || (_click && win_inside(win_rect(466-win.edge,12-win.bottom,216,72)))) {
                if (win_slot(win.focus).occupied) win_prompt("delete");
                return;
            }
            if (_click && win_inside(win_rect(268-win.edge,12-win.bottom,168,72))) { win_back(); return; }
            if (_click && win_inside(win_rect(24-win.edge,12-win.bottom,216,72))) _accept=true;
        }
        if (mouse_wheel_up()) _dy=-1;
        if (mouse_wheel_down()) _dy=1;
    }
    if (_dx || _dy) { win_move_focus(_dx,_dy); return; }
    if (_accept || (_click && win.hit>=0)) win_activate();
}

function win_ui_step() {
    // Only the native debug overlay needs an OS pointer. Menu focus and
    // mouse input share the same custom pointer drawn by win_gui_draw.
    var _debug = o_master.debug_overlay_enable && is_mouse_over_debug_overlay();
    if (_debug != win.debug_pointer) {
        win.debug_pointer = _debug;
        window_set_cursor(_debug ? cr_default : cr_none);
    }
    win_input_tick();
    var _state = global.game_state;
    if (_state == GameState.os_paused) return;
    if (win.host != _state) {
        win.host=_state;
        win.closing=""; win.leave=0;
        switch (_state) {
            case GameState.menu: win_page("home"); break;
            case GameState.pause: win_page("pause"); break;
            case GameState.gameover: win_page("over"); break;
            case GameState.start: break;
            default: win_page(""); break;
        }
    }
    var _dt=clamp(delta_time/1000000,0.001,0.05);
    win.t+=_dt;
    win.notice_time=max(0,win.notice_time-_dt);
    win.enter=min(1,win.enter+_dt/0.22);
    win.pop=min(1,win.pop+_dt/0.16);
    if (win.closing!="") {
        win.leave=min(1,win.leave+_dt/(global.win_motion?0.18:0.1));
        if (win.closing=="resume") win_layout();
        if (win.leave>=1) {
            switch(win.closing) {
                case "resume": game_unpause(); break;
                case "menu": game_state_set_target(GameState.stop); break;
                case "exit": game_state_set_target(GameState.close); break;
            }
        }
        return;
    }
    if (win.page=="" || _state==GameState.start) return;
    if (o_master.gameplay_loading_active) { win_measure();win_layout();return; }
    var _moving=win_measure();
    win_layout();
    var _page=win.page;
    if (!win.debug_pointer && (win.modal=="" || win.pop>0.25) && win.enter>0.12 && (_state!=GameState.gameover || o_master.gameover_countdown<=0)) win_dispatch(_moving,_dt);
    if (_page!=win.page) { win_measure(); win_layout(); }
    if (win.page=="settings") win_settings_feedback(_dt);
    for (var _i=0; _i<array_length(win.boxes); ++_i)
        win.hover[_i]=lerp(win.hover[_i],_i==win.focus,global.win_motion?1-exp(-28*_dt):1);
}
