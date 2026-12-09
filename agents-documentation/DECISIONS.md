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

## 2026-12-08: Release 1.1.1 (patch)

- **Decision:** version 1.1.1 (the human, from Pshelly's recommendation).
- **Why:** R1-R5, MEDIUM-1 and L1 fix broken behaviour or harden it without
  changing any public name, parameter, output shape or error behaviour; the
  rest is notices, encoding and docs.

## 2026-12-08: Require OZOLogger 1.2.1 or later, by GUID (H1)

- **Decision:** `RequiredModules` pins OZOLogger by GUID
  `bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3` with `ModuleVersion` 1.2.1, the
  newest on the Gallery (the human: "pin to the most recent version as
  minimum", after updating every OZO module on their machine).
- **Alternatives:** a 1.0.2 floor (Pshelly's and the consultant's
  recommendation: no host would stop importing); leave the bare name.
- **Why:** a bare name loads any module called OZOLogger that comes first on
  PSModulePath (Pshelly showed it in both editions); 1.2.x contains
  OZOLogger's F3 (a failed event write no longer throws part-way).
- **Consequence:** hosts with OZOLogger 1.1.0 or older must update it first,
  across the signing-certificate change (README Installation,
  `Documentation/Verified-Upgrade.md`).

## 2026-12-08: Not adopting strict mode in 1.x yet

- **Decision:** no `Set-StrictMode` in this cycle (Pshelly). See
  KNOWLEDGE.md ("Strict mode is not safe here yet").
- **Revisit:** a cycle of its own that audits every optional property read.

## 2026-12-08: HIGH-1 and HIGH-2 are docs-only; the code parts are accepted risks

- **Decision (the human):** move every example to an admin-only folder
  (`C:\Program Files\Example\Scripts`) and document who may write the
  script, its folders, the Directory and the JSON definition. No code
  changes, ever: no ACL warning at validation, and Export keeps writing an
  existing OutFile in place (keeping its permissions; a pre-created file or
  a junction under an attacker-writable folder is the operator's to avoid).
- **Alternatives:** an OZOLogger warning when those files are writable by
  non-admins, and a link-safe Export write (PaulBlart's code fixes).
- **Why (the human):** they're examples, and the audience is systems
  engineers who should know the risks. The consultant agreed, noting that
  examples get copied verbatim, which the docs change covers.
- **Revisit if:** the module is aimed at a less expert audience, or a real
  incident traces back to these paths.

## 2026-12-08: cmd actions use `/S` and full System32 paths (MEDIUM-1, L1)

- **Decision (the human, after before/after examples in both editions):**
  cmd actions are stored as `/Q /S /C ""<Script>" <Parameters>"`, and both
  executables by full path from `[Environment]::GetFolderPath("System")`,
  checked live in the AD lab.
- **Alternatives:** a literal `%SystemRoot%` (rejected: an AtLogon task runs
  as the user, who could redefine the variable; inferred from the
  SilentCleanup UAC-bypass precedent); deferring to 1.2.0.
- **Compatibility:** tasks from 1.1.0 keep the old action until Set replaces
  them; Get and Export read both forms. Tools that read task XML see the new
  form (CHANGELOG).
- **The CHANGELOG keeps the concrete `C:\My Scripts\t.bat` / `C:\My.bat`
  example** (the human, 2026-12-09): it tells operators whether they're
  affected.

## 2026-12-08: L1, L2, L5, L6 in 1.1.1; L3 waits; L4 kept

- **Decision (the human):** L1 (full paths), L2 (document RemoteSigned),
  L5 (export-ignore and clean up the integration test) and L6 (wording) in
  1.1.1. L3 (invisible failures) belongs to the 2.0.0 error redesign (D2).
  L4 (any non-false string is true) stays for compatibility.

## 2026-12-08: Verified-Upgrade pages in step, and free reuse of their code

- **Decision (the human):** the shared source
  (`~/Git/Orchestrator/claude/knowledge/verified-module-upgrade-public.md`)
  is the superset: OZOTaskScheduler in the module list and
  `$OZOModuleNames`, the unsigned 1.1.0 `.psd1` hash pin, the OZOLogger
  1.2.1 example. All seven module repos carry the same page; only this
  repo's copy adds "Before you upgrade OZOTaskScheduler".
- **Licence grant (the human, on Lawra's suggestion):** "The code on this
  page may be copied, changed and reused without restriction." stands above
  the pasteable code in every copy, so organisations can build it into their
  own tooling without GPL obligations.
