function game_pause_check() {
    if (o_master.gameplay_loading_active || win.host == GameState.pause) return;
    if (os_paused_pause || win_action_pressed("pause") || (IS_MOBILE && keyboard_check_pressed(vk_backspace))) {
        os_paused_pause = false;
        game_pause();
    }
}
