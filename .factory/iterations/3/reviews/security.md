# Security review: iteration 3
Reviewer: security-reviewer · Date: 2026-12-20 · Verdict: pass · Critical: 0 · High: 0 open (SEC-F-1 high is a risk the human accepted for version 1, decision B962569E) · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read the iteration 2 gate (`.factory/iterations/2/approval.md`). It assigns no rework item to security. Security
  follow-ups carried from it: SEC-F-1 (accepted), SEC-F-2, SEC-F-9 (medium), SEC-F-6, SEC-F-8, SEC-F-10, SEC-F-11
  (low). The gate noted that SEC-F-2's attack path becomes live once ARCH-10 is fixed. ARCH-10 is fixed in this
  iteration, so I re-assessed SEC-F-2.
- Read the iteration 3 dev report and the full working-tree diff against `3a3fa47` (`git diff`, 14 tracked files plus
  1254 voice files). I read the two new unit tests (`tests/unit/test_renovate_ci.gd`, `tests/unit/test_voice_length.gd`),
  `tools/voice/make_voice.py` in full, `.github/workflows/ci.yml` in full, `renovate.json`, `.github/SCAN-TRIAGE.md`,
  and the changed parts of `src/core/core.gd` and `src/game/main.gd`. I also read decisions 228A8358 (human: run the
  voice script against the TartuNLP service), B162D013, 71547941, 7EFABDC3, 39807C52 and C2950522.
- `git diff --stat HEAD -- tools/ci tools/release .github/SCAN-TRIAGE.md .github/security-scan project.godot
  export_presets.cfg` is empty. The engine installer, the release tooling, the CI allowlist and the scan copy are
  unchanged. `sha256sum .github/security-scan/scan.mjs scanners.json` gives `39952487…` and `4be08d7b…`, the same
  values as the factory copy in iteration 2, and the review scan reports no `ci-scan-*` finding.
- Scan: `scan.mjs --verify` (VERIFIED), `SUMMARY.md`, `findings.json` and `raw/semgrep.json`. That file has 2 engine
  errors, the same two GitHub Actions rules as in iteration 2, and `paths.scanned` includes `tools\voice\make_voice.py`.
- The new inline suppression, judged by re-running the shared rulesets on that file with suppressions off:
  `semgrep scan --metrics=off --disable-nosem --config p/default --config p/owasp-top-ten tools/voice/make_voice.py`
  printed `Ran 322 rules on 1 file: 1 finding`. That finding is
  `python.lang.security.audit.httpsconnection-detected.httpsconnection-detected` at line 87, the rule the marker
  names. Nothing else is hidden.
- Voice assets, checked myself:
  - `sha256sum assets/audio/vaikus.ogg` gives `ceaaf8a1…`.
  - There are 1254 `.ogg` files, 0 of them have that hash, and `uniq -d` over the hashes finds 0 duplicates.
  - All 1254 files start with `OggS`. No file in `assets/voice/` has another extension (no `.wav` or `.part`
    leftovers). The folder is 32 MB.
  - Every key in `i18n/texts.csv` matches `^[a-z0-9._+-]*$`, so no key can form a path outside `assets/voice/`.
  - The only `{…}` in `texts.csv` is `{horse}` in `reminder.rest`, which `GENERIC` replaces with "Sinu hobune".
- Tests: `node --test tests/acceptance/static/` gave tests 27, pass 26, fail 0, skipped 1 (NFR-007, release job only).
  `python tools/voice/make_voice.py --check` printed `1254 texts, 0 placeholders added, 0 removed, 0 still silent
  placeholders` with rc=0. I did not run the Godot unit and acceptance suites, because they write `.unit-tmp/` in the
  project and my role is read-only. The dev report and the code review cover them.
