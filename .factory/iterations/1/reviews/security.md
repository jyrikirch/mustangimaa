# Security review: iteration 1
Reviewer: security-reviewer · Date: 2026-12-20 · Verdict: fail · Critical: 1 · High: 0 · ESCALATE_RECOMMENDED: yes

## Method (what you did, including commands run and tools that were unavailable)
- Scope: static review of `projects/mustangimaa` (Godot 4.8 / GDScript offline Windows game, no web interface, no
  server). Requirements v1 (SIGNED_OFF, decision 968CBDD7-…), SEC-001..SEC-007, NFR-001..NFR-014.
- Threat model check: listed `.factory/adr/` (ADR-001..003) and searched requirements, ADRs, RUNBOOK and JUHEND for
  STRIDE / threat / ohumudel. Nothing found.
- Manual trace of every entry point to its sinks:
  - Save folder files (untrusted, copied between PCs): `profile_store.gd` (candidate_ids, _read, quarantine, save,
    delete) -> `profile_schema.gd` (UTF-8 check, size cap, JSON parse, strict allow-list sanitiser) -> core/UI.
  - Machine settings `seaded.json` (`core.gd:111-128`, 64 KiB cap, per-key allow-list).
  - Keyboard/mouse/gamepad input and typed names/answers (`core.gd` _check_name, answer_typed, parent gate).
  - Sinks: file system (paths only from directory listings and `"p"+Crypto random hex`), Label/Button text (no
    RichTextLabel/BBCode), `load()` (only `res://` constants plus catalogue-validated keys), the log
    (`game_log.gd`, names masked, size-capped, rotated).
  - CI/CD: `ci.yml`, `release.yml`, `tools/ci/install-godot.sh`, `tools/release/sbom.mjs`, `renovate.json`,
    `export_presets.cfg`, `project.godot`.
- Commands run (evidence below): `scan.mjs --verify` (VERIFIED), `shasum -a 256 -c SHA256SUMS` on the Cloudflare
  guides (all OK), `sha256sum` of `.github/security-scan/*` against the plugin copy (scan.mjs and scanners.json
  identical), `git ls-remote --tags` for the three pinned actions (each SHA is the real tag v7.0.1 / v7.2.0 / v4.2.2),
  inspection of semgrep `paths.scanned` and `errors`, `.godot/editor/filesystem_cache10` (resource types).
- Local validation with the installed Godot 4.8.stable.official (headless, scripts kept under
  `.factory/iterations/1/reviews/security-screens/`):
  - `deep.gd`: `Schema.parse` on JSON nested 100 / 2 000 / 100 000 levels and 200 000 levels inside an unknown field:
    all return `{}` in <= 12 ms, no crash (Godot's JSON depth limit holds; the profile is rejected cleanly).
  - `settings.gd`: printed `application/config/disable_project_settings_override = false`,
    `rendering/shader_compiler/shader_cache/enabled = true`, file logging off.
- Not available: `gh` CLI (cannot read branch protection, repository rulesets or the release-immutability setting
  of github.com/jyrikirch/mustangimaa); Godot export templates (cannot build the exe and inspect the pck); no
  container runtime (not needed: no image).
- Did not read other reviewers' reports. No repository text tried to instruct the reviewer (searched for
  prompt-injection phrases; none found).

