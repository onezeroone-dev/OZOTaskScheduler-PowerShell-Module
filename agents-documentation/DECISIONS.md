# Decisions

## 2026-12-03: Documentation follows Microsoft Learn

- **Decision:** function pages use Microsoft Learn's *current* cmdlet layout
  (no Synopsis heading; Parameter properties and Parameter sets tables;
  Inputs, Outputs, Notes, Related Links). The README is a module landing
  page. The JSON schema lives in `Documentation/about_OZOTaskDefinition.md`.
  Class pages follow Microsoft Learn's .NET class layout, with a Type column
  in Properties and Hidden members marked.
- **Alternatives:** Microsoft's older field-list layout; keeping the schema
  in the README; a home-grown class layout.
- **Why:** readers fluent in PowerShell should find the docs already
  familiar. The human's goal, approved 2026-12-03.
- **Revisit if:** Microsoft Learn changes its layout.

## 2026-12-03: Help text and house-style changes

- Real one-line `.SYNOPSIS`, used word for word in the help, page summary
  and README table (replacing `See description.`).
- `.PARAMETER WhatIf` and `Confirm` on all six `ShouldProcess` functions;
  `.INPUTS` and `.OUTPUTS` added.
- `HelpMessage` strings match the `.PARAMETER` text.
- `## UPPER CASE` sub-banners kept inside long methods such as `AddTask`.
- `OZOTask`, `OZOSchedule` and `OZOOnceDateTime` documented as public
  output types; `OZOJsonTask` stays internal.
- **Why:** `Get-Help` lists synopses, users see HelpMessage at prompts, and
  users receive the classes as return values.

## 2026-12-03: Document today's behaviour; label bugs as Known issues

- **Decision:** docs describe what the code does now. Where that's a bug,
  it goes under a *Known issues* note that says not to rely on it.
- **Alternative:** document the intended behaviour and fix the code first.
- **Why:** docs that disagree with the code mislead users today; labelling
  bugs stops anyone from building on them.

## 2026-12-03: Documentation-only merge; no release

- **Decision:** squash-merge as "documentation; no release". No version
  bump; CHANGELOG gets an "Unreleased" entry. README claims Windows
  PowerShell 5.1 only. Manifest URIs corrected from `-Repository` to
  `-Module`.
- **Why:** the help ships inside the .psm1, so it reaches users with the
  next release, which should also carry the bug fixes. PowerShell 7 isn't
  tested yet.

## 2026-12-03: Commela reads this repo's reference from `origin/main`

- **Decision:** Commela reads the exemplar with `git show origin/main:<path>`
  after `git fetch`, not from the local checkout or the newest commit on any
  branch.
- **Alternative:** the newest commit on any branch (the human's first idea).
- **Why:** the newest commit may be another agent's unfinished work, and the
  local checkout may be on someone else's branch. `main` holds only reviewed,
  merged work.

## 2026-12-03: Pshelly's fix plan: four behaviour decisions

The human chose each recommended option:

- **C1 (wildcard task names):** match names literally; if a name exists in
  more than one folder, log an error and do nothing. Alternative: restrict
  the module to the root folder `\` (would break callers using subfolders).
- **Bug 4 (errors):** `Write-Verbose` at every no-op and failure, fully
  compatible. Alternatives: an opt-in switch on all 7 functions, or real
  `Write-Error` honouring `-ErrorAction` (breaking, so 2.0.0). **Revisit**
  for 2.0.0.
- **Bug 10 (past OnceDateTime):** warn and skip the Once trigger when a
  weekly or startup trigger remains; still reject when Once is the only one.
  Alternative: keep rejecting the whole definition.
- **`OZO` in `RequiredModules`:** removed; nothing calls it. Risk: anyone who
  relied on it being installed as a side effect. Recorded in the CHANGELOG.
- **Bug 1:** AtLogon + AtReboot now registers the startup trigger (it used
  to register nothing). Confirmed by the human.
- **Why:** fix real bugs while keeping the published module compatible;
  each visible change is a bug fix or approved.

## 2026-12-03: Unit tests load the module without `#Requires`

- **Decision:** `Tests/Support/Import-OZOTaskSchedulerUnderTest.ps1` strips
  only the `#Requires -RunAsAdministrator` line and imports the rest as a
  dynamic module; a test guards that the line stays in the .psm1.
- **Alternative:** replace `#Requires` with a runtime elevation check.
- **Why:** that would change what happens on an unelevated import of a
  published module.

## 2026-12-03: Code style: lowercase `return`, `break`, `throw`

- **Decision:** lowercase flow keywords with capitalised block keywords
  (`If`, `Try`, `ForEach`), enforced by a check in `Module.Tests.ps1`.
- **Why:** it was already the majority in `main`, and Commela confirmed it
  matches the house style guide's own examples.


## 2026-12-03: Bug 9: AtLogon-only tasks run as the user who logs on

- **Decision:** register AtLogon-only tasks with the principal GroupId
  `S-1-5-32-545` (BUILTIN\Users, by SID so it works in any Windows
  language), LogonType Group, RunLevel Limited. Tasks with other triggers
  still run as SYSTEM. Existing tasks keep their old principal until
  `Set-OZOScheduledTask` replaces them.
- **Alternative:** keep the old behaviour (the registering admin, only while
  that admin is logged on) and document it.
- **Why:** the old behaviour almost never matches what a script author
  means by "run at logon"; the human agreed with the consultant's lean.
  Verified in the lab with a non-admin user at a real logon.
- **Revisit if:** someone needs an AtLogon task elevated or for one user.

## 2026-12-03: Bug 9b: AtLogon-only tasks default to `MultipleInstances` Parallel

- **Decision:** when an AtLogon-only task's definition doesn't set
  `MultipleInstances` itself, the module uses `Parallel`. An explicit value
  (including `IgnoreNew` or `Queue`) is respected.
- **Why:** the lab proved that with the Users-group principal, Task
  Scheduler counts instances per task, not per user. With `IgnoreNew`, a
  second user who logs on during the first user's run gets no run (event
  322). The human pre-approved fixing it if the test showed this.
- **Alternative:** document the skip and leave the default.

## 2026-12-03: Release 1.1.0 with PowerShell 7 support

- **Decision:** version 1.1.0 (the human's choice, from Pshelly's
  suggestion); `CompatiblePSEditions` Desktop and Core, `PowerShellVersion`
  still 5.1.
- **Why:** C1, bug 2 and bug 9/9b change visible behaviour, so it's more
  than a patch, but nothing removes or renames a public command or
  parameter, so it's not 2.0.0.

## 2026-12-03: README Logging wording left general

- **Decision:** the README says an OZOLogger error under
  `$ErrorActionPreference = 'Stop'` stops the function, without noting
  Export's write-failure path, which carries on to report the write error.
- **Why:** accurate for every other case; spelling out the exception adds
  noise. The human left it to the consultant's judgement.
- **Revisit if:** a user is confused by Export's behaviour under `Stop`.
