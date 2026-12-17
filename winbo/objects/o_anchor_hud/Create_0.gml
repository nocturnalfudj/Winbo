event_inherited();
ui_group_set(UIGroup.hud, id);

// Keep the anchor's exit transform in sync with the other UI groups.
var _anchor = transform[TransformType.anchor];
transform_set(_anchor, TransformValue.alpha, 1, false);
transform_set(_anchor, TransformValue.xscale, 1, false);
transform_set(_anchor, TransformValue.yscale, 1, false);
transform_system_update();
state_script[UIState.destroy][UIStateStage.main] = anchor_hud_destroy_main;

// The GUI pass draws a single composition in 1080p design coordinates.
hud_fx = win_hud_create();
hud_shape = shader_get_uniform(sh_win_hud_damage, "u_shape");

// Scale used by the standalone poster resources in the project.
#macro UI_HUD_SCALE 0.75