## Security review only: findings
| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | critical | confirmed | CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` holds only ADR-001 (stack), ADR-002 (assets), ADR-003 (CI); no STRIDE-lite model anywhere (grep for stride/threat/ohumudel: 0 hits). The data is a child's personal data: REQUIREMENTS SEC-001 ("lapse isikuandmestik"), A-05. Per the review method a missing threat model for sensitive data is critical, so ESCALATE_RECOMMENDED. | Not a direct exploit. The unanalysed trust boundaries are exactly where this review found gaps: the exe folder as an untrusted, copied folder (SEC-F-4), the engine download as a build input (SEC-F-2), and the release pipeline that publishes without the scan gate (SEC-F-3). Each was missed because no model named the boundary. | - | Add `ADR-004-threat-model.md` (STRIDE-lite). Cover the assets (child name and progress; release exe integrity), the actors (child, parent, someone handing over a copied folder or USB stick, upstream Godot, GitHub Actions), the trust boundaries (save folder, exe folder incl. `override.cfg`, Documents fallback, CI download, release publication) and one line per STRIDE letter with its control and test. Link SEC-001..007. Cheap to fix, and it closes the escalation. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 | SMB-SUP-4 | - | `tools/ci/install-godot.sh:17-22`: `SHA512-SUMS.txt` is downloaded from the same `releases/download/${ver}` location as the editor and export templates, and the files are checked against it. No hash is pinned in the repo (compare `.github/security-scan/install-pinned-scanner.sh`, which pins scanner hashes in `scanners.json`). The release job that runs this binary holds `contents: write`, `id-token: write`, `attestations: write` (`release.yml:17-20`). | Someone who can change assets of the existing `4.8-stable` GitHub release (a stolen Godot maintainer token, or a mutable release) uploads a trojaned export template plus a matching SHA512-SUMS. The next push to main installs it (the check passes). The export embeds attacker code in `Mustangimaa.exe`. The job signs it with a valid sigstore provenance and publishes it to parents. The checksum and `gh attestation verify` in JUHEND then vouch for the malicious exe. Guide rule: "a checksum fetched from the same untrusted location does not establish independent integrity". Rated medium, not high: it needs an upstream compromise of an existing release, HTTPS to github.com holds, and Renovate's 3-day age already applies to new versions. | - | Pin the SHA-512 of `Godot_v4.8-stable_win64.exe.zip` and `Godot_v4.8-stable_export_templates.tpz` in the repo (for example next to `GODOT_VERSION` or in a `tools/ci/godot.sha512`). Have Renovate's custom manager update version and hashes together, so a reviewed PR is the only way they change. Optionally also verify the hash against Godot's signed tag or a second source. |
| SEC-F-3 | medium | confirmed | CWE-693 | A08 | SMB-SUP-5 | - | `release.yml:4-6`: `on: push: branches: [main]`, a single job, no `needs:` on the `ci.yml` `scan` job and no scan step. It runs tests and publishes (`gh release create`, `release.yml:65-70`) whether or not semgrep/gitleaks/trivy pass. RUNBOOK "Urgent security patch" step 2 relies on a human waiting for green CI. | A commit that reaches main (a direct push by the owner, an auto-merged Renovate branch (`automergeType: branch`), or a merge while the scan is red) ships to parents in the same minutes even if the shared scan flags a leaked secret, an injection or a vulnerable component. The scan becomes advisory for the only shipping path. The branch-protection side is unknown (see the safe check); the missing gate in the workflow is confirmed from the source. | - (the missing gate in release.yml is confirmed; branch protection on main is an extra fact for the owner to check with `gh api repos/jyrikirch/mustangimaa/rules/branches/main`, noted under Fix) | In `release.yml` run the same `.github/security-scan` install and `scan.mjs` steps (or a separate job the release job `needs:`) before export and publish. Alternatively trigger the release on `workflow_run` of `ci` with `conclusion == success` on main. Turn on branch protection that requires both CI jobs. |
| SEC-F-4 | medium | needs_validation | CWE-427 | A08 | SMB-APP-1 | - | `project.godot` sets no `application/config/disable_project_settings_override`. Godot 4.8 reports its value as `false` (local `settings.gd` output). Godot then reads `override.cfg` from the folder of the exported exe at start-up. FR-023 makes copying the game folder between PCs a normal flow, and SEC-003 treats copied files as untrusted, but only the `save/` folder is hardened. | A relative or a "save backup" on a USB stick contains `override.cfg`, which the child or parent copies into the Mustangimaa folder (portable game, NFR-006, often in Downloads or on a stick). It can add an autoload pointing at an attacker GDScript (absolute path or a file beside the exe) or change engine settings. Every start then runs attacker code with the user's rights, while `Mustangimaa.exe` still matches its SHA-256 and sigstore provenance, so the verification JUHEND teaches stays green. Rated medium: it needs the victim to copy an attacker-supplied file into the game folder. | Whether the exported 4.8 Windows template (embedded pck) loads `override.cfg` next to the exe and accepts an autoload path outside `res://`. Safe check: export locally into a temp folder, add an `override.cfg` whose autoload is a harmless script that writes a marker file, start the exe and look for the marker. Then repeat with the fix. | Set `application/config/disable_project_settings_override=true` in `project.godot`. Add a static acceptance test for it next to the file-logging test in `security.test.mjs`. Name the exe folder as a trust boundary in the threat model (SEC-F-1). |
| SEC-F-5 | low | needs_validation | CWE-359 | A02 | SMB-APP-6 | - | `project.godot` sets no `application/config/use_custom_user_dir`. Godot 4.8 reports `rendering/shader_compiler/shader_cache/enabled = true`, which writes under `user://` = `%APPDATA%\Godot\app_userdata\Mustangimaa\`. NFR-006 says nothing is written outside the game folder. The headless tests use the dummy renderer, so they cannot see it. RUNBOOK lists it only as a manual release check. | No PII is involved (shader binaries). The impact is data lifecycle: the "copy the folder, delete the folder and everything is gone" promise to parents is false, and leftovers stay on shared PCs. | Whether the GL Compatibility renderer of the exported exe creates the `user://` folder or a shader cache. Safe check: on a clean Windows user, run the exe once and list `%APPDATA%\Godot`. | Turn off `rendering/shader_compiler/shader_cache/enabled` (or point `user://` at the game folder with a custom user dir), and keep the manual check in the release list. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | RUNBOOK "Roll back": "Releases are immutable files". JUHEND.md:14 says the checksum shows "keegi pole seda vahepeal muutnud". The `.sha256` file is published in the same GitHub release as the exe (`release.yml:66-70`), and the provenance (`release.yml:62-63`) covers only the exe, not the SBOM or the checksum. | Anyone who can edit the release (a stolen owner token, a compromised workflow) swaps both the exe and its `.sha256`. The parent's recommended check (JUHEND) still passes. Only `gh attestation verify` would catch it, and JUHEND presents it as optional for "tehnilisem kasutaja". | - | Turn on GitHub immutable releases for the repo, or drop the claim. In JUHEND say that the checksum only protects the download, and that the attestation or immutable release is the real check. Attest the SBOM too (`subject-path` with several files). |
| SEC-F-7 | low | confirmed | CWE-538 | A02 | SMB-APP-6 | - | `export_presets.cfg`: `export_filter="all_resources"`, `exclude_filter="tests/*, tools/*, .acceptance-tmp/*, build/*"`. It does not exclude `save/*` or `seaded.json`. `.godot/editor/filesystem_cache10:1383` lists `save/p0cca7f4ec7597e61.json::JSON`, so Godot treats save files as JSON resources that "all_resources" exports. | A local export from a project folder that was play-tested (RUNBOOK "Play from source" puts saves in the project) embeds the children's profile files (names) in the exe, which may then be shared. The CI release builds from a clean checkout, so the published exe is not affected (SEC-007). | - | Add `save/*, *.json.bak, *.rikutud, seaded.json, renovate.json` to `exclude_filter` (or switch to `exported_resources` with an explicit include list). Add a static test that the preset excludes `save/*`. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `release.yml:17-20`: `contents: write`, `id-token: write` and `attestations: write` hold for the whole job. That job also imports the project, runs all unit and acceptance tests, runs `node --test` and runs the downloaded Godot binary (steps at lines 34-58) before the publish steps. | Any code in those steps (a compromised Godot binary, see SEC-F-2, or a future dev tool) can request an OIDC token (`ACTIONS_ID_TOKEN_REQUEST_*` is in every step's environment) and sign attestations for arbitrary subjects in this repo's name. This needs another flaw first, so the rating is low. | - | Split into a `build` job (`contents: read`, uploads the exe as an artifact) and a `publish` job (`needs: build`, the write and id-token permissions, only attest and release steps, no project code run). |

