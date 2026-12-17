//Game State Switch
if (global.game_state != GameState.pause && global.game_state != GameState.os_paused) {
	bg_anim_time_seconds += delta_time / 1000000;
}

if (win_retry_slot >= 0) {
	win_retry_delay -= global.delta_time_factor;
	if (win_retry_delay <= 0) win_save_boundary(win_slot(win_retry_slot));
}

	switch(global.game_state){
		case GameState.start:
			// Startup transitions are orchestrated by o_master while gameplay_loading_active is true.
		break;
	
	case GameState.play:
		#region Player Respawn
			// The transition owns the next spawn, including the fade from a
			// bonus-room death. Do not consume the return point in the old room.
			if (o_master.gameplay_loading_active) break;
			if(instance_number(o_player) <= 0){
				// Check if this is a level transition (don't deduct life)
				if(level_transitioning){
					// Just respawn player without deducting life
					director_spawn_player_all_joined(director_player_spawn_context_for_room_entry(room));
					
					// Reset User Health
					var _hp;
					_hp = PLAYER_HP_MAX_DEFAULT;
					with(o_player){
						hp = _hp;
						with(user){
							hp = _hp;
							alive = true;
						}
					}
					
					// Clear the flag now that player is spawned
					level_transitioning = false;
				}
				// Normal death - deduct life
				else if(resource[Resource.winbo_lives][Team.player] > 1){
					if (!win_respawn_locally()) break;
					// Finish any enemy deaths still animating before consuming the room's list.
					with(o_enemy){
						if(state == EnemyState.death || state == EnemyState.destroy) instance_destroy();
					}
					for(var _i = 0; _i < array_length(defeated_enemy_placements); _i++){
						var _spawn = defeated_enemy_placements[_i];
						instance_create_layer(_spawn.x, _spawn.y, _spawn.layer, _spawn.object, _spawn.transform);
					}
					defeated_enemy_placements = [];
					
					//Respawn Player
					director_spawn_player_all_joined();
		
					//Reset User Health
					var _hp;
					_hp = PLAYER_HP_MAX_DEFAULT;
					with(o_player){
						hp = _hp;
						with(user){
							hp = _hp;
							alive = true;
						}
					}
				}
				//No More Lives
				else{
					//Trigger Gameover
					game_state_set_target(GameState.gameover);
				}
			}
		#endregion
		
		//Increase Level Timer
		if (!level_transitioning) {
			level_timer += global.delta_time_factor / SECOND;
			if (win_active >= 0) win_slots[win_active].seconds += global.delta_time_factor / SECOND;
		}
	break;
	
	case GameState.stop:
		with(o_player){
			state = PlayerState.death;
		}
	break;
}
