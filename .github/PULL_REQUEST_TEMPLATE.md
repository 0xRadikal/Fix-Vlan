# Summary

<!-- What does this change, and why? -->

## Type of change

- [ ] Bug fix (a tool misreported or crashed)
- [ ] New diagnostic tool
- [ ] Documentation / translation
- [ ] Security hardening (secret handling, leak guard)
- [ ] Refactor (no behaviour change)

## Evidence

> This repository's rule is **claims must be provable, not plausible**.
> Please paste real output, not a description of it.

<!-- Packet capture, device CLI transcript, or test output that proves the change works. -->

## Required checks

- [ ] `pwsh -NoLogo -File tools/fvselftest.ps1` → **22 passed, 0 failed**
- [ ] Every `.ps1` file parses (AST check — see CONTRIBUTING.md)
- [ ] `bash -n .githooks/pre-commit` passes
- [ ] Leak guard enabled (`git config core.hooksPath .githooks`) and the commit was **not** `--no-verify`d
- [ ] No hard-coded modem IP, password, account name, MAC or adapter GUID — all read via `FV_*` / `tools/fvconfig.ps1`
- [ ] Any file containing non-ASCII text is saved **UTF-8 with BOM**
- [ ] `PSScriptAnalyzer` finding count is still **36**, or the change is explained below

## Analyzer delta

<!-- If the count changed, list each new/removed finding and justify it. -->
