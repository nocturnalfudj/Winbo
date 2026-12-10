#region Filter Layer Update
	//Apply
	camera_filter_settings_update_layers(true);
#endregion

#region Liquid FX Layers
	//These layer effects filter only the instances placed on their layer. An empty
	//layer would still pay for a full-screen surface and filter pass every frame
	//while adding nothing to the image, so its effect is switched off for the room.
	var _liquid_fx_layers;
	_liquid_fx_layers = ["lyr_water", "lyr_lava"];
	for(var _i = 0; _i < array_length(_liquid_fx_layers); _i++){
		var _liquid_layer_id;
		_liquid_layer_id = layer_get_id(_liquid_fx_layers[_i]);
		if(_liquid_layer_id != -1){
			layer_enable_fx(_liquid_layer_id, array_length(layer_get_all_elements(_liquid_layer_id)) > 0);
		}
	}
#endregion

#region Position & Transform
	x = width_ini_half;
	y = height_ini_half;
	
	var _x,_y;
	_x = x;
	_y = y;
	with(transform[TransformType.anchor]){
		with(value[TransformValue.x]){
			rest = _x;
			current = _x;
		}
		
		with(value[TransformValue.y]){
			rest = _y;
			current = _y;
		}
	}
	
	//Update Stationary Target
	stationary_target.Set(width_ini_half,height_ini_half);

	//Update Camera Position
	camera_view_pos_update();
	
	//Update Camera Dimensions (and room clamp bounds)
	camera_zoom_set_dimensions();
#endregion