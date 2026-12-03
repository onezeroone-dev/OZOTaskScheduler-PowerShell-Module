# Status: resume here

Last handoff: 2026-12-03

The documentation pass is merged into `main` (squash-merged by the human on
2026-12-03 as "documentation; no release"). Commela rebuilt the README,
every `Documentation/` page and every comment and help block in Microsoft
Learn style, and added `Documentation/about_OZOTaskDefinition.md`. A token
comparison against version 1.0.1 shows no logic change. There was no
version bump; the CHANGELOG has an "Unreleased" entry. This repo's `main` is
now the reference Commela copies for other OZO repos. The code has known
bugs and **no unit test suite**; that work is next, with Pshelly.

## Blocker

None. The code work waits until the human schedules Pshelly.

## Next steps

1. **Pshelly, first:** the integration test fails on `main`, as it did on
   version 1.0.1 (see
   [KNOWLEDGE.md: Pre-existing test failure](KNOWLEDGE.md#pre-existing-test-failure)).
   Decide whether the test or the code is wrong for `DeleteExpiredTaskAfter`
   = `PT0S`, fix it, and get the test passing in the OZO AD lab. The
   procedure for running it there is under "Environment and commands" in
   KNOWLEDGE.md.
2. **Pshelly:** propose and build a Pester unit test suite that mocks the
   ScheduledTasks cmdlets and OZOLogger, so it runs unelevated on a dev
   machine. This is a **critical** gap under the testing standard. Keep the
   integration test as the separate, run-on-request set.
3. **Pshelly:** work through the 11
   [known code bugs](KNOWLEDGE.md#known-code-bugs-for-pshelly), each with a
   test that fails before the fix. Also review the module yourself; Commela
   only looked at code while documenting it, so expect more.
4. After each fix, update the help, the `Documentation/` page and remove the
   matching *Known issues* note (see the project handoff rules in
   [README.md](README.md#project-handoff-rules)), and have Commela check it.
5. Test on PowerShell 7 before the README claims 7 support. Run the unit
   suite locally (the workstation has PowerShell 7.6). The lab VMs have
   only 5.1, so use the lab for 7 only if the integration test needs it,
   and ask the human to install 7 there.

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
- The OZO AD lab's Windows 11 client evaluation expires 2026-12-27. If the
  Pshelly session falls after that, the human rebuilds the lab first (see
  `~/Git/Orchestrator/claude/labs/ozo-ad-lab.md`).