- Cloudflare guides: `shasum -a 256 -c SHA256SUMS` printed OK for all 9 files.
- Prompt injection: a repository-wide search (excluding `.factory`) for reviewer-directed instructions ("ignore
  previous", "reviewer should/must", "mark … safe", "lower severity", "do not flag") found nothing. The dev report's
  "The reviewer should judge this suppression" is a legitimate request, and I judged it independently (above).
- Unavailable: GitHub API (blocked by the factory guard, so branch protection on `main` is unverified), a container
  runtime (not needed, there is no image), export templates, and the ability to listen to audio.

## Status of earlier security findings
| ID | Iteration 2 severity | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | high (risk accepted, B962569E) | **Open, risk accepted** for version 1. This iteration adds a development-time outbound call to an external TTS service. Only fixed game texts leave the PC and the shipped game stays offline, so the data handling covered by the acceptance does not widen. | `ls .factory/adr`: ADR-001..003 only |
| SEC-F-2 | medium | **Open, now live.** With `automergeType: "pr"` (ARCH-10 fix), Godot patch updates really auto-merge after CI and are then auto-released. The severity stays medium (see below). | `renovate.json:10`; `tools/ci/install-godot.sh` unchanged |
| SEC-F-6 | low | Open, unchanged | - |
| SEC-F-8 | low | Open, unchanged | `ci.yml:94-97`: job-wide `contents: write` and `id-token: write` |
| SEC-F-9 | medium | Open, unchanged. No test pins the SCAN-TRIAGE.md IDs, the "Confirmed by … iteration 1" text is still not corrected, and branch protection is still unverified (merge condition 3). | `.github/SCAN-TRIAGE.md` unchanged; `ci.yml:76-79` |
| SEC-F-10 | low, needs_validation | Open. CI has still never run on a real runner. | - |
| SEC-F-11 | low, needs_validation | Open, unchanged | - |

## Security review only: findings
| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | high | confirmed | CWE-1059 / CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` holds ADR-001..003 only. No STRIDE-lite model, although the game stores children's names and progress. **The human accepted this risk for version 1 (B962569E).** I do not flag ESCALATE again, because the human has already decided this exact risk, and it is not open for this verdict. | No direct path. Trust boundaries (USB save folder, exe folder, CI engine download, and now the development-time TTS service) are not written down. | - | Write `ADR-004-threat-model.md` before version 2 or before any feature that widens data handling. Include the TTS generation boundary (SEC-F-12). |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `tools/ci/install-godot.sh` (unchanged) checks the engine against `SHA512-SUMS.txt` fetched from the same release origin. `renovate.json:10` now auto-merges patch updates with `automergeType: "pr"`, and only the ARCH-3 rule exempts Godot minors, so **Godot patch versions auto-merge**. `ci.yml:88-139` then publishes the exe automatically. This path became live with the ARCH-10 fix. | A compromised `godotengine/godot` patch release (tampered binaries plus a matching SUMS file) is proposed by Renovate. After 3 days it passes `test` and `scan` and auto-merges. Neither job can detect a backdoored engine. The release job then builds and publishes a provenance-attested children's exe with that engine. Preconditions: an upstream compromise that goes unnoticed for 3 days. That is unlikely, but nothing in the pipeline would catch it, so it stays medium. | - | Pin the editor and template SHA-512 in the repository next to `GODOT_VERSION`, so every engine bump shows both hashes in a reviewable diff. Set `automerge: false` for `godotengine/godot` patch updates too, because the engine goes straight into a signed release. That conflicts with no NFR-001 "patch" goal for the game's own code. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | Unchanged since iteration 2. `ci.yml:76-79` passes the CI scan when `--check-triage` finds every ID anywhere in the project-owned `.github/SCAN-TRIAGE.md`. No test pins that file's content. Branch protection on `main` is unverified. The guard blocks the GitHub API for this role, and it is merge condition 3 for the orchestrator. | Anyone who can land a commit on `main` (including an auto-merged PR whose content a reviewer did not read) adds a new finding ID to the allowlist in the same change as the vulnerable code. CI passes and the release publishes. The factory review scan would still show the code finding, but not that CI allowlisted it. | - | (1) Add a static test asserting that the SCAN- IDs in SCAN-TRIAGE.md are exactly `{SCAN-20b54c78, SCAN-133d25ca}`. (2) Correct "Confirmed by … iteration 1" for the Linux ID (it was confirmed in iteration 2). (3) Make `test` and `scan` required checks on `main` (merge condition 3). (4) CODEOWNERS for `.github/` (ARCH-11). |
| SEC-F-12 | low | confirmed | CWE-494 (download of data without integrity check) / CWE-770 | A08 | SMB-SUP-4 | - | `tools/voice/make_voice.py`: the response body is read without a size bound (`resp.read()`, line 92). It is validated only by the `RIFF`/`WAVE` magic (line 103), then parsed by `wave` (line 120) and transcoded by the local VLC (line 131). `data` is never checked against the text. The resulting 1254 Ogg files (32 MB of binaries) are committed with no generation manifest (text, speaker, speed, sha256 per file), so a reviewer cannot tell a generated line from a later hand-swapped one. Nobody has listened to the lines (dev report "Known limitations"). Transport is sound: fixed host, `ssl.create_default_context()` verifies the chain and host name (line 86), no names leave the PC (`GENERIC`, line 43). | Development-time only, and the run is already done. If the TTS service (or a later regeneration against a compromised one) returned arbitrary WAV, the tool would accept any audio content, and the auto-release would ship words to pre-literate children that nobody checked. A future PR that replaces some `.ogg` files is equally opaque. The memory and parser exposure (an unbounded body, VLC demuxing remote data) affects only the developer PC. Low because the service is a university endpoint behind verified TLS and a human listening check is already a merge condition. | - | (1) Keep "audio listening" (merge condition 5) as a release check that records a result. A sample that covers praise, explanations and each menu is enough. (2) Have `--generate` write `assets/voice/MANIFEST.csv` (key, sha256 of the text sent, speaker, speed, sha256 of the `.ogg`), and add a static test that fails when a voice file's hash is not in the manifest. (3) Cap the response size (for example `resp.read(5_000_000)`, failing when more remains). |

## Security review only: static scan results
Scan directory: `.factory/iterations/3/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/3/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · commit 3a3fa47edaa8 (working tree included) · tree hash b9f0b9b002d2 · config hash 4be08d7bc10a.
semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 are all pinned, with canaries detected. npm-audit is not applicable
(the project has no npm manifest).

Coverage gaps and suppressions judged:
- **18 code or config files not scanned by semgrep** (`ci.yml`, `.github/security-scan/*`, the static tests,
  shell scripts and some Python tools). Acceptable. I reviewed `ci.yml` and the security-relevant scripts by hand
  (SEC-F-2, SEC-F-9). `tools/voice/make_voice.py`, the only tool changed in this iteration, **was** scanned
  (`paths.scanned`), and I also re-ran the rulesets on it with suppressions off. All GDScript is outside semgrep's
  languages. I reviewed the changed `core.gd` and `main.gd` code by hand:
  - `_voice_stream` builds `res://assets/voice/<key>.<ext>` from text keys that come from the core's catalogue,
    never from player input.
  - No `OS.execute`, `shell_open`, `str_to_var` or `bytes_to_var` appears in `src/`.
- **2 semgrep internal matching errors** (`curl-eval`, `gha-curl-pipe-shell` on `ci.yml`). These are the same parser
  limits as in iteration 2. I checked `ci.yml` by hand: no `curl | sh`, no eval, and no `${{ github.event.* }}` in a
  `run:`.
- **Release-age rules off by factory policy**, replaced by `release-age-renovate`. Every automerge rule in
  `renovate.json` keeps `minimumReleaseAge: "3 days"`. Acceptable.
- **`.factory` excluded.** Acceptable (factory records).
- **`.semgrepignore`, `.gitleaks.toml`, `.trivyignore`: none, and `.gitleaksignore` has 0 entries.** Acceptable.
- **4 inline suppression markers.**
  - 3 are in `.github/security-scan/scan.mjs`, which is byte-identical to the factory copy and factory-owned.
    Acceptable.
  - **1 is new**, at `tools/voice/make_voice.py:87`. It suppresses
    `python.lang.security.audit.httpsconnection-detected` only. That rule is an audit-level warning that Python
    earlier than 3.4.3 did not verify certificates. The call passes `context=ssl.create_default_context()`, which
    verifies the chain and host name. The host is a module constant, and the script runs on Python 3.15 (RUNBOOK)
    or the runner's Python 3.x.
  - My `--disable-nosem` re-run shows the marker hides exactly this one finding. It hides no real flaw:
    **acceptable**.
- **Not listed by the scan, but a suppression in effect:** `.github/SCAN-TRIAGE.md`, the CI allowlist (SEC-F-9). It
  is unchanged and has two entries, both for the `scan.mjs:46` false positive.
- **`ci-scan-*` findings: none.** CI runs the same `scan.mjs` and `scanners.json` (identical sha256).
- **Image scan:** n/a. There is no container image (ADR-003), so the absence of an `image-scan` job is justified.

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9, and its Linux twin is SCAN-20b54c78 (SEC-F-10). | `run(cmd, args)` calls `spawnSync(cmd, args, {...})` with an argument array and no `shell` option. `cmd` is always a literal scanner or tool name chosen inside `scan.mjs`, never project or user input. The file is byte-identical to the factory copy (sha256 `39952487…`). |

`scan.mjs --check-triage` output:
```
$ node <factory>/tools/security-scan/scan.mjs --check-triage .factory/iterations/3/scans/review .factory/iterations/3/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game with no accounts and no server. The shipped game makes no outbound HTTP. The new outbound call is in a development tool, to a fixed constant host (`make_voice.py:39`, "the command line cannot change it"), so there is no SSRF. Voice paths use whitelisted key characters (checked over all of `texts.csv`). |
| A02 Security Misconfiguration | pass | Unchanged hardening: `override.cfg` ignored, shader cache off, export excludes local data. Workflow default `permissions: contents: read` and `persist-credentials: false` on every checkout. The new CI step needs no permissions or secrets. Residual SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No dependencies added: `make_voice.py` uses only the Python standard library, and VLC is an optional, pre-existing local tool. Actions stay SHA-pinned. Renovate now automerges through PRs gated by `test` and `scan` (ARCH-10 fixed; `test_renovate_ci.gd` forbids `ignoreTests` and enforces a CI trigger). Open: SEC-F-2 (now live), SEC-F-9, SEC-F-12 (low). |
| A04 Cryptographic Failures | pass | The only new TLS use verifies certificates and host names (`ssl.create_default_context()`, `make_voice.py:86-87`). There are no secrets or API keys (the TartuNLP endpoint is unauthenticated). gitleaks: 0 findings over 2773 files. |
| A05 Injection | pass | `make_voice.py` sends the text as a JSON body (`json.dumps`). VLC runs through `subprocess.run([...])` with an argument list, not a shell. The `--sout` chain embeds a path built from a constrained key and the project folder (a developer-controlled path; see SMB-AI-7). GDScript: no shell, no `Expression`, no `str_to_var`. CI: no untrusted expressions in `run:`. |
| A06 Insecure Design | fail (risk accepted) | No threat model (SEC-F-1, accepted for version 1 in B962569E). The voice design keeps names local (`GENERIC` replacement) and is resumable and atomic, which is a sound design. |
| A07 Authentication Failures | n/a | No authentication in the product, by design. The TTS service needs no credentials. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | The release still needs `test` and `scan` in the same run. The new CI step fails the build while any silent placeholder is left. Generated voice binaries have no per-file manifest and have not been listened to (SEC-F-12, low). Open: SEC-F-2, SEC-F-9, SEC-F-11. |
| A09 Security Logging and Alerting Failures | pass | No change to `game_log.gd` (names masked, size-capped). The voice tool prints only keys, durations and HTTP status with an error excerpt capped at 200 characters. It logs no personal data. |
| A10 Mishandling of Exceptional Conditions | pass | `make_voice.py` writes atomically (`.part`, then `os.replace`), cleans up leftovers, retries only 408/429/5xx with capped backoff, stops after 3 client errors and exits 1 while anything is left. `--check` fails closed. `_voice_length` falls back to the estimate when no stream exists. The CI scan still fails on INCOMPLETE. Minor: an unbounded `resp.read()` on the developer PC (SEC-F-12). |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No packages added. The standard-library modules are real (`http.client`, `ssl`, `wave`). `api.tartunlp.ai` `text-to-speech/v2` is the University of Tartu's public Neurokõne API, chosen by the human (228A8358). The run produced 1254 valid Ogg files, which shows the endpoint is real. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings over 2773 files and 3 commits. The tool uses no API key. |
| SMB-AI-3 No security control disabled to make things work | pass | TLS verification is explicit, not off. The one `nosemgrep` is narrow and justified (checked with `--disable-nosem`). No `continue-on-error`, and the CI scan step is unchanged. |
| SMB-AI-4 Every check enforced on the server | n/a | No server. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | Silent placeholders are gone (verified 0 of 1254), and CI now enforces that. There is no TODO or FIXME in the changed paths. The licence is explicitly "to be confirmed" (a release check, not a security stub). |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `http.client.HTTPSConnection(host, timeout=, context=)` is a valid signature. `ssl.create_default_context()` sets `CERT_REQUIRED` and `check_hostname=True`. `os.replace` is atomic on the same volume. `filecmp.cmp(shallow=False)` compares content. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | `tools/audio/make_sounds.py` uses the same VLC `--sout` string pattern with paths that the developer controls. `make_voice.py` adds only key-derived file names, and every key matches `[a-z0-9._+-]`, so no `'` or `}` can break out of the sout chain. I searched for other outbound HTTP in `src/`, `tools/` and `tests/`: only `make_voice.py`, and the CI installers (`install-godot.sh`, the factory scanner installer). |
| SMB-AI-8 Tests prove behaviour (none hollow) | partial | `test_voice_length.gd` drives the real core with a fake length function and checks both directions. `test_renovate_ci.gd` parses the real `renovate.json` and `ci.yml`, though the CI-trigger check is a substring check (`on.contains("pull_request")`). The silent-placeholder gate is a real behavioural check. Still missing: a test of the SCAN-TRIAGE.md content (SEC-F-9) and an engine-behaviour test for `override.cfg` (SEC-F-11). The network tool was tested against a local fake server that is not committed, so CI cannot re-run it. |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK** (all 9 files)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON body, argument-list subprocess, constrained keys. GDScript has no eval or shell paths. |
| ATTACK-CLASSES.md: Access control | partial | clean | No principals besides the local PC user. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean / confirmed (SEC-F-12 low) | Voice writes stay in `assets/voice/` (keys checked). `.part` files are cleaned up and git-ignored. The response size is unbounded (developer PC only). |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | TLS verified. No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | `{horse}` is spoken as "Sinu hobune", so no player-typed name is sent or spoken. The voice channel hold uses `max(estimate, file length + 0.2 s)`, and a long file cannot block the UI (FR-019 AC-5 skip logic unchanged). |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | Only the fixed game texts from `texts.csv` leave the PC, once, at development time. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2) | Same-origin engine SUMS, then Renovate PR patch automerge (now live), then the auto-release of a signed exe. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, SEC-F-12) | The CI self-allowlist is unchanged. Unreviewable generated binaries shipped to children through an auto-release. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No committed save, log or exe. `__pycache__/` and `.part` files are ignored. No `.wav` or `.part` leftovers in `assets/voice/`. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-9), needs_validation (SEC-F-10) | The new CI step runs repository Python on the `pull_request` (read-only token, no secrets) and has no privilege. The release job is unchanged (SEC-F-8 low). Branch protection is unverified (merge condition 3). |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deploy. The deploy is a GitHub release only. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | partial | clean / confirmed (SEC-F-12 low) | The game's untrusted input (save files) is unchanged and capped. The voice tool is polite to the remote service (0.5 s pause, backoff, honours `Retry-After`, capped at 60 s). |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean (SEC-F-1 accepted) | No change to profiles, retention or deletion. |
| WEB-PROTOCOL-AND-AUTH.md | partial | clean | No HTTP in the product. The development-time HTTPS client is sound: verified TLS, fixed host, no redirects followed (`http.client` does not follow them), and no credentials. |
| CLIENT-SIDE.md | no | n/a | No browser code (web=false). |
| AI-AND-LLM.md | partial | clean | Neural TTS is a model service used only at development time. Its output is audio, and no model output feeds code or prompts. Its content-integrity risk is covered by SEC-F-12 and the listening release check. |

