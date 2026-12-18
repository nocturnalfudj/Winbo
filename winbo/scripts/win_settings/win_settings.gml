function win_settings_leave() {
    if (win.host==GameState.pause) win_page("pause",2);
    else win_page("home",1);
}

// The Input selector chooses which bindings to edit. It is not a tenth binding.
function win_settings_rows() {
    var _rows=win_options_rows(win.tab,win.pad);
    if (win.tab==3) array_push(_rows,win_opt_row("Input","device",win.pad?"Controller":"Keyboard & mouse"));
    return _rows;
}

function win_settings_reset() {
    win.rows=win_settings_rows();
    for (var _i=0; _i<array_length(win.rows); ++_i) win.switches[_i]=win.rows[_i].fraction;
    if (win.tab==3) win.switches[9]=1;
}

function win_tab(_tab) {
    var _next=(_tab+4) mod 4;
    if (_next==win.tab) return;
    win.tab=_next;
    win.apply_from=0;
    win.focus=0;
    win.drag=-1;
    win.held=0;
    win.tab_transition=global.win_motion?0:1;
    win.hover=array_create(32,0);
    win.hover[0]=1;
    win_settings_reset();
    win_layout();
    win_ui_sound("move");
}

function win_apply_box() {
    return win_rect(696,960+min(0,win.bottom),529,96);
}

function win_tab_hit(_i,_top) {
    var _x=360+312*_i;
    return win_inside(win_rect(_x,_top+24,264,144))
        || win_inside(win_rect(_x-29+(_i==1?5:0),_top,83,83));
}

// Reserve the footer on all tabs. Keep focus on a real row when the draft
// becomes clean, even if Defaults or a binding edit removed the last change.
function win_settings_feedback(_dt) {
    var _dirty=win_settings_footer();
    var _k=global.win_motion?1-exp(-26*_dt):1;
    win.apply_alpha=lerp(win.apply_alpha,_dirty?1:0,_k);
    if (!_dirty) win.hover[array_length(win.rows)]=lerp(win.hover[array_length(win.rows)],0,_k);
    for (var _i=0; _i<4; ++_i) {
        var _over=win.pointer && win.modal=="" && win.drag<0 && win_tab_hit(_i,max(0,-win.bottom));
        win.tab_hover[_i]=lerp(win.tab_hover[_i],_over?1:0,_k);
    }
}

function win_settings_layout() {
    if (global.win_gamepad!=win.last_pad && win.modal=="") {
        if (!win.input_pinned && !mouse_check_button_pressed(mb_left)) {
            win.pad=global.win_gamepad;
            if (win.tab==3) win.switches[9]=global.win_motion?0:1;
        }
        win.last_pad=global.win_gamepad;
    }
    win.rows=win_settings_rows();
    var _dt=clamp(delta_time/1000000,0.001,0.05);
    win.tab_transition=global.win_motion?min(1,win.tab_transition+_dt/0.14):1;
    // Keep the 168px header intact even on narrow displays. In Large mode
    // move its contents inward by the same inset as their hit rectangles.
    var _top=max(0,-win.bottom);
    if (win.tab==3) {
        win.switches[9]=global.win_motion?min(1,win.switches[9]+_dt/0.14):1;
        win.boxes=[
            win_rect(120,_top+408,384,96),win_rect(120,_top+528,384,96),
            win_rect(552,_top+408,384,96),win_rect(552,_top+528,384,96),
            win_rect(120,_top*0.5+672,816,96),win_rect(120,_top*0.4+792,816,96),
            win_rect(984,_top+288,816,96),win_rect(984,_top+408,816,96),
            win_rect(984,_top+528,816,96),win_rect(984,_top*0.4+792,816,96)
        ];
    } else {
        for (var _i=0; _i<array_length(win.rows); ++_i) {
            win.boxes[_i]=win_rect(120,_top+216+(120-0.4*_top)*_i,1680,96);
            var _value=win.rows[_i].fraction;
            win.switches[_i]=global.win_motion?lerp(win.switches[_i],_value,1-exp(-28*_dt)):_value;
        }
    }
    win_settings_footer();
}

function win_settings_footer() {
    var _n=array_length(win.rows);
    var _dirty=win_options_dirty();
    if (_dirty) win.boxes[_n]=win_apply_box();
    else {
        if (win.focus==_n) win.focus=win.apply_from;
        if (array_length(win.boxes)>_n) array_pop(win.boxes);
    }
    return _dirty;
}

