// Colours use GameMaker's BGR literal order.
#macro WIN_INK $260f12
#macro WIN_DARK $3d2226
#macro WIN_PURPLE $54363a
#macro WIN_MUTED $8b6167
#macro WIN_LIGHT $79deff
#macro WIN_YELLOW $3bcfff
#macro WIN_ORANGE $28b6ff

function win_text(_x,_y,_label,_size,_colour,_ha=fa_center,_va=fa_middle,_font=fnt_win_bold) {
    draw_set_halign(_ha);
    draw_set_valign(_va);
    draw_set_colour(_colour);
    draw_set_font(_font);
    var _scale=_size/(_font==fnt_presence_sans_43?43:96);
    draw_text_transformed(_x,_y,_label,_scale,_scale,0);
}

function win_box(_x,_y,_w,_h,_r,_colour) {
    draw_set_colour(_colour);
    draw_roundrect_ext(_x,_y,_x+_w,_y+_h,_r*2,_r*2,false);
}

function win_pill(_x,_y,_w,_h,_colour) {
    win_box(_x,_y,_w,_h,min(_w,_h)/2,_colour);
}

function win_art(_sprite,_x,_y,_w,_h) {
    draw_sprite_stretched_ext(_sprite,0,_x,_y,_w,_h,c_white,draw_get_alpha());
}

function win_title_art(_sprite,_frame,_x,_y,_w,_h,_zoom) {
    draw_sprite_stretched_ext(_sprite,_frame,960+(_x-960)*_zoom,540+(_y-540)*_zoom,
        _w*_zoom,_h*_zoom,c_white,draw_get_alpha());
}

function win_title_backdrop() {
    var _k=max(1+win.edge/960,1+win.bottom/540);
    var _frame=global.win_motion?floor(win.t*15):0;
    win_title_art(spr_win_title,0,0,0,1920,1080,_k);
    win_title_art(spr_win_title_river,_frame mod 30,0,560,1920,350,_k);
    win_title_art(spr_win_title_bank,0,0,580,1920,500,_k);
    win_title_art(spr_win_title_patrol,_frame mod 15,0,530,360,470,_k);
    win_title_art(spr_win_title_winbo,_frame mod 15,205,600,300,410,_k);
    win_title_art(spr_win_title_foreground,0,0,0,1920,1080,_k);
}

function win_dim(_a) {
    var _old=draw_get_alpha();
    draw_set_alpha(_old*_a);
    draw_set_colour(c_black);
    draw_rectangle(-win.edge,-win.bottom,1920+win.edge,1080+win.bottom,false);
    draw_set_alpha(_old);
}

function win_pattern_box(_x,_y,_w,_h,_radius,_variant,_offset=0) {
    shader_set(sh_win_pattern);
    shader_set_uniform_f(shader_get_uniform(sh_win_pattern,"u_bounds"),_x,_y,_w,_h);
    shader_set_uniform_f(shader_get_uniform(sh_win_pattern,"u_style"),_radius,_variant,_offset,0);
    draw_rectangle(_x,_y,_x+_w,_y+_h,false);
    shader_reset();
}

function win_pattern(_x,_y,_w,_h,_variant,_offset=0) {
    win_pattern_box(_x,_y,_w,_h,0,_variant,_offset);
}

function win_outline_text(_x,_y,_str,_size,_colour,_stroke,_width) {
    for (var _i=0;_i<360;_i+=30)
        win_text(_x+lengthdir_x(_width,_i),_y+lengthdir_y(_width,_i),_str,_size,_stroke);
    win_text(_x,_y,_str,_size,_colour);
}

function win_button(_b,_label,_heat,_pressed=false,_disabled=false,_idle_ink=$007fc1) {
    var _x=_b.xx,_y=_b.yy,_w=_b.ww,_h=_b.hh;
    var _shade=_disabled?$a1a1a1:merge_colour($009cdd,WIN_ORANGE,_heat);
    var _colour=_disabled?merge_colour($bfbfbf,$d7d7d7,_heat):merge_colour(WIN_ORANGE,WIN_LIGHT,_heat);
    var _ink=_disabled?$6f6f6f:merge_colour(_idle_ink,WIN_INK,_heat);
    var _lip=round(lerp(8,12,_heat)*_h/96);
    if (_pressed && !_disabled) {_colour=c_white;_ink=WIN_YELLOW;_lip=4;}
    if (_heat>0.02) {
        win_pill(_x-4,_y-4,_w+8,_h+8,merge_colour(_colour,c_white,_heat));
    }
    win_pill(_x,_y,_w,_h,_shade);
    win_pill(_x,_y,_w,_h-_lip,_colour);
    var _a=draw_get_alpha();
    draw_set_alpha(_a*_heat);
    win_art(spr_win_gleam,_x+7,_y+5,93*_h/96,45*_h/96);
    draw_set_alpha(_a);
    win_text(_x+_w/2,_y+_h/2,_label,_w<400?30:40,_ink);
}

