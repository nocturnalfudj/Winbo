import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { runInNewContext } from "node:vm";

// Run the menu's own state transitions. Mock the runner's device, rendering
// and disk edges so failures can be exercised without touching player saves.
const script = (name) => readFileSync(
  fileURLToPath(new URL(`../scripts/${name}/${name}.gml`, import.meta.url)),
  "utf8",
);
const source = script("win_options");

function runFunctions(ctx, text, filter) {
  const functions = text.split(/(?=^function )/m).filter((part) => filter.test(part));
  runInNewContext(functions.join("\n").replaceAll(" mod ", " % "), ctx);
}

function options() {
  const values = {
    gameplay: [100, 0, 1, 1],
    video: [0, 0, 1, 50, 0, 0],
    mix: [100, 100, 100, 80, 0],
    keys: [87, 83, 65, 68, 16, 87, 69, 88, 27],
    pad: [10, 11, 12, 13, 1, 2, 3, 4, 5],
  };
  const key = new Set(), pad = new Set();
  const control = (key, button) => ({ input: [[key], [button], [key]] });
  const user = {
    user_id: 0,
    input_device: 0,
    gamepad_using: true,
    control: [
      control(87, 10), control(83, 11), control(65, 12), control(68, 13),
      control(87, 2), control(16, 1), control(1, 7), control(69, 3),
      control(70, 3), control(87, 10), control(32, 6),
    ],
  };
  const ctx = {
    key, pad, user,
    global: {
      win_defaults: structuredClone(values),
      win_saved: values,
      win_capture: -1,
      win_pad_keys: [2, 1, 3, 14, 15, 16, 6, 7, 4, 5, 8, 9, 10, 11, 12, 13],
      win_pad_names: ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "View", "Start",
        "LS", "RS", "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right"],
      keyboard_sprite_list: [],
      gamepad_sprite_list: [],
      win_stick: -1,
      win_stick_edge: -1,
      gamepad_device_ui_control: 0,
    },
    o_input: { vibration: true, user: [user], app_control: [control(88, 4), control(27, 5), control(69, 3)] },
    o_camera: { filter_setting: [], resolution_slot_count: 2, resolution: [[1280,720],[1920,1080]],
      resolution_slot_display: 1, resolution_slot_current: 0, resolution_slot_next: 0,
      display_width: 1920, display_height: 1080, borderless: false, fullscreen: false,
      backing_width: 0, backing_height: 0, backing_stable: 0, alarm: [], vsync: 0 },
    o_audio: {},
    Input: { mouse_and_keyboard: 0, gamepad: 1, keyboard: 2 },
    InputProperty: { key: 0 },
    UserControl: { up: 0, down: 1, left: 2, right: 3, jump: 4, dash: 5, attack: 6,
      interact: 7, interact_equip: 8, float: 9, run: 10 },
    AppControl: { pause_stop: 0, pause: 1, pause_continue: 2 },
    IS_MOBILE: false, os_type: 0, os_macosx: 1,
    CameraAlarm: { apply_resolution_current: 0 },
    display_get_width: () => 1920, display_get_height: () => 1080,
    window_get_fullscreen: () => false, window_set_showborder: () => {},
    input_check_keyboard_mouse: (code) => key.has(code),
    input_check_keyboard_mouse_pressed: (code) => key.has(code),
    keyboard_check_pressed: (code) => key.has(code),
    keyboard_check: (code) => key.has(code),
    gamepad_button_check_pressed: (_, code) => pad.has(code),
    gamepad_button_check: (_, code) => pad.has(code),
    input_check_gamepad: (_, code) => pad.has(code),
    get_timer: () => 0,
    array_contains: (arr, value) => arr.includes(value),
    CameraFilter: { brightness: 0 },
    AudioChannel: { sfx: 1, music: 0, ui: 2 },
    RES_W: 0, RES_H: 1, GAMEPAD_DEVICE_MAX: 0,
    noone: -4, mb_left: 1, mb_right: 2, mb_middle: 3,
    gp_face2: 1, gp_face1: 2, gp_face3: 3, gp_select: 4, gp_start: 5,
    gp_padu: 10, gp_padd: 11, gp_padl: 12, gp_padr: 13,
    gp_face4: 14, gp_shoulderl: 15, gp_shoulderr: 16,
    vk_left: 37, vk_up: 38, vk_right: 39, vk_down: 40,
    vk_pageup: 33, vk_pagedown: 34, vk_backspace: 8, vk_tab: 9, vk_delete: 46, vk_escape: 27,
    vk_enter: 13, vk_f1: 112, vk_f12: 123, vk_control: 17, vk_alt: 18,
    variable_clone: structuredClone,
    array_equals: (a, b) => a.length === b.length && a.every((v, i) => b[i] === v),
    vk_shift: 16, vk_space: 32,
    json_stringify: JSON.stringify,
    string: String,
    round: Math.round,
    sign: Math.sign,
    clamp: (v, min, max) => Math.min(max, Math.max(min, v)),
    array_length: (arr) => arr.length,
    ds_list_find_value: (_, index) => index,
    win_pad_is_ps: () => false,
    win_options_store: () => true,
    audio_channel_set_vol: (channel, level) => { ctx.o_audio[channel] = level; },
  };
  runFunctions(ctx, source,
    /^function win_(?:options_(?:open|dirty|preview|cancel|group|defaults|rows|update|set|change|apply)|opt_\w+|bind_\w+|binding_\w+|key_is_mouse|control|pad_shortcut|pad_hint|action_\w+|arrow|display_\w+)\(/
  );
  runFunctions(ctx, script("win_draw"), /^function win_pad_cell\(/);
  ctx.win_options_open();
  ctx.win_options_preview();
  return ctx;
}

test("all four tabs expose the design rows with bounded slider and wrapping selector values", () => {
  const c = options();
  assert.deepEqual([0,1,2,3].map((t) => c.win_options_rows(t).length), [4,6,5,9]);
  assert.deepEqual(Array.from(c.win_options_rows(1), (row) => row.label),
    ["Resolution", "Brightness", "Window mode", "Vsync", "Colour blind mode", "UI Scaling"]);
  assert.deepEqual(Array.from(c.win_options_rows(2), (row) => row.label),
    ["Audio output configuration", "Master volume", "Sound effects volume", "Music volume", "UI / Menus volume"]);
  c.win_options_change(1, 4, -1);
  assert.equal(c.win_options_rows(1)[4].value, "Tritanopia");
  assert.equal(c.o_camera.colour_mode, 3);
  c.win_options_set(1, 1, -1);
  assert.equal(c.o_camera.filter_setting[0], 0.5);
  c.win_options_set(2, 2, 1.4);
  assert.equal(c.o_audio[1], 1);
  c.win_options_change(0, 1, 1);
  assert.equal(c.global.win_motion, false);
  c.win_options_change(1, 5, 1);
  assert.equal(c.global.win_scale, 1.15);
});

test("cancel restores the live mix, per-tab defaults preserve other edits, apply only commits a verified write", () => {
  const c = options();
  c.win_options_set(2, 3, 0.33);
  c.win_options_change(2, 0, 1);
  assert.equal(c.o_audio[0], 0.33);
  assert.equal(c.o_audio.sfx_multiplier, 1.35);
  assert.equal(c.global.win_saved.mix[2], 100);
  c.win_options_cancel();
  assert.equal(c.o_audio[0], 1);
  assert.equal(c.o_audio.sfx_multiplier, 2);
  assert.equal(c.win_options_dirty(), false);
  c.win_options_set(2, 4, 0);
  c.win_options_set(0, 0, 0.55);
  c.win_options_defaults(0);
  assert.equal(c.o_camera.shake_magnitude_factor, 1);
  assert.equal(c.o_audio[2], 0);
  c.win_options_store = () => false;
  assert.equal(c.win_options_apply(), false);
  assert.equal(c.global.win_saved.mix[3], 80);
  assert.equal(c.win_options_dirty(), true);
  c.win_options_store = () => true;
  assert.equal(c.win_options_apply(), true);
  assert.equal(c.global.win_saved.mix[3], 0);
  assert.equal(c.win_options_dirty(), false);
});

test("keys and gamepad bindings reject collisions and reserved keys and restore independently", () => {
  const c = options();
  assert.match(c.win_bind_try(4, false, 65), /Already assigned to Left/);
  assert.equal(c.win_bind_try(6, false, 9), "Reserved input");
  assert.equal(c.win_bind_try(6, true, 14), "Reserved input");
  assert.equal(c.win_bind_try(4, false, 27), "Reserved input");
  assert.equal(c.global.win_edit.keys[4], 16);
  assert.equal(c.win_bind_try(4, false, 3), "done");
  assert.equal(c.win_binding_name(4, false), "Mouse 3");
  assert.match(c.win_bind_try(8, true, 3), /Already assigned/);
  assert.equal(c.win_bind_try(6, true, 2), "done");
  assert.equal(c.win_binding_name(6, true), "A");
  c.win_options_defaults(3, true);
  assert.equal(c.global.win_edit.pad[6], 3);
  assert.equal(c.global.win_edit.keys[4], 3);
  c.win_options_cancel();
  assert.equal(c.global.win_edit.keys[4], 16);
});

test("holds repeat the selected mapping, arrows only yield when explicitly bound", () => {
  const c = options();
  assert.equal(c.win_bind_try(4, false, 81), "done");
  assert.equal(c.win_bind_try(1, false, 90), "done");
  assert.equal(c.win_options_apply(), true);
  for (const code of [c.vk_left, c.vk_right, c.vk_down]) {
    c.key.add(code);
    assert.equal(c.win_arrow(code), true);
    assert.equal(c.win_arrow(code, true), true);
    c.key.clear();
  }
  assert.equal(c.win_bind_try(2, false, c.vk_right), "done");
  c.win_options_apply();
  c.key.add(c.vk_right);
  assert.equal(c.win_arrow(c.vk_right), false);
  assert.equal(c.win_action_pressed("left"), true);
  assert.equal(c.win_action_held("left"), true);
  assert.equal(c.win_action_pressed("right"), false);
  assert.equal(c.win_action_held("right"), false);
  c.key.clear();
  assert.equal(c.win_bind_try(3, true, 9), "done");
  c.win_options_apply();
  c.pad.add(c.gp_padr);
  assert.equal(c.win_action_held("right"), false);
  c.pad.add(9);
  assert.equal(c.win_action_held("right"), true);
  c.pad.clear();
  c.global.win_stick = 3;
  assert.equal(c.win_action_pressed("right"), false);
  assert.equal(c.win_action_held("right"), true);
});

test("cancel capture with the indicated pad button, View, Esc, disconnect or timeout", () => {
  const c = options();
  assert.equal(c.win_pad_hint(7), 1);
  for (const action of [
    () => c.pad.add(c.gp_face2),
    () => c.pad.add(c.gp_select),
    () => c.key.add(c.vk_escape),
    () => { c.global.gamepad_device_ui_control = 2; },
    () => { c.global.win_capture_time = -15000001; },
  ]) {
    c.key.clear();
    c.pad.clear();
    c.win_bind_start(4, true);
    action();
    assert.equal(c.win_bind_poll(), "cancel");
    assert.equal(c.global.win_capture, -1);
    assert.equal(c.win_options_dirty(), false);
  }
  c.win_pad_is_ps = () => true;
  assert.equal(c.win_pad_hint(7), 17);
  c.win_bind_start(5, true);
  c.pad.add(c.gp_face2);
  assert.equal(c.win_bind_poll(), "cancel");
  c.pad.clear();
  c.win_bind_start(4, true);
  c.pad.add(8);
  assert.equal(c.win_bind_poll(), "done");
  assert.equal(c.win_pad_hint(7), 17); // draft still pending
  c.win_options_apply();
  assert.equal(c.win_pad_hint(7), 24);
});

test("Float retains D-pad Up by default and follows an explicit Jump change", () => {
  const c = options();
  const float = c.user.control[c.UserControl.float];
  c.win_options_apply();
  assert.equal(float.input[c.Input.gamepad][0], c.gp_padu);
  assert.equal(c.win_binding_glyph(1, true), c.gp_padd);
  assert.equal(c.win_bind_try(5, true, 9), "done");
  assert.equal(c.win_bind_try(5, false, 32), "done");
  c.win_options_apply();
  assert.equal(float.input[c.Input.gamepad][0], 9);
  assert.equal(float.input[c.Input.mouse_and_keyboard][0], 32);
  c.win_options_defaults(3, true);
  c.win_options_apply();
  assert.equal(float.input[c.Input.gamepad][0], c.gp_padu);
  assert.equal(float.input[c.Input.mouse_and_keyboard][0], 32);
});

test("Dive Spring resolves a shared Jump edge exactly once and still fails a separate wrong input", () => {
  const cases = [
    [false, 32, "run"], [false, 1, "attack"], [false, 70, "interact_equip"],
    [true, 6, "run"], [true, 7, "attack"], [true, 3, "interact"],
  ];
  for (const [pad, code, shared] of cases) {
    const c = options();
    if (shared !== "interact") assert.match(c.win_bind_try(4, pad, code), /Already assigned/);
    assert.equal(c.win_bind_try(5, pad, code), "done");
    assert.equal(c.win_options_apply(), true);
    (pad ? c.pad : c.key).add(code);
    const outcomes = [];
    Object.assign(c, {
      input_move_magnitude: 0, dive_spring_move_input_previous: 0, dive_spring_move_input_threshold: 0.1,
      dive_spring_impact_timer: 3, dive_spring_fail_window_max: 3, dive_spring_success_window_max: 4,
      sprite_current: 2, sprite_dive_spring: 2,
      input_previous: c.user.control.map(() => false),
      player_dive_spring_planted_update: () => true,
      player_dive_spring_begin_spring: () => outcomes.push("success"),
      player_dive_spring_begin_fail: () => outcomes.push("fail"),
    });
    c.global.delta_time_factor_scaled = 1;
    runFunctions(c, script("player_state_move"),
      /^function player_dive_spring_(?:state_impact|jump_pressed|jump_active|success_window_end|resolve_jump_timing|wrong_input_pressed|unrelated_press)\(/);
    const poll = () => {
      c.input_current = c.user.control.map(({ input }) =>
        c.key.has(input[c.Input.mouse_and_keyboard][0]) || c.pad.has(input[c.Input.gamepad][0]));
      assert.equal(c.input_current[c.UserControl[shared]], true);
      assert.equal(c.input_current[c.UserControl.jump], true);
      c.player_dive_spring_state_impact();
    };
    poll();
    // The same wrong action on the other device must still count.
    const other = c.user.control[c.UserControl[shared]].input;
    if (pad) c.key.add(other[c.Input.mouse_and_keyboard][0]);
    else c.pad.add(other[c.Input.gamepad][0]);
    poll();
    assert.deepEqual(outcomes, ["success", "fail"], `${shared} on ${pad ? "pad" : "keyboard"}`);
  }
});

test("unplugging the active pad hands both menus and gameplay to the remaining pad", () => {
  const c = options();
  const primary = c.user;
  Object.assign(c, {
    user: [primary], USER_NUM_MAX: 1, GAMEPAD_DEVICE_MAX: 2, rumble_device: 0,
    gamepad: [{ connected: false, user: primary }, { connected: true, user: c.noone }],
    sdm: () => {},
  });
  runFunctions(c, script("gamepad_disconnect_from_user") + "\n" + script("gamepad_connect_to_first_available_user"),
    /^function gamepad_/);
  c.gamepad_handle_loss(1);
  assert.equal(primary.input_device, 0);
  assert.equal(c.global.gamepad_device_ui_control, 0);
  c.gamepad_handle_loss(0);
  assert.equal(c.global.gamepad_device_ui_control, 1);
  assert.equal(primary.input_device, 1);
  assert.equal(c.gamepad[1].user, primary);
  assert.equal(c.rumble_device, -1);
  c.gamepad[1].connected = false;
  c.gamepad_handle_loss(1);
  assert.equal(c.global.gamepad_device_ui_control, -1);
  assert.equal(primary.input_device, -1);
});

test("opening prompts follow the live device, never an unapplied draft or a disconnected pad", () => {
  const c = options();
  let drawn, backing;
  Object.assign(c, {
    WIN_DARK: 1, c_white: 2,
    draw_get_colour: () => 2, draw_get_alpha: () => 1,
    draw_set_colour() {}, draw_set_alpha() {}, win_box(...args) { backing = args.at(-1); },
    win_prompt_cell: cell => { drawn = cell; },
    sprite_get_height: () => 64, sprite_get_width: () => 64, max: Math.max,
    draw_sprite_ext: sprite => { drawn = sprite; },
  });
  runFunctions(c, source, /^function win_prompt_badge\(/);
  const jump = () => { c.win_prompt_badge(5, 0, 0, 64, 1); return drawn; };
  c.global.win_gamepad = true;
  c.win_bind_try(5, true, 9);
  assert.equal(jump(), 0); // Xbox A until Apply
  assert.equal(backing, c.WIN_DARK);
  c.win_options_apply();
  assert.equal(jump(), 11); // Right stick
  c.win_pad_is_ps = () => true;
  assert.equal(jump(), 27); // R3
  c.global.gamepad_device_ui_control = -1;
  assert.equal(jump(), 70); // W on disconnect
  assert.equal(backing, c.c_white);
  for (const [key, cell] of [[65, 48], [90, 73], [48, 74], [57, 83], [105, 83],
    [c.mb_left, 45], [c.mb_right, 46], [c.mb_middle, 47], [522, 105]]) {
    c.global.win_saved.keys[5] = key;
    assert.equal(jump(), cell);
  }
});

test("Retina native follows the stable Mac drawable and preserves an explicit lower resolution", () => {
  const c = options();
  const cam = c.o_camera;
  c.os_type = c.os_macosx;
  c.display_get_width = () => 1512;
  c.display_get_height = () => 982;
  c.window_get_width = () => 3024;
  c.window_get_height = () => 1898;
  c.window_get_fullscreen = () => true;
  cam.fullscreen = true;
  cam.resolution_slot_current = 1;
  c.global.win_edit.video[0] = 1;
  c.camera_add_resolution = (w, h) => {
    cam.resolution_slot_display = cam.resolution_slot_count++;
    cam.resolution.push([w, h]);
  };
  c.win_display_sync_mac();
  assert.equal(cam.resolution_slot_current, 1);
  for (let i = 0; i < 6; i++) c.win_display_sync_mac();
  c.win_options_open();
  assert.equal(c.win_options_rows(1)[0].value, "3024 x 1898");
  assert.equal(cam.resolution_slot_current, 2);
  assert.equal(cam.resolution_slot_count, 3);
  assert.equal(c.win_display_supported(1), true);
  cam.resolution_slot_current = 0;
  c.global.win_edit.video[0] = 0;
  c.window_get_height = () => 1964;
  for (let i = 0; i < 3; i++) c.win_display_sync_mac();
  assert.equal(cam.resolution_slot_current, 0);
  assert.equal(c.win_options_rows(1)[0].value, "1280 x 720");
});

test("changing displays updates resolution choices and restores a supported native size", () => {
  const c = options();
  c.win_options_change(1, 0, 1);
  assert.equal(c.global.win_edit.video[0], 1);
  c.display_get_width = () => 1280;
  c.display_get_height = () => 720;
  c.win_options_apply();
  assert.equal(c.global.win_saved.video[0], 0);
  c.win_options_change(1, 0, 1);
  assert.equal(c.global.win_edit.video[0], 0);
  c.display_get_width = () => 1176;
  c.display_get_height = () => 664;
  c.camera_add_resolution = (w, h) => {
    c.o_camera.resolution_slot_display = c.o_camera.resolution_slot_count++;
    c.o_camera.resolution.push([w, h]);
  };
  c.win_options_defaults(1);
  assert.equal(c.win_options_rows(1)[0].value, "1176 x 664");
  c.win_options_apply();
  assert.equal(c.o_camera.resolution_slot_current, 2);
  assert.equal(c.o_camera.resolution_slot_count, 3);
});

// Exercise the same hit testing, input arbitration and focus transitions as
// the game, including both general menu input and settings-specific actions.
function menus() {
  const c = options();
  Object.assign(c, {
    GameState: { menu: 1, pause: 2, gameover: 3 },
    BUILD_TYPE_DEV: false, vk_shift: 16, delta_time: 16667,
    win: { host: 1, bottom: 0, edge: 0, held: 0, switches: Array(10), closing: "", mx: -1, my: -1 },
    abs: Math.abs, gp_axisrv: 3, gamepad_axis_value: () => 0,
    array_pop: (a) => a.pop(),
    win_ui_sound: () => {}, win_slot: () => ({ occupied: true }),
    win_files_leave: () => true,
    mouse_check_button_pressed: (button) => c.button === button,
    mouse_check_button: (button) => c.button === button,
    mouse_wheel_up: () => false, mouse_wheel_down: () => false,
    array_create: (length, value) => Array(length).fill(value),
    array_push: (arr, value) => arr.push(value),
    point_in_rectangle: (x, y, l, t, r, b) => x >= l && x <= r && y >= t && y <= b,
    min: Math.min, max: Math.max, power: Math.pow, exp: Math.exp,
    lerp: (a, b, t) => a + (b - a) * t,
  });
  runFunctions(c, script("win_ui").replaceAll(" div ", " / "), /^function win_(?!ui_init|ui_step|measure)/);
  runFunctions(c, script("win_settings"), /^function win_(settings_(leave|rows|reset|layout|move|input|feedback|footer)|setting_action|tab|tab_hit|apply_box)\(/);
  runFunctions(c, script("win_draw"), /^function win_hint_width\(/);
  c.win_page("home");
  c.press = (key, button, point) => {
    c.global.win_gamepad = !!button;
    if (key) c.key.add(key);
    if (button) c.pad.add(button);
    if (point) [c.win.mx, c.win.my, c.button] = [...point, c.mb_left];
    c.win_layout();
    c.win_dispatch(!!point, 1 / 60);
    if (c.win.page === "settings") c.win_settings_feedback(1 / 60);
    c.button = 0;
    c.key.clear();
    c.pad.clear();
  };
  return c;
}

for (const controller of [false, true]) {
  test(`${controller ? "controller" : "keyboard"} navigates files, settings and cancel without leaking focus`, () => {
    const c = menus();
    const press = (key, pad) => controller ? c.press(null, pad) : c.press(key);
    const ok = () => press(c.vk_enter, c.gp_face1);
    const back = () => press(c.vk_escape, c.gp_face2);
    const next = () => press(c.vk_down, c.gp_padd);
    ok();
    assert.equal(c.win.page, "files");
    next();
    ok();
    assert.deepEqual([c.win.modal, c.win.choice], ["open", 0]);
    back();
    assert.equal(c.win.focus, 1);
    press(c.vk_delete, c.gp_face4);
    assert.deepEqual([c.win.modal, c.win.choice], ["delete", 1]);
    ok();
    back();
    next();
    ok();
    press(c.vk_tab, c.gp_shoulderr);
    press(c.vk_tab, c.gp_shoulderr);
    next();
    press(c.vk_left, c.gp_padl);
    back();
    assert.deepEqual([c.win.modal, c.win.choice], ["apply", 0]);
    back();
    assert.equal(c.win.page, "settings");
    assert.equal(c.win_options_dirty(), true);
    back();
    next();
    ok();
    assert.equal(c.win.page, "home");
    assert.equal(c.win.focus, 1);
    assert.equal(c.win_options_dirty(), false);
  });
}

test("mouse slider labels only focus, and hit targets follow the animated pause panel", () => {
  const c = menus();
  const click = (x, y) => c.press(null, null, [x, y]);
  click(943, 687);
  click(1090, 80);
  assert.equal(c.win.tab, 2);
  click(298, 383);
  assert.equal(c.win.focus, 1);
  assert.equal(c.global.win_edit.mix[0], 100);
  click(1536, 383);
  assert.equal(c.global.win_edit.mix[0], 50);
  c.win.host = c.GameState.pause;
  c.win_page("pause");
  c.win.enter = 0.15;
  click(1400, 400);
  assert.equal(c.win.closing, "");
  c.win.enter = 1;
  click(1400, 400);
  assert.equal(c.win.closing, "resume");
});

test("unsaved pause and Game Over exits stay interactive until the save succeeds", () => {
  for (const page of ["pause", "over"]) {
    const c = menus();
    c.win_page(page, page === "pause" ? 3 : 1);
    c.win_files_leave = () => false;
    const leave = () => {
      c.win_activate();
      if (page === "pause") {
        c.win.choice = 0;
        c.win_choose();
      }
    };
    leave();
    assert.equal(c.win.closing, "");
    assert.match(c.win.notice, /save/);
    c.win_files_leave = () => true;
    leave();
    assert.equal(c.win.closing, "menu");
  }
});

test("starting an empty slot waits for confirmation and cancelling never writes", () => {
  const c = menus();
  const starts = [];
  c.win_slot = () => ({ occupied: false, damaged: false });
  c.win_slot_start = i => { starts.push(i); return true; };
  c.win_page("files", 2);
  c.press(c.vk_enter);
  assert.equal(c.win.modal, "open");
  c.press(c.vk_escape);
  c.press(c.vk_delete);
  assert.equal(c.win.modal, "");
  assert.deepEqual(starts, []);
  c.press(null, null, [1400, 500]);
  assert.equal(c.win.modal, "open");
  c.press(c.vk_enter);
  assert.deepEqual(starts, [2]);
});

test("Apply appears on edits, retries a failed write and keeps pause settings open", () => {
  const c = menus();
  c.win.host = c.GameState.pause;
  c.win_page("settings");
  c.win_layout();
  assert.equal(c.win.boxes.length, c.win.rows.length);
  c.press(c.vk_left);
  assert.equal(c.win.boxes.length, c.win.rows.length + 1);
  c.press(null, c.gp_padu);
  assert.equal(c.win.focus, c.win.rows.length);
  c.win_options_store = () => false;
  c.press(null, c.gp_face1);
  assert.ok(c.win_options_dirty());
  assert.match(c.win.notice, /could not be saved/);
  c.win_options_store = () => true;
  c.press(null, null, [900, 1000]);
  assert.equal(c.win_options_dirty(), false);
  assert.equal(c.win.page, "settings");
  assert.equal(c.win.boxes.length, c.win.rows.length);
  assert.equal(c.win.focus, 0);
  c.press(c.vk_escape);
  assert.equal(c.win.page, "pause");
});

test("mouse Apply returns to the edited row and clears its own highlight", () => {
  const c = menus();
  c.win_page("settings");
  c.press(null, null, [240, 380]); // Reduced motion
  assert.equal(c.win.focus, 1);
  assert.equal(c.global.win_motion, false);
  c.win.hover[c.win.rows.length] = 1;
  c.press(null, null, [910, 1000]);
  assert.equal(c.win.focus, 1);
  assert.equal(c.win.hover[c.win.rows.length], 0);
  assert.equal(c.win_options_dirty(), false);
});

test("Large controls leave room for the focus outline above and below Dash and Jump", () => {
  const c = menus();
  c.win_page("settings");
  c.win.bottom = -40;
  c.win_options_change(0, 0, -1);
  c.win_tab(3);
  const boxes = c.win.boxes;
  for (const [a, b] of [[1, 4], [4, 5], [5, 10], [9, 10]]) {
    assert.ok(boxes[b].yy - boxes[a].yy - boxes[a].hh >= 16);
  }
  for (const row of [5, 9]) {
    c.win.focus = row;
    c.press(null, c.gp_padd);
    assert.equal(c.win.focus, 10);
    c.press(null, c.gp_padu);
    assert.equal(c.win.focus, row);
  }
});

test("credits scroll independently, clamp to both ends and reset on re-entry", () => {
  const c = menus();
  c.win_page("credits");
  c.global.win_motion = false;
  c.press(c.vk_pagedown);
  assert.equal(c.win.credit_y, 454);
  const back = c.win.boxes[0];
  c.mouse_wheel_down = () => true;
  c.press();
  assert.equal(c.win.credit_y, 454);
  c.mouse_wheel_down = () => false;
  c.gamepad_axis_value = () => -1;
  c.press();
  assert.ok(c.win.credit_y < 454);
  c.press(c.vk_pageup);
  assert.equal(c.win.credit_y, 0);
  assert.deepEqual(c.win.boxes[0], back);
  c.press(null, null, [40, 1000]);
  assert.equal(c.win.credit_y, 454);
  c.press(c.vk_escape);
  assert.equal(c.win.page, "home");
  c.win_activate();
  assert.equal(c.win.credit_y, 0);
});
