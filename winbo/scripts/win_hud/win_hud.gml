/// HUD state is local to the room anchor. The current attempt is the last
/// point of health. The other two points are the red orbs.
function win_hud_create() {
	return {
		health: 3, entry: 0, flash: 0, damage: 0, lost_width: 0,
		ejection: [1, 1], refill: [1, 1],
		lives: -1, total: -1, lives_text: "", score_text: "",
		lives_pulse: 0, score_pulse: 0
	};
}

function win_hud_set_health(_h, _hp) {
	var _next = clamp(ceil(_hp), 0, 3);
	var _old = _h.health;
	if (_next == _old) return;

	_h.health = _next;
	if (_next < _old) {
		_h.flash = 1;
		win_rumble(0.13);
	}
	if (_old == 0) _h.flash = 0;
	for (var _i = 0; _i < 2; ++_i) {
		var _threshold = 2 + _i;
		if (_next < _threshold && _old >= _threshold) {
			_h.ejection[_i] = 0;
			_h.refill[_i] = 1;
		} else if (_next >= _threshold && _old < _threshold) {
			_h.refill[_i] = 0;
			_h.ejection[_i] = 1;
		}
	}
}

// Record impacts immediately, including a lethal hit followed by a room freeze.
function win_hud_health(_hp) {
	with (o_anchor_hud) win_hud_set_health(hud_fx, _hp);
}

function win_hud_counters(_h, _attempts, _earned) {
	var _lives = clamp(floor(_attempts) - 1, 0, 99);
	if (_lives != _h.lives) {
		_h.lives_pulse = _h.lives >= 0 ? 1 : 0;
		_h.lives = _lives;
		_h.lives_text = "x" + string(_lives);
	}

	var _total = clamp(floor(_earned), 0, 999999);
	if (_total != _h.total) {
		_h.score_pulse = _h.total >= 0 ? 1 : 0;
		_h.total = _total;
		_h.score_text = string(_total);
		if (_total >= 1000) {
			_h.score_text = string_insert(",", _h.score_text, string_length(_h.score_text) - 2);
		}
	}
}

function win_hud_animate(_h, _dt) {
	_h.entry = min(1, _h.entry + _dt / 0.32);
	_h.flash = max(0, _h.flash - _dt / 0.32);
	_h.lives_pulse = max(0, _h.lives_pulse - _dt / 0.18);
	_h.score_pulse = max(0, _h.score_pulse - _dt / 0.18);
	var _alpha = _h.health == 0 ? 1 : (3 - _h.health) * 0.35;
	var _width = _h.health == 0 ? 236 : (_h.health == 1 ? 136 : (_h.health == 2 ? 64 : 0));
	var _ease = 1 - exp(-22 * _dt);
	_h.damage = lerp(_h.damage, _alpha, _ease);
	_h.lost_width = lerp(_h.lost_width, _width, _ease);
	if (abs(_h.damage - _alpha) < 0.001) _h.damage = _alpha;
	if (abs(_h.lost_width - _width) < 0.1) _h.lost_width = _width;
	for (var _i = 0; _i < 2; ++_i) {
		_h.ejection[_i] = min(1, _h.ejection[_i] + _dt / 0.38);
		_h.refill[_i] = min(1, _h.refill[_i] + _dt / 0.18);
	}
}

function win_hud_step() {
	if (global.game_state != GameState.play && global.game_state != GameState.play_player_hit
		&& global.game_state != GameState.dialogue) return;

	with (o_anchor_hud) {
		// Read the live player so healing pickups, checkpoint respawns and
		// instant deaths all work, even if they bypass normal damage.
		with (o_player) {
			var _dying = state == PlayerState.death || state == PlayerState.destroy;
			win_hud_set_health(other.hud_fx, _dying ? 0 : hp);
		}
		// The director consumes this attempt at respawn. Show its loss at impact.
        var _attempts = o_director.resource[Resource.winbo_lives][Team.player];
        win_hud_counters(hud_fx, _attempts - (hud_fx.health == 0 ? 1 : 0), win_live_score());
		win_hud_animate(hud_fx, global.delta_time_factor / SECOND);
	}
}

// Each axis has a different phase. This never consumes gameplay RNG.
function win_hud_jitter(_amount, _phase) {
	return _amount * 10 * sin(_phase * 2.4 + _amount * (39 + _phase * 1.7));
}

function win_hud_sprite(_sprite, _x, _y, _width, _height, _alpha) {
	draw_sprite_ext(_sprite, 0, _x, _y, _width / sprite_get_width(_sprite),
		_height / sprite_get_height(_sprite), 0, c_white, _alpha);
}

function win_hud_orb(_h, _i, _left, _shake, _alpha) {
	var _cx = _left + 231 + _i * 72 + win_hud_jitter(_shake, 11 + _i * 2);
	var _cy = 120 + win_hud_jitter(_shake, 12 + _i * 2);
	var _progress = _h.refill[_i];
	var _lit = _h.health > _i + 1;
	var _size = 48;
	if (_lit && global.win_motion) _size *= 1 + sin(_progress * pi) * 0.12;

	shader_set(sh_win_hud_damage);
	shader_set_uniform_f(hud_shape, _cx, _cy, 2, _lit ? _progress : 0);
	draw_rectangle(_cx - 33, _cy - 33, _cx + 33, _cy + 33, false);
	var _flight = _h.ejection[_i];
	if (_flight < 1) {
		// White silhouette leaves the slot at 45 degrees while the glow fades.
		var _travel = global.win_motion ? 112 * _flight : 0;
		var _x = _cx + _travel;
		var _y = _cy - _travel;
		shader_set_uniform_f(hud_shape, _x, _y, 3, 1 - _flight * _flight);
		draw_rectangle(_x - 60, _y - 60, _x + 60, _y + 60, false);
	}
	shader_reset();
	if (_lit) {
		win_hud_sprite(spr_win_orb, _cx - _size / 2, _cy - _size / 2, _size, _size, _alpha * _progress);
	}
}

