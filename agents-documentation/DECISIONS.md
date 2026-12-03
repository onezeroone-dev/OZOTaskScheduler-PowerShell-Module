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
