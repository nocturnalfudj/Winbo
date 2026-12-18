/// Development runner only. -winreview=flow exercises settings and seeds
/// three isolated slots. Then use new for the tutorial handoff, play for
/// restart and game over, film for a frame sequence, or sizes for layout.
/// All review data, including preferences, uses the review- prefix.
function win_review_step() {
    var _mode=global.win_review_mode;
    if (win.frame==0 && win.page!="home") return;
    if (win.frame==0) exception_unhandled_handler(function(_err){show_debug_message("WIN_ERROR "+json_stringify(_err));});
    win.frame++;
    var _t=win.frame;
    win.pointer=false;
    // Exercise the real startup resolution before switching modes. Other
    // review runs use a fixed 1080p surface for design comparisons.
    if (_mode=="display") {
        switch (_t) {
            case 80: win.snap="native";break;
            case 81: win_page("settings");win_tab(1);break;
            case 115: win.snap="nativedisplay";break;
            case 116: global.win_edit.video[1]=0;win_display_commit();break;
            case 210: win.snap="windowed";break;
            case 211: global.win_edit.video[1]=1;win_display_commit();break;
            case 310: win.snap="fullscreen";break;
            case 315: game_end();break;
        }
        return;
    }
    if (_t==10 && !global.win_native_review) { with(o_camera) camera_apply_resolution(1920,1080); }
    if (_t mod 300==0) show_debug_message("WIN_PHASE "+string(win.review_phase)+" "+string(win.wait)+" "+string(global.game_state)+" "+room_get_name(room));
    if (_t>(_mode=="route"?10000:2600)) { show_debug_message("REVIEW TIMEOUT "+string(win.review_phase)+" "+room_get_name(room)+" "+string(global.game_state)+" "+win.notice);game_end();return; }
    if (_mode=="feedback") {win_review_feedback(_t);return;}
    if (_mode=="route") {win_review_route();return;}
    if (_mode=="respawn") {win_review_respawn();return;}
    if (_mode=="title") {
        if (_t==20) win.t=0;
        if (_t>=20 && _t<140) {
            win.t=(_t-20)/30;
            win.snap="title-"+string(_t-19);
        }
        if (_t==141) {show_debug_message("TITLE PASS");game_end();}
        return;
    }
    if (_mode=="new") {
        if (_t==26) {
            if (win_slot(1).occupied) win_slot_delete(1);
            win_activate();win.focus=1;
        }
        if (_t==48) {win_activate();win_choose();show_debug_message("NEW "+string(o_director.win_active));}
        if (global.game_state==GameState.play && !o_master.gameplay_loading_active && o_master.screen_fade_alpha==0) {
            if (room==r_opening_cutscene) {
                if (o_opening_cutscene_controller.prompt_elapsed<1.5) return;
                if (++win.wait==25) win.snap="newopening";
                if (win.wait==30) {level_select_apply_transition(level_select_build_transition(room),false);win.wait=0;}
            } else if (room==r_tutorial) {
                if (++win.wait==70) win.snap="tutorial";
                if (win.wait==75) {
                    show_debug_message("NEW_TUTORIAL "+director_load(1).destination);
                    game_pause();
                    win.wait=0;
                }
            }
        }
        if (win.page=="pause" && ++win.wait==22) {win.focus=3;win_activate();win.choice=0;win_choose();win.review_phase=1;win.wait=0;}
        if (win.page=="home" && win.review_phase==1 && ++win.wait==22) {
            show_debug_message("NEW_PASS "+string(win_slot_delete(1)));
            game_end();
        }
        return;
    }
    if (_mode=="sizes") {
        var _list=[[1280,720],[2560,1440],[3840,2160],[2560,1080],[1280,1024]];
        var _i=_t div 194;
        if (_i>=array_length(_list)) {game_end();return;}
        switch (_t mod 194) {
            case 15: win_page("home");with(o_camera) camera_apply_resolution(_list[_i][0],_list[_i][1]);break;
            case 30: win.snap="size"+string(_i);break;
            case 31: win_page("files");break;
            case 51: win.snap="sizefiles"+string(_i);break;
            case 52: win_page("settings");win_tab(3);break;
            case 75: win.snap="sizekeys"+string(_i);break;
            case 76: win_page("pause");break;
            case 96: win.snap="sizepause"+string(_i);break;
            case 97: win_prompt("restart");break;
            case 114: win.snap="sizeprompt"+string(_i);break;
            case 115: win_page("over");break;
            case 135: win.snap="sizeover"+string(_i);break;
            case 136: win_page("settings");win_tab(3);global.win_scale=1.12;break;
            case 160: win.snap="sizelarge"+string(_i);break;
            case 161: win_page("pause");break;
            case 185: win.snap="sizepausebig"+string(_i);break;
            case 186: global.win_scale=1;break;
        }
        return;
    }
    if ((_mode=="play" || _mode=="film") && win.review_phase==0) {
        if (_t==27) {
            show_debug_message("COLD "+string(win_slot(0).destination)+" "+string(win_slot(1).occupied)+" "+string(win_slot(2).occupied)+" "+string(global.win_saved.keys[5]));
            win_activate();
        }
        if (_t==52) win.snap="cold";
        if (_t==54) {win_activate();win.choice=0;win_choose();win.review_phase=1;}
        return;
    }
    if (_mode=="cold") {
        if (_t==35) {
            show_debug_message("COLD "+string(win_slot(0).destination)+" "+string(win_slot(1).occupied)+" "+string(win_slot(2).occupied)+" "+string(global.win_saved.keys[5]));
            win_activate();
        }
        if (_t==60) win.snap="cold";
        if (_t==65) game_end();
        return;
    }
    if (win.review_phase==0) {
        switch (_t) {
            case 32: win.snap="home";break;
            case 35: win_back();break;
            case 56: win.snap="exit";break;
            case 57: win_choose();win.focus=2;win_activate();break;
            case 80: win.snap="credits";break;
            case 81: win_back();win.focus=1;win_activate();break;
            case 104: win.snap="gameplay";break;
            case 105: win_tab(1);break;
            case 129: win.snap="display";break;
            case 130: win_tab(2);win_options_change(2,4,-1);break;
            case 155: win.snap="audio";break;
            case 156: win_tab(3);break;
            case 180: win.snap="keys";break;
            case 181: win.input_pinned=true;win.pad=true;break;
            case 201: win.snap="pad";break;
            case 202: win.pad=false;win.focus=5;win_activate();break;
            case 219: win.snap="bind";break;
            case 220:
                show_debug_message("REBIND "+string(win_bind_try(5,false,vk_space)));
                win.modal="";global.win_capture=-1;win_back();break;
            case 240: win.snap="apply";break;
            case 241: win_choose();break;
            case 267:
                show_debug_message("APPLIED "+win.page+" "+win.notice);
                for(var _i=0;_i<3;++_i) if(win_slot(_i).occupied) win_slot_delete(_i);
                win_page("files");break;
            case 290: win.snap="empty";break;
            case 291: win_review_seed(0);break;
            case 310: win.snap="one";break;
            case 311: win_review_seed(1);win_review_seed(2);win.focus=1;break;
            case 330: win.snap="three";break;
            case 331: win_prompt("delete");break;
            case 350: win.snap="delete";break;
            case 351: win.choice=0;win_choose();win.focus=0;win_activate();break;
            case 375: win.snap="open";break;
            case 376: win.choice=0;win_choose();win.review_phase=1;break;
        }
        return;
    }
    if (win.review_phase==1 || win.review_phase==3 || win.review_phase==5 || win.review_phase==7) {
        if (global.game_state!=GameState.play || o_master.gameplay_loading_active || o_master.screen_fade_alpha>0 || !instance_number(o_player)) return;
        win.wait++;
        if (win.review_phase==1) {
            if (_mode=="film" && win.warmup<220) {win.warmup++;win.wait=0;return;}
            switch(win.wait) {
                case 48: win.snap="full";break;
                case 51: o_player.hp=2;break;
                case 56: win.snap="hit";break;
                case 83: win.snap="two";break;
                case 90: o_player.hp=1;break;
                case 94: win.snap="hit2";break;
                case 120: win.snap="last";break;
                case 125: o_player.hp=0;break;
                case 138: win.snap="dead";break;

                case 146:
                    if(o_player.hp<=0 || o_player.state==PlayerState.death || o_player.state==PlayerState.destroy) win.wait=145;
                    break;
                case 155: win.snap="refill";break;
                case 211: game_pause();win.review_phase++;win.wait=0;break;
            }
        } else if (win.wait==50) {
            if (win.review_phase==3) game_pause();
            else {win.snap=win.review_phase==5?"restarted":"continued";o_director.resource[Resource.winbo_lives][Team.player]=1;o_player.hp=0;}
            win.review_phase++;win.wait=0;
        }
        return;
    }
    if (win.review_phase==2 && win.page=="pause") {
        switch(++win.wait) {
            case 14: if (_mode=="film") break; o_director.talisman_found[0]=false;win.snap="nocharms";break;
            case 15: if (_mode=="film") break; o_director.talisman_found[0]=true;o_director.talisman_found[1]=true;win.snap="bothcharms";break;
            case 16: o_director.talisman_found[1]=false;break;
            case 22: win.snap="pause";break;
            case 23: win.focus=1;win_activate();break;
            case 41: win.snap="restart";break;
            case 42: win_choose();win.focus=3;win_activate();break;
            case 60: win.snap="menu";break;
            case 61: win_choose();win.focus=4;win_activate();break;
            case 82: win.snap="quit";break;
            case 83: win_choose();win.focus=2;win_activate();win_layout();win_tab(1);break;
        }
    }
    if (win.review_phase==2 && win.page=="settings") {
        if (++win.wait==105) win.snap="pausedisplay";
        if (win.wait==108) {win_options_change(1,1,1);win_back();win.choice=1;win_choose();win.focus=0;win_activate();win.review_phase++;win.wait=0;}
    }
    if (win.review_phase==4 && win.page=="pause" && ++win.wait==30) {
        win.focus=1;win_activate();win.choice=0;win_choose();win.review_phase++;win.wait=0;
    }
    if ((win.review_phase==6 || win.review_phase==8) && win.page=="over" && o_master.gameover_countdown<=0) {
        if (++win.wait==16) win.snap="over";
        if (win.wait==20) {win.focus=win.review_phase==6?0:1;win_activate();win.review_phase++;win.wait=0;}
    }
    if(win.review_phase==9 && win.page=="home" && ++win.wait==30) {show_debug_message("WIN_REVIEW PASS");game_end();}
}