function win_setting_action(_delta) {
    if (win.focus==array_length(win.rows)) {
        if (win_options_apply()) win.focus=win.apply_from;
        else win_toast("Settings could not be saved");
        return;
    }
    if (win.tab!=3) {
        win_options_change(win.tab,win.focus,_delta);
    } else if (win.rows[win.focus].kind=="device") {
        win.pad=!win.pad;
        win.input_pinned=true;
        win.switches[9]=global.win_motion?0:1;
    } else if (win.pad && global.gamepad_device_ui_control<0) {
        win_toast("Connect a controller to change this binding");
    } else {
        win_bind_start(win.focus,win.pad);
        win_prompt("binding");
    }
}

function win_settings_move(_dx,_dy) {
    var _count=array_length(win.rows);
    if (win.focus==_count) {
        if (_dy!=0) win.focus=_dy<0?(win.apply_from==0?_count-1:win.apply_from):0;
        return;
    }
    var _bottom=win.tab==3?(win.focus==5 || win.focus==9):win.focus==_count-1;
    if (win_options_dirty() && ((_dy>0 && _bottom) || (_dy<0 && win.focus==0))) {
        win.apply_from=win.focus;
        win.focus=_count;
        return;
    }
    if (win.tab==3) {
        if (_dy==0 && win.rows[win.focus].kind=="device") {
            win_setting_action(_dx);
            return;
        }
        // Physical columns: Up/Down, Left/Right, then the four basic rows.
        // Dash and Jump span both movement columns.
        var _map = _dy<0 ? [5,0,5,2,1,4,9,6,7,8] : (_dy>0 ? [1,4,3,4,5,0,7,8,9,6]
            : (_dx<0 ? [7,8,0,1,8,9,2,2,3,5] : [2,3,7,8,8,9,0,0,1,5]));
        win.focus=_map[win.focus];
    } else if (_dx!=0) win_setting_action(_dx);
    else {
        var _n=array_length(win.rows);
        win.focus=(win.focus+_n+_dy) mod _n;
    }
}

function win_settings_input(_click) {
    if (keyboard_check_pressed(vk_tab) || win_pad_press(gp_shoulderr) || keyboard_check_pressed(vk_pagedown)) {
        win_tab(win.tab+(keyboard_check(vk_shift)?-1:1)); return true;
    }
    if (win_pad_press(gp_shoulderl) || keyboard_check_pressed(vk_pageup)) {win_tab(win.tab-1);return true;}
    var _top=max(0,-win.bottom),_left=24+max(0,-win.edge);
    if (_click && win_inside(win_rect(_left,_top+24,win_hint_width("Back"),48))) {
        win_back();return true;
    }
    if (keyboard_check_pressed(vk_backspace) || win_pad_press(gp_face4)
        || (_click && win_inside(win_rect(_left,_top+96,win_hint_width("Defaults"),48)))) {
        win_options_defaults(win.tab,win.pad);
        win_ui_sound("confirm");
        return true;
    }
    if (_click) {
        for (var _i=0; _i<4; ++_i) if (win_tab_hit(_i,_top)) {
            win_tab(_i); return true;
        }
        if (win.hit==array_length(win.rows)) {
            win_setting_action(1);
            win_ui_sound("confirm");
            return true;
        }
        if (win.hit>=0) {
            var _kind=win.rows[win.hit].kind;
            if (_kind=="slider") {
                // A label click only focuses the row. The thumb centre can
                // travel from x=1368 to x=1704 inside the 384px track.
                if (!win_inside(win_rect(1344,win.boxes[win.hit].yy+14,384,68))) return true;
                win.drag=win.hit;
            } else if (_kind=="choice") {
                if (win.mx>=1128) {
                    win_setting_action(win.mx<1464?-1:1);
                    win_ui_sound("move");
                }
                return true;
            }
        }
    }
    if (win.drag>=0) {
        if (mouse_check_button(mb_left)) win_options_set(win.tab,win.drag,(win.mx-1368)/336);
        else {win.drag=-1;win_ui_sound("move");}
        return true;
    }
    return false;
}