function win_hint_width(_label) {
    switch (_label) {
        case "Defaults": return 224;
        case "Back": return 168;
        default: return 216;
    }
}

// Kenney atlas, in win_pad_keys order. The first two rows are Xbox,
// the next two PlayStation, then the dedicated keyboard and mouse prompts.
function win_pad_cell(_button) {
    for (var _i=0; _i<array_length(global.win_pad_keys); ++_i) {
        if (global.win_pad_keys[_i]==_button) return _i+(win_pad_is_ps()?16:0);
    }
    return -1;
}

function win_prompt_cell(_cell,_cx,_cy,_size,_ink,_alpha) {
    var _scale=_size/128;
    // Preserve the red direction and mouse indicators on light backgrounds.
    var _direction=(_cell>=12 && _cell<16) || (_cell>=28 && _cell<32);
    var _mouse=_cell>=45 && _cell<=47;
    if ((_direction || _mouse) && _ink==WIN_DARK) {
        var _old=draw_get_colour(),_a=draw_get_alpha();
        draw_set_alpha(_alpha);
        win_box(_cx-_size*0.46,_cy-_size*0.46,_size*0.92,_size*0.92,_size*0.18,WIN_DARK);
        draw_set_colour(_old);
        draw_set_alpha(_a);
        _ink=c_white;
    }
    var _colour=(_cell<4 || _mouse)?c_white:_ink;
    draw_sprite_part_ext(spr_win_prompts,0,(_cell mod 8)*128,(_cell div 8)*128,128,128,
        _cx-_size/2,_cy-_size/2,_scale,_scale,_colour,_alpha);
}

function win_hint(_x,_y,_label,_enabled=true) {
    var _a=draw_get_alpha(), _w=win_hint_width(_label);
    draw_set_alpha(_a*(_enabled?1:0.5));
    win_pill(_x,_y-30,_w,60,WIN_DARK);
    var _cell=32;
    switch (_label) {
        case "Back": _cell=33; break;
        case "Delete": _cell=34; break;
        case "Defaults": _cell=35; break;
    }
    if (global.win_gamepad) {
        if (_label=="Defaults" || _label=="Delete") _cell=win_pad_cell(gp_face4);
        else _cell=win_pad_hint(_label=="Back"?7:6);
    }
    win_prompt_cell(_cell,_x+36,_y,56,c_white,draw_get_alpha());
    win_text(_x+_w-18,_y,_label,32,c_white,fa_right);
    draw_set_alpha(_a);
}

function win_number(_v) {
    var _s=string(floor(clamp(_v,0,999999)));
    if (string_length(_s)>3) _s=string_insert(",",_s,string_length(_s)-2);
    return _s;
}

function win_clock(_time) {
    var _n=floor(_time);
    return (_n<36000?"0":"")+string(_n div 3600)+":"+string_copy(string(((_n div 60) mod 60)+100),2,2)
        +":"+string_copy(string((_n mod 60)+100),2,2);
}

function win_home_draw() {
    win_title_backdrop();
    win_art(spr_win_wordmark,548,120,824,343);
    if (WIN_DEMO) {
        win_pattern_box(876,456,168,72,36,3);
        var _pulse=(30+(global.win_motion?4*sin(pi*win.t):0))/96;
        draw_set_font(fnt_win_bold);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_colour(WIN_YELLOW);
        draw_text_transformed(960,492,"Demo!",_pulse,_pulse,5);
    }
    var _labels=["Start Game","Settings","Credits","Exit Game"];
    for (var _i=0; _i<(IS_MOBILE?3:4); ++_i) {
        var _heat=win.page=="files"?(_i==0?1:0):win.hover[_i];
        win_button(win_rect(768,556+96*_i,384,68),_labels[_i],_heat,win.page=="home" && win.hit==_i && mouse_check_button(mb_left));
    }
}