/// Run the actual death, director respawn, movement and animation paths.
/// Only the isolated review room's spawn markers and input buffer are changed.
function win_review_respawn() {
    if (win.review_phase == 0) {
        win.walk_test = 0;
        if (win.frame < 25) return;
        win_review_seed(1);
        if (!win_slot_start(1)) {show_debug_message("WIN_ERROR respawn slot");game_end();return;}
        win.review_phase = 1;
        return;
    }
    if (global.game_state != GameState.play || o_master.gameplay_loading_active || !instance_number(o_player)) return;
    var _p = instance_find(o_player,0);
    if (win.review_phase == 1) {
        if (_p.state != PlayerState.move || !_p.move_grounded) return;
        o_director.resource[Resource.winbo_lives][Team.player] = 8;
        win.review_phase = 2;
        win.dead_player = _p;
        win.failures = 0;
        _p.hp = 0;
        return;
    }
    if (_p == win.dead_player) return;
    var _t = ++win.wait;
    var _dir = win.review_phase mod 2 == 0 ? 1 : -1;
    if (_t == 10 && (_p.image_yscale != 1 || _p.image_xscale != 1
        || _p.spawn_draw_scale <= 0 || _p.spawn_draw_scale >= 1)) {
        show_debug_message("WIN_ERROR respawn mask or grow-in");game_end();return;
    }
    if (_t == 55 && (win.review_phase == 3 || win.review_phase == 4)) {
        // Recreate the first overlapping pixel on the current support. This
        // must recover even when the actor already thinks it is grounded.
        with (_p) {
            var _support = move_grounded_instance;
            if (_support == noone) {show_debug_message("WIN_ERROR no support");game_end();return;}
            y += _support.bbox_top - bbox_bottom;
            transform_set(transform[TransformType.anchor],TransformValue.y,y,false);
            if (!place_meeting(x,y,_support)) {show_debug_message("WIN_ERROR missing overlap");game_end();return;}
        }
    }
    if (_t == 55) {
        win.start_x = _p.x;
        win.walk_test = _dir;
    }
    if (_t == 56 && ((_p.x-win.start_x)*_dir <= 0 || _p.collision.x != 0)) {
        show_debug_message("WIN_ERROR blocked first step");win.failures++;
    }
    if (_t != 68) return;
    win.walk_test = 0;
    var _dx = _p.x - win.start_x;
    var _ok = _dx*_dir > 5 && _p.move_grounded && _p.sprite_current == _p.sprite_walk
        && _p.spawn_draw_scale == 1 && _p.velocity.x*_dir > 0;
    with (_p) if (place_meeting(x,y,move_collision_object)) _ok=false;
    show_debug_message("WALK "+string(win.review_phase)+" dir="+string(_dir)+" dx="+string(_dx)+" ok="+string(_ok));
    if (!_ok) win.failures++;
    if (win.review_phase == 5) {
        show_debug_message(win.failures==0 ? "RESPAWN PASS" : "WIN_ERROR respawn movement");
        game_end();
        return;
    }
    if (win.review_phase == 2) {
        // Start the next life just inside the top face, at fractional coordinates.
        with (_p) {
            var _base = instance_place(x,y+8,move_collision_object);
            if (_base == noone) {show_debug_message("WIN_ERROR no test floor");game_end();return;}
            o_player_start.x = x;
            o_player_start.y = y + _base.bbox_top - bbox_bottom + 0.25;
        }
    } else if (win.review_phase == 4) {
        with (instance_find(o_checkpoint,0)) checkpoint_active=true;
    }
    win.dead_player = _p;
    win.wait = 0;
    win.review_phase++;
    _p.hp = 0;
}

