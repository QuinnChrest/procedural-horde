# Leaderboard server

One Node program (`server.js`) that stores runs in one SQLite file. It needs Node 24 or newer and no
packages. The game works without it, showing only the scores saved on each PC.

## Try it on this PC

From this folder, `node server.js` serves `http://127.0.0.1:8080`. Put that address in the game's
`project.godot`, under `[leaderboard]`:

    server_url="http://127.0.0.1:8080"

`node --test` runs the server's tests.

## Put it online with Railway

Any host works if it runs Node and has a **persistent disk**. Without one, scores vanish at each
redeploy. These steps use [Railway](https://docs.railway.com/pricing/plans), whose Hobby plan was $5 a
month in December 2026. They follow Railway's documentation and have not been run yet.

From this folder:

1. `npm i -g @railway/cli`, then `railway login`
2. `railway up --new --name horde-leaderboard` creates the project and service, and uploads this folder.
   `railway status` should then show the service as linked.
3. `railway volume add --mount-path /data` adds the disk.
4. `railway variable set HOST=0.0.0.0 DB=/data/scores.db`
5. `railway up` again, so the new settings are in use.
6. `railway domain` prints the public address. Opening it should show `{"ok":true}`.
7. Set `server_url` in `project.godot` to that address, starting with `https://`, and give friends that copy.

Check the disk once: play a run, `railway up` again, and see that the score is still there.

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `HOST` | `127.0.0.1` | Address to listen on; `0.0.0.0` accepts connections from outside |
| `PORT` | `8080` | Most hosts set this themselves |
| `DB` | `scores.db` | Where scores are stored |

## Rules

- `POST /scores` saves a run, and `GET /boards?date=2027-01-10&version=1` returns the top ten of each board.
- Each install has a private random key, so players who share a name stay separate. The key is never shown.
- Every run has its own ID, so sending it twice saves it once.
- Runs are accepted up to seven days late, for games that were offline.
- The server trusts the scores it is sent and only refuses impossible values. Someone determined can fake one.
