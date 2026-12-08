# Status: resume here

Last handoff: 2026-12-07

Version **1.1.0** is released: merged as PR #4 on 2026-12-03, GitHub
release `v1.1.0`, and on the PowerShell Gallery (published 2026-12-06,
checked with `Find-Module` on 2026-12-07). It carries the Pester unit suite,
fixes for all known bugs (per-bug status in
[KNOWLEDGE.md](KNOWLEDGE.md#code-bugs-status)), PowerShell 7 support and
Commela's docs. Test evidence from 2026-12-03: 152 unit tests passed in
PS 7.6.10 and 5.1, integration test passed in the OZO AD lab (details in
LOG.md).

This repo is next in line in the OZO Systems Automation PowerShell modules
pass (global STATUS), after OZO, OZOAD, OZOStrings, OZORegistry and
OZOFiles. The human expects mostly a documentation pass; Pshelly decides
whether the code needs anything.

## Blocker

None.

## Next steps

1. **Licence notices** (Lawra, KNOWLEDGE.md "Licence and manifest
   findings", and
   `~/Git/Orchestrator/claude/global-projects/ozo-systems-automation/LICENCE-SWEEP-2026-12-07.md`):
   manifest Copyright `Copyright (C) 2026 Andy Lievertz` with the
   GPL-2.0-only wording (it says "GNU Public License" today); `Author`
   human only (the human decided 2026-12-07); README credit says Copilot
   "assisted", not "co-author" (keep the Sonic sentence unchanged); psm1
   header with SPDX line; LICENSE copied into the module folder;
   SECURITY.md; `.gitattributes`.
2. **Manifest encoding:** convert the UTF-16LE manifest to UTF-8 with BOM
   (family decision, 2026-12-07) and update the test that pins UTF-16LE.
3. **Help:** check for the stray "Parameters" at the end of each `.NOTES`
   (KNOWLEDGE.md, "Help: possible stray Parameters"); needs an elevated
   session to import.
4. **Pshelly's look** at the code with what the team learned since
   2026-12-03 (OZOLogger 1.2.0 changed its fallback and error containment;
   see OZOLogger's REVIEW-2026-12-07.md). Then Commela's docs pass and
   Contesta's run.
5. **Later, optional:** D3 (a not-found name logs two errors); 2.0.0 error
   redesign together with OZOLogger's S1 (D2); a CI job.

## Done but unverified

- A user who logs on after another user's run has finished got a run even
  before the bug 9b fix (inferred).
- The `### Default (Default)` Syntax heading and the `WhatIf` example
  outputs on the docs pages.

## Open questions

- Add a `windows-latest` GitHub Actions job for the unit suite?
- When to plan 2.0.0 (error-stream redesign, D2)?
