# Status: resume here

Last handoff: 2026-12-09

**Version 1.1.1 is on the PowerShell Gallery, fully signed, and verified**
(2026-12-09): PR #5, release
[v1.1.1](https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/releases/tag/v1.1.1),
published by the human with OZO-Publish-PowerShell 2.0.0, and verified by
the consultant (PLAN M8; evidence in LOG.md). The cycle is closed; steps
1-3 below are done. The changes:

- licence notices and a human-only Author;
- the manifest re-encoded to UTF-8 with a BOM;
- the help `.NOTES` fix;
- Pshelly's fixes R1-R5;
- OZOLogger required at 1.2.1 or later, by GUID;
- PaulBlart's MEDIUM-1 (cmd `/S` quoting) and L1 (full System32 paths),
  proven in the AD lab;
- the HIGH-1 and HIGH-2 docs (examples moved off `C:\Temp`, plus a
  security section);
- Verified-Upgrade, and Lawra's README items.

Contesta's final run is **green and sound**: 208 passed in pwsh 7.6.10
and in Windows PowerShell 5.1, PSScriptAnalyzer reported 0 findings, and
43 of 46 mutants were killed (the 3 survivors are equivalent). The mutant
record is in [KNOWLEDGE.md](KNOWLEDGE.md#contestas-mutation-record-2026-12-09-at-26e1024-and-2247556).
Every item and its status is in KNOWLEDGE.md, "Version 1.1.1"; the
decisions are in [DECISIONS.md](DECISIONS.md).

## Blocker

None.

## Next steps

1. **Done 2026-12-09:** merge-release (the `merge-release` skill). Version 1.1.1:
   - set `ModuleVersion` to `'1.1.1'` in `OZOTaskScheduler/OZOTaskScheduler.psd1`
     (it still reads 1.1.0);
   - the CHANGELOG rows already say 1.1.1;
   - the copyright year stays 2026.
   Draft the squash message and the release notes for the human's
   approval. The notes should cover R1-R5, MEDIUM-1, L1, the OZOLogger
   1.2.1 requirement (update OZOLogger first, see Verified-Upgrade), and
   the docs security section.
2. **Done 2026-12-09:** the human signed and published with OZO-Publish-PowerShell 2.0.0.
3. **Done 2026-12-09:** verified the release, following
   `~/Git/Orchestrator/claude/knowledge/powershell-gallery-publishing.md`
   ("Checking a release after the human publishes"):
   - Save-Module 1.1.1 into a fresh scratch folder;
   - check that **both** `.psd1` and `.psm1` are Valid, signed by
     `19427FB7...529D` and timestamped (the 1.1.0 `.psd1` slipped out
     unsigned);
   - check that RequiredModules shows OZOLogger 1.2.1 by GUID;
   - run the independent Verified-Upgrade check.
   Then update PLAN M8, the standards tracker and the global STATUS.
4. **Optional, not blocking:** a live AtLogon task with the new action
   format (only SYSTEM tasks ran in the lab; the format doesn't depend on
   the principal, but that's inferred).
5. **Later:** a 2.0.0 cycle for the error redesign (D2, L3), together
   with OZOLogger's S1; strict mode (KNOWLEDGE.md); D3; a CI job (set a
   non-UTC time zone, or three R3 tests skip).

## Done but unverified

- Whether `Update-Module` from 1.1.0 (unsigned `.psd1`) to 1.1.1 raises a
  publisher error. The docs make no claim; check it at step 3.
- An AtLogon-only task with the new full-path action (step 4).
- A user who logs on after another user's run has finished got a run even
  before the bug 9b fix (inferred, 2026-12-03).

## Open questions

- Add a `windows-latest` GitHub Actions job for the unit suite?
- When to plan 2.0.0 (the error-stream redesign, D2 and L3)?
