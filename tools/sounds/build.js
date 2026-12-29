// Cuts, layers and levels decoded recordings into the files in sounds/.
// Usage: node tools/sounds/build.js <decoded folder> <output folder> [name filter]
// With a filter, such as step_, only matching sounds are made, and only their packs are needed.
// See README.md here for the whole process. Changing a recipe changes a sound.
const fs = require('fs');
const path = require('path');
const [, , decoded, out, filter = ''] = process.argv;
const RATE = 44100;
const BLOCK = 441; // 10 ms

// --- Recipes ---
// Each is [name, peak, layers, drive]. A layer is:
//   s: decoded file, a/b: cut from/to in seconds (default: the audible part),
//   rate: speed, at: start in seconds, g: gain, in/fade: fade in/out in seconds.
// drive above 0 adds punch by soft clipping.
const moan = 'x3_darsycho__zombie-moans_0';
const reload = 'x7_reload';
const gun = (n) => `x1_Prepared_SFX_Library_${n}`;
const zombie = (n) => `x2_zombies_zombie-${n}`;
const wood = (n) => `x5_${n}`;
const misc = (n) => `x6_${n}`;
const punch = (n) => `x8_hits_hit${n}`;
const creature = (n) => `x9_${n}`;
const swish = (n) => `x10_swishes_swish-${n}`;
const step = (n) => `x11_${n}`;
const sand = (n) => `x12_Fantozzi-footsteps_flac_Fantozzi-Sand${n}`;
const stone = (n) => `x12_Fantozzi-footsteps_flac_Fantozzi-Stone${n}`;
const snow = (n) => `x13_Corsica_S-Walking_in_Snow_Corsica_S-Walking_on_snow_covered_gravel_${n}`;
const shot = (n, a, b, fade, g = 1) => ({ s: gun(n), a, b, fade, in: 0.001, g });
const takes = (name, peak, list, layers) => list.map((item, i) => [`${name}_${i + 1}`, peak, layers(item)]);