function win_files_draw() {
    win_title_backdrop();
    var _a=draw_get_alpha();
    draw_set_alpha(_a*0.75);
    draw_set_colour(WIN_MUTED);
    draw_rectangle(-win.edge,-win.bottom,1920+win.edge,1080+win.bottom,false);
    draw_set_alpha(_a);
    var _numbers=[spr_win_file1,spr_win_file2,spr_win_file3];
    for (var _i=0; _i<3; ++_i) {
        var _x=192+528*_i,_slot=win_slot(_i),_cx=_x+252,_y=216;
        var _used=_slot.occupied && !_slot.damaged;
        var _clear=_used && win_slot_complete(_slot);
        var _intro=_slot.destination=="opening_cutscene";
        draw_set_alpha(_a*win.hover[_i]);
        win_box(_x-12,_y-12,528,672,60,c_white);
        draw_set_alpha(_a);
        win_pattern_box(_x,_y,504,648,48,_used?1:4);
        win_box(_x+24,_y+24,456,600,24,_used?(_clear?$f77bff:WIN_YELLOW):WIN_INK);
        var _art=spr_win_new;
        if (_clear) _art=spr_win_clear;
        else if (_used) {
            switch (_slot.destination) {
                case "tutorial": _art=spr_win_tutorial; break;
                case "presence": _art=spr_win_presence; break;
                case "level_0": _art=spr_win_forest; break;
                case "level_1": _art=spr_win_basin; break;
                default: _art=_numbers[_i]; break;
            }
        }
        win_art(_art,_x+24,_y+36,456,288);
        win_pill(_x-24,_y-24,104,104,_used?WIN_YELLOW:WIN_MUTED);
        win_pill(_x-20,_y-20,96,96,WIN_DARK);
        win_text(_x+28,_y+28,string(_i+1),68,_used?WIN_YELLOW:WIN_MUTED);
        if (!_used) {
            win_text(_cx,_y+480,_slot.damaged?"Damaged file":"New Game",44,WIN_MUTED);
            continue;
        }
        win_text(_cx,_y+376,"Winbo "+chr(35)+string(_i+1),40,WIN_DARK);
        win_art(spr_win_face,_x+44,_y+416,48,58);
        win_text(_x+98,_y+445,_intro?"--":"x"+string(_slot.spares),36,WIN_PURPLE,fa_left);
        win_art(spr_win_tally,_x+217,_y+417,46,57);
        win_text(_x+270,_y+445,_intro?"--":"x"+string(_slot.talismans)+" / "+string(o_director.talisman_count),36,WIN_PURPLE,fa_left);
        if (_clear) {
            win_box(_x+24,_y+484,456,60,0,$c335ca);
            win_text(_cx,_y+514,"Complete",36,c_white);
        } else win_text(_cx,_y+514,win_level_label(_slot.destination),36,WIN_PURPLE,fa_center,fa_middle,fnt_win_regular);
        win_text(_cx,_y+578,win_clock(_slot.seconds),36,WIN_PURPLE);
    }
    win_box(-win.edge,-win.bottom-32,1920+2*win.edge,128,30,WIN_PURPLE);
    win_hint(24-win.edge,48-win.bottom,"Confirm");
    win_hint(268-win.edge,48-win.bottom,"Back");
    win_hint(466-win.edge,48-win.bottom,"Delete",win_slot(win.focus).occupied);
    win_pattern_box(24-win.edge,960+win.bottom,456,96,48,2);
    win_text(252-win.edge,1008+win.bottom,"File Select",52,WIN_DARK);
}

