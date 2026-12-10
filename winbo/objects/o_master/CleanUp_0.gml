#region Collision Scratch Lists
	ds_list_destroy(global.collision_list_move);
	ds_list_destroy(global.collision_list_support);
	ds_list_destroy(global.collision_list_player_mines);
	ds_list_destroy(global.collision_list_player_hazards);
	ds_list_destroy(global.collision_list_player_surfaces);
	ds_list_destroy(global.collision_list_player_springs);
	ds_list_destroy(global.collision_list_player_ground);
#endregion

#region Save
	var _map;
	_map = save_map;
	if(ds_exists(_map,ds_type_map)){
		ds_map_destroy(_map);
		if(DEBUG_CLEANUP) sdm("Save Map Destroyed : " + string(_map));
	}	
#endregion