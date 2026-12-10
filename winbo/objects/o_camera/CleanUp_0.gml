//VFX Surfaces
camera_vfx_surfaces_free();

//Camera
camera_destroy(view_camera[0])
if(DEBUG_CLEANUP) sdm("Camera destroyed. id : " + string(view_camera[0]));
	