function win_pause_draw() {
    var _ease=win_pause_offset(),_x=1248+win.edge+672*_ease;
    var _top=min(0,win.bottom);
    win_dim(0.55*(1-_ease));
    win_box(_x,-win.bottom,736,1080+2*win.bottom,63,WIN_YELLOW);
    win_pattern(_x,288-_top,674,24,1);
    win_box(_x,-win.bottom,736,288+win.bottom-_top,63,WIN_LIGHT);
    win_pill(_x+216,24-_top,240,240,WIN_YELLOW);
    win_art(spr_win_logo,_x+39,-12-_top,596,343);
    var _labels=["Resume","Start Over","Settings","Quit to Menu","Quit Game"];
    for (var _i=0;_i<array_length(win.boxes);++_i)
        win_button(win.boxes[_i],_labels[_i],win.hover[_i],win.hit==_i && mouse_check_button(mb_left));
    var _info=win_level_info();
    var _left=-win.edge-520*_ease,_y=win.bottom;
    win_pill(_left-64,860+_y,524,104,c_white);
    win_pill(_left-60,864+_y,516,96,WIN_YELLOW);
    draw_set_font(fnt_win_bold);
    var _size=min(40,380*96/max(1,string_width(_info.name)));
    win_text(_left+228,919+_y,_info.name,_size,c_black);
    win_outline_text(_left+228,912+_y,_info.name,_size,c_white,c_black,4);
    win_pill(_left-48,989+_y,504,48,WIN_LIGHT);
    win_pill(_left-48,989+_y,288,48,WIN_ORANGE);
    win_text(_left+72,1013+_y,"high score:",25,WIN_INK,fa_left);
    win_text(_left+264,1013+_y,_info.record<0?"--.--.--.--":win_number(min(99999,_info.record)),25,WIN_INK,fa_left);
    for (var _i=0; _i<array_length(_info.talismans); ++_i) {
        var _id=_info.talismans[_i],_tx=_left+60+140*_i,_ty=724+_y;
        if (o_director.talisman_found[_id]) {
            var _a=draw_get_alpha();
            draw_set_colour($efb2c5);
            draw_set_alpha(_a*0.08);
            for (var _j=0;_j<12;_j++) draw_circle(_tx+58,_ty+60,48+_j*1.6,false);
            draw_set_alpha(_a);
            win_pill(_tx+12,_ty+14,92,92,WIN_YELLOW);
            win_art(spr_talisman_flame,_tx,_ty,116,116);
            win_art(o_director.talisman_sprite[_id],_tx,_ty,116,116);
            win_art(spr_win_spark,_tx+70,_ty+15,29,29);
            win_art(spr_win_spark,_tx+17,_ty+38,19,19);
            win_art(spr_win_spark,_tx+65,_ty+69,15,15);
        } else {
            win_art(spr_win_empty,_tx,_ty,116,116);
            win_outline_text(_tx+58,_ty+76,"?",40,WIN_MUTED,c_black,4);
        }
    }
}

function win_over_draw() {
    win_pattern(-win.edge,-win.bottom,1920+2*win.edge,1080+2*win.bottom,3,global.win_motion?win.t*22:0);
    win_dim(0.15);
    var _a=draw_get_alpha();
    draw_set_colour($effeff);
    draw_set_alpha(_a*0.79);
    draw_ellipse(602,841,1319,936,false);
    draw_set_colour(WIN_INK);
    draw_set_alpha(_a*0.12);
    for (var _i=0;_i<16;_i++) {
        var _soft=_i*2-15;
        draw_ellipse(782-_soft,846-_soft,1071+_soft,911+_soft,false);
    }
    draw_set_alpha(_a);
    // Continue the top of the spotlight to the viewport on taller displays.
    if (win.bottom>0) {
        var _w=sprite_get_width(spr_win_over);
        draw_sprite_part_ext(spr_win_over,0,0,0,_w,1,0,-win.bottom,1920/_w,win.bottom,c_white,_a);
    }
    win_art(spr_win_over,0,0,1920,1080);
    win_pattern(-win.edge,360,1920+2*win.edge,72,1);
    win_text(960,186,"Game Over.",160,c_black);
    win_outline_text(960,162,"Game Over.",160,c_white,c_black,8);
    win_text(960,354,"Continue?",90,c_black);
    win_outline_text(960,330,"Continue?",90,WIN_YELLOW,c_black,8);
    win_button(win.boxes[0],"Yes",win.hover[0]);
    win_button(win.boxes[1],"No (return to menu)",win.hover[1]);
    win_text(960,675,"Get up, Winbo.",52,WIN_ORANGE,fa_center,fa_middle,fnt_presence_sans_43);
    win_text(960,998,"Your work is not finished.",52,WIN_YELLOW,fa_center,fa_middle,fnt_presence_sans_43);
}

function win_credit_text(_x,_y,_str,_size,_colour,_align,_font) {
    var _cy=_y-win.credit_y;
    var _fade=clamp(min(_cy-338,798-_cy)/48,0,1);
    if (_fade<=0) return;
    var _a=draw_get_alpha();
    draw_set_alpha(_a*_fade);
    win_text(_x,_cy,_str,_size,_colour,_align,fa_middle,_font);
    draw_set_alpha(_a);
}