function win_review_seed(_i) {
    var _slot=win_slot(_i);
    _slot.occupied=true;
    _slot.date=win_file_date();
    _slot.cash=2530+_i*1037;
    _slot.seconds=4002+_i*2061;
    _slot.found[0]=true;
    _slot.talismans=1;
    _slot.destination="level_0";
    for (var _j=0;_j<4;++_j) _slot.levels[_j].unlocked=true;
    _slot.levels[3].record=8520+_i*1130;
    show_debug_message("SAVE "+string(_i)+" "+string(director_save(_slot)));
}

function win_review_capture() {
    if(global.win_review_mode=="film" && (win.review_phase==1 || win.review_phase==2) && win.wait>0 && (win.review_phase==1 || win.wait<=21) && ++win.record_frame mod 2==0)
        screen_save("review-film-"+string(win.record_frame div 2)+".png");
    if(win.snap!="") {
        // Screen captures cannot include a hardware cursor. Check both
        // runner cursor paths after all input and drawing events have run.
        if (cursor_sprite != -1 || window_get_cursor() != cr_none) {
            show_debug_message("WIN_ERROR duplicate cursor " + win.snap
                + " sprite=" + string(cursor_sprite) + " os=" + string(window_get_cursor()));
        }
        show_debug_message("WIN_CAPTURE "+win.snap+" "+room_get_name(room)+" "+win.page+" "+win.modal+" "+string(window_get_width())+"x"+string(window_get_height()));
        show_debug_message("WIN_DISPLAY fullscreen="+string(window_get_fullscreen())
            +" desktop="+string(display_get_width())+"x"+string(display_get_height())
            +" surface="+string(surface_get_width(application_surface))+"x"+string(surface_get_height(application_surface))
            +" gui="+string(display_get_gui_width())+"x"+string(display_get_gui_height()));
        screen_save("review-"+win.snap+".png");
        win.snap="";
    }
}

