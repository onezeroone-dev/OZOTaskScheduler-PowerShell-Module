# Agent documentation: OZOTaskScheduler PowerShell Module

OZOTaskScheduler is a published PowerShell Gallery module that manages
Windows Task Scheduler tasks from JSON definitions. It is also the One Zero
One **reference project** for both code comments and user-facing
documentation: Commela (the documentation agent) copies its patterns when
reviewing other OZO repos.

These files carry project state between sessions. They're written for an
agent, but they're readable by the human. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, known code bugs and pitfalls.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans go in `plans/` (create it when the first one arrives), named
`ozotaskscheduler-powershell-module-<subject>-plan-<variant>.md`.

## Other project docs

- [../README.md](../README.md): the module's landing page (installation,
  command list, how to run the tests).
- [../Documentation/](../Documentation/): one page per function and class in
  Microsoft Learn style, plus
  [about_OZOTaskDefinition.md](../Documentation/about_OZOTaskDefinition.md),
  the JSON task definition reference.
- [../CHANGELOG.md](../CHANGELOG.md): release history.

## Contributors

- **Consultant** (Claude): coordination, licence notices, the help fix and
  handoffs (from 2026-12-03).
- **Pshelly**: PowerShell code and the Pester suite (1.1.0, 1.1.1), AD lab
  checks.
- **Commela**: comments, help and documentation; this repo is her exemplar.
- **Lawra**: licensing and privacy review (2026-12-05, 2026-12-08).
- **PaulBlart**: security review (2026-12-08).
- **Contesta**: test audit and mutation testing (2026-12-09).

## Project handoff rules

- **This repo is the documentation exemplar.** Any change to a function,
  parameter or behaviour must update, in the same change: the comment-based
  help in `OZOTaskScheduler.psm1`, the matching `Documentation/` page, the
  README command table (synopsis word for word), and any *Known issues*
  note it affects. Ask Commela to check the docs after code changes.
- **Backwards compatibility:** the module is published. Keep function and
  parameter names, defaults and output shape; follow the global
  backwards-compatibility rules.
- **Tests:** before every handoff that changed logic, run the tests (see
  [KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands) for which tests run
  where), and record the result in STATUS.md. Documentation-only changes
  need a parse and link check, not a test run.
