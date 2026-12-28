import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, beforeEach, test } from 'node:test';
import { createLeaderboard } from './server.js';

const NOW = Date.parse('2027-01-10T12:00:00Z');
const open = [];
let base;
let count = 0;

async function start(options = {}) {
  const server = createLeaderboard({ now: () => NOW, ...options });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  open.push(server);
  return server;
}

async function stop(server) {
  server.close();
  server.closeAllConnections();
  await once(server, 'close');
}

const urlOf = (server) => `http://127.0.0.1:${server.address().port}`;
const id = (text) => Buffer.from(String(text)).toString('hex').padStart(32, '0');
const run = (player, changes = {}) => ({ run: id(`r${++count}`), player: id(player), name: player, date: '2027-01-10',
  version: 1, round: 5, score: 100, kills: 3, squad: 1, ...changes });
const post = (body) => fetch(`${base}/scores`, { method: 'POST', body: typeof body === 'string' ? body : JSON.stringify(body) });
const boards = async (date = '2027-01-10', version = 1) => (await fetch(`${base}/boards?date=${date}&version=${version}`)).json();
const names = (rows) => rows.map((row) => row.name);

beforeEach(async () => { base = urlOf(await start()); });
after(async () => { for (const server of open) if (server.listening) await stop(server); });

test('the two boards rank differently', async () => {
  await post(run('Runner', { round: 12, score: 4000 }));
  await post(run('Shooter', { round: 9, score: 15000 }));
  const day = await boards();
  assert.deepEqual(names(day.round), ['Runner', 'Shooter']);
  assert.deepEqual(names(day.score), ['Shooter', 'Runner']);
});

test("a player's best round and best score can come from different runs", async () => {
  await post(run('A', { round: 9, score: 10 }));
  await post(run('A', { round: 2, score: 900 }));
  const day = await boards();
  assert.deepEqual([day.round.length, day.round[0].round, day.score.length, day.score[0].score], [1, 9, 1, 900]);
});

test('players who share a name stay separate', async () => {
  await post(run('A', { name: 'Survivor' }));
  await post(run('B', { name: 'Survivor' }));
  assert.equal((await boards()).round.length, 2);
});

test('sending the same run twice succeeds but saves it once', async () => {
  const first = run('A');
  assert.equal((await post(first)).status, 200);
  const again = await post({ ...first, player: id('B'), name: 'B' });
  assert.deepEqual([again.status, await again.json()], [200, { saved: true }]);
  assert.deepEqual(names((await boards()).round), ['A']);
});

test('days and map versions are separate', async () => {
  await post(run('A', { date: '2027-01-09' }));
  await post(run('B', { version: 2 }));
  assert.deepEqual((await boards()).round, []);
  assert.deepEqual(names((await boards('2027-01-09')).round), ['A']);
  assert.deepEqual(names((await boards('2027-01-10', 2)).round), ['B']);
});

test('ties go to whoever arrived first, and boards stop at ten', async () => {
  for (let i = 0; i < 12; i++) await post(run(`P${i}`));
  assert.deepEqual(names((await boards()).round), Array.from({ length: 10 }, (_, i) => `P${i}`));
});

test('player keys are never shown', async () => {
  await post(run('A'));
  assert.ok(!JSON.stringify(await boards()).includes(id('A')));
});

test('names are cleaned', async () => {
  await post(run('A', { name: ' \u202eBad\u0000 name that is far too long' }));
  await post(run('B', { name: '\u200b ', round: 1 }));
  assert.deepEqual(names((await boards()).round), ['Bad name that is', 'Survivor']);
});

test('impossible runs are refused', async () => {
  const bad = [{ round: 0 }, { round: 1.5 }, { round: '5' }, { score: -1 }, { squad: 5 }, { version: null }, { name: 7 },
    { run: 'x' }, { player: undefined }, { date: 'today' }, { date: '2027-01-11' }, { date: '2027-01-02' }];
  for (const changes of bad) assert.equal((await post(run('A', changes))).status, 400, JSON.stringify(changes));
  for (const body of ['', 'nope', 'null', '[]']) assert.equal((await post(body)).status, 400, body);
  assert.equal((await post('x'.repeat(50_000)).catch(() => ({ status: 413 }))).status, 413);
  assert.deepEqual((await boards()).round, []);
  assert.equal((await post(run('A', { date: '2027-01-03' }))).status, 200);
});

test('unknown pages are refused and the health check answers', async () => {
  assert.equal((await fetch(`${base}/nothing`)).status, 404);
  assert.equal((await fetch(`${base}/boards?date=2027-01-10`)).status, 400);
  assert.equal((await fetch(`${base}/`)).status, 200);
});

test('scores survive a restart', async () => {
  const folder = mkdtempSync(join(tmpdir(), 'horde-board-'));
  try {
    const path = join(folder, 'scores.db');
    let server = await start({ path });
    base = urlOf(server);
    await post(run('A'));
    await stop(server);
    server = await start({ path });
    base = urlOf(server);
    assert.deepEqual(names((await boards()).round), ['A']);
    await stop(server);
  } finally {
    rmSync(folder, { recursive: true });
  }
});
