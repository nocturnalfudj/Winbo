// "Talisman Got" sequence. Created by pickup_collect_talisman with talisman_id
// already set; it owns the frozen cutscene state until the room changes.
enum TalismanGotPhase{
	fade_to_white,
	play,
	exit_to_door,
	exit_in_place
}

#macro TALISMAN_GOT_FPS 30
#macro TALISMAN_GOT_FADE_TIME (SECOND * 0.9)
// Andy's talisman sequences start on frame 17 of the background video and loop 112-193.
#macro TALISMAN_GOT_FIRST_FRAME 17
#macro TALISMAN_GOT_LOOP_START 112
#macro TALISMAN_GOT_LOOP_END 193
// The background loops from the end of its first sparkle set (frame 101, a keyframe) to its last frame.
#macro TALISMAN_GOT_VIDEO_LOOP_MS (101 * 1000 / TALISMAN_GOT_FPS)
// Frames 0-71 are pure white and 72-77 fade to the background. Once the loop has been reached, any position before
// the loop point means the decoder wrapped onto that opening and must not be shown.
#macro TALISMAN_GOT_VIDEO_WRAP_MS (TALISMAN_GOT_VIDEO_LOOP_MS - 100)
// Re-issue a loop seek the decoder has not honoured after this long.
#macro TALISMAN_GOT_VIDEO_SEEK_RETRY_TIME (SECOND * 1)
// Average colour of the looping background, used only if the cached frame surface is lost.
#macro TALISMAN_GOT_VIDEO_LOOP_COLOUR make_colour_rgb(112, 27, 142)
#macro TALISMAN_GOT_VIDEO_PATH "video/talisman_got_bg.mp4"

talisman_sprites = [
	spr_talisman_got_0, spr_talisman_got_1, spr_talisman_got_2, spr_talisman_got_3,
	spr_talisman_got_4, spr_talisman_got_5, spr_talisman_got_6, spr_talisman_got_7,
	spr_talisman_got_8, spr_talisman_got_9, spr_talisman_got_10, spr_talisman_got_11,
	spr_talisman_got_12, spr_talisman_got_13
];
talisman_sprite = talisman_sprites[talisman_id];
texture_group = "talisman_got_" + string(talisman_id);

phase = TalismanGotPhase.fade_to_white;
fade_time = 0;
video_opened = false;
video_started = false;
video_loop_reached = false;
video_seek_pending = false;
video_seek_time = 0;
video_loop_margin_ms = 300;
// Last good background frame, redrawn whenever the decoder has no frame to give.
video_cache_surface = -1;
play_time = 0;
video_chroma_sampler = shader_get_sampler_index(sh_video_yuv, "v_chroma");
