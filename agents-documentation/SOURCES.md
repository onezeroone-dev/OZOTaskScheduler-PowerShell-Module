# Sources

- **Get-Process (Microsoft Learn, PowerShell 7.6)**:
  https://learn.microsoft.com/powershell/module/microsoft.powershell.management/get-process
  (accessed 2026-12-03). Established the current cmdlet page layout used for
  every function page.
- **System.Timers.Timer class (Microsoft Learn, .NET 11)**:
  https://learn.microsoft.com/dotnet/api/system.timers.timer (accessed
  2026-12-03). The model for the class pages.
- **about_CommonParameters (Microsoft Learn)**:
  https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters.
  Linked from each function page's CommonParameters section.
- **OZO AD lab notes**: `~/Git/Orchestrator/claude/labs/ozo-ad-lab.md`.
  How to reach and use the lab VMs where the integration test runs.
- **TaskSettings.DeleteExpiredTaskAfter (Microsoft Learn)**:
  https://learn.microsoft.com/windows/win32/taskschd/tasksettings-deleteexpiredtaskafter
  (accessed 2026-12-03). "If no value is specified ... the Task Scheduler
  service will not delete the task": showed the integration test, not the
  code, was wrong about PT0S.
- **OZOLogger 1.1.0 source**:
  `C:\Program Files\WindowsPowerShell\Modules\OZOLogger\1.1.0\OZOLogger.psm1`
  (read 2026-12-03). Showed that it calls `Write-Error` and `Write-Warning`
  only when `[Environment]::UserInteractive` is true.
- **OZO AD Lab write-up, Part I: Architecture**:
  https://onezeroone.dev/active-directory-lab-part-i-architecture/
  (accessed 2026-12-03). The human's own page and the only source of lab
  account credentials; the human keeps it current when the lab changes.
- **`cmd /?`** (Windows 11, read 2026-12-08 by PaulBlart): the rule that
  with more than two quotes, or special characters between them, cmd strips
  the first and last quote after `/C`, and that `/S` always does exactly
  that. The basis for MEDIUM-1; proven by a decoy test and in the AD lab.
- **PowerShell Gallery packages** of OZOTaskScheduler 1.0.0, 1.0.1, 1.1.0
  and OZOLogger 1.2.1 (`Save-Module` and `Get-AuthenticodeSignature`,
  2026-12-08): every `.psm1` signed by Sectigo thumbprint `19427FB7...529D`;
  the 1.1.0 `.psd1` unsigned (SHA256 `B31FE0E0...1CE2`, equal to
  `git show v1.1.0:`).