function win_keycap(_cx,_cy,_row,_index) {
    var _cell=win_binding_cell(_index,win.pad,false);
    if (_cell>=0) {
        win_prompt_cell(_cell,_cx,_cy,80,WIN_DARK,draw_get_alpha());
        return;
    }
    if (_row.glyph!=noone) {
        win_art(_row.glyph,_cx-32,_cy-32,64,64);
        return;
    }
    var _label=_row.value;
    // Some modifier keys and controller labels have no project sprite.
    // Constrain the glyph to its own 120px column, including longer names.
    draw_set_font(fnt_win_bold);
    var _width=max(1,string_width(_label));
    var _size=min(24,96*96/_width);
    var _w=max(52,_width*_size/96+24);
    win_box(_cx-_w/2,_cy-20,_w,40,win.pad?20:8,WIN_DARK);
    win_text(_cx,_cy,_label,_size,c_white);
}

function win_settings_value_pill(_x,_y,_w,_fill) {
    win_pill(_x,_y,_w,96,c_white);
    win_pill(_x+4,_y+4,_w-8,88,_fill);
}

function win_settings_toggle(_row,_y,_fraction) {
    var _cy=_y+48, _alpha=draw_get_alpha();
    win_settings_value_pill(1464,_y,336,merge_colour(WIN_LIGHT,WIN_YELLOW,_fraction));
    draw_set_alpha(_alpha*(0.5+0.5*_fraction));
    win_text(1536,_cy,_row.value,32,WIN_INK,fa_left);
    draw_set_alpha(_alpha);
    win_pill(1604,_cy-28,128,56,merge_colour(WIN_INK,c_white,_fraction));
    win_pattern_box(1608,_cy-24,120,48,24,_fraction<0.5?5:2);
    var _knob=1608+72*_fraction;
    win_pill(_knob,_cy-24,48,48,merge_colour(c_white,WIN_INK,_fraction));
    win_pill(_knob+4,_cy-20,40,40,WIN_ORANGE);
}

function win_settings_slider(_row,_y) {
    var _cy=_y+48,_knob=1368+336*_row.fraction;
    win_settings_value_pill(1204,_y,596,WIN_LIGHT);
    win_text(1276,_cy,_row.value,32,WIN_INK,fa_left);
    win_pill(1344,_cy-12,384,24,c_white);
    win_pattern_box(1348,_cy-8,_knob-1348,16,8,2);
    win_pattern_box(_knob,_cy-8,1724-_knob,16,8,3);
    draw_set_colour(c_white);
    draw_rectangle(1534,_cy-34,1538,_cy+34,false);
    win_pill(_knob-24,_cy-24,48,48,WIN_INK);
    win_pill(_knob-20,_cy-20,40,40,WIN_ORANGE);
}

function win_settings_choice(_row,_y) {
    var _cy=_y+48,_x=_row.kind=="device"?1272:1128;
    win_settings_value_pill(_x,_y,1800-_x,WIN_LIGHT);
    var _alpha=draw_get_alpha();
    if (_row.kind=="device") draw_set_alpha(_alpha*(1-power(1-win.switches[9],3)));
    win_text((_x+1800)/2,_cy,_row.value,32,WIN_INK);
    draw_set_alpha(_alpha);
    draw_set_colour(WIN_ORANGE);
    draw_triangle(_x+24,_cy,_x+64,_cy-24,_x+64,_cy+24,false);
    draw_triangle(1776,_cy,1736,_cy-24,1736,_cy+24,false);
}

function win_settings_row_draw(_i,_row) {
    var _b=win.boxes[_i],_x=_b.xx,_y=_b.yy,_w=_b.ww,_cy=_y+48;
    var _heat=win.hover[_i];
    var _binding=_row.kind=="binding";
    var _bg=_binding?WIN_LIGHT:merge_colour(WIN_LIGHT,WIN_YELLOW,_heat);
    draw_set_font(fnt_win_bold);
    var _label_w=96+ceil(string_width(_row.label)*32/96);
    var _alpha=draw_get_alpha();
    if (_heat>0.01) {
        draw_set_alpha(_alpha*_heat);
        win_pill(_x-8,_y-8,_w+16,112,c_white);
        draw_set_alpha(_alpha);
    }
    win_pill(_x,_y,_w,96,_bg);
    if (_heat>0.01) {
        draw_set_alpha(_alpha*_heat);
        win_pill(_x-4,_y-4,_label_w+8,104,c_white);
        draw_set_alpha(_alpha);
    }
    win_pill(_x,_y,_label_w,96,merge_colour(WIN_ORANGE,WIN_LIGHT,_heat));
    win_text(_x+48,_cy,_row.label,32,WIN_INK,fa_left);
    switch (_row.kind) {
        case "binding":
            if (win.modal!="binding" || global.win_capture!=_i) {
                draw_set_alpha(_alpha*(1-power(1-win.switches[9],3)));
                win_keycap(_x+_w-72,_cy,_row,_i);
                draw_set_alpha(_alpha);
            }
            break;
        case "toggle": win_settings_toggle(_row,_y,win.switches[_i]); break;
        case "choice":
        case "device": win_settings_choice(_row,_y); break;
        case "slider": win_settings_slider(_row,_y); break;
    }
}

