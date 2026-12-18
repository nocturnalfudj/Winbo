import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import test from "node:test";
import { createContext, runInContext } from "node:vm";

// These routines use the common GML/JS syntax subset. Execute the actual game
// code against a memory filesystem to exercise torn writes without player data.
const script = (name) =>
  readFileSync(
    new URL(`../scripts/${name}/${name}.gml`, import.meta.url),
    "utf8",
  );

function campaign() {
  const files = new Map();
  const levels = [
    "opening_cutscene",
    "tutorial",
    "presence",
    "level_0",
    "level_1",
  ].map((id, level_room) => ({
    id,
    level_room,
    next_level_id: ["tutorial", "level_0", "level_0", "level_1", "level_0"][level_room],
    transition_style: level_room === 0 ? 0 : 1,
    unlocked: !level_room,
    completed: false,
  }));
  const stats = {};
  const director = {
    talisman_count: 16,
    talisman_found: Array(16).fill(false),
    resource: [[2], [0]],
    level_timer: 0,
    level_score_config: {
      points_per_orb: 1,
      points_per_life: 1,
      points_per_talisman: 5,
      points_per_melee_enemy: 2,
      points_per_ranged_enemy: 3,
      points_per_flying_enemy: 4,
      damage_thresholds: [
        { hits: 0, points: 50 },
        { hits: 4, points: 0 },
      ],
      death_thresholds: [
        { deaths: 0, points: 25 },
        { deaths: 3, points: 0 },
      ],
      time_penalty_start_seconds: 300,
      time_penalty_per_second: 1,
    },
  };
  const game = createContext({
    files,
    levels,
    stats,
    o_director: director,
    o_input: { user: [{}] },
    o_master: { gameplay_loading_active: false },
    global: { win_review: true },
    GameState: { start: 1, play: 2 },
    Environment: { bonus_room_environment: 1 },
    LEVEL_SELECT_TRANSITION_VIA_PRESENCE_HUB: 1,
    LOG_COLOUR_COMMAND_SUCCESS: 0,
    LOG_COLOUR_COMMAND_ERROR: 1,
    sdm() {},
    SECOND: 60,
    PLAYER_LIVES_DEFAULT: 2,
    noone: -4,
    r_opening_cutscene: 0,
    r_game_level_presence: 2,
    r_game_level_1: 3,
    r_game_level_2: 4,
    r_game_level_0_bonus_a: 5,
    r_game_level_0_bonus_b: 6,
    room: 0,
    Team: { player: 0 },
    Resource: { winbo_lives: 0, cash: 1 },
    LevelStat: new Proxy({}, { get: (_, key) => key }),
    level_stat_get: (key) => stats[key] ?? 0,
    level_stat_add: (key) => { stats[key] = (stats[key] ?? 0) + 1; },
    director_environment_resolve_room: (room) => (room >= 5 ? 1 : 0),
    director_player_spawn_context_for_room_entry: () => 0,
    level_select_get_data: (key) =>
      levels.find((l) => l.id === key || l.level_room === key),
    director_gameplay_transition_options_build: () => ({}),
    director_gameplay_transition_request: (room) => {
      if (game.busy) return false;
      game.requested = room;
      return true;
    },
    bonus_room_exit_to_origin: () =>
      game.director_gameplay_transition_request(director.bonus_room_origin),
    game_state_set_target: (state) => {
      game.state = state;
    },
    array_create: (length, value) => Array(length).fill(value),
    array_push: (arr, value) => arr.push(value),
    array_contains: (arr, value) => arr.includes(value),
    array_length: (arr) => arr.length,
    is_array: Array.isArray,
    is_struct: (v) => !!v && typeof v === "object" && !Array.isArray(v),
    is_undefined: (v) => v === undefined,
    is_numeric: Number.isFinite,
    is_bool: (v) => typeof v === "boolean",
    is_string: (v) => typeof v === "string",
    string: String,
    string_length: (s) => s.length,
    string_copy: (s, i, n) => s.slice(i - 1, i - 1 + n),
    string_delete: (s, i, n) => s.slice(0, i - 1) + s.slice(i - 1 + n),
    max: Math.max,
    floor: Math.floor,
    clamp: (v, min, max) => Math.min(max, Math.max(min, v)),
    date_current_datetime: () => new Date("2026-03-07T00:00:00Z"),
    date_get_day: (d) => d.getUTCDate(),
    date_get_month: (d) => d.getUTCMonth() + 1,
    date_get_year: (d) => d.getUTCFullYear(),
    sha1_string_utf8: (s) => createHash("sha1").update(s).digest("hex"),
    json_parse: JSON.parse,
    json_stringify: JSON.stringify,
    file_find_first: (p) => (files.has(p) ? p : ""),
    file_find_close() {},
    file_text_open_write: (p) => {
      game.path = p;
      return game.readOnly ? -1 : 0;
    },
    file_text_write_string: (_, s) =>
      files.set(game.path, game.torn ? s.slice(0, 100) : s),
    file_text_open_read: (p) => {
      game.path = p;
      return files.has(p) ? 0 : -1;
    },
    file_text_read_string: () => files.get(game.path),
    file_text_close() {},
    show_debug_message() {},
  });
  for (const name of [
    "win_files",
    "director_load",
    "director_save",
    "director_game_session_start_prepare",
    "level_score_calculate",
    "level_select_start",
    "level_select_complete",
    "level_select_get_next_room",
    "level_select_get_next_level",
  ]) {
    runInContext(script(name), game, { filename: name });
  }
  game.win_files_init();
  return game;
}

