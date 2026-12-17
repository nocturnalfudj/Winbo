var _gui_width = display_get_gui_width();
var _gui_height = display_get_gui_height();
var _scale = max(_gui_width / 1920, _gui_height / 1080);

if(phase == TalismanGotPhase.fade_to_white){
	draw_set_colour(c_white);
	draw_set_alpha(fade_time / TALISMAN_GOT_FADE_TIME);
	draw_rectangle(0, 0, _gui_width, _gui_height, false);
	draw_set_alpha(1);
	exit;
}

// While a loop seek is in flight, or the decoder has wrapped onto the white opening,
// its frames must not reach the screen: the cached frame stands in until the loop resumes.
var _hold_frame = video_seek_pending
	|| (video_loop_reached && (video_get_position() < TALISMAN_GOT_VIDEO_WRAP_MS));

// Call video_draw() while preparing as well as playing so the decoder always advances.
if(video_opened && (video_get_status() != video_status_closed)){
	var _video = video_draw();
	if((_video[0] == 0) && !_hold_frame){
		var _cache_width = max(1, _gui_width);
		var _cache_height = max(1, _gui_height);
		if(surface_exists(video_cache_surface)
		&& ((surface_get_width(video_cache_surface) != _cache_width) || (surface_get_height(video_cache_surface) != _cache_height))){
			surface_free(video_cache_surface);
		}
		if(!surface_exists(video_cache_surface)){
			video_cache_surface = surface_create(_cache_width, _cache_height);
		}

		surface_set_target(video_cache_surface);
		gpu_set_blendenable(false);
		if(video_get_format() == video_format_rgba){
			draw_surface_stretched(_video[1], 0, 0, _cache_width, _cache_height);
		}
		else{
			shader_set(sh_video_yuv);
			texture_set_stage(video_chroma_sampler, surface_get_texture(_video[2]));
			draw_surface_stretched(_video[1], 0, 0, _cache_width, _cache_height);
			shader_reset();
		}
		gpu_set_blendenable(true);
		surface_reset_target();
	}
}

if(surface_exists(video_cache_surface)){
	draw_surface_stretched(video_cache_surface, (_gui_width-1920*_scale)*0.5,
		(_gui_height-1080*_scale)*0.5, 1920*_scale, 1080*_scale);
}
else{
	// Hold white until the decoder hands over its first frame (the video opens on white).
	// If the cache surface is lost after the loop starts, hold the loop's colour instead.
	draw_set_colour(video_loop_reached ? TALISMAN_GOT_VIDEO_LOOP_COLOUR : c_white);
	draw_rectangle(0, 0, _gui_width, _gui_height, false);
	if(!video_started) exit;
}

// The talisman frames share the video's 3840x2160 framing at half resolution.
var _frame = floor(play_time * TALISMAN_GOT_FPS / SECOND);
if(_frame < TALISMAN_GOT_FIRST_FRAME) exit;
if(_frame > TALISMAN_GOT_LOOP_END){
	_frame = TALISMAN_GOT_LOOP_START + ((_frame - TALISMAN_GOT_LOOP_START) mod (TALISMAN_GOT_LOOP_END + 1 - TALISMAN_GOT_LOOP_START));
}
draw_sprite_ext(talisman_sprite, _frame - TALISMAN_GOT_FIRST_FRAME, _gui_width * 0.5, _gui_height * 0.5,
	_scale, _scale, 0, c_white, 1);