function win_hud_paint() {
	var _h = hud_fx;
	if (_h.entry <= 0 || !layer_get_visible(layer)) return;
	var _old_alpha = draw_get_alpha();
	var _old_colour = draw_get_colour();
	var _fade = image_alpha * (1 - power(1 - _h.entry, 3));
	var _alpha = _old_alpha * _fade;
	var _left = global.win_motion ? -42 * (1 - _fade) : 0;
	var _shake = global.win_motion ? _h.flash : 0;
	var _ink = $260f12;
	var _purple = $3d2226;
	var _muted = $54363a;
	var _gold = $28b6ff;
	var _light = $79deff;
	draw_set_alpha(_alpha);
	draw_set_colour(c_white);

	if (_h.damage > 0) {
		var _centre_y = lerp(-30.5, 12.5, clamp((_h.damage - 0.35) / 0.35, 0, 1));
		shader_set(sh_win_hud_damage);
		shader_set_uniform_f(hud_shape, _left, _centre_y, 0, _h.damage);
		draw_rectangle(_left, 0, _left + 510, 340, false);
		shader_reset();
	}

	// Lives and health. The dark segment grows from the right, one orb at a time.
	var _bar_x = _left + win_hud_jitter(_shake, 1);
	var _bar_y = win_hud_jitter(_shake, 2);
	win_pill(_bar_x + 131, _bar_y + 59, 133, 37, _purple);
	draw_set_colour(_h.health == 0 ? _purple : _gold);
	draw_rectangle(_bar_x + 37, _bar_y + 93, _bar_x + 133, _bar_y + 147, false);
	if (_h.health == 0) {
		draw_set_colour(_muted);
		draw_rectangle(_bar_x + 43, _bar_y + 99, _bar_x + 133, _bar_y + 141, false);
	}
	win_pill(_bar_x + 117, _bar_y + 93, 253, 54, _gold);
	win_pill(_bar_x + 123, _bar_y + 99, 241, 42, _light);
	if (_h.lost_width > 0) {
		var _w = _h.lost_width;
		var _end = _bar_x + 367;
		win_pill(_end - _w - 3, _bar_y + 93, _w + 6, 54, _purple);
		if (_w > 6) win_pill(_end - _w + 3, _bar_y + 99, _w - 6, 42, _muted);
	}

	// The separate label and numeric field keep a fixed origin for all digit counts.
	var _score_x = _left + win_hud_jitter(_shake, 3);
	var _score_y = win_hud_jitter(_shake, 4);
	win_pill(_score_x + 50, _score_y + 189, 320, 54, _gold);
	win_pill(_score_x + 56, _score_y + 195, 308, 42, _light);
	win_pill(_score_x + 50, _score_y + 189, 126, 54, _gold);
	draw_rectangle(_score_x + 37, _score_y + 189, _score_x + 85, _score_y + 243, false);
	win_text(_left + 79 + win_hud_jitter(_shake, 5), 216 + win_hud_jitter(_shake, 6),
		"score:", 25, _ink, fa_left, fa_middle);
	win_text(_left + 197 + win_hud_jitter(_shake, 7), 216 + win_hud_jitter(_shake, 8),
		_h.score_text, 25, merge_colour(_ink, _gold, _h.score_pulse * 0.55), fa_left, fa_middle);

	// The side rail stays fixed even during an impact.
	draw_set_colour(c_white);
	draw_set_alpha(_alpha);
	shader_set(sh_win_hud_damage);
	shader_set_uniform_f(hud_shape, _left, 168, 1, 0);
	draw_rectangle(_left, 8, _left + 110, 328, false);
	shader_reset();

	var _face_x = _left + 79 + win_hud_jitter(_shake, 9);
	var _face_y = 43 + win_hud_jitter(_shake, 10);
	var _grey = _h.health == 0 ? 1 - _h.flash * _h.flash : 0;
	if (_grey < 1) win_hud_sprite(spr_win_face, _face_x, _face_y, 104, 126, _alpha);
	if (_grey > 0) win_hud_sprite(spr_win_dead, _face_x, _face_y, 104, 126, _alpha * _grey);
	win_hud_orb(_h, 0, _left, _shake, _alpha);
	win_hud_orb(_h, 1, _left, _shake, _alpha);

	// Four-pixel outside outline and the six-pixel hard shadow in the design.
	var _x = _left + 192 + win_hud_jitter(_shake, 15);
	var _y = 52 + win_hud_jitter(_shake, 16);
	win_text(_x, _y + 6, _h.lives_text, 40, _purple, fa_left, fa_middle);
	for (var _dir = 0; _dir < 360; _dir += 45) {
		win_text(_x + lengthdir_x(4, _dir), _y + lengthdir_y(4, _dir),
			_h.lives_text, 40, _purple, fa_left, fa_middle);
	}
	win_text(_x, _y, _h.lives_text, 40, merge_colour(c_white, _light, _h.lives_pulse), fa_left, fa_middle);

	draw_set_alpha(_old_alpha);
	draw_set_colour(_old_colour);
}

function win_hud_draw() {
	if (!o_ui.hud_enable) return;
	with (o_anchor_hud) win_hud_paint();
}