test("three independent files survive a cold load and deleting one preserves its neighbours", () => {
  const g = campaign();
  for (let i = 0; i < 3; ++i) {
    assert.equal(g.win_slot_start(i), true);
    g.win_slot(i).seconds = 600 + i;
    assert.equal(g.win_slot_delete(i), false);
    assert.equal(g.win_files_leave(), true);
  }
  assert.equal(g.win_slot_delete(1), true);
  g.win_files_init();
  assert.equal(g.win_slot(0).seconds, 600);
  assert.equal(g.win_slot(1).occupied, false);
  assert.equal(g.win_slot(2).seconds, 602);
  assert.equal(g.win_slot(2).date, "07/03/2026");
  assert.equal(g.files.size, 6);
  assert.ok([...g.files.keys()].every((f) => f.startsWith("review-")));
});

test("recovery rejects torn data, swapped identities and unsafe replacement", () => {
  const g = campaign();
  g.win_slot_start(0);
  g.win_slot(0).seconds = 11;
  assert.ok(g.win_save_boundary(g.win_slot(0)));
  g.torn = true;
  g.win_slot(0).seconds = 12;
  assert.equal(g.win_files_leave(), false);
  assert.ok(g.o_director.win_save_failed);
  assert.equal(g.director_load(0).seconds, 11);
  g.torn = false;
  assert.ok(g.win_save_boundary(g.win_slot(g.o_director.win_retry_slot)));
  assert.equal(g.director_load(0).seconds, 12);
  for (const bank of [0, 1]) {
    g.files.set(
      g.win_file_path(1, bank),
      g.files.get(g.win_file_path(0, bank)),
    );
  }
  g.win_files_init();
  assert.ok(g.win_slot(1).damaged);
  assert.equal(g.win_slot_start(1), false);
  assert.ok(g.win_slot_delete(1));
  assert.equal(g.win_slot(1).damaged, false);
  g.readOnly = true;
  assert.equal(g.win_slot_start(2), false);
  assert.equal(g.win_slot(2).occupied, false);
});