function win_credits_draw() {
    win_pattern(-win.edge,-win.bottom,1920+2*win.edge,1080+2*win.bottom,4);
    // Keep the illustrated divider to the right of the longest credit.
    // On tall displays extend only the empty top and bottom margins.
    var _right=1920+win.edge;
    var _scale=min(1+win.bottom/540,(_right-1216)/570);
    var _x0=_right-1920*_scale,_y0=540-540*_scale;
    win_art(spr_win_credits,_x0,_y0,1920*_scale,1080*_scale);
    var _margin=_y0+win.bottom;
    if (_margin>0.01) {
        draw_sprite_part_ext(spr_win_credits,0,0,0,1920,1,_x0,-win.bottom,_scale,_margin,c_white,draw_get_alpha());
        draw_sprite_part_ext(spr_win_credits,0,0,1079,1920,1,_x0,1080-_y0,_scale,_margin,c_white,draw_get_alpha());
    }
    win_art(spr_win_wordmark,396,54+max(0,-win.bottom-36),600,250);
    var _left=-win.edge;
    win_pattern_box(_left-72,-win.bottom,144,1080+2*win.bottom,72,1);
    win_pill(_left+24,48-win.bottom,24,984+2*win.bottom,WIN_LIGHT);
    win_pill(_left+24,48-win.bottom+(588+2*win.bottom)*win.credit_y/454,24,396,WIN_PURPLE);

    var _roles=["Project lead, game design,\nmarketing, writing, voices",
        "Lead artist, animator, graphic\ndesign, UI/UX design","Programming","Composer"];
    var _names=["Brad Waters (Fudj)","Andy Angel","Callum Lory","William Jacobs"];
    for (var _i=0;_i<4;++_i) {
        var _x=444+504*(_i mod 2),_y=460+156*(_i div 2);
        win_credit_text(_x,_y,_roles[_i],25,WIN_LIGHT,fa_center,fnt_win_regular);
        win_credit_text(_x,_y+72,_names[_i],36,c_white,fa_center,fnt_win_bold);
    }
    var _labels=["Additional Voices","Additional Voices","Brush packs","Input prompts (CC0)","Special Thanks"];
    var _people=["Kieran Holloway","TBC (female enemies)","Devin Elle Kurtz","Kenney","'The Tower' Discord & Friends"];
    for (var _i=0;_i<5;++_i) {
        var _y=890+66*_i;
        win_credit_text(660,_y,_labels[_i],27,WIN_LIGHT,fa_right,fnt_win_regular);
        win_credit_text(708,_y,_people[_i],29,c_white,fa_left,fnt_win_bold);
    }
    win_button(win.boxes[0],"Back",1);
}

function win_dev_draw() {
    win_pattern(-win.edge,-win.bottom,1920+2*win.edge,1080+2*win.bottom,3);
    win_text(960,108,"Level Select",68,c_white);
    for (var _i=0;_i<array_length(win.boxes);++_i) {
        var _label="Unlock all";
        if (_i>array_length(win.dev_ids)) _label="Presence Room 2";
        else if (_i>0) {
            var _data=level_select_get_data(win.dev_ids[_i-1]);
            _label=(_data.unlocked?"":"Unlock ")+_data.name;
        }
        win_button(win.boxes[_i],_label,win.hover[_i]);
    }
}

function win_modal_draw() {
    var _label="",_no="No";
    switch (win.modal) {
        case "exit": _label="Quit & Exit Game?";break;
        case "menu": _label="Quit & return to menu?";break;
        case "quit": _label="Quit to desktop?";break;
        case "restart": _label="Start this level over\nfrom the beginning?\n(all current progress will be lost)";break;
        case "open": _label="Start with this file?\nWinbo "+chr(35)+string(win.focus+1);_no="No, go back";break;
        case "delete": _label="Are you sure you want to\ndelete this file?\nWinbo "+chr(35)+string(win.focus+1);_no="No, go back";break;
        case "apply": _label="Apply all changes\nand exit?";_no="Discard changes";break;
        case "binding": _label="Waiting for input:\n"+win.rows[win.focus].label;break;
    }
    var _a=draw_get_alpha();
    var _t=1-power(1-win.pop,3);
    draw_set_alpha(_a*_t);
    var _capture=win.modal=="binding",_short=win_short_modal();
    win_dim(_capture?0.65:0.55);
    var _y=(_capture?420:(_short?216:192))+win_modal_offset();
    var _h=_capture?240:(_short?624:720),_head=_capture?240:(_short?192:288);
    draw_set_alpha(_a*_t*0.15);
    win_box(600,_y+16,720,_h,30,c_black);
    draw_set_alpha(_a*_t);
    win_pattern_box(600,_y,720,_h,30,1);
    win_box(624,_y+24,672,_h-48,6,WIN_YELLOW);
    win_pattern_box(624,_y+24,672,_head-24-(_capture?24:0),6,4);
    var _lines=string_split(_label,"\n");
    draw_set_font(fnt_win_bold);
    for (var _i=0; _i<array_length(_lines);++_i) {
        var _size=min(55,632*96/max(1,string_width(_lines[_i])));
        var _file=win.modal=="open" || win.modal=="delete";
        var _ink=_file && _i==array_length(_lines)-1?WIN_LIGHT:c_white;
        win_text(960,_y+_head/2+(_capture?-12:12)+(_i-(array_length(_lines)-1)/2)*62,_lines[_i],_size,_ink);
    }
    if (_capture) {
        win_prompt_cell(global.win_gamepad?win_pad_hint(7):33,900,_y+196,50,WIN_LIGHT,_a*_t);
        win_text(984,_y+196,"Cancel",26,WIN_LIGHT);
    }
    else {
        win_button(win_modal_button(0),"Yes",win.choice==0,false,false,WIN_PURPLE);
        win_button(win_modal_button(1),_no,win.choice==1,false,false,WIN_PURPLE);
    }
    draw_set_alpha(_a);
}

