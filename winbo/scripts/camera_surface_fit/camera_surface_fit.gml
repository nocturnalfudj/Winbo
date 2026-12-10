/// @function camera_surface_fit
/// @summary Return a surface of exactly the given size, creating or resizing it as needed.
/// @description Camera VFX surfaces follow the application surface. A resolution or
///   window change resizes them in place instead of leaving them at the old size.
/// @param {Id.Surface} _surface Current surface, or -1/noone when none exists.
/// @param {real} _width Required width in pixels.
/// @param {real} _height Required height in pixels.
/// @returns {Id.Surface} A surface of the required size.
function camera_surface_fit(_surface, _width, _height) {
	if(!surface_exists(_surface)){
		return surface_create(_width, _height);
	}
	
	if(surface_get_width(_surface) != _width || surface_get_height(_surface) != _height){
		surface_resize(_surface, _width, _height);
	}
	
	return _surface;
}
