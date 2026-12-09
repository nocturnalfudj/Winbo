if(video_opened) video_close();
if(surface_exists(video_cache_surface)) surface_free(video_cache_surface);
texturegroup_unload_ags(texture_group, true);
