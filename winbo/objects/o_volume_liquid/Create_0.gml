// Inherit the parent event
event_inherited();

#region Camera Visible
	camera_visible = true;
	camera_visible_buffer = 50;
#endregion

//Gravity
gravity_factor = 0.75;

// Two window-sized surfaces: the captured scene and the wave mask. Every pass
// clips against the mask in its shader and draws straight to the target, so
// no intermediate composite surfaces are filled or allocated.
underwater_surface = -1;
water_mask_surface = -1;

//Reflection
reflection_enable = true;
reflection_alpha = 0.2;
reflection_fade_depth = 128;

//Texture
// Sprite frame tiled as the liquid texture. A liquid can keep another frame
// for the room editor, where instances draw their image_index.
image_speed = 0;
liquid_texture_frame = 0;
texture_x = 0;
texture_y = 0;
texture_x_speed = 1;
texture_y_speed = -1;

// Wave (wavy top parameters)
wave_amp_px = 4;
wave_len_px = 500;
wave_speed = 0.01;
wave_edge_power = 0.5;
wave_segment_px = 8;
wave_phase = 0;

// Wave simulation
wave_sim_enable = true;

// Simulation params
wave_tension = 1;       // Laplacian spring factor
wave_damping = 0.95;       // slightly lower for faster settle (0..1)

// Safety clamps (only velocity now)
wave_vel_max = 8000;

// Surface dimension cache (optimization to prevent unnecessary resizing)
cached_surf_w = -1;
cached_surf_h = -1;
render_scale = 1;
render_height_buffer = 0;
render_capture_top = 0;
// Room-space origin of the window of the body that the surfaces cover this frame.
render_left = 0;
render_top = 0;
// Surface-pixel rectangle of that window that is on screen; passes fill only this.
render_clip_x = 0;
render_clip_y = 0;
render_clip_w = 0;
render_clip_h = 0;
// Surface-pixel bounds of everything Draw Begin wrote into the wave mask this frame.
// Outside them the mask is transparent, so texture tiles there add nothing.
mask_bounds_left = 0;
mask_bounds_top = 0;
mask_bounds_right = 0;
mask_bounds_bottom = 0;

// One owner for the existing volatile GPU surface checks. A zero size releases
// the surface; Draw Begin updates both surfaces before either draw pass uses them.
liquid_surface_update = function(_surface, _width, _height) {
	if (!surface_exists(_surface)) {
		return (_width > 0 && _height > 0) ? surface_create(_width, _height) : -1;
	}
	if (_width <= 0 || _height <= 0) {
		surface_free(_surface);
		return -1;
	}
	if (surface_get_width(_surface) != _width || surface_get_height(_surface) != _height) {
		surface_resize(_surface, _width, _height);
	}
	return _surface;
};

// Off-screen bodies hold no GPU memory; Draw Begin recreates them on return.
liquid_surfaces_release = function() {
	water_mask_surface = liquid_surface_update(water_mask_surface, 0, 0);
	underwater_surface = liquid_surface_update(underwater_surface, 0, 0);
};

// The water texture tiles in room space across the on-screen rectangle only.
// Its shader clips each tile to the wave mask, replacing a masked surface.
liquid_tiles_draw = function(_alpha) {
	var _scale = 1 / render_scale;
	var _tile_width = sprite_get_width(sprite_index) * _scale;
	var _tile_height = sprite_get_height(sprite_index) * _scale;
	var _origin_x = texture_x * _scale;
	var _origin_y = texture_y * _scale;
	var _left = render_left + render_clip_x * _scale;
	var _top = render_top + render_clip_y * _scale;
	var _right = _left + render_clip_w * _scale;
	var _bottom = _top + render_clip_h * _scale;
	var _tile_left = _origin_x + floor((_left - _origin_x) / _tile_width) * _tile_width;
	var _tile_top = _origin_y + floor((_top - _origin_y) / _tile_height) * _tile_height;
	// A tile wholly outside the mask's drawn bounds is multiplied to zero alpha by
	// the shader, so it is skipped. Tiles that are drawn keep the crop above, so
	// the result is unchanged. The pad covers a filtered mask sample one texel out.
	var _mask_pad = 2;
	var _mask_left = render_left + (mask_bounds_left - _mask_pad) * _scale;
	var _mask_top = render_top + (mask_bounds_top - _mask_pad) * _scale;
	var _mask_right = render_left + (mask_bounds_right + _mask_pad) * _scale;
	var _mask_bottom = render_top + (mask_bounds_bottom + _mask_pad) * _scale;
	if(mask_bounds_right <= mask_bounds_left || mask_bounds_bottom <= mask_bounds_top) return;
	shader_set(sh_liquid_mask_tile);
	texture_set_stage(mask_tile_sampler_mask, surface_get_texture(water_mask_surface));
	shader_set_uniform_f(mask_tile_uniform_frame, render_left, render_top,
		render_scale / cached_surf_w, render_scale / cached_surf_h);
	for(var _tile_y = _tile_top; _tile_y < _bottom; _tile_y += _tile_height){
		if(_tile_y + _tile_height <= _mask_top || _tile_y >= _mask_bottom) continue;
		var _y0 = max(_tile_y, _top);
		var _y1 = min(_tile_y + _tile_height, _bottom);
		for(var _tile_x = _tile_left; _tile_x < _right; _tile_x += _tile_width){
			if(_tile_x + _tile_width <= _mask_left || _tile_x >= _mask_right) continue;
			// Outside the mask its edge texel can still be opaque. Crop the tile
			// itself so that texel cannot stretch water past a wall or floor.
			var _x0 = max(_tile_x, _left);
			var _x1 = min(_tile_x + _tile_width, _right);
			draw_sprite_part_ext(sprite_index, liquid_texture_frame,
				(_x0 - _tile_x) * render_scale, (_y0 - _tile_y) * render_scale,
				(_x1 - _x0) * render_scale, (_y1 - _y0) * render_scale,
				_x0, _y0, _scale, _scale, c_white, _alpha);
		}
	}
	shader_reset();
};

