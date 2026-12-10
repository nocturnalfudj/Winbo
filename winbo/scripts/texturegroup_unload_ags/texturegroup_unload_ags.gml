/// @function texturegroup_unload_ags
/// @summary Flush and unload a texture group if it is currently loaded.
/// @param {string} _texture_group - Name of the texture group to unload.
/// @param {bool} [_finished_loading=true] - Passed through unchanged; unloading never delays the caller.
function texturegroup_unload_ags(_texture_group,_finished_loading){
	//Assume Loading can Default to True if Not Specified
	_finished_loading ??= true;
	
	//Make Sure Texture Group is a String
	_texture_group = string(_texture_group);
		
	//Get Status
	var _texture_group_status;
	_texture_group_status = texturegroup_get_status(_texture_group);

	// texturegroup_load_ags prefetches, so a resident group normally reports
	// fetched rather than loaded; both hold the group's pages in memory.
	if((_texture_group_status == texturegroup_status_loaded) || (_texture_group_status == texturegroup_status_fetched)){
		// Unloading takes effect immediately, so callers never wait on it. A
		// group something still draws would otherwise reload and stall them.
		texture_flush(_texture_group);
		texturegroup_unload(_texture_group);
		//sdm("texture status - " + _texture_group + " : " +string(texturegroup_get_status(_texture_group)));
	}
	
	return _finished_loading;
}