/// @function camera_vfx_surfaces_free
/// @summary Free every camera VFX surface. Each is recreated at the current size on its next use.
/// @description Call from o_camera (resolution change, Clean Up).
/// @returns {void}
function camera_vfx_surfaces_free() {
	if(surface_exists(lighting_bloom_surface)){
		surface_free(lighting_bloom_surface);
	}
	lighting_bloom_surface = -1;
	
	if(surface_exists(lighting_lights_surface)){
		surface_free(lighting_lights_surface);
	}
	lighting_lights_surface = -1;
	
	if(surface_exists(lighting_darkness_surface)){
		surface_free(lighting_darkness_surface);
	}
	lighting_darkness_surface = -1;
	
	if(surface_exists(glitch_surface)){
		surface_free(glitch_surface);
	}
	glitch_surface = noone;
	
	if(surface_exists(gui_surface)){
		surface_free(gui_surface);
	}
	gui_surface = noone;
	
	if(surface_exists(gif_surface)){
		surface_free(gif_surface);
	}
	gif_surface = noone;
}