const RECIPES = [
  ...takes('groan', 0.7, [[0.25, 2.85], [3.6, 6.3], [6.6, 8.95], [9.3, 10.25], [10.4, 14.4]],
    ([a, b]) => [{ s: moan, a, b, fade: 0.2, in: 0.03 }]),
  ['groan_6', 0.65, [{ s: zombie(17), rate: 0.85, fade: 0.1 }]],
  ...takes('growl', 0.9, [16, 19, 21, 9, 15], (n) => [{ s: zombie(n) }]),
  ...takes('zombie_death', 0.8, [2, 22, 8],
    (n) => [{ s: zombie(n), rate: 0.9, fade: 0.08 }, { s: wood('wood_slam_04'), at: 0.5, g: 0.35 }]),
  ['zombie_death_4', 0.8, [{ s: moan, a: 14.8, b: 15.7, fade: 0.1 }, { s: wood('wood_slam_04'), at: 0.55, g: 0.35 }]],
  ...takes('hit', 0.7, [15, 17, 14, 18], (n) => [{ s: punch(n) }]),
  ...takes('kill', 0.85, [28, 30, 31], (n) => [{ s: punch(n) }]),
  // Bright and short, starting in the quiet moment just after the crack of your own gun.
  // A headshot is the same tap, higher and with a ring.
  ['marker', 0.8, [{ s: wood('hammer_04'), at: 0.04, fade: 0.05 }, { s: misc('switch_01'), at: 0.04, g: 0.5 }]],
  ['marker_head', 0.8, [{ s: wood('hammer_04'), rate: 1.25, at: 0.04, fade: 0.05 }, { s: misc('switch_01'), at: 0.04, g: 0.4 },
    { s: misc('bell_02'), a: 0.012, b: 0.21, rate: 0.7, at: 0.04, fade: 0.15, g: 0.6 }]],
  ...takes('hurt', 0.75, [['hurt_04', 26], ['hurt_05', 27], ['grunt_03', 29]],
    ([voice, n]) => [{ s: creature(voice) }, { s: punch(n), g: 0.6 }]),
  // A heavy swish for body and a light one to be heard on small speakers, peaks lined up.
  ...takes('swing', 0.6, [[9, 11, 0.04], [4, 10, 0.04], [8, 13, 0.05], [6, 12, 0.02]],
    ([heavy, light, at]) => [{ s: swish(heavy), a: 0 }, { s: swish(light), a: 0, at, g: 0.7 }]),
  ['downed', 0.8, [{ s: creature('grunt_01'), fade: 0.1 }, { s: misc('slam_02'), at: 0.55, g: 0.8 }]],
  ['revived', 0.6, [{ s: creature('breath'), rate: 0.8 }, { s: wood('wood_misc_07'), at: 0.45, g: 0.35 }]],
  ['board_break_1', 0.85, [{ s: wood('wood_breaking_01') }, { s: wood('wood_falling_01'), at: 0.22, g: 0.6 }]],
  ['board_break_2', 0.85, [{ s: wood('wood_breaking_02') }, { s: wood('wood_slam_02'), g: 0.6 }, { s: wood('wood_falling_05'), at: 0.25, g: 0.5 }]],
  ['board_break_3', 0.85, [{ s: wood('wood_cracking_03') }, { s: wood('wood_hit_04'), at: 0.05, g: 0.9 }, { s: wood('wood_falling_06'), at: 0.25, g: 0.5 }]],
  ['board_nail_1', 0.7, [{ s: wood('hammer_04'), g: 0.6 }, { s: wood('wood_hammer_01') }]],
  ['board_nail_2', 0.7, [{ s: wood('hammer_02'), g: 0.6 }, { s: wood('wood_hammer_02') }]],
  ['door_open', 0.85, [{ s: misc('door_02'), a: 0.05, b: 1.3, fade: 0.1, g: 0.7 }, { s: misc('slam_03'), at: 1.15 }]],
  ['dry_fire', 0.45, [{ s: misc('switch_01') }]],
  ['reload_start', 0.6, [{ s: reload, a: 0.58, b: 0.8 }]],
  ['reload_end', 0.6, [{ s: reload, a: 1.0, b: 1.4, fade: 0.08 }]],
  ['swap', 0.4, [{ s: wood('tools_08') }]],
  ['buy', 0.55, [{ s: wood('keys_03') }, { s: wood('metal_close_01'), at: 0.2, g: 0.6 }]],
  ['denied', 0.55, [{ s: wood('wood_hit_09') }, { s: wood('wood_hit_09'), at: 0.16, g: 0.8 }]],
  ['box_roll', 0.7, [{ s: misc('door_01'), fade: 0.2 },
    ...[[8, 0.3], [5, 0.75], [7, 1.1], [8, 1.45], [5, 1.75], [7, 2.0]].map(([n, at]) => ({ s: wood(`wood_hit_0${n}`), at, g: 0.55 }))]],
  ['box_ready', 0.75, [{ s: misc('wooded_box_open') }, { s: wood('metal_open_01'), at: 0.18, g: 0.7 }]],
  ['round_start', 0.85, [{ s: misc('gong_01'), rate: 0.33, fade: 1.2 }, { s: misc('gong_02'), rate: 0.4, g: 0.8, fade: 0.8 }]],
  ['round_end', 0.6, [{ s: misc('gong_01'), rate: 0.6, fade: 0.8 }]],
  ['game_over', 0.9, [{ s: misc('gong_02'), rate: 0.3, fade: 1 }, { s: misc('gong_01'), rate: 0.25, at: 1.4, g: 0.9, fade: 1.8 },
    { s: moan, a: 0.25, b: 2.85, rate: 0.7, at: 1.6, g: 0.35, fade: 0.5 }]],
  // Footsteps. Few recordings are of exactly the right floor, so a clean step is the body
  // and something of the floor's own is laid over it.
  ...takes('step_dirt', 0.7, [['L1', 1], ['R1', 0.95], ['L2', 1], ['R3', 0.9]],
    ([n, rate]) => [{ s: sand(n), rate: 0.8 * rate, fade: 0.08 }, { s: step('mud02'), rate: 0.8 * rate, g: 0.45, fade: 0.08 }]),
  ...takes('step_grass', 0.7, [['L3', 'leaves02', 1.1], ['R2', 'leaves01', 0.9], ['L1', 'leaves02', 0.95], ['R3', 'leaves01', 1.05]],
    ([n, leaf, rate]) => [{ s: sand(n), rate: 0.95, g: 0.6, fade: 0.08 }, { s: step(leaf), rate, g: 0.45, fade: 0.1 }]),
  ...takes('step_straw', 0.7, [['leaves01', 1, 'wood01'], ['leaves02', 0.9, 'wood02'], ['leaves01', 0.85, 'wood02'], ['leaves02', 1.1, 'wood01']],
    ([leaf, rate, board]) => [{ s: step(leaf), rate, fade: 0.1 }, { s: step(board), rate: 0.8, g: 0.35 }]),
  ...takes('step_snow', 0.7, ['02', '05', '08', '14', 'and_ice_11'], (n) => [{ s: snow(n), fade: 0.12 }]),
  ...takes('step_wood', 0.7, [['01', 1, 'L1'], ['02', 1, 'R1'], ['03', 1, 'L2'], ['03', 0.88, 'R3']],
    ([n, rate, heel]) => [{ s: step(`wood${n}`), rate }, { s: stone(heel), g: 0.18 }]),
  // One clean tap each. The rough stone steps have too much grit in them for a smooth floor.
  ...takes('step_tile', 0.7, [[1, 'wood_hit_05', 1], [0.93, 'wood_hit_08', 1.1], [1.08, 'wood_hit_05', 0.88], [0.97, 'wood_hit_08', 0.95]],
    ([rate, heel, pitch]) => [{ s: step('stone01'), rate, fade: 0.1 }, { s: wood(heel), rate: pitch, at: 0.03, g: 0.35 }]),
  ...takes('step_concrete', 0.7, [['L3', 0.85], ['R2', 0.8], ['L1', 0.78], ['R1', 0.82]],
    ([n, rate]) => [{ s: stone(n), rate }, { s: step('gravel'), a: 0.02, b: 0.35, g: 0.3, fade: 0.15 }]),
  // A boot's thud, with the floor plate ringing under it. Slowed down, or it sounds like hammering.
  ...takes('step_metal', 0.7, [['wood03', 1, 'metal_sheet_05', 0.6], ['wood01', 1.05, 'metal_sheet_06', 0.75], ['wood03', 0.9, 'metal_sheet_05', 0.52], ['wood02', 1.05, 'metal_sheet_05', 0.68]],
    ([boot, rate, plate, slow]) => [{ s: step(boot), rate }, { s: wood(plate), rate: slow, g: 0.55, fade: 0.25 }]),
  ['shot_pistol', 0.8, [shot('1911_A_34P', 1.534, 2.34, 0.48), shot('Walther_PPQ_X_31P', 5.234, 5.64, 0.24, 0.6)], 4],
  ['shot_carbine', 0.85, [shot('Marlin_336_I_17P', 0.614, 1.62, 0.6)], 5],
  ['shot_shotgun', 0.95, [shot('Model_12_K_17P', 0.904, 2.11, 0.72)], 7],
  ['shot_smg', 0.7, [shot('Carl_Gustav_M45_G_22P', 4.204, 4.81, 0.36)], 4],
  ['shot_rifle', 0.8, [shot('AR-15_D_24P', 0.544, 1.35, 0.48)], 5],
  ['shot_lmg', 0.85, [shot('AK-47_C_31P', 0.344, 1.15, 0.48)], 5],
  ['shot_magnum', 0.95, [shot('1917_B_16P', 0.594, 1.9, 0.78)], 7],
  ['shot_scatter', 0.95, [shot('Nova_O_17P', 0.684, 1.69, 0.6), shot('Mossberg_N_26P', 7.944, 8.95, 0.6, 0.7)], 7],
];

