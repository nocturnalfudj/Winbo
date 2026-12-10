/// director_room_draw_suspend()
/// @summary Stop the outgoing room drawing while a transition holds the screen black.
/// @description Texture groups the next room does not need are unloaded before the
///   next room's groups load, so the outgoing room must not draw anything from them:
///   a draw call on an unloaded dynamic group loads it straight back. Room layers and
///   room instances are hidden, and o_director skips its environment and depth passes.
///   Persistent instances keep drawing (the fade overlay lives on o_camera). The room
///   change that follows discards every change made here.
/// @returns {void}
function director_room_draw_suspend() {
	with(o_director){
		room_draw_suspended = true;
	}

	var _layers;
	_layers = layer_get_all();
	for(var _i = 0; _i < array_length(_layers); _i++){
		var _layer_id;
		_layer_id = _layers[_i];

		var _elements;
		_elements = layer_get_all_elements(_layer_id);

		var _holds_persistent;
		_holds_persistent = false;
		for(var _j = 0; _j < array_length(_elements); _j++){
			if(layer_get_element_type(_elements[_j]) == layerelementtype_instance){
				// Deactivated UI instances cannot be read and do not draw.
				var _instance;
				_instance = layer_instance_get_instance(_elements[_j]);
				if(instance_exists(_instance) && _instance.persistent){
					_holds_persistent = true;
					break;
				}
			}
		}

		if(!_holds_persistent){
			layer_set_visible(_layer_id, false);
		}
	}

	with(all){
		if(!persistent){
			visible = false;
		}
	}
}
