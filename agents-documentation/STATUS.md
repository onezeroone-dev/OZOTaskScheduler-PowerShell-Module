# Status: resume here

Last handoff: 2026-12-03

The documentation pass is finished on the `docs/microsoft-learn-style`
branch. Commela rebuilt the README, every `Documentation/` page and every
comment and help block in Microsoft Learn style, and added
`Documentation/about_OZOTaskDefinition.md`. Only comments, help text, 14
`HelpMessage` strings, four manifest URIs and `.md` files changed; a token
comparison against version 1.0.1 shows no logic change. The human will
squash-merge it as "documentation; no release" (no version bump; the
CHANGELOG has an "Unreleased" entry). The code itself has known bugs and
**no unit test suite**; that work is next, with Pshelly.

## Blocker

None for the docs. The code work waits until the human schedules Pshelly.

## Next steps

1. **Human:** review the branch diff and squash-merge it into `main` as
   "documentation; no release". Then the consultant removes the "Interim"
   paragraph and the "not its few typos and slips" caveat from
   `~/Git/Orchestrator/claude/agents/commela.md`, and commits the
   Orchestrator repo.
2. **Pshelly, first:** the integration test fails on `main` as well as on
   the docs branch (see
   [KNOWLEDGE.md: Pre-existing test failure](KNOWLEDGE.md#pre-existing-test-failure)).
   Decide whether the test or the code is wrong for `DeleteExpiredTaskAfter`
   = `PT0S`, fix it, and get the test passing in the OZO AD lab.
3. **Pshelly:** propose and build a Pester unit test suite that mocks the
   ScheduledTasks cmdlets and OZOLogger, so it runs unelevated on a dev
   machine. This is a **critical** gap under the testing standard. Keep the
   integration test as the separate, run-on-request set.
4. **Pshelly:** work through the 11
   [known code bugs](KNOWLEDGE.md#known-code-bugs-for-pshelly), each with a
   test that fails before the fix. Also review the module yourself; Commela
   only looked at code while documenting it, so expect more.
5. After each fix, update the help, the `Documentation/` page and remove the
   matching *Known issues* note (see the project handoff rules in
   [README.md](README.md#project-handoff-rules)), and have Commela check it.
6. Test on PowerShell 7 (neither lab VM has it; ask the human to install it)
   before the README claims 7 support.

## Done but unverified

- The `### Default (Default)` heading for single-parameter-set Syntax
  sections is a guess; not checked against a Microsoft Learn page.
- The `WhatIf` example outputs on the Disable, Enable, New and Remove pages
  were built from the `ShouldProcess` arguments, not captured from a run.
- Which account an AtLogon-only task runs as (bug 9) is unverified.

## Open questions

- Is the `OZO` module really needed in `RequiredModules`? Commela found no
  call into it from the .psm1.
- Version number for the next Gallery release that ships the new help.