// Loudness (RMS of the loudest 100 ms) for sounds that must match each other.
// The rest are only scaled to their peak.
const LOUDNESS = {
  groan: 0.2, growl: 0.27, zombie_death: 0.22, hit: 0.16, kill: 0.22, board_break: 0.17, board_nail: 0.13, hurt: 0.2, swing: 0.14,
  step_dirt: 0.13, step_grass: 0.12, step_straw: 0.12, step_snow: 0.13, step_wood: 0.15, step_tile: 0.13, step_concrete: 0.13, step_metal: 0.15,
  shot_smg: 0.24, shot_lmg: 0.3, shot_rifle: 0.28, shot_pistol: 0.27, shot_carbine: 0.3,
};

// --- Processing ---

const peakOf = (samples) => samples.reduce((top, v) => Math.max(top, Math.abs(v)), 0);

function load(name) {
  const bytes = fs.readFileSync(path.join(decoded, `${name}.f32`));
  return new Float32Array(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.length));
}

// One layer: cut, resampled, faded, and scaled to a peak of 1.
function cut(layer) {
  let samples = load(layer.s);
  const levels = [];
  for (let i = 0; i + BLOCK <= samples.length; i += BLOCK) {
    let sum = 0;
    for (let j = 0; j < BLOCK; j++) sum += samples[i + j] ** 2;
    levels.push(Math.sqrt(sum / BLOCK));
  }
  const top = Math.max(...levels);
  let from = Math.max(0, (levels.findIndex((v) => v > top * 0.03) - 1) * BLOCK);
  let to = Math.min(samples.length, (levels.length - [...levels].reverse().findIndex((v) => v > top * 0.012) + 3) * BLOCK);
  if (layer.a !== undefined) from = Math.round(layer.a * RATE);
  if (layer.b !== undefined) to = Math.round(layer.b * RATE);
  samples = samples.subarray(from, to);

  const rate = layer.rate || 1;
  const n = Math.floor((samples.length - 1) / rate);
  const result = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const k = Math.floor(i * rate);
    const f = i * rate - k;
    result[i] = samples[k] * (1 - f) + samples[k + 1] * f;
  }
  const fadeIn = Math.min(layer.in ? layer.in * RATE : 40, n >> 2);
  const fadeOut = Math.min((layer.fade || 0.03) * RATE, n >> 1);
  for (let i = 0; i < fadeIn; i++) result[i] *= i / fadeIn;
  for (let i = 0; i < fadeOut; i++) result[n - 1 - i] *= (i / fadeOut) ** 1.5;
  const peak = peakOf(result);
  for (let i = 0; i < n; i++) result[i] /= peak;
  return result;
}

