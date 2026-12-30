# Dev report: iteration 2

## Summary of changes
- **Release gated by tests and scan** (`.github/workflows/ci.yml`; `release.yml` deleted): the release is now job
  `release` in `ci.yml` with `needs: [test, scan]` and `if: github.event_name == 'push' && github.ref == 'refs/heads/main'`.
  No other workflow exists, so no path reaches `gh release create` without the scan. One `GODOT_VERSION`; the
  duplicated lock and test steps are gone. Runs on main are no longer cancelled half-way (`cancel-in-progress`
  only for pull requests; the release job has its own `release` concurrency group).
- **Scan step**: the template lines are unchanged. When the scan is COMPLETE but has findings (exit 1), the step
  passes only if `scan.mjs --check-triage` finds every finding ID in the new `.github/SCAN-TRIAGE.md`. INCOMPLETE
  (exit 2) always fails. Reason: the factory's own `scan.mjs:46` is the confirmed false positive from iteration 1.
  It cannot be suppressed in the byte-identical copy, so without this the scan job would fail on every run and
  block every release. The triage file lists the Linux ID `SCAN-20b54c78`, computed with the scan's own
  `findingId()` formula for the forward-slash path, and the Windows ID `SCAN-133d25ca`. **The security reviewer
  should confirm this mechanism and the Linux ID.**
- **Read-aloud on focus and hover** (`src/game/ui.gd` `voice()`, `src/core/core.gd` `names_read_aloud()`,
  `speak_name()`): when read-aloud is on, every button, text field, slider and on/off choice says its text key when
  it gets keyboard or gamepad focus, and after 0.5 s of mouse hover. Focus that the UI moves itself (on a screen
  rebuild) is not spoken. A control that appears under a mouse that has not moved is not spoken either. No toast is
  shown. Before a profile exists (start screen, new-player form), names are read unless the form's own
  read-aloud choice is off. A child who cannot read could not turn it on.
- **Icon-only buttons now have visible names**: care, water, place, food, gear ("Lapsevanemale"), pause ("Paus")
  and speaker ("Loe ette") are tiles with the picture above the name (24 px text). Coat colours show a colour
  swatch beside a white name. Faces speak "create.picture". Gate answers speak `num.N` or `shape.*`.
- **Contrast and states** (`ui.gd` theme constants, with the ratios in the comments): darker button greens, a dark
  navy focus ring drawn outside the button, white text fields with dark text, and dark blue error text in a
  bordered box. A selected choice is a pressed toggle button with a gold border instead of dimmed others (UX-3).
  On/off settings and the new-player read-aloud choice are two buttons, "Sees" and "Väljas", instead of a switch
  whose state showed only as a small low-contrast picture. A low bar blinks by fading, not by turning red.
- **Profile-creation errors** (UX-2): shown right under the field concerned (name field or age choices), spoken
  (including "choose age group"), and the focus moves to that field. The horse-naming error is shown and spoken
  the same way. The keyboard focus stays on the same control when a screen only changes state (UX-4). The panel
  is fitted again after the first layout pass, so flow rows such as the food panel are no longer cut off.
- **NFR-006 / ARCH-2 / SEC-F-5**: I reproduced that a windowed run wrote `shader_cache/*.cache` files under
  `%APPDATA%\Godot\app_userdata\Mustangimaa`. Now:
  - `rendering/shader_compiler/shader_cache/enabled=false`.
  - `main.gd` `_exit_tree()` removes the empty engine folders. Removal only succeeds on empty folders.
  - New release step `tools/release/check-no-appdata.sh` runs the exported exe headless with `APPDATA` and
    `LOCALAPPDATA` pointed at empty folders, and fails if anything is left there.
  - Verified locally from source with a windowed run (`APPDATA` redirected): nothing is left.
- **SEC-F-4**: `application/config/disable_project_settings_override=true`, so an `override.cfg` next to the exe
  is ignored.
- **SEC-F-7** (low, done while the file was open): the export preset excludes `save/*`, `logs/*`, `*.bak`,
  `*.rikutud`, `*.tmp`, `*.log`, `seaded.json` and `.unit-tmp/*`.
- **ARCH-3**: Renovate no longer auto-merges Godot minor versions; patch versions still auto-merge.
- **ARCH-9 / CODE-3**: RUNBOOK fixes:
  - the wrong Python unittest line is replaced by the lint and unit commands
  - Python 3.15.2 and VLC 3.0.20 are recorded
  - it says that debug builds never ship
  - it describes the new release gating and the triage file
  - ADR-003 is amended.
- **Unit tests** (red, then green): `tests/unit/test_read_names.gd` (3 tests, the read-aloud decision and no toast)
  and `tests/unit/test_project_settings.gd` (3 tests: override, shader cache and engine log off, export excludes).
  The export test failed before the preset change.