// Unavailable scene pixels must stay transparent. Copying beyond the application
// surface can stretch its edge pixels into the water when the camera moves.
liquid_scene_capture = function() {
	var _camera = view_camera[0];
	var _source_x = floor((render_left - camera_get_view_x(_camera)) * render_scale);
	var _source_y = floor((render_top - camera_get_view_y(_camera)) * render_scale);
	var _copy_x = max(0, _source_x);
	var _copy_y = max(0, _source_y);
	var _destination_x = _copy_x - _source_x;
	var _destination_y = _copy_y - _source_y;
	render_capture_top = _destination_y / cached_surf_h;
	var _copy_width = min(cached_surf_w - _destination_x, surface_get_width(application_surface) - _copy_x);
	var _copy_height = min(cached_surf_h - _destination_y, surface_get_height(application_surface) - _copy_y);

	// A copy that fills the whole surface replaces every pixel, alpha included,
	// so the clear is only needed when part of the surface stays uncovered.
	var _copy_covers_surface = _destination_x == 0 && _destination_y == 0
		&& _copy_width == cached_surf_w && _copy_height == cached_surf_h;
	if (!_copy_covers_surface) {
		surface_set_target(underwater_surface);
		draw_clear_alpha(c_black, 0);
		surface_reset_target();
	}
	if (_copy_width > 0 && _copy_height > 0) {
		surface_copy_part(underwater_surface, _destination_x, _destination_y,
			application_surface, _copy_x, _copy_y, _copy_width, _copy_height);
	}
};

ambient_bubbles_enable = false;
ambient_bubbles_countdown = random_range(SECOND * 0.6, SECOND * 1.4);

// Surface effects are configured before any drawing or contact checks.
splash_colour = make_colour_rgb(129, 196, 253);
submerged_ripple_time = 0;
submerged_ripple_strength = 4;
submerged_ripple_uniform_time = shader_get_uniform(sh_liquid_ripple, "u_time");
submerged_ripple_uniform_texel = shader_get_uniform(sh_liquid_ripple, "u_texel");
submerged_ripple_uniform_strength = shader_get_uniform(sh_liquid_ripple, "u_strength");
submerged_ripple_uniform_fade_top = shader_get_uniform(sh_liquid_ripple, "u_fade_top");
submerged_ripple_uniform_reflection_depth = shader_get_uniform(sh_liquid_ripple, "u_reflection_depth");
submerged_ripple_uniform_body_frame = shader_get_uniform(sh_liquid_ripple, "u_body_frame");
submerged_ripple_uniform_mask_mode = shader_get_uniform(sh_liquid_ripple, "u_mask_mode");
submerged_ripple_sampler_mask = shader_get_sampler_index(sh_liquid_ripple, "u_mask");
mask_tile_uniform_frame = shader_get_uniform(sh_liquid_mask_tile, "u_mask_frame");
mask_tile_sampler_mask = shader_get_sampler_index(sh_liquid_mask_tile, "u_mask");

// A complete standalone body is safe during Create. Room Start connects the
// room's volumes after every instance has initialized its liquid settings.
liquid_shape_parts = [];
volume_liquid_wave_setup();
