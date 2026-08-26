# Contributing to PPPoE VLAN GPON Diagnostics

Thanks for considering a contribution. This repository is a **diagnostic
toolkit plus an evidence-backed case study**, so the bar for accuracy is
deliberately high: *claims must be provable, not plausible.*

## Ground rules

1. **No guessing.** Every factual claim in the README or in a tool's output
   must be backed by a captured packet, a device CLI transcript, or a test.
2. **No hard-coded live values.** Modem IPs, passwords, account names, MAC
   addresses, adapter GUIDs and serial numbers must be read through
   `tools/fvconfig.ps1` (`FV_*` environment variables), never inlined.
3. **The toolchain must stay self-verifying.** `tools/fvselftest.ps1` must
   pass before and after your change.

## Before you open a pull request

Run all of these and paste the output into your PR:

```bash
# 1. Enable the secret-leak guard (once per clone)
git config core.hooksPath .githooks

# 2. Every PowerShell file must parse
pwsh -NoLogo -Command '
  $bad = 0
  Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object {
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile(
        $_.FullName, [ref]$null, [ref]$errors) | Out-Null
    if ($errors.Count) { $bad++; Write-Host "PARSE FAIL: $($_.Name)" }
  }
  "files with syntax errors: $bad"'

# 3. The toolchain must verify itself
pwsh -NoLogo -File tools/fvselftest.ps1     # expect: 22 passed, 0 failed

# 4. Shell scripts must parse
bash -n .githooks/pre-commit
```

## Style

* **Encoding:** any file containing non-ASCII text (Persian, box-drawing,
  emoji) **must** be saved as UTF-8 **with BOM**. Windows PowerShell 5.1 reads
  a BOM-less file using the ANSI code page and turns Persian into mojibake.
* **Naming:** exported functions use the `Verb-FvNoun` convention
  (`Get-FvModemIp`, `Convert-FvMac`).
* **Remember:** PowerShell variable names are **case-insensitive** —
  `$modemIp` and `$ModemIP` are the same variable.

## Static analysis

`PSScriptAnalyzer` currently reports **36** findings, and every one of them is
**intentional and documented** in README §11.1. If your change alters that
count, explain why in the PR.

> ⚠️ Note that PSScriptAnalyzer on Linux **cannot see Windows-only aliases**
> (`Sort`, `Group`, `cat`, `ls`, `sleep`, `ps`, `kill`) and therefore
> *undercounts*. Use the AST-based counter if you need an exact figure.

## Reporting a bug

Use the issue templates in [`.github/ISSUE_TEMPLATE`](.github/ISSUE_TEMPLATE).
**Redact** every credential, serial number, MAC address and public IP before
posting — use `<REDACTED_*>`, exactly as the README does.
