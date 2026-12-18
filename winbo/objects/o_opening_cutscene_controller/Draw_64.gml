var _gui_width = display_get_gui_width();
var _gui_height = display_get_gui_height();
var _scale_x = min(_gui_width / 1920, _gui_height / 1080);
var _scale_y = _scale_x;

if(phase == OpeningCutscenePhase.interactive && o_input.tutorial_prompts) {
	var _jump_y = _gui_height * 0.15;
	var _move_y = _gui_height * 0.21;
	draw_set_font(fnt_bahnschrift_32);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	var _centre=_gui_width*0.5;
	var _icon=_centre+(string_width("Press")-string_width("to Jump"))*0.5*_scale_x;
	var _move_x=_centre-(140+string_width("to move Left/Right")*0.75)*0.5*_scale_x;
	var _move=prompt_elapsed>=prompt_move_delay;
	for (var _i=1; _i>=0; --_i) {
		var _offset=3*_scale_x*_i;
		draw_set_colour(_i==1?c_black:c_white);
		draw_text_transformed(_icon-(42+string_width("Press"))*_scale_x+_offset,
			_jump_y+_offset,"Press",_scale_x,_scale_y,0);
		draw_text_transformed(_icon+42*_scale_x+_offset,_jump_y+_offset,"to Jump",_scale_x,_scale_y,0);
		if (_move) {
			draw_text_transformed(_move_x+56*_scale_x+_offset,_move_y+_offset,"/",0.75*_scale_x,0.75*_scale_y,0);
			draw_text_transformed(_move_x+140*_scale_x+_offset,_move_y+_offset,"to move Left/Right",0.75*_scale_x,0.75*_scale_y,0);
		}
	}
	win_prompt_badge(5,_icon,_jump_y,60*_scale_x,1);
	if (_move) {
		win_prompt_badge(2,_move_x+24*_scale_x,_move_y,48*_scale_x,1);
		win_prompt_badge(3,_move_x+98*_scale_x,_move_y,48*_scale_x,1);
	}
	draw_set_valign(fa_top);
}

if(phase == OpeningCutscenePhase.title && title_card_enabled) {
	var _black_alpha = clamp(title_elapsed / title_black_fade_duration,0,1);
	var _title_elapsed = max(0,title_elapsed - title_black_fade_duration);
	var _title_fade_in = clamp(
		_title_elapsed / title_text_fade_in_duration,
		0,
		1
	);
	var _title_fade_in_eased = _title_fade_in * _title_fade_in
		* (3 - 2 * _title_fade_in);
	var _title_fade_out = clamp(
		(title_duration - title_elapsed) / title_text_fade_out_duration,
		0,
		1
	);
	var _title_alpha = min(_title_fade_in_eased,_title_fade_out);
	var _title_scale = min(_scale_x,_scale_y)
		* lerp(1.8,2.25,_title_fade_in_eased);

	draw_set_alpha(_black_alpha);
	draw_set_colour(c_black);
	draw_rectangle(0,0,_gui_width,_gui_height,false);

	draw_set_alpha(_title_alpha);
	draw_set_font(fnt_default_100);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_colour(make_colour_rgb(255,209,63));
	draw_text_transformed(
		_gui_width * 0.5,
		_gui_height * 0.5,
		"WINBO",
		_title_scale,
		_title_scale,
		0
	);

	draw_set_alpha(1);
	draw_set_colour(c_white);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
}
