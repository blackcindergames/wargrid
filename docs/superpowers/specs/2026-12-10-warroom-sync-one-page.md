# War Room sync: one page

Goal (user, 2026-12-07): owner input never sits where nobody reads it. The deployed War Room also stores playtest sittings a player chose to send, and one sync command pulls the deploy's picks and sittings to the Mac at kickoff and wrap-up. No database: JSON files on the fly volume (owner agreed, 2026-12-07). Tooling, not a player package; this page and the failing tests are the deliverable, the build waits for the owner's word. Branch `warroom-sync` from `main` `be6d157e`.

## What the owner will notice

- Kickoff and wrap-up run `sh tools/warroom_sync.sh` first. It pulls the deploy's `picks.json`, `history.jsonl` and every sitting sent since the last sync, and the reads kickoff already does then see them: `tools/warroom_open.sh` lists answered deploy rounds beside the worktrees' ones, and new sittings land in `~/projects/wargrid-playtests/`, which kickoff already runs `tools/playtest_session.py` on. No `fly` command and no machine start by hand: the machine starts on the request (`auto_start_machines`, `warroom/fly/fly.toml`).
- A friend's sitting arrives without anyone passing files, once the game has "Send to the owner" (second slice).
- Local War Room servers and their picks work as today.

## Observations that would refute it

- A deploy pick or a sent sitting exists that kickoff did not list.
- The sync needs the owner each time (a prompt, a token paste, a `fly` command), so it gets skipped.
- A web build's send fails without saying so (the browser refuses the cross-site request).
- Friends do not press Send, so sittings still arrive as files or not at all (judged after the second slice).