/// Exercise real room transitions with isolated review files. No keyboard
/// or controller state is injected into the user's OS.
function win_review_route() {
    var _phase=win.review_phase;
    if (_phase==0) {
        if (win.frame<32) return;
        if (win_slot(1).occupied) win_slot_delete(1);
        if (!win_slot_start(1)) {show_debug_message("WIN_ERROR route file");game_end();return;}
        win.review_phase++;
        return;
    }
    if (o_master.gameplay_loading_active || o_master.screen_fade_alpha>0) return;
    if (_phase==4) {
        if (global.game_state!=GameState.dialogue || !instance_number(o_anchor_dialogue)) return;
        if (++win.wait<35) return;
        game_pause();
        win.review_phase++;
        win.wait=0;
        return;
    }
    if (_phase==5) {
        if (win.page!="pause") return;
        if (++win.wait==18) {
            win.warmup=o_anchor_dialogue.presence_dialogue_frame;
            win.snap="dialoguepause";
            win.focus=2;
            win_activate();
        }
        if (win.wait==18) {win.wait=0;win.review_phase++;}
        return;
    }
    if (_phase==6) {
        if (++win.wait<24) return;
        if (win.page!="settings" || o_anchor_dialogue.presence_dialogue_frame!=win.warmup) {
            show_debug_message("WIN_ERROR dialogue moved under settings");game_end();return;
        }
        win_back();win.focus=0;win_activate();
        win.review_phase++;win.wait=0;return;
    }
    if (_phase==7) {
        if (global.game_state!=GameState.dialogue || ++win.wait<16) return;
        win.snap="dialogueresumed";
        game_state_set_target(GameState.play);
        win.review_phase++;win.wait=0;return;
    }
    if (global.game_state!=GameState.play || ++win.wait<35) return;
    win.wait=0;
    var _rooms=[noone,r_opening_cutscene,r_tutorial,r_game_level_presence,
        noone,noone,noone,noone,r_game_level_presence,r_game_level_1,
        r_game_level_0_bonus_a,r_game_level_1,r_game_level_0_bonus_b,r_game_level_1,
        r_game_level_presence,r_game_level_2,r_game_level_1_bonus_a,r_game_level_2,
        r_game_level_1_bonus_b,r_game_level_2];
    var _saved=director_load(1);
    show_debug_message("ROUTE "+string(_phase)+" "+room_get_name(room)+" "+_saved.destination);
    if (room!=_rooms[_phase] || _saved.destination!=level_select_get_data(win_owning_room()).id) {
        show_debug_message("WIN_ERROR incorrect route");game_end();return;
    }
    switch (_phase) {
        case 3: game_state_set_target(GameState.dialogue);break;
        case 9:
            win.warmup=instance_number(o_life);
            if (!win.warmup || !instance_number(o_checkpoint)) {show_debug_message("WIN_ERROR missing placements");game_end();return;}
            with(instance_find(o_life,0)) instance_destroy();
            with(instance_find(o_checkpoint,0)) checkpoint_active=true;
            bonus_room_transition(r_game_level_0_bonus_a);
            break;
        case 10:
            o_director.talisman_found[1]=true;
            bonus_room_exit_to_origin();
            break;
        case 11:
            var _active=false;
            with(o_checkpoint) if(checkpoint_active) _active=true;
            if (!_active || instance_number(o_life)!=win.warmup-1) {show_debug_message("WIN_ERROR bonus progress");game_end();return;}
            if (!win_bonus_cleared(r_game_level_0_bonus_a)) {show_debug_message("WIN_ERROR cleared door");game_end();return;}
            bonus_room_transition(r_game_level_0_bonus_b);
            break;
        case 12:
            o_director.resource[Resource.winbo_lives][Team.player]=2;
            win_respawn_locally();
            break;
        case 15:
            if (array_length(win_level_info().talismans)!=0) {show_debug_message("WIN_ERROR unattainable talismans");game_end();return;}
            bonus_room_transition(r_game_level_1_bonus_a);
            break;
        case 16: case 18: bonus_room_exit_to_origin();break;
        case 17: bonus_room_transition(r_game_level_1_bonus_b);break;
        case 19:
            if (_saved.found[1] && win_files_leave() && win_slot_delete(1)) show_debug_message("ROUTE PASS");
            else show_debug_message("WIN_ERROR final route record");
            game_end();
            return;
        default: level_select_apply_transition(level_select_build_transition(room),false);break;
    }
    win.review_phase++;
}