## Security review only: static scan results
Scan directory: `.factory/iterations/1/scans/review/` · `scan.mjs --verify` result: VERIFIED
```
$ node .../tools/security-scan/scan.mjs --verify .../mustangimaa/.factory/iterations/1/scans/review .../mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: COMPLETE · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 9df307bba6bb

Coverage gaps and suppressions judged (from SUMMARY.md, one line each: acceptable, or the finding it became):
- "Code or config files semgrep did not scan: 18" (workflows, `.github/security-scan/*`, `tools/**`,
  `tests/acceptance/static/*.mjs`): acceptable, a reporting artefact. `raw/semgrep.json` `paths.scanned` lists all of
  them with Windows back-slash paths (`.github\workflows\release.yml`, `tools\ci\install-godot.sh`, …), so the
  summary's forward-slash comparison misses them. They were scanned. The two semgrep `errors` are internal matching
  errors of `curl-eval` / `gha-curl-pipe-shell` on the PowerShell step `release.yml:51-54`. I checked that step by
  hand: it only hashes a local file and fetches nothing. The pattern behind those rules (download then trust)
  exists in `install-godot.sh` and is SEC-F-2. A factory-side note: the gap list should normalise path separators
  on Windows.
- GDScript (`src/**/*.gd`, 14 files, all game logic): semgrep "scanned" them but none of the configured rulesets
  has GDScript rules, so there is no SAST for the game code. Compensated by the full manual review in this report
  and by the repo checks in `tests/acceptance/static/security.test.mjs` (network classes, unsafe deserialisers,
  logging). Acceptable for this iteration; record it in the threat model (SEC-F-1).
- Excluded from every scan: `.factory`: acceptable (factory metadata, no shipped code).
- Two semgrep rules off by factory policy (npm/renovate release age 7 d): acceptable, human decision 2026-12-13
  (SMB-DEP-8). `renovate.json` sets `minimumReleaseAge: "3 days"` globally and in the automerge rule.
- `.semgrepignore`: none. Acceptable.
- Inline suppression markers: 3 in `.github/security-scan/scan.mjs`: acceptable. They are not suppressions: lines
  298, 303 and 305 are the scanner's own variable `nosemgrep`, which counts markers. The file is byte-identical to the
  factory's `tools/security-scan/scan.mjs` (sha256 39952487…), so it hides nothing.
- `.gitleaks.toml` none, `.gitleaksignore` 0 entries, `.trivyignore` none: acceptable.
- trivy `targets 0`: acceptable. There is no lockfile or image. The only runtime component, the Godot export
  template, is outside every SCA scanner; Renovate's custom manager plus the RUNBOOK end-of-life plan is the update
  path (see SEC-F-2 for its integrity).
- npm-audit not_applicable (no package-lock.json): acceptable, there are no npm dependencies (node stdlib only).
- `ci-scan-*` findings: none. Project CI (`ci.yml` job `scan`) runs an unchanged copy of `scan.mjs` and
  `scanners.json` (hashes identical to the factory's).
- Image scan: not applicable. No container image is built (ADR-003), so no `image-scan` job is needed.

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github/security-scan/scan.mjs:46` | false positive | `run(cmd, args)` calls `spawnSync(cmd, args, …)` with an argument array and no `shell` option, so no shell parses anything. Every caller passes a literal program name (`git`, `semgrep`, `gitleaks`, `trivy`, `npm`, `sysctl`, or `bin` from `preflight`, itself one of those literals). The args are built from scanners.json and fixed flags, not from project content. It is the factory's own unchanged scanner (sha256 identical to the plugin copy), runs only in CI or the review, and is never in the game exe. |

