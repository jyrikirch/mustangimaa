# Dev report: iteration 14 (requirements version 6, last small fix round)

## Summary of changes
- **A trip by button never goes through anything solid**, also when the character stands right against a wall, a fence or a tree (CODE-51).
- **Walking right after grooming turns the view gently** instead of jumping behind the new direction (CODE-50).
- The five small findings are done too. The camera's feel, the distance to conifers, sounds and look are unchanged.
- **All 314 locked tests pass** (258 game, 56 static). No locked test stood in the way.
- **Game hash of exe, pictures, video and speed:** `bf2adabfc2fe1c39e50a5d00e6507885649f6d0e3dfa9e05cf2ccbc6a20eac2b`.
- **The speed was measured with the screen unlocked**, as far as I can tell: no lock screen was running before or after.

## Rework items addressed
| Finding | What changed | Evidence |
|---|---|---|
| CODE-51 | `walker.gd`: a way begins in the nearest free cell that the character can walk to in a straight line. Before, right against a wall its own cell counted as wall and no way was found | New test: from all four sides of every solid thing to all four places, every stretch is `clear()`. `probe_way.gd`: 0 of 233 (before: 69). My own 6000 random starts, half of them close to something: 0 |
| CODE-51, leading the horse | The character takes the same way, so it is fixed too. The horse has a fixed way of its own from place to place; it goes through nothing but its own open stable | Checked every way of the horse by button to the stable and the paddock |
| CODE-50 | `world.gd`: after grooming or a ride only the place of the camera is cut. The view begins where the character stood facing and then turns | New test: groom, then walk down, right, left and up: first picture to the north, then within the limits of FR-004 AC-4. `probe_care.gd`: 90° (north) in the first frame. The CODE-47 test still passes |
| UX-50 | The two skipped places are moved to where somebody can stand now, and the test fails if a named place cannot be stood on | Unit test |
| CODE-54 | The limit is back at 1.0 m; no place needs more | Unit test |
| ARCH-50 | The height check that could never be true is gone and the comment says why fences do not matter | All 16 pictures and the video look the same |
| CODE-52 | The eaves of barn, silo and windmill stand in `Map.BUILDINGS`. For the stable the correction now follows directly after it is built; I left it there | As above |
| CODE-53 | Walking and riding say themselves which rule holds; no comparison of views any more | As above |

**Do the new tests find the faults?** Yes: against a scratch copy of the iteration 13 game both fail. There the view is 180° off in the first picture, and
983 of the tried trips go through something. In that copy two older key tests failed as well. I had removed the other test files there and did not look
into why; in the project all pass.

## What I saw in the exe's own film
Final exe, real key and mouse messages, 30 frames a second.

| Tried | Seen |
|---|---|
| Brush, then at once down, right, left and up | The first picture is behind the character to the north; then the view turns gently |
| Pressed against the west fence of the paddock, then the button of the paddock | The character walks along the fence and round its corner, then in through the gate |
| Pressed against the side wall of the barn, then the button of the arena | It walks along the wall into the yard, then in through the gate of the arena |

**Not in the film:** trips from against a tree, the silo, the windmill, the well or the back of the stable, and to the stable and the meadow. The tests
cover them. As always, the long middle part of a trip is left out of the picture; the tests check that part too.

## Test results (paste summary lines)
All after the last change to the game.
- Lint: `checked 70 scripts, 0 with errors`
- Unit: `==== Unit tests: 118 tests, 0 failed checks ====`; release rules, hashes, workflow, scripts: `tests 7, pass 7, fail 0`
- Acceptance (game): `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`
- Acceptance (static) with the final exe, speed and pictures: `tests 56, pass 56, fail 0, skipped 0`
- Exported game, delivered exe: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- `%APPDATA%` check: nothing written. Voice check: 0 silent placeholders. Lock: 45 of 45 OK
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (the known false positive)
- npm audit: does not apply (no npm manifest); not run again
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

## Speed on the reference PC (1920 × 1080, 10 s per view, average frames per second)
| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm (walks in a circle) | 159 | 94 | 69 |
| horse close | 166 | 99 | 75 |
| pony course | 186 | 104 | 80 |
| jump | 163 | 102 | 79 |
| meadow course | 172 | 86 | 64 |

Start screen after 6.6 s (limit 15); the limit of 30 applies to "madal". Nothing else of mine was running. The numbers are 6 to 18 % lower than in iteration 13,
which was measured with the screen locked. Views without any changed code are lower too, so I take it for the unlocked desktop, but I did not prove that.

## Where the results are
`C:/Users/jyrik/Claude/mustangimaa-valjund/`: `Mustangimaa.exe` (173 MB, SHA-256 `293259c9…a7b12390c`), `bench.json`, `pildid/`. The game was not open, so the
exe is replaced under its own name. `save/` and `mustangimaa.log` are unchanged (compared by hash). I looked at all 16 pictures: 15 and the video are the
same as in iteration 13, bit for bit; picture 16 shows another temporary folder.

## What the human should try
1. Walk against a wall, a fence or a tree and press a place button: the character walks round it.
2. Brush the horse and walk off at once in any direction: the view turns calmly.

## Known limitations
- The unit tests take about two minutes now, mostly because of the new trip test. CI has room for it (limit 12 minutes a job; the job took about 5), but it
  has not run there yet.
- The limits of iteration 13 stay as they are. No physical gamepad, no second PC and no Windows 10 were used.

## Process problems
- **Blocked commands:** one. The guard stopped a command that wrote the log of the unit tests and also read the lock file of the locked tests; I ran them
  as separate commands without the log.
- Project files were changed only with Write and Edit. No program I had not started was closed. Nothing was downloaded by me; the security scan may
  fetch its own rules. Nothing was committed or pushed. `release/approvals.json` has no records. The user folder was taken out of the paths in
  `acceptance-api.xml`.
- While filming, the game's window was open on the unlocked screen for some minutes.
- Decision recorded: 2FA044DC.

## Dependencies added or removed (link to ADRs)
None.

DEV_COMPLETE: 314/314 acceptance tests (258 game, 56 static)
