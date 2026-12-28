// The shared daily leaderboards: one small HTTP server over one SQLite file.
//
//   POST /scores                      saves one player's run
//   GET  /boards?date=..&version=..   the day's best runs, by round and by score
//
// Settings come from the environment: HOST, PORT, and DB (path of the score file).
import { createServer } from 'node:http';
import { DatabaseSync } from 'node:sqlite';
import { pathToFileURL } from 'node:url';

const MAX_BODY = 4096;
const BOARD_SIZE = 10;
const HOUR = 3600_000;
// Runs can arrive late, because the game keeps them until it can reach the server.
const DAYS_LATE = 7;

const LIMITS = {
  version: [1, 1_000_000],
  round: [1, 100_000],
  score: [0, 1_000_000_000],
  kills: [0, 10_000_000],
  squad: [1, 4],
};

class BadRequest extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

const isWhole = (value, [low, high]) => Number.isInteger(value) && value >= low && value <= high;
const dayOf = (time) => new Date(time).toISOString().slice(0, 10);

function readRun(run, now) {
  if (run === null || typeof run !== 'object') throw new BadRequest('expected an object');
  for (const field of ['run', 'player']) {
    if (typeof run[field] !== 'string' || !/^[0-9a-f]{32}$/.test(run[field])) throw new BadRequest(`bad ${field}`);
  }
  for (const [field, limits] of Object.entries(LIMITS)) {
    if (!isWhole(run[field], limits)) throw new BadRequest(`bad ${field}`);
  }
  if (typeof run.name !== 'string') throw new BadRequest('bad name');
  if (typeof run.date !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(run.date)) throw new BadRequest('bad date');
  // Dates in this form sort like text. The hour allows for a PC clock that runs fast.
  if (run.date > dayOf(now + HOUR) || run.date < dayOf(now - DAYS_LATE * 24 * HOUR)) throw new BadRequest('date out of range');
  // Removes invisible characters, then counts whole characters as the game does.
  const name = [...run.name.replace(/\p{C}/gu, '').trim()].slice(0, 16).join('') || 'Survivor';
  return { ...run, name };
}

async function readBody(request) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > MAX_BODY) throw new BadRequest('too large', 413);
    chunks.push(chunk);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new BadRequest('not JSON');
  }
}

export function createLeaderboard({ path = ':memory:', now = Date.now } = {}) {
  const db = new DatabaseSync(path);
  db.exec(`
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS runs (
      id INTEGER PRIMARY KEY,
      run TEXT NOT NULL UNIQUE,
      player TEXT NOT NULL,
      name TEXT NOT NULL,
      date TEXT NOT NULL,
      version INTEGER NOT NULL,
      round INTEGER NOT NULL,
      score INTEGER NOT NULL,
      kills INTEGER NOT NULL,
      squad INTEGER NOT NULL
    );
    CREATE INDEX IF NOT EXISTS runs_by_map ON runs (date, version);
  `);
  // The game sends a run again if it never heard back, so repeats are ignored.
  const insert = db.prepare(`INSERT INTO runs (run, player, name, date, version, round, score, kills, squad)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT (run) DO NOTHING`);
  // Each player's best run. The player key is private, so it is never selected.
  const best = (first, second) => db.prepare(`
    SELECT name, round, score, kills, squad FROM (
      SELECT *, ROW_NUMBER() OVER (PARTITION BY player ORDER BY ${first} DESC, ${second} DESC, id) AS place
      FROM runs WHERE date = ? AND version = ?
    ) WHERE place = 1 ORDER BY ${first} DESC, ${second} DESC, id LIMIT ${BOARD_SIZE}`);
  const boards = { round: best('round', 'score'), score: best('score', 'round') };

  async function answer(request) {
    const url = new URL(request.url, 'http://localhost');
    const route = `${request.method} ${url.pathname}`;
    if (route === 'POST /scores') {
      const run = readRun(await readBody(request), now());
      insert.run(run.run, run.player, run.name, run.date, run.version, run.round, run.score, run.kills, run.squad);
      return [200, { saved: true }];
    }
    if (route === 'GET /boards') {
      const date = url.searchParams.get('date') ?? '';
      const version = Number(url.searchParams.get('version'));
      if (!isWhole(version, LIMITS.version)) throw new BadRequest('bad version');
      return [200, { round: boards.round.all(date, version), score: boards.score.all(date, version) }];
    }
    if (route === 'GET /') return [200, { ok: true }];
    return [404, { error: 'not found' }];
  }

  const server = createServer(async (request, response) => {
    let status, body;
    try {
      [status, body] = await answer(request);
    } catch (error) {
      if (!(error instanceof BadRequest)) console.error(error);
      status = error instanceof BadRequest ? error.status : 500;
      body = { error: status === 500 ? 'server error' : error.message };
    }
    if (response.destroyed) return;
    response.writeHead(status, { 'content-type': 'application/json', ...(status === 413 && { connection: 'close' }) });
    response.end(JSON.stringify(body));
  });
  server.requestTimeout = 15_000;
  server.on('close', () => db.close());
  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { HOST = '127.0.0.1', PORT = '8080', DB = 'scores.db' } = process.env;
  const server = createLeaderboard({ path: DB });
  server.listen(Number(PORT), HOST, () => console.log(`Leaderboard on http://${HOST}:${server.address().port}, scores in ${DB}`));
  for (const signal of ['SIGINT', 'SIGTERM']) {
    process.on(signal, () => {
      server.close(() => process.exit(0));
      server.closeAllConnections();
    });
  }
}
