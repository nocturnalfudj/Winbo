function master_game_state_gameover() {
	//First Step of this Game State
	if(!global.game_state_one_step_complete){
		//Reset Countdown
		gameover_countdown = gameover_countdown_max;
	}
	
	//Lerp to Slow Motion
	//time_scale = lerp(time_scale,0.1,0.05);
	
	//Countdown
	if(gameover_countdown > 0){
		gameover_countdown -= global.delta_time_factor;
	}
	
	// The shared UI receives input once the countdown finishes.
}