Existing data first: no input has been lost yet. On 2026-12-07 the deploy held only `p15-heavies` picks, all recorded; they were read with `fly ssh sftp get /data/picks.json`. The game's playtest folder holds 41 sittings, all the owner's (largest 150 KB: two matches, 130 KB of commands, no screenshots); `~/projects/wargrid-playtests/` holds no web download yet. So the case for uploads is prospective (friends' sittings), and the case for the picks sync is the one manual `fly ssh` read so far.

## First slice

1. **Sittings on the deploy** (`warroom/internal/store`, `warroom/internal/web`): a `sittings/` folder beside the picks file (`/data/sittings/` on fly), one file per sitting, written as picks are (temporary file, fsync, rename, directory fsync). Routes:
   - `POST /sittings`: a JSON body of at most 8 MiB that is a filed sitting as the game checks one (`playtest_session.gd:40`: `format` 1, `matches` a list, `answers` and `checklist` objects) with `build` and `focus` strings and `started` matching `^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d$` (the UTC shape `playtest_session.gd:20` writes; it becomes part of a file name, so `../x` or `a/b` must never get that far); anything else is 400, a larger body 413, a full store 507. The answer is `{"name": ...}`: 201 for a new sitting; 200 with the same name only when the stored file's full sha256 equals the body's, so a retry never files it twice; 409 when a file of that name holds other bytes. The name is `session-<started, ":" as "-">-<first 8 hex of the body's sha256>.json`. Who may send: Q1. Web builds: Q2.
   - `GET /sittings.json?t=<admin token>`: the list, one row per sitting (`name`, `bytes`, `received`, `build`, `focus`, `started`).
   - `GET /sittings/{name}?t=<admin token>`: the stored bytes, `application/json`, `no-store`; any name not in the list is 404.
   Nothing stores the sender's address; the request log already leaves the query out.
2. **Sync command** `tools/warroom_sync.sh`: reads the admin token from the owner's file (Q3) and hands it to `curl` through a config on stdin (`curl -K -`), so it never shows in the process list or the output. It creates `~/projects/wargrid-private/warroom/` if missing and saves `picks.json` and `history.jsonl` there as `deploy-picks.json` and `deploy-history.jsonl`. It checks each listed name against `^session-\d{4}-\d\d-\d\dT\d\d-\d\d-\d\d-[0-9a-f]{8}\.json$` before writing anything (a name that fails is reported and skipped), fetches each sitting not yet in `~/projects/wargrid-playtests/`, checks the hash in its name, and prints `picks: N keys; sittings: K new` with the new names. Without the token file it prints one line naming the file and exits 1, so kickoff lists it instead of skipping silently.
3. **Kickoff reads the deploy copy**: `tools/warroom_open.sh` adds `deploy-picks.json` (with `main`'s rounds) to the worktrees it reads. `docs/kickoff.md` step 2 and `docs/wrapup.md` step 4 run the sync first; kickoff's "for a deploy, save `/picks.json?t=<admin token>` to a file" goes.
4. **Docs**: `warroom/README.md` (Routes, Fly), the agent map's War Room entry, the testing and tooling guide chapter.

The second slice is the game's "Send to the owner" on a filed sitting (desktop and, per Q2, web), its wording from a War Room wording round (Q6) and the player-experience reviewer; whether it follows at once is Q8. What the sender sees, each line's wording from that round:

- While sending, "Sending…"; on 201 or 200, "Sent".
- 413: too large, with an offer to send without screenshots.
- 507: the owner's server is full; the sitting stays on the sender's machine.
- Offline, refused or timed out: not sent, kept on the sender's machine, with Send again.
- Sending again after editing a sent sitting stores a second file (other bytes, other name); nothing is replaced.
- The first send after a quiet spell waits for the auto-stopped machine to start; the game shows "Sending…" through that wait (how long it takes is unmeasured; measure it in the build).

## Tests

Red now, in `warroom/internal/web/sittings_test.go`, through the HTTP handler only (they compile against today's code and fail on 404):

- WS1 `TestSittingUploadIsStoredAndListed`: a sent sitting answers 201 with a name of the pinned shape starting with its `started` time; the list has exactly that row (name, bytes, build, focus, started).
- WS2 `TestSittingDownloadIsTheUploadedBytes`: the download is the sent bytes, `application/json`, `no-store`; `..%2Fpicks.json`, `picks.json`, an unknown name and the name without `.json` are 404, so no read leaves the sittings folder.
- WS3 `TestSameSittingTwiceIsStoredOnce`: the second send answers 200 with the same name; the list has one row.
- WS4 `TestNotASittingIsRefusedAndNotStored`: not JSON, `{}`, format 2, `matches` a string, no `answers`, `started` a number, `started` as `/../../../x`, `../x` or `a/b`: each 400, nothing listed.
- WS5 `TestSittingOverTheCapIs413AndNotStored`: 8 MiB + 1 byte of valid JSON is 413, nothing listed.
- WS6 `TestSittingReadsNeedTheAdminToken`: with the secret set, the list and the download refuse no token, a wrong token, a round's token and a viewer's token (403), and admit the admin token.
- WS7 `TestSittingsSurviveARestart`: a new server on the same picks path lists the sitting (the volume, not memory, holds it).
- WS8 `TestSittingWithSameNameOtherBytesIs409`: a stored file of the sitting's name holding other bytes (planted in `sittings/` beside the picks file, since two real bodies cannot be made to share an 8-hex prefix on purpose) makes the send 409 and leaves that file unchanged.

Added with the build, once the questions are answered: a send behind the gate as Q1 decides; the web origin's preflight and `POST` (Q2), and a cross-site `POST` to `/r/.../pick` still 403; 507 at the store cap; the sync script against a local server with a temporary secret and token file (token absent from its output, a missing file exits 1).

## Numbers nobody picked

- Sitting cap **8 MiB** (WS5 pins it). Commands run about 15 KB per match minute (130 KB over 8.5 minutes), a marker screenshot is at most 96 KiB, 128 KiB as base64 (`marker_capture.gd:7`), so 8 MiB is a two-hour sitting with about 40 markers; the largest sitting so far is 150 KB.
- Store cap **256 MiB** of sittings on the 1 GB volume; past it a send is 507 ("sittings store full") and picks keep recording.
- Upload time: **120 s for `POST /sittings`** (`http.ResponseController.SetReadDeadline` on that route), 15 s `ReadTimeout` for everything else. At 15 s a 150 KB sitting needs about 80 kbit/s upstream but a full 8 MiB one about 4.5 Mbit/s; 120 s takes 8 MiB at about 0.6 Mbit/s. The other way out, a lower cap, would refuse long sittings with screenshots.
- Name hash: **8 hex** (32 bits) of the sha256. Two sittings collide only if they share the started second and those 32 bits; with the full-hash check that is a 409, never a lost or replaced sitting.

## Owner questions

- **Q1 Who may send.** Recommended: anyone with the game, with an optional "your name" field. `POST /sittings` needs no token and passes the gate like `/health`, held by the caps, the format check and dedup; every read stays admin-only. A token in a public build or this public repository would be public anyway. The name field is stored as typed and listed, never checked: it tells the owner whose sitting it probably is, nothing more. Cost if wrong: junk can fill the store to 507 until the owner clears it. Alternatives: no name at all; or a per-friend send code (`send:<name>`, revoked by removing the name from `WARROOM_VIEWERS`), pasted into the game once: tells for sure who sent what, one more step per friend.
- **Q2 Web builds in the first slice.** Recommended: yes, since the web build can only download today. The web build lives at the address in `docs/development.md` (the `blackcindergames.com` one; the first `pdstuber.dev` address only redirects) and War Room at `warroom.pdstuber.dev` (`warroom/README.md`, Fly): different sites, so the browser sends `Sec-Fetch-Site: cross-site` and Go's `CrossOriginProtection` refuses the `POST`. The fix bypasses it for `POST /sittings` alone and answers `Access-Control-Allow-Origin` for one configured origin (`WARROOM_GAME_ORIGIN`); picks keep today's protection. Alternative: desktop first, web later.
- **Q3 Where the admin token lives.** Recommended: `~/.config/wargrid/warroom-admin.token`, mode 600, which the owner creates once (`WARROOM_SECRET=... go run . token admin` in `warroom/`, output to that file). Only the sync script reads it and it refuses a file others can read; agents run the script, never read the file. Fly secrets cannot be read back: if the owner no longer has `WARROOM_SECRET` anywhere, the only way to an admin token is setting a new secret, which cuts every viewer link and round token handed out so far. Alternative: the macOS Keychain (`security find-generic-password -w`), whose prompt can stall an unattended run.
- **Q4 How long sittings stay on the volume.** Recommended: the sync deletes a sitting from the deploy once the Mac's copy matches its hash (one more admin route, `DELETE /sittings/{name}`), so a friend's notes stay on the internet until the owner downloads them, usually within days, and the consent line can say so. Alternative: keep everything up to the 256 MiB cap.
- **Q5 Screenshots.** Recommended: send them inside the sitting, as filed; they are what a marker points at. A sitting holds no player, machine or account names (only build, focus card, answers, markers and match records); the in-game screenshots are the only extra. Alternative: strip `jpg` fields before sending (smaller).
- **Q6 The Send button's wording and consent line.** Owner wording, in a War Room wording round with the second slice, the player-experience reviewer on the candidates. The line must say what is sent, where, for how long (Q4), that a name is optional (Q1), and that sending is optional. Recommended draft for the round: "Send these notes to the developer? Your answers, markers with their screenshots and the match replays go to his server and are deleted there once he has downloaded them. A name is optional; nothing else about you is sent."
- **Q7 Local branch servers forwarding picks to one store.** Recommended: no. `warroom_open.sh` already reads every worktree's `picks.json` and, after this slice, the deploy copy; forwarding would add a network write to every local pick and a failure mode while the deploy sleeps. Alternative: forward.
- **Q8 When the game's Send button comes.** Recommended: right after the first slice, as its own small package with the Q6 wording round before its build; until then the server side only pays off for the picks sync. Alternative: build the server side now and leave Send for later, with friends still sending files.

## Decided for you

- One JSON file per sitting beside `picks.json`, no index file: the list is the folder.
- Dedup by content hash; names keep the `started` time first, so they sort as the game's own `session-<started>.json` files do, and the hash part keeps two sittings started in the same second apart.
- 201 for new, 200 for known, so the game can retry a send safely.
- The sync reuses the folders kickoff already reads; deploy picks go to the private notes repository, sittings to `~/projects/wargrid-playtests/`.
- The upload check is the game's own sitting check plus the three strings the name and the list need.

## Out

The game's Send button and its wording (second slice, Q8); any `fly` command, secret change or deploy (owner approval, `warroom/README.md` Fly); a sitting viewer in War Room; forwarding local picks (Q7 unless the owner says yes); per-sender attribution (Q1's alternative); retention timers.