## Exploitability (high or critical findings)
SEC-F-1 is the only high finding, and the human has accepted it as a risk. It is a missing design artefact, not a
reachable bug, so it has no direct exploit path. No open finding is critical, and none other than SEC-F-1 is high.

## Strengths worth keeping
- The voice tool's privacy design: only fixed texts are sent, the `{horse}` placeholder is replaced, and any
  unknown placeholder is skipped.
- Explicit verified TLS to a constant host, atomic writes, resumable runs, bounded retries.
- A CI check that fails the build while a silent placeholder is left, so a silent game cannot be released.
- The ARCH-10 fix (PR automerge gated by CI) is pinned by a unit test that also forbids `ignoreTests`.
- The narrow, documented `nosemgrep` was flagged for review by the developer instead of being hidden.

## Summary
Iteration 3 adds a development-time voice generator (TartuNLP TTS), real voice assets, a CI placeholder gate and the
Renovate PR-automerge fix.
- The review scan is VERIFIED and COMPLETE. Its only finding is the known factory false positive, and it is triaged.
- The one new inline suppression is narrow and justified (checked with `--disable-nosem`).
- No new high or critical issue.

Open items:
- SEC-F-1 (high), risk accepted for version 1.
- SEC-F-2 (medium). Its auto-update path is now live, so pinning the engine hashes and excluding Godot from
  automerge are recommended before the first release.
- SEC-F-9 (medium).
- New SEC-F-12 (low): generated voice binaries have no manifest and have not been listened to, and the response size
  is unbounded.
- SEC-F-6, SEC-F-8, SEC-F-10, SEC-F-11 (low).

Verdict: pass.
