var _dt = global.delta_time_factor;

var _should_show = (
	(tutorial_phase == DiveSpringTutorialPhase.prompt_dive)
	|| (tutorial_phase == DiveSpringTutorialPhase.prompt_jump)
) && (global.game_state == GameState.play) && o_input.tutorial_prompts;

var _target_alpha = _should_show ? 1 : 0;
if(overlay_alpha < _target_alpha) {
	overlay_alpha = min(_target_alpha, overlay_alpha + overlay_fade_speed * _dt);
}
else if(overlay_alpha > _target_alpha) {
	overlay_alpha = max(_target_alpha, overlay_alpha - overlay_fade_speed * _dt);
}

if((tutorial_phase == DiveSpringTutorialPhase.prompt_jump)
&& !fail_hint_visible
&& (global.game_state == GameState.play)) {
	fail_hint_timer = max(0, fail_hint_timer - _dt);
	if(fail_hint_timer <= 0) {
		fail_hint_visible = true;
	}
}

var _jump_target = ((tutorial_phase == DiveSpringTutorialPhase.prompt_jump)
	|| (tutorial_phase == DiveSpringTutorialPhase.complete)) ? 1 : 0;
if(jump_line_alpha < _jump_target) {
	jump_line_alpha = min(_jump_target, jump_line_alpha + overlay_fade_speed * _dt);
}

var _fail_target = (_jump_target > 0 && fail_hint_visible) ? 1 : 0;
if(fail_line_alpha < _fail_target) {
	fail_line_alpha = min(_fail_target, fail_line_alpha + overlay_fade_speed * _dt);
}