function win_pointer_draw() {
    var _x=win.mx,_y=win.my;
    if (!win.pointer || global.win_gamepad) {
        if (win.modal=="binding") return;
        var _b=win.modal==""?win.boxes[win.focus]:win_modal_button(win.choice);
        _x=_b.xx+_b.ww-40-61; _y=_b.yy+_b.hh-32;
        if (win.modal=="" && win.page=="settings" && win.focus<array_length(win.rows))
            _x=_b.xx+_b.ww-32;
    }
    var _scale=61/sprite_get_width(spr_win_cursor);
    draw_sprite_ext(spr_win_cursor,0,_x+61,_y,-_scale,_scale,0,c_white,draw_get_alpha());
}

function win_gui_draw() {
    var _state=global.game_state;
    if (_state==GameState.boot || _state==GameState.intro || _state==GameState.loading_app) return;
    var _world=matrix_get(matrix_world), _linear=gpu_get_tex_filter();
    var _font=draw_get_font(),_halign=draw_get_halign(),_valign=draw_get_valign();
    var _colour=draw_get_colour(),_alpha=draw_get_alpha();
    draw_set_alpha(1);
    gpu_set_tex_filter(true);
    var _scale=min(display_get_gui_width()/1920,display_get_gui_height()/1080)*global.win_scale;
    matrix_set(matrix_world,matrix_build(0,0,0,0,0,0,_scale,_scale,1));
    if (_state!=GameState.start && _state!=GameState.gameover && _state!=GameState.cutscene && room!=r_opening_cutscene)
        win_hud_draw();
    if (win.page!="" && array_length(win.boxes)>0) {
        matrix_set(matrix_world,matrix_build(win.ox,win.oy,0,0,0,0,win.zoom,win.zoom,1));
        switch (win.page) {
            case "home": win_home_draw();break;
            case "files": win_files_draw();break;
            case "over": win_over_draw();break;
            case "pause": win_pause_draw();break;
            case "settings": win_settings_draw();break;
            case "credits": win_credits_draw();break;
            case "dev": win_dev_draw();break;
        }
        if (win.modal!="") win_modal_draw();
        if (win.page!="pause" && win.enter<1) win_dim(0.48*power(1-win.enter,3));
        if (!win.debug_pointer) win_pointer_draw();
        if (win.closing!="" && win.closing!="resume") win_dim(win.leave);
    }
    if (_state==GameState.stop || _state==GameState.close) {
        matrix_set(matrix_world,_world);
        draw_set_colour(c_black);
        draw_rectangle(0,0,display_get_gui_width(),display_get_gui_height(),false);
    }
    if (win.notice_time>0 || o_director.win_save_failed) {
        var _k=min(display_get_gui_width()/1920,display_get_gui_height()/1080);
        matrix_set(matrix_world,matrix_build(display_get_gui_width()/2,display_get_gui_height(),0,0,0,0,_k,_k,1));
        win_pill(-460,-98,920,72,WIN_INK);
        win_text(0,-62,o_director.win_save_failed?"Save failed. Retrying...":win.notice,32,WIN_LIGHT);
    }
    matrix_set(matrix_world,_world);
    gpu_set_tex_filter(_linear);
    draw_set_font(_font);
    draw_set_halign(_halign);
    draw_set_valign(_valign);
    draw_set_colour(_colour);
    draw_set_alpha(_alpha);
}