function loudness(samples) {
  const span = RATE / 10;
  let best = 0;
  for (let i = 0; i < Math.max(1, samples.length - span); i += BLOCK) {
    let sum = 0;
    for (let j = 0; j < span; j++) sum += (samples[i + j] || 0) ** 2;
    best = Math.max(best, Math.sqrt(sum / span));
  }
  return best;
}

// Turns a mix up or down to a loudness, rounding off peaks that would clip.
function level(mix, target) {
  const top = peakOf(mix);
  for (let i = 0; i < mix.length; i++) mix[i] /= top;
  let gain = 1;
  for (let step = 0; step < 25; step++) {
    const now = loudness(mix.map((v) => 0.95 * Math.tanh(v * gain)));
    gain *= Math.min(2, Math.max(0.5, target / now));
  }
  gain = Math.min(gain, 12);
  for (let i = 0; i < mix.length; i++) mix[i] = 0.95 * Math.tanh(mix[i] * gain);
}

function writeWav(file, samples, peak) {
  const n = samples.length;
  const offset = samples.reduce((sum, v) => sum + v / n, 0);
  for (let i = 0; i < n; i++) samples[i] -= offset;
  const top = peakOf(samples);
  const bytes = Buffer.alloc(44 + n * 2);
  bytes.write('RIFF');
  bytes.writeUInt32LE(36 + n * 2, 4);
  bytes.write('WAVEfmt ', 8);
  bytes.writeUInt32LE(16, 16);
  bytes.writeUInt16LE(1, 20); // PCM
  bytes.writeUInt16LE(1, 22); // mono
  bytes.writeUInt32LE(RATE, 24);
  bytes.writeUInt32LE(RATE * 2, 28);
  bytes.writeUInt16LE(2, 32);
  bytes.writeUInt16LE(16, 34);
  bytes.write('data', 36);
  bytes.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) bytes.writeInt16LE(Math.round(samples[i] / top * peak * 32767), 44 + i * 2);
  fs.writeFileSync(file, bytes);
}

fs.mkdirSync(out, { recursive: true });
const wanted = RECIPES.filter(([name]) => name.includes(filter));
for (const [name, peak, layers, drive = 0] of wanted) {
  const parts = layers.map((layer) => ({ samples: cut(layer), start: Math.round((layer.at || 0) * RATE), gain: layer.g || 1 }));
  const mix = new Float32Array(Math.max(...parts.map((p) => p.samples.length + p.start)));
  for (const { samples, start, gain } of parts) {
    for (let i = 0; i < samples.length; i++) mix[start + i] += samples[i] * gain;
  }
  if (drive) {
    const top = peakOf(mix);
    for (let i = 0; i < mix.length; i++) mix[i] = Math.tanh(mix[i] / top * drive);
  }
  const target = LOUDNESS[name.replace(/_\d$/, '')];
  if (target) level(mix, target);
  writeWav(path.join(out, `${name}.wav`), mix, target ? peakOf(mix) : peak);
}
console.log(`${wanted.length} sounds written to ${out}`);
