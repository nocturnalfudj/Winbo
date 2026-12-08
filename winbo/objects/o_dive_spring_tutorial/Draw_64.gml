if(overlay_alpha <= 0.001) exit;

var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();
var _scale = _gui_h / 1080;
var _alpha = overlay_alpha;

var _line_1_prefix = "Press ";
var _line_1_suffix = " whilst in midair to perform the Dive Spring.";
var _line_2_prefix = "Press ";
var _line_2_suffix = " with the right timing to perform the Dive Spring Jump and gain huge height!";
var _line_3_prefix = "Press ";
var _line_3_suffix = " with the wrong timing to fail miserably.";

// Keep prompt lines clear of the top-left HUD sidebar and top-right counter
// across all aspect ratios without resizing earlier lines when later ones appear.
var _max_line_w_base = max(
	dive_spring_tutorial_measure_prompt_line(_line_1_prefix, Keyboard_Black_Arrow_Down, _line_1_suffix, _scale),
	dive_spring_tutorial_measure_prompt_line(_line_2_prefix, Keyboard_Black_Arrow_Up, _line_2_suffix, _scale),
	dive_spring_tutorial_measure_prompt_line(_line_3_prefix, Keyboard_Black_Arrow_Up, _line_3_suffix, _scale)
);
var _left_margin = 260 * _scale;
var _right_margin = 180 * _scale;
var _available_w = max(320 * _scale, _gui_w - _left_margin - _right_margin);
var _prompt_scale = _scale * min(1, _available_w / max(1, _max_line_w_base));

var _center_x = _left_margin + (_available_w * 0.5);
var _line_spacing = 52 * _prompt_scale;
var _line_1_y = 64 * _scale;

dive_spring_tutorial_draw_prompt_line(
	_center_x,
	_line_1_y,
	_line_1_prefix,
	Keyboard_Black_Arrow_Down,
	_line_1_suffix,
	_prompt_scale,
	_alpha
);

var _jump_alpha = _alpha * jump_line_alpha;
if(_jump_alpha > 0.001) {
	dive_spring_tutorial_draw_prompt_line(
		_center_x,
		_line_1_y + _line_spacing,
		_line_2_prefix,
		Keyboard_Black_Arrow_Up,
		_line_2_suffix,
		_prompt_scale,
		_jump_alpha
	);

	// Top-right corner counter (0/3 .. 3/3)
	var _counter_text = string(success_count) + "/" + string(success_target);
	draw_set_font(counter_font);
	draw_set_halign(fa_right);
	draw_set_valign(fa_middle);
	var _cx = _gui_w - 48 * _scale;
	var _cy = _line_1_y;

	draw_set_alpha(_jump_alpha * 0.75);
	draw_set_colour(c_black);
	draw_text_transformed(_cx + 2 * _scale, _cy + 2 * _scale, _counter_text, _scale, _scale, 0);
	draw_set_alpha(_jump_alpha);
	draw_set_colour(c_white);
	draw_text_transformed(_cx, _cy, _counter_text, _scale, _scale, 0);
}

var _fail_alpha = _alpha * fail_line_alpha;
if(_fail_alpha > 0.001) {
	dive_spring_tutorial_draw_prompt_line(
		_center_x,
		_line_1_y + (_line_spacing * 2),
		_line_3_prefix,
		Keyboard_Black_Arrow_Up,
		_line_3_suffix,
		_prompt_scale,
		_fail_alpha
	);
}

draw_set_alpha(1);
draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