function win_settings_header(_top) {
    var _tabs=["Gameplay","Display","Audio","Controls"];
    var _icons=[spr_win_gameplay,spr_win_display,spr_win_audio,spr_win_controls];
    var _edge=max(0,-win.edge);
    win_box(-win.edge,_top,1920+2*win.edge,168,30,merge_colour(WIN_PURPLE,c_white,0.10));
    win_box(-win.edge,_top,1920+2*win.edge,160,30,WIN_PURPLE);
    if (win.bottom<=0) draw_rectangle(-win.edge,_top,1920+win.edge,_top+30,false);
    for (var _i=0; _i<4; ++_i) {
        var _x=360+312*_i;
        var _active=_i==win.tab;
        var _alpha=draw_get_alpha();
        draw_set_alpha(_alpha*win.tab_hover[_i]);
        win_box(_x-6,_top+18,276,156,36,c_white);
        draw_set_alpha(_alpha);
        if (_active) {
            win_box(_x,_top+24,264,144,30,WIN_MUTED);
            draw_triangle(_x+114,_top+166,_x+150,_top+166,_x+132,_top+192,false);
        } else {
            win_box(_x,_top+24,264,144,30,merge_colour(WIN_DARK,c_black,0.35));
            win_box(_x,_top+24,264,136,30,WIN_DARK);
        }
        win_text(_x+132,_top+96,_tabs[_i],40,_active?c_white:WIN_MUTED);
        var _ix=_x-29+(_i==1?5:0);
        draw_set_alpha(_alpha*win.tab_hover[_i]);
        win_pill(_ix-2,_top-2,87,87,c_white);
        draw_set_alpha(_alpha);
        win_pill(_ix+4,_top+4,75,75,WIN_PURPLE);
        win_art(_icons[_i],_ix,_top,83,83);
    }
    var _pad=global.win_gamepad;
    win_hint(_edge+24,_top+48,"Back");
    win_hint(_edge+24,_top+120,"Defaults");
    if (_pad) {
        win_prompt_cell(win_pad_cell(gp_shoulderl),1752-_edge,_top+84,74,c_white,draw_get_alpha());
        win_prompt_cell(win_pad_cell(gp_shoulderr),1836-_edge,_top+84,74,c_white,draw_get_alpha());
    } else win_prompt_cell(36,1824-_edge,_top+84,76,c_white,draw_get_alpha());
}

function win_settings_draw() {
    var _top=max(0,-win.bottom);
    win_pattern(-win.edge,-win.bottom,1920+2*win.edge,1080+2*win.bottom,3);
    win_box(96,_top+192,1728,888-2*_top,30,WIN_YELLOW);
    // Refresh labels in the same frame as the input. The header and panel
    // stay in place as the new tab's contents ease in.
    var _rows=win_settings_rows();
    var _alpha=draw_get_alpha();
    draw_set_alpha(_alpha*(1-power(1-win.tab_transition,3)));
    if (win.tab==3) {
        win_pattern_box(120,_top+216,349,48,24,4);
        win_pattern_box(984,_top+216,272,48,24,4);
        win_text(144,_top+240,"Movement Controls",32,WIN_YELLOW,fa_left);
        win_text(1008,_top+240,"Basic Controls",32,WIN_YELLOW,fa_left);
        win_pill(120,_top+288,489,96,WIN_LIGHT);
        win_text(168,_top+336,"Winbo's Basic Movement:",32,WIN_INK,fa_left);
    }
    for (var _i=0; _i<array_length(_rows); ++_i) win_settings_row_draw(_i,_rows[_i]);
    draw_set_alpha(_alpha);
    win_settings_header(_top);
    if (win.apply_alpha>0.005) {
        draw_set_alpha(_alpha*win.apply_alpha);
        win_button(win_apply_box(),"Apply",win.hover[array_length(_rows)],false,false,WIN_PURPLE);
        draw_set_alpha(_alpha);
    }
}