## Rework items addressed (iteration > 1)
| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | SEC-F-1 | Not done, as directed: the human accepted the missing threat model as a known risk for version 1 (human decision B962569E-5C54-4892-B874-5CB7939B7B02). No ADR-004 was written. | — |
| 2 | ARCH-1, SEC-F-3 | The release is job `release` in `ci.yml` with `needs: [test, scan]` and runs on push to main only. `release.yml` is removed. The scan must be COMPLETE with every finding triaged (`.github/SCAN-TRIAGE.md`). | `grep -n "needs:" .github/workflows/*.yml` gives `ci.yml: needs: [test, scan]`. Local scan: `SCAN COMPLETE: findings=1 blocking=1`, then `--check-triage`: `TRIAGED: every finding ID appears in the report`. Not yet run on GitHub. |
| 3 | UX-1 (FR-019 AC-2, G-1) | `voice()` on every button, text field, slider and on/off choice: speaks on `focus_entered` and after 0.5 s of `mouse_entered`. Icon-only buttons have visible names and spoken keys. | Windowed check run (Godot 4.8, read-aloud on): keyboard focus move to the name field spoke `create.name`; hover over "Alustame!" spoke nothing at once and `create.start` after 0.5 s; automatic focus on rebuild spoke nothing. Gamepad uses the same `focus_entered` path (ui_* actions mapped to the pad). Unit: `test_read_names` 3/3. |
| 4 | UX-2 | Error text `ERROR = Color(0.08, 0.27, 0.55)` in a bordered box. Contrast **6.9:1** on the panel in the worst case (92 % panel over black), 8.2:1 over white (was 1.4:1). The box sits under the field concerned. Both errors ("Kirjuta siia nimi." and "Kui vana sa oled?") are spoken, and focus moves to the name field or the first age button. | Windowed check run: name error gave focus=LineEdit, speaking `name.empty`; age error gave focus on `age.3-4`, speaking `create.age`. Screenshots reviewed. |
| 5 | UX-5 | White button text on normal `(0.22,0.40,0.18)` **6.8:1**, hover `(0.27,0.46,0.22)` **5.4:1**, pressed/selected `(0.16,0.31,0.13)` **9.4:1** (was 3.9:1). Focus ring: navy `(0.10,0.12,0.40)`, 5 px, outside the button, **11.1:1** against the panel. The selected border (gold) is 6.5:1 against the pressed green. No more 55 % dimming, which also lowered text contrast. | Computed with the WCAG relative-luminance formula; values in `ui.gd` comments. Screenshots of the new-player form, stall, food and settings screens reviewed. |
| 6 | gate: UI review N/A | Not a developer item (ui-reviewer / orchestrator). | — |
| 7 | gate: UX MANUAL checks | Not a developer item (ux-reviewer). | — |
| (*) | ARCH-2, SEC-F-5 | Shader cache off. Empty engine folders removed on exit. Release-job check `tools/release/check-no-appdata.sh`. | Before: a windowed run with `APPDATA` redirected left 7 `.cache` files. After: nothing left (no files, no folders). Unit `test_project_settings`. |
| (*) | SEC-F-4 | `application/config/disable_project_settings_override=true` | Unit `test_project_settings.test_override_cfg_is_ignored` |
| extra | SEC-F-7, ARCH-3, ARCH-5, ARCH-9, CODE-3, UX-3, UX-4 | See the summary above. | Unit `test_export_excludes_local_save_data`, `renovate.json`, RUNBOOK |

## Test results (paste summary lines)
- Lint / typecheck (GDScript parse and compile, `tools/ci/check_scripts.gd`): `checked 23 scripts, 0 with errors`
- Unit: `==== Unit tests: 32 tests, 0 failed checks ====`
- Acceptance (game, headless Godot 4.8): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static, `node --test tests/acceptance/static/`): `tests 27 · pass 26 · fail 0 · skipped 1`. The skipped test is
  NFR-007 exe size, which runs in the release job with `MUSTANGIMAA_EXE`.
- Test lock: `sha256sum -c tests/acceptance/.lock` reported every file OK.
- npm audit: not applicable. `npm audit --omit=dev` stops with `ENOLOCK`: the project has no package.json or
  lockfile and no npm dependencies.
- Security scan (unchanged `.github/security-scan/scan.mjs`, pinned semgrep 1.189.0, gitleaks 8.30.1, trivy 0.77.0):
  `SCAN COMPLETE: findings=1 blocking=1`. The only finding is the known `SCAN-133d25ca` (the factory's own
  `scan.mjs:46`). `--check-triage` against `.github/SCAN-TRIAGE.md` printed `TRIAGED`. Nothing new in project code.
- JUnit results written to `results/acceptance-api.xml` (node:test junit reporter) and `results/acceptance-ui.xml`
  (from the Godot runner log via `tools/ci/godot-log-to-junit.mjs`; a Godot project has no Playwright): yes. No
  secrets. `acceptance-api.xml` contains local file paths of the test files.

## Dependencies added or removed (link to ADRs)
- None added or removed. ADR-003 is amended for the single workflow with the gated release job and the scan
  triage file.

## Known limitations
- **Not run on GitHub yet**: the merged workflow, the triage step on the Linux runner (the ID `SCAN-20b54c78` is
  computed, not observed) and `check-no-appdata.sh` against a real exported exe. There are no export templates on
  this PC. Merge condition 2 (CI green on the PR head) will show whether these work.
- The engine still creates empty `%APPDATA%\Godot\app_userdata\Mustangimaa` folders while the game runs. They
  are removed on a normal exit, but not if the process is killed. No file is ever written there.
- Child names on the start screen have no voice line, so the profile buttons are not read. The face picture
  identifies the child.
- Settings sliders keep Godot's default slider look.
- Voice files are still silent placeholders (from iteration 1), so read-aloud cannot be heard until real voice
  lines replace them. The logic is verified through `core.speaking()`.
- Not changed in this iteration: ARCH-6, ARCH-7/CODE-1/CODE-2 (splitting `core.gd` and `ui.gd`; `ui.gd` grew to
  772 lines), ARCH-8, SEC-F-2, SEC-F-6, SEC-F-8, CODE-4, UX-6, UX-7, UX-9.
- P-1 (SIGNOFF.json `prototype_sha256`) is the orchestrator's item.
