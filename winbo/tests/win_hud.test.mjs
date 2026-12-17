import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { runInNewContext } from "node:vm";

// The HUD's state functions share syntax with JS. Exercise their actual bodies
// with only the GameMaker math, text and feedback primitives substituted.
const path = fileURLToPath(
  new URL("../scripts/win_hud/win_hud.gml", import.meta.url),
);
const source = readFileSync(path, "utf8");

function harness() {
  const pulses = [];
  const gml = {
    ...Object.fromEntries(
      ["abs", "ceil", "exp", "floor", "max", "min", "sin"].map((k) => [k, Math[k]]),
    ),
    clamp: (x, lo, hi) => Math.min(hi, Math.max(lo, x)),
    lerp: (a, b, t) => a + (b - a) * t,
    string: String,
    string_length: (v) => v.length,
    string_insert: (s, v, i) => v.slice(0, i - 1) + s + v.slice(i - 1),
    win_rumble: (duration) => pulses.push(duration),
  };
  runInNewContext(source, gml);
  const h = gml.win_hud_create();
  return {
    h,
    pulses,
    hit: (hp) => gml.win_hud_set_health(h, hp),
    tick: (dt) => gml.win_hud_animate(h, dt),
    counters: (tries, score) => gml.win_hud_counters(h, tries, score),
  };
}

test("all four health states, healing and checkpoint recovery", () => {
  const { h, hit, tick, pulses } = harness();
  for (const [hp, alpha, width] of [
    [3, 0, 0],
    [2, 0.35, 64],
    [1, 0.7, 136],
    [2, 0.35, 64],
    [1, 0.7, 136],
    [0, 1, 236],
    [3, 0, 0],
  ]) {
    hit(hp);
    hit(hp);
    for (let frame = 0; frame < 60; ++frame) tick(1 / 60);
    assert.deepEqual([h.health, h.damage, h.lost_width], [hp, alpha, width]);
  }
  assert.equal(pulses.length, 4);
});

test("rapid damage ejects distinct orbs, healing clears only its own flight", () => {
  const { h, hit, tick } = harness();
  hit(2);
  tick(0.1);
  hit(1);
  assert.equal(h.ejection[0], 0);
  assert.ok(h.ejection[1] > 0 && h.ejection[1] < 1);
  hit(2);
  assert.equal(h.ejection[0], 1);
  assert.equal(h.refill[0], 0);
  assert.ok(h.ejection[1] < 1);
});

test("instant death clamps negative HP and holds the death state until reset", () => {
  const { h, hit, tick, pulses } = harness();
  hit(-3);
  assert.deepEqual([...h.ejection], [0, 0]);
  tick(1);
  hit(0);
  assert.equal(h.damage, 1);
  assert.equal(pulses.length, 1);
  hit(3);
  assert.deepEqual([...h.refill], [0, 0]);
});

test("the current attempt is excluded and both counters respect the display limits", () => {
  const { h, counters } = harness();
  for (const [attempts, total, lives, score] of [
    [0, -1, "x0", "0"],
    [1, 0, "x0", "0"],
    [2, 999, "x1", "999"],
    [3, 1000, "x2", "1,000"],
    [100, 999999, "x99", "999,999"],
    [101, 1000000, "x99", "999,999"],
  ]) {
    counters(attempts, total);
    assert.deepEqual([h.lives_text, h.score_text], [lives, score]);
  }
});