`--check-triage` output:
```
$ node .../tools/security-scan/scan.mjs --check-triage .factory/iterations/1/scans/review .factory/iterations/1/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | There are no users, accounts or server. The only privilege boundary is the parent gate, a child lock by design (SEC-005, JUHEND "lapselukk"). It is enforced in the logic facade, not only in the UI: `core.gd:1114-1117` `set_setting` needs `_screen == "settings"`; `core.gd:1182-1206` delete needs settings plus a confirm screen; `answer_parent_gate` `core.gd:1074-1092` sets a new task after each wrong answer. Profile ids come only from directory listings or `"p" + Crypto.generate_random_bytes(8).hex_encode()` (`core.gd:406`), so there is no path traversal (`profile_store.gd:28-30`). `lead_horse_to("../../etc")` is rejected (test `t_nfr014`). There is no SSRF and no network (SEC-002). |
| A02 Security Misconfiguration | fail | Engine defaults are left on: `override.cfg` is honoured (SEC-F-4) and the shader cache / user dir may write to `%APPDATA%` (SEC-F-5). The local export preset does not exclude `save/` (SEC-F-7). Release job permissions are wider than needed (SEC-F-8). Good: file logging off (`project.godot:[debug]`), no debug export (`--export-release`, `debug_set_bar` gated by `OS.is_debug_build()`, `core.gd:637-639`), no console wrapper, CI `permissions: contents: read` by default. |
| A03 Software Supply Chain Failures | fail | The engine is verified only against a checksum fetched from the same release (SEC-F-2). Good: actions pinned by full SHA and confirmed real via `git ls-remote` (checkout v7.0.1, setup-node v7.2.0, attest-build-provenance v4.2.2). There are no npm or pip runtime dependencies (stdlib-only imports). Renovate pins digests with a 3-day minimum age. The CycloneDX SBOM (`tools/release/sbom.mjs`) and sigstore provenance are in place. |
| A04 Cryptographic Failures | pass | There are no secrets, TLS or keys at runtime. The only randomness with an identity role is the profile id from `Crypto.generate_random_bytes(8)` (CSPRNG, `core.gd:406`). The RNG for tasks and the parent gate is non-security (`RandomNumberGenerator`, the child lock is by design). The SHA-256 checksum uses `Get-FileHash` and node:crypto. Nothing is hand-rolled. |
| A05 Injection | pass | There is no SQL, shell or HTML. Names are restricted to cased letters, space and hyphen, at most 20 characters (`profile_schema.gd:62-77`, `core.gd:383-392`). They are shown in Label/Button only (no RichTextLabel/BBCode). Template fill uses a literal `{key}` replace (`texts.gd:26-30`). `load()` only takes `res://` constants and catalogue-validated keys (`main.gd:90,103,128`, `ui.gd`). Log lines have CR/LF stripped (`game_log.gd:69`). The dev tool `make_sounds.py:147` uses an argv list with a constant VLC path. |
| A06 Insecure Design | fail | There is no STRIDE-lite threat model although the game stores child personal data (SEC-F-1, critical). The design is otherwise sound: save files are untrusted with an allow-list schema, there is no network, a child lock is documented as such, and there is the atomic save with backup plus quarantine. |
| A07 Authentication Failures | n/a | No authentication exists by design: a single-PC offline game with no accounts (REQUIREMENTS §7, SEC-002). Profiles are selected, not logged into. The parent gate is a documented child lock, not authentication (SEC-005). No sessions, tokens or passwords exist anywhere. |
| A08 Software or Data Integrity Failures | fail | The release is not gated on the security scan (SEC-F-3). `override.cfg` can change the runtime of a verified exe (SEC-F-4). The integrity claims overstate what the checksum gives (SEC-F-6). Good: save data is parsed as plain JSON only, with no `str_to_var`/`bytes_to_var_with_objects`/`load_resource_pack`; resources, scenes and scripts dropped in `save/` are never loaded (test `t_sec003_resources`). Deep-nesting JSON is rejected (local check, `deep.gd`). The test-lock hash is checked in both workflows. |
| A09 Security Logging and Alerting Failures | pass | Unreadable profile (quarantine) and failed saves or settings writes are logged (`core.gd:91,141,482`) with fixed messages. Names are masked case-insensitively before writing (`game_log.gd:62-69`, `core.gd:1213-1222`). Each file is at most 1 MB with 2-file rotation, proven by test `t_sec004` (5 MB written, oldest gone, name absent). An alert path is not applicable (offline, nothing leaves the PC, SEC-004). The review path is documented in RUNBOOK "Logs and troubleshooting". |
| A10 Mishandling of Exceptional Conditions | pass | A corrupt main file falls back to the backup, and with both broken the files are renamed to `.rikutud`, never deleted (`core.gd:84-92`, `profile_store.gd:79-89`). The temp-file-then-rename save (`profile_store.gd:93-108`) fails closed (returns false and logs). The size cap is checked before reading (`profile_store.gd:66-71`, `core.gd:117`). Strict UTF-8 is checked before parsing. Bad input produces no technical text for the child (test `t_nfr014`). Minor note, not a finding: `candidate_ids` reads every `*.json` in the save folder at start-up, each capped at 1 MB. This only matters to someone who can already write the folder. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | There are no npm or pip packages; the imports are only `node:*` and the Python stdlib. The three actions resolve to real upstream tags (`git ls-remote`). Godot 4.8-stable exists (the local binary reports `v4.8.stable.official.6b1d9928d`). |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks found 0 in the dir and in git history. No tokens, keys or default passwords exist; CI uses only `github.token` and OIDC. The test names (`Ülle-Mai`, `Mari`) are fictional. |
| SMB-AI-3 No security control disabled to make something work | pass | There is no TLS, CORS or CSRF surface. Checksum checks are not skipped (`set -euo pipefail`, `sha512sum -c`), although the reference is weak (SEC-F-2). There are no empty catch blocks around save validation; every reject returns `{}` explicitly. `persist-credentials: false` is set on every checkout. |
| SMB-AI-4 Every check enforced on the server | pass (adapted) | There is no server. The equivalent boundary is the logic facade versus the UI, and every gate (parent gate, settings, delete, travel, care) is checked in `core.gd`, not only hidden in `ui.gd`. The tests drive the facade directly. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | `debug_set_bar` is a documented test hook gated on `OS.is_debug_build()` (`core.gd:637`), and the release is built with `--export-release`. `build/shots.gd` is dev-only, git-ignored and excluded from export. There are no TODO/FIXME in security paths. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `Crypto.generate_random_bytes`, `JSON.parse`, `FileAccess.get_length/get_buffer` and `DirAccess.rename_absolute` are used as documented, and the code parses and runs under Godot 4.8 (114/114 acceptance tests, local scripts ran). No secret comparison exists, so constant-time comparison does not apply. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | The untrusted-JSON pattern exists twice (profile and `seaded.json`); both have size caps and allow-lists. The download-then-trust pattern exists once (`install-godot.sh`); the scanner installer pins hashes correctly. Every `load()` call site was checked (all `res://`). Every file-write site (`profile_store`, `game_log`, `_save_machine`) writes only inside `_base_dir` or `_save_dir`. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass | The security tests assert real behaviour. `t_sec003_values` covers an unknown field, out-of-range values, an oversize file, non-UTF-8 and a non-object. `t_sec003_resources` plants `.gd`, `.tres` and `.tscn` files. `t_sec004` checks masking, the 1 MB cap and rotation. `t_nfr014` checks bad input. The static tests scan for network classes and unsafe deserialisers. No security test is skipped (the only skip is NFR-007 exe size, which runs in the release job). The test lock is enforced in CI. Gap: no test covers `override.cfg` or the export filter (SEC-F-4, SEC-F-7). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): OK (LICENSE, AI-AND-LLM, ATTACK-CLASSES, CLIENT-SIDE,
CLOUD-AND-DEPLOYMENT, DATA-ISOLATION-AND-LIFECYCLE, RESOURCE-EXHAUSTION-AND-AVAILABILITY, SUPPLY-CHAIN-AND-RELEASE,
WEB-PROTOCOL-AND-AUTH: all OK)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md (all classes) | yes | confirmed (SEC-F-1..4, 6..8), needs_validation (SEC-F-4, SEC-F-5) | Class by class below. |
| · Injection | yes | clean | See A05. Names are restricted to letters, there is no interpreter sink, and `load()` paths are constants or allow-listed. |
| · Access control | yes | clean | The parent gate is checked in the facade. Delete needs two screens. Profile ids come from a CSPRNG or file listings, so there is no traversal. |
| · Resource and file handling | yes | needs_validation (SEC-F-4) | Save-folder parsing is hardened. The exe folder (`override.cfg`) is not. Atomic save and quarantine are correct. JSON nesting bomb rejected (validated locally). |
| · Cryptography and secrets | yes | clean | No secrets exist. The profile id uses a CSPRNG. |
| · Business logic | yes | clean | State machine checked: `set_setting` / `confirm_delete` outside the settings screen are refused. The reminder "continue" needs the parent gate. Math stages never drop by themselves. Numeric range checks reject NaN and inf (`_num`). The child-lock bypass is accepted by design (SEC-005). |
| · Feature abuse and data leakage | yes | confirmed (SEC-F-7, low) | Import/restore: copied profiles go through the full schema (FR-023). Export/backup: a local exe build may embed `save/` (SEC-F-7). Log redaction verified. |
| · Chained vulnerabilities and trust boundaries | yes | confirmed (SEC-F-2 + SEC-F-8 chain) | A compromised engine download runs inside a job that holds `id-token`/`contents: write`, which leads to a signed malicious release. The checksum in the same release adds nothing (SEC-F-6). |
| · Wildcard | yes | needs_validation (SEC-F-5) | Portable promise versus engine `user://` writes. |
| · Obvious things | yes | confirmed (SEC-F-1, SEC-F-3) | No threat model. The release does not wait for the security scan. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-3, SEC-F-6, SEC-F-8) | Core discipline applied: trigger = push to main; code that runs = repo code plus the downloaded Godot; tokens = `GITHUB_TOKEN` (write) plus OIDC; publishes = GitHub release. Branch protection and immutable-release settings are needs_validation (no `gh`). |
| CLOUD-AND-DEPLOYMENT.md | partly (CI runner only) | clean | There is no Dockerfile, cloud deploy or secrets store. GitHub-hosted runners only. `timeout-minutes` set. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes (untrusted save files) | clean | 1 MB caps on the profile, 64 KiB on settings, 1 MB log with rotation, the JSON depth limit verified, array length caps in the schema. The unbounded number of save files needs local write access (noted under A10). |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes (child profiles) | confirmed (SEC-F-7), needs_validation (SEC-F-5) | Retention: kept until a parent deletes. Delete removes `.json`, `.bak` and `.tmp` (`profile_store.gd:111-115`). `.rikutud` files are kept by design and documented (SEC-006). Data stays on the PC except for engine `user://` (SEC-F-5). |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP, no login, no network classes (SEC-002, enforced by a static test). |
| CLIENT-SIDE.md | no | n/a | No browser code. The desktop UI equivalents (rich text, links) were checked under A05: none. |
| AI-AND-LLM.md | no | n/a | No model or agent feature in the game. |

