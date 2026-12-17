if (os_type == os_macosx && (!global.win_review || global.win_native_review)) win_display_sync_mac();
win_ui_step();
#region GameState Switch
	switch(global.game_state){
		case GameState.boot:
		case GameState.intro:
		break;
		
		case GameState.loading_app:
			////Create Persistent UI if it Doesn't Exist
			//if(instance_number(o_anchor_persistent) == 0){
			//	//Add Persistent UI
			//	ui_anchor_create(o_anchor_persistent,"lyr_menu");
			//}
		break;
		
		case GameState.menu:
		break;

		case GameState.advert:
			//Mouse & Touch Interaction
			ui_mouse_interaction();
			
			//Add Advert
			if(o_master.advert_active)
				ui_anchor_create(o_anchor_advert,"lyr_advert");
		break;
	
		case GameState.start:
			//Remove Menu
			ui_anchor_remove(o_anchor_menu);
			
			//Remove Bars
			ui_bars_hide(o_bar_menu);
			
			//Remove Pause
			ui_anchor_remove(o_anchor_pause);
			
			//Add HUD
			ui_anchor_create(o_anchor_hud,"lyr_hud");
			
			//Add Game
			ui_anchor_create(o_anchor_game,"lyr_pfx_midground");
		break;
		
		case GameState.play:
			ui_game_state_play();
			
			//No HUD
			if(instance_number(o_anchor_hud) <= 0){
				//Add HUD
				ui_anchor_create(o_anchor_hud,"lyr_hud");
			}
			
			//No Game Anchor
			if(instance_number(o_anchor_game) <= 0){
				//Add Game Anchor
				ui_anchor_create(o_anchor_game,"lyr_pfx_midground");
			}
			
			//Remove Dialogue
			ui_anchor_remove(o_anchor_dialogue);
		break;
		
		case GameState.dialogue:
			ui_game_state_play();
			
			//No Dialogue
			if(instance_number(o_anchor_dialogue) <= 0){
				//Add Dialogue
				ui_anchor_create(o_anchor_dialogue,"lyr_hud");
			}
			
		break;
		
		case GameState.gameover:
			//Add Gameover
			ui_anchor_create(o_anchor_gameover,"lyr_hud");
			
			//Remove Pause
			ui_anchor_remove(o_anchor_pause);
			
			//Remove HUD
			ui_anchor_remove(o_anchor_hud);
			
			//Remove Game
			ui_anchor_remove(o_anchor_game);
		break;
	
		case GameState.stop:
			//Add Menu
			ui_anchor_remove(o_anchor_gameover);
			
			//Remove Pause
			ui_anchor_remove(o_anchor_pause);
			
			//Remove HUD
			ui_anchor_remove(o_anchor_hud);
			
			//Remove Game
			ui_anchor_remove(o_anchor_game);
		break;
	
		case GameState.pause:
			// win_ui_step owns all pause and modal input.
		break;
	
		case GameState.level_end_flash:
			// Remove HUD during flash
			ui_anchor_remove(o_anchor_hud);
		break;
	
		case GameState.level_end_celebration:
			// Keep HUD removed, don't add anything yet
		break;
	
		case GameState.level_results:
			// Create results anchor if it doesn't exist
			if(instance_number(o_anchor_results) <= 0){
				ui_anchor_create(o_anchor_results, "lyr_hud");
			}
		break;
	
		case GameState.level_end_fade:
			// Remove results anchor during fade
			ui_anchor_remove(o_anchor_results);
		break;
	}
#endregion

#region HUD Toggle
	if(BUILD_TYPE_DEV && keyboard_check_pressed(vk_f5)){
		hud_enable = !hud_enable;
	}
#endregion

win_hud_step();
if (global.win_review) {
    win_review_step();
    if (win.page!="") { win_measure();win_layout(); }
}
