# Task 11 fix report

- Date: 2026-11-29
- Branch: `feat/core`
- Base commit: `3e71860`
- Release tag: local `v0.1.0`, recreated on the fix commit

## Fixes

1. Restricted `PSScriptAnalyzerSettings.psd1` to the two authorized production exclusions. Added `PSScriptAnalyzerSettings.tests.psd1` with only the three test-only exclusions, and split CI analysis for `scripts/` and `tests/`.
2. Added UTF-8 BOMs to every non-ASCII `.ps1` file that lacked one: `scripts/lib/WindowsState.ps1`, `tests/Common.Tests.ps1`, `tests/Hardware.Tests.ps1`, `tests/Report.Tests.ps1`, and `tests/WindowsState.Tests.ps1`. JSON and Markdown outputs remain BOM-free.
3. Renamed the automatic-variable collision in `WindowsState.ps1` to `$userProfile`, documented the reserved `-IncludeSerials` behavior, added a targeted unused-parameter suppression for `Get-PcokTemperatures`, and scoped plural-noun suppressions to the seven affected functions.
4. Replaced regex/line-based destructive-command detection with `Parser.ParseInput` plus `CommandAst` inspection. Whole scripts are parsed, strings and comments are ignored, parse errors fail closed, and every `Remove-Item` command is forbidden. Added the four requested regression fixtures.
5. Pinned CI to Pester `5.7.1` with `-RequiredVersion` and explicitly imported that version for the test step.

## Verification

- `Invoke-ScriptAnalyzer -Path ./scripts -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit`: exit 0, 0 diagnostics.
- `Invoke-ScriptAnalyzer -Path ./tests -Recurse -Settings ./PSScriptAnalyzerSettings.tests.psd1 -EnableExit`: exit 0, 0 diagnostics.
- `powershell -NoProfile -ExecutionPolicy Bypass -Command "Import-Module Pester -RequiredVersion 5.7.1; Invoke-Pester ./tests -Output Detailed"`: 147 passed, 0 failed, 0 skipped.
- Encoding audit: every non-ASCII `.ps1` file has a UTF-8 BOM.
- `git diff --check`: exit 0; only Git's informational LF-to-CRLF warnings were emitted.

## Concerns

- The locally installed PSScriptAnalyzer manifest fails type-data loading with an `AuthorizationManager` validation error. The same official `1.25.0` package was saved to the approved temp directory and its binary module was loaded directly for verification; the analyzer commands themselves ran with the requested settings and returned zero diagnostics. CI continues to install PSScriptAnalyzer normally.
- No Git remote is configured. The existing lightweight local `v0.1.0` tag was deleted and recreated on the fix commit; nothing was pushed.

## Re-review follow-up fix

- Date: 2026-11-29
- Base commit: `19ee4ca`
- Normalized executable command names by stripping `.exe`, `.com`, `.cmd`, and `.bat` case-insensitively before forbidden-command matching.
- Added regression coverage for `bcdedit.exe` and `powercfg.exe /setactive`, plus the other supported executable suffixes.
- Preserved each `CommandAst` extent start line and restored failure output to `file:line: command`, with an exact formatter regression test.

### Follow-up verification

- `Invoke-ScriptAnalyzer -Path ./scripts -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit`: exit 0, 0 diagnostics.
- `Invoke-ScriptAnalyzer -Path ./tests -Recurse -Settings ./PSScriptAnalyzerSettings.tests.psd1 -EnableExit`: exit 0, 0 diagnostics.
- `powershell -NoProfile -ExecutionPolicy Bypass -Command "Import-Module Pester -RequiredVersion 5.7.1; Invoke-Pester ./tests -Output Detailed"`: 157 passed, 0 failed, 0 skipped.
- `git diff --check`: exit 0; only Git's informational LF-to-CRLF warning was emitted.

### Follow-up concerns

- The same local PSScriptAnalyzer manifest/type-data loading issue required the approved-temp binary-module workaround for verification. No new concerns were found; the local `v0.1.0` tag is moved to the follow-up fix commit without pushing.