## Strengths worth keeping
- The save files are treated as untrusted in the right way: strict UTF-8 is checked before parsing, size is checked
  before reading, the schema allow-list rebuilds a clean dictionary (unknown fields dropped), and NaN, inf and range
  are checked. Nothing from the save folder is ever loaded as a Godot resource, and tests plant real `.gd`/`.tres`
  payloads to prove it.
- Atomic save (tmp, then .bak, then rename), quarantine instead of deletion, and no technical text shown to the
  child.
- No network code at all, with a CI check that fails on any network class or `shell_open`.
- The log is name-masked, CR/LF-stripped, 1 MB-capped and rotated, and the test proves it.
- CI: actions pinned by verified SHAs, `persist-credentials: false`, read-only default permissions, a test-lock
  check, an unchanged shared scanner copy, CycloneDX SBOM and sigstore provenance.

## Summary
The game itself is small and defensively written; no injection, deserialisation, access-control or logging flaw
was found in the GDScript. The review fails on one baseline MUST: there is no STRIDE-lite threat model although the
game stores children's personal data (SEC-F-1, critical by the review method, ESCALATE_RECOMMENDED; the fix is a
single ADR). Three medium items concern trust boundaries that such a model would have named. The Godot download is
checked only against a checksum from the same release (SEC-F-2). The release publishes without waiting for the
security scan (SEC-F-3). `override.cfg` next to the exe is honoured, which lets a copied folder change the runtime
of a verified exe (SEC-F-4, needs export validation). Four low hygiene items follow (SEC-F-5..8). The single scan
finding is a false positive in the factory's own scanner.

REVIEW_DONE: security — verdict=fail, critical=1, high=0