/// Capture the menu revisions using isolated review slots and preferences.
function win_review_feedback(_t) {
    switch (_t) {
        case 20: win_page("credits"); break;
        case 45: win.snap="creditstop"; break;
        case 46: win.credit_target=454; global.win_scale=0.85; break;
        case 85: win.snap="creditsbottom"; break;
        case 86:
            win_options_preview();win_page("settings");win_tab(1);
            win_options_change(1,1,global.win_edit.video[3]>50?-1:1);
            break;
        case 88: win_back();break;
        case 107: win.snap="pending";break;
        case 108: win_back();break;
        case 112: win.tab_hover[0]=1;win.snap="edited";break;
        case 113: win_settings_move(0,-1);win_activate();break;
        case 135:
            if (win_options_dirty() || win.page!="settings" || win.focus!=0) show_debug_message("WIN_ERROR apply");
            win.snap="applied";break;
        case 136: win_tab(3);win.pad=false;win.input_pinned=true;break;
        case 149: win.snap="keyboard";break;
        case 150:
            win.pad=true;win.focus=4;
            global.win_edit.video[2]=2;win_options_preview();break;
        case 161: win.snap="bindings";break;
        case 162:
            win_options_cancel();win_page("files");
            for (var _i=0; _i<3; ++_i) if (win_slot(_i).occupied) win_slot_delete(_i);
            break;
        case 188: win.snap="blank";break;
        case 189: win_activate();break;
        case 209: win.snap="newfile";break;
        case 210:
            win_back();
            if (win_slot(0).occupied) show_debug_message("WIN_ERROR unexpected creation");
            var _intro=win_slot(0);
            _intro.occupied=true;
            break;
        case 213: win.snap="introfile"; break;
        case 214:
            win_review_seed(0);
            win_review_seed(1);
            var _second=win_slot(1);
            _second.destination="level_1";
            _second.levels[4].unlocked=true;
            win_review_seed(2);
            var _third=win_slot(2);
            _third.levels[4].completed=true;
            _third.spares=99;
            _third.found=array_create(o_director.talisman_count,true);
            _third.talismans=o_director.talisman_count;
            break;
        case 235: win.snap="progress"; break;
        case 236: win.focus=0;win_activate();win_choose();break;
    }
    if (global.game_state==GameState.play && !o_master.gameplay_loading_active && o_master.screen_fade_alpha==0) {
        if (++win.wait==42) win.snap="scorebar";
        if (win.wait==48) {show_debug_message("FEEDBACK PASS");game_end();}
    }
}
