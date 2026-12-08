enum DiveSpringTutorialPhase {
	waiting_for_dialogue,
	prompt_dive,
	prompt_jump,
	complete
}

tutorial_phase = DiveSpringTutorialPhase.waiting_for_dialogue;
overlay_alpha = 0;
jump_line_alpha = 0;
fail_line_alpha = 0;
overlay_fade_speed = 1 / (0.25 * SECOND);

success_count = 0;
success_target = 3;

fail_hint_delay = 5 * SECOND;
fail_hint_timer = 0;
fail_hint_visible = false;

prompt_font = fnt_default_30;
counter_font = fnt_default_42;

dive_spring_tutorial_on_dialogue_complete = function() {
	if(tutorial_phase == DiveSpringTutorialPhase.waiting_for_dialogue) {
		tutorial_phase = DiveSpringTutorialPhase.prompt_dive;
	}
};

dive_spring_tutorial_on_dive_started = function() {
	if(tutorial_phase == DiveSpringTutorialPhase.prompt_dive) {
		tutorial_phase = DiveSpringTutorialPhase.prompt_jump;
		fail_hint_timer = fail_hint_delay;
		fail_hint_visible = false;
	}
};

dive_spring_tutorial_on_jump_succeeded = function() {
	if(tutorial_phase == DiveSpringTutorialPhase.prompt_dive) {
		tutorial_phase = DiveSpringTutorialPhase.prompt_jump;
		fail_hint_timer = fail_hint_delay;
		fail_hint_visible = false;
	}

	if(tutorial_phase == DiveSpringTutorialPhase.prompt_jump) {
		success_count = min(success_count + 1, success_target);
		if(success_count >= success_target) {
			tutorial_phase = DiveSpringTutorialPhase.complete;
		}
	}
};

dive_spring_tutorial_measure_prompt_line = function(_prefix, _key_sprite, _suffix, _scale) {
	draw_set_font(prompt_font);
	var _line_h = string_height("M") * _scale;
	var _icon_size = _line_h * 1.15;
	var _icon_pad = 8 * _scale;
	var _prefix_w = string_width(_prefix) * _scale;
	var _suffix_w = string_width(_suffix) * _scale;
	return _prefix_w + _icon_pad + _icon_size + _icon_pad + _suffix_w;
};

dive_spring_tutorial_draw_prompt_line = function(_center_x, _center_y, _prefix, _key_sprite, _suffix, _scale, _alpha) {
	draw_set_font(prompt_font);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);

	var _line_h = string_height("M") * _scale;
	var _icon_size = _line_h * 1.15;
	var _icon_pad = 8 * _scale;
	var _prefix_w = string_width(_prefix) * _scale;
	var _suffix_w = string_width(_suffix) * _scale;
	var _total_w = _prefix_w + _icon_pad + _icon_size + _icon_pad + _suffix_w;

	var _cursor_x = _center_x - _total_w * 0.5;
	var _shadow = 2 * _scale;

	// Prefix text
	draw_set_alpha(_alpha * 0.75);
	draw_set_colour(c_black);
	draw_text_transformed(_cursor_x + _shadow, _center_y + _shadow, _prefix, _scale, _scale, 0);
	draw_set_alpha(_alpha);
	draw_set_colour(c_white);
	draw_text_transformed(_cursor_x, _center_y, _prefix, _scale, _scale, 0);
	_cursor_x += _prefix_w + _icon_pad;

	// Inline arrow key sprite
	var _icon_scale = _icon_size / max(1, sprite_get_height(_key_sprite));
	draw_sprite_ext(_key_sprite, 0, _cursor_x + _icon_size * 0.5, _center_y, _icon_scale, _icon_scale, 0, c_white, _alpha);
	_cursor_x += _icon_size + _icon_pad;

	// Suffix text
	draw_set_alpha(_alpha * 0.75);
	draw_set_colour(c_black);
	draw_text_transformed(_cursor_x + _shadow, _center_y + _shadow, _suffix, _scale, _scale, 0);
	draw_set_alpha(_alpha);
	draw_set_colour(c_white);
	draw_text_transformed(_cursor_x, _center_y, _suffix, _scale, _scale, 0);
};