test("campaign boundaries preserve Presence routing and roll back uncommitted pickups", () => {
  const g = campaign();
  const d = g.o_director;
  g.win_slot_start(0);
  g.director_game_session_start_prepare();
  for (const [from, to, exit] of [
    [0, 1, 3],
    [1, 2, 3],
    [2, 3, 3],
    [3, 2, 4],
  ]) {
    g.room = from;
    g.levels[from].completed = true;
    d.next_level = exit;
    if (from === 3) {
      d.resource = [[4], [57]];
      d.talisman_found[0] = true;
      d.level_timer = 100;
      g.stats.orbs_collected = 12;
    }
    g.win_files_advance(to);
  }
  g.win_files_leave();
  g.win_files_init();
  g.win_slot_start(0);
  g.director_game_session_start_prepare();
  assert.equal(d.campaign_entry_room, 2);
  assert.equal(d.next_level, 4);
  assert.equal(g.win_slot(0).levels[3].record, 87);
  assert.equal(g.win_slot(0).levels[3].best_time, 100);
  assert.equal(g.win_slot(0).spares, 3);
  g.room = 2;
  g.win_files_advance(4);
  d.bonus_room_origin = 4;
  d.bonus_room_active = true;
  d.resource[1][0] = 100;
  d.talisman_found[1] = true;
  assert.equal(g.win_restart(true), true);
  assert.equal(g.requested, 4);
  assert.equal(d.resource[0][0], 2);
  assert.equal(d.resource[1][0], 57);
  assert.equal(d.talisman_found[0], true);
  assert.equal(d.talisman_found[1], false);
  assert.equal(d.bonus_room_active, false);
  g.room = 4;
  assert.ok(g.win_restart(false));
  assert.equal(d.resource[0][0], 2);
  g.win_files_init();
  assert.equal(g.win_slot(0).spares, 1);
});

test("a failed quit and background retry keep saving subsequent progress", () => {
  const g = campaign();
  assert.ok(g.win_slot_start(0));
  g.win_files_advance(1);
  assert.ok(g.win_files_leave());
  assert.ok(g.win_slot_start(0));
  g.room = 1;
  g.readOnly = true;
  assert.equal(g.win_files_leave(), false);
  assert.equal(g.o_director.win_active, 0);
  assert.equal(g.o_director.campaign_entry_room, 1);
  assert.equal(g.win_slot_start(1), false);
  g.readOnly = false;
  assert.ok(g.win_save_boundary(g.win_slot(g.o_director.win_retry_slot)));
  assert.equal(g.o_director.win_active, 0);
  g.win_slot(0).seconds += 30;
  assert.ok(g.level_select_apply_transition(g.level_select_build_transition(1), false));
  assert.equal(g.director_load(0).destination, "presence");
  assert.equal(g.director_load(0).seconds, 30);
  assert.ok(g.win_files_leave());
  assert.equal(g.o_director.win_active, -1);
});

test("developer unlocks and a direct tutorial jump cannot advance a save", () => {
  const g = campaign();
  assert.ok(g.win_slot_start(0));
  for (const level of g.levels) level.unlocked = true;
  g.readOnly = true;
  assert.equal(g.level_select_start("tutorial"), false);
  assert.equal(g.requested, undefined);
  assert.equal(g.o_director.win_active, 0);
  g.readOnly = false;
  g.busy = true;
  assert.equal(g.level_select_start("tutorial"), false);
  assert.equal(g.o_director.win_active, 0);
  g.busy = false;
  assert.ok(g.level_select_start("tutorial"));
  assert.equal(g.o_director.win_active, -1);
  assert.equal(g.director_load(0).destination, "opening_cutscene");
  assert.ok(g.win_slot_start(0));
  assert.ok(g.level_select_apply_transition(g.level_select_build_transition(0), false));
  const saved = g.director_load(0);
  assert.equal(saved.destination, "tutorial");
  assert.equal(saved.levels[0].completed, true);
  assert.deepEqual(saved.levels.map((level) => level.unlocked), [true, true, false, false, false]);
});

