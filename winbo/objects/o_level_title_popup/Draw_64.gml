if(title_delay_countdown > 0) exit;
var _w = display_get_gui_width(), _h = display_get_gui_height();
var _scale = min(_w / 1920, _h / 1080);
draw_sprite_ext(
	spr_level_title_deforest_station,
	min(floor(title_frame),title_frame_count - 1),
	(_w - 1920 * _scale) * 0.5,
	(_h - 1080 * _scale) * 0.5,
	_scale,
	_scale,
	0,
	c_white,
	1
);
