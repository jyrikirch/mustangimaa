# Static scan triage (read by the CI scan job)

The CI scan job runs the factory's unchanged `.github/security-scan/scan.mjs`. When that scan is COMPLETE but
reports findings, the job passes only if every finding ID is listed here with a reviewed reason
(`scan.mjs --check-triage`). An INCOMPLETE scan always fails. Every entry must also appear in the security
review's triage table; add an ID only after the security reviewer has confirmed it as a false positive.

| Finding ID | Rule | Location | Why it is a false positive | Confirmed by |
|---|---|---|---|---|
| SCAN-20b54c78 | semgrep `javascript.lang.security.detect-child-process` | `.github/security-scan/scan.mjs:46` (ID as computed on the Linux CI runner) | The factory's own scan script, which must stay byte-identical to the factory copy (SMB-SUP-5). `spawnSync(cmd, args)` runs the pinned scanners with an argument array and no shell; `cmd` is never project input. | Security review and approval gate, iteration 1 |
| SCAN-133d25ca | same | same finding, ID as computed on Windows (path with backslashes) | same | Security review and approval gate, iteration 1 (as SCAN-133d25ca) |