test("cleared talisman rooms stay closed and a bonus death costs one life on return", () => {
  const g = campaign();
  const d = g.o_director;
  assert.ok(g.win_slot_start(0));
  d.talisman_found[1] = true;
  g.win_files_advance(1);
  g.win_files_init();
  assert.ok(g.win_slot_start(0));
  g.director_game_session_start_prepare();
  assert.equal(g.win_bonus_cleared(5), true);
  assert.equal(g.win_bonus_cleared(6), false);
  d.talisman_found[0] = true;
  assert.equal(g.win_bonus_cleared(6), true);
  assert.equal(g.win_bonus_cleared(7), false);
  d.resource[0][0] = 3;
  d.bonus_room_active = true;
  d.bonus_room_origin = 3;
  g.room = 6;
  g.busy = true;
  assert.equal(g.win_respawn_locally(), false);
  assert.equal(d.resource[0][0], 3);
  g.busy = false;
  assert.equal(g.win_respawn_locally(), false);
  assert.equal(g.requested, 3);
  assert.equal(g.stats.deaths, 1);
  assert.equal(d.resource[0][0], 2);
  g.room = 3;
  d.bonus_room_active = false;
  assert.equal(g.win_respawn_locally(), true);
  assert.equal(d.resource[0][0], 1);
});

test("v1 banks gain two empty talismans without invalidating the recovery generation", () => {
  const g = campaign();
  const old = g.win_new_slot(0);
  Object.assign(old, { version: 1, generation: 1, date: "07/03/2026", occupied: true,
    seconds: 912, found: Array(14).fill(true), talismans: 14 });
  const path = g.win_file_path(0, 1);
  const write = () => {
    const payload = JSON.stringify(old);
    g.files.set(path, g.sha1_string_utf8(payload) + payload);
  };
  write();
  const original = g.files.get(path);
  const slot = g.director_load(0);
  assert.equal(slot.version, 2);
  assert.equal(slot.seconds, 912);
  assert.deepEqual(slot.found, [...old.found, false, false]);
  assert.equal(g.files.get(path), original);
  slot.found[14] = slot.found[15] = true;
  slot.talismans = 16;
  g.torn = true;
  assert.equal(g.director_save(slot), false);
  assert.equal(g.director_load(0).talismans, 14);
  g.torn = false;
  assert.ok(g.director_save(slot));
  assert.equal(g.director_load(0).talismans, 16);
  assert.equal(g.files.get(path), original);
  for (const [version, count] of [[1, 13], [1, 15], [1, 16], [2, 14], [2, 17]]) {
    Object.assign(old, { version, found: Array(count).fill(true), talismans: count });
    write();
    assert.equal(g.win_read_bank(0, 1), g.noone);
  }
});

test("file selection reflects saved progress and stays complete after the demo loops", () => {
  const g = campaign();
  assert.ok(g.win_slot_start(0));
  const slot = g.win_slot(0);
  assert.equal(g.win_level_label(slot.destination), "Intro");
  assert.equal(g.win_level_label("level_0"), "Deforest Station");
  assert.equal(g.win_level_label("level_1"), "Base in the Basin");
  assert.equal(g.win_slot_complete(slot), false);
  g.o_director.resource[1][0] = 5000;
  for (const from of [0, 1, 2, 3, 2, 4, 2, 3]) {
    g.room = from;
    if (from === 4) assert.equal(g.win_slot_complete(slot), false);
    g.stats.enemies_defeated_melee = from;
    assert.ok(g.level_select_apply_transition(g.level_select_build_transition(from), false));
  }
  assert.equal(slot.cash, 5000);
  const saved = g.director_load(0);
  assert.ok(g.win_slot_complete(saved));
  assert.deepEqual(saved.levels.filter(l => l.record >= 0).map(l => l.record), [77, 81, 83]);
});

test("live earnings exclude result bonuses and both scores respect six-digit bounds", () => {
  const g = campaign();
  assert.equal(g.win_live_score(), 0);
  Object.assign(g.stats, { enemies_defeated_melee: 3, talismans_collected: 1 });
  assert.equal(g.win_live_score(), 11);
  g.o_director.level_timer = 301;
  assert.equal(g.level_score_calculate().total_score, 85);
  g.o_director.level_timer = 900;
  assert.equal(g.level_score_calculate().total_score, 0);
  g.stats.orbs_collected = 2_000_000;
  assert.equal(g.win_live_score(), 999999);
  assert.equal(g.level_score_calculate().total_score, 999999);
});
