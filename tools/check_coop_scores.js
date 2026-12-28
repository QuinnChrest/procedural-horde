// Used by test_coop.sh. Two players each played two runs. The game over must be
// on the server; the rematch ends as the game quits, so it may still be waiting.
const { DatabaseSync } = require('node:sqlite');
const { existsSync, readFileSync } = require('node:fs');

const logs = process.argv[2];
const saved = new DatabaseSync(`${logs}/coop.db`).prepare('SELECT run, player, name FROM runs').all();
const waiting = ['host', 'join'].map((side) => `${logs}/coop_board_${side}_unsent.json`)
  .filter(existsSync).flatMap((path) => JSON.parse(readFileSync(path, 'utf8')));
const runs = new Map([...waiting, ...saved].map((run) => [run.run, run.name]));
const count = (names, name) => names.filter((other) => other === name).length;
const good = ['HostBot', 'JoinBot'].every((name) =>
  count(saved.map((run) => run.name), name) >= 1 && count([...runs.values()], name) === 2)
  && new Set(saved.map((run) => run.player)).size === 2;
console.log(`SERVER ${saved.length} runs saved, ${waiting.length} waiting`);
process.exit(good ? 0 : 1);
