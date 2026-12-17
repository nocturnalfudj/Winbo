// Inherit the parent event
event_inherited();

//UI Group
ui_group_set(UIGroup.gameover,id);

state_script[UIState.destroy][UIStateStage.main] = anchor_gameover_destroy_main;
