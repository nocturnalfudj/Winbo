// Inherit the parent event
event_inherited();

//UI Group
ui_group_set(UIGroup.pause,id);

state_script[UIState.destroy][UIStateStage.main] = anchor_pause_destroy_main;
