/// @function camera_zoom_set_dimensions
/// @summary Update view size variables based on current zoom factors.
/// @returns {void} No return value.
function camera_zoom_set_dimensions() {
	zoom_resultant = zoom_anchor.current * zoom_relative.current;

	width = width_ini * zoom_resultant * image_xscale;
	height = height_ini * zoom_resultant * image_yscale;
	width_half = width/2;
	height_half = height/2;
	camera_set_view_size(view_camera[0],width,height);

	var _clamp_top_y = (room == r_game_level_presence) ? 1840 : 0;
	position_clamp_min.Set(width_half, _clamp_top_y + height_half);
	position_clamp_max.Set(room_width - width_half, room_height - height_half);
	if(position_clamp_min.x > position_clamp_max.x){
		var _mid_x = room_width * 0.5;
		position_clamp_min.x = _mid_x;
		position_clamp_max.x = _mid_x;
	}
	if(position_clamp_min.y > position_clamp_max.y){
		var _mid_y = (_clamp_top_y + room_height) * 0.5;
		position_clamp_min.y = _mid_y;
		position_clamp_max.y = _mid_y;
	}
}