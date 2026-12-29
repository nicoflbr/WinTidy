# Changelog

## 1.18.2 – 2026-12-29
**Failed updates are no longer retried forever**

Changed
- Automatic updates: a version that could not be downloaded or installed three times is no longer tried again by itself. A manual update still works, and a newer version starts from zero.
- If an update fails, a banner now says that a new version is available and offers **Update now**. Before, this was only visible in the settings.

## 1.18.1 – 2026-12-29
**Orphaned entries are recognized more carefully**

Fixed
- `STA-ORPHAN`, `SVC-ORPHAN` and `TSK-ORPHAN` took a program for deleted when its path could not be checked at all (invalid characters, no access) or was written without `.exe`. Such entries are now left alone.
- "Illegal characters in path" no longer appears in the error log when a startup entry, service or task contains such a path.

Changed
- Empty answers (for example no startup measurements) are remembered during a check instead of being queried again.
- The overview of large files in the personal folders is faster.

## 1.18.0 – 2026-12-21
**Whole tool reviewed: useful checks added, superfluous ones removed, no more endless waiting**

New
- Windows 10 PCs that receive the Extended Security Updates are recognized (until 2027-10-12) and no longer reported as "without security updates". PCs without them get the hint that enrolling is free for private PCs.
- `SEC-BACKUP` (info only): shows whether a backup is recognizable (File History, OneDrive folder backup, common backup and cloud programs).
- `CLN-HIDDENBIG` (info only): Linux (WSL) and Docker disks, iPhone/iPad backups and the package caches of npm, pip, NuGet, Yarn, pnpm and Gradle from `HiddenStorageMinMB` (default 2 GB). Never deleted.
- Security: password of an automatic sign-in stored readable in the registry, SMB 1.0 active, Windows recovery environment off, SmartScreen off, block list for vulnerable drivers off.
- The Windows drive is filling up steadily: hint with GB per day and days left, calculated from the previous checks.
- `SYS-FSCHECK` now always shows drives that Windows itself has marked as damaged; the full online check still needs `-Deep`.
- Debloat: Copilot, the new Outlook, Microsoft Teams and Microsoft Family can be removed (never preselected).
- A misspelled entry in the configuration file gives a warning instead of being ignored silently.

Changed
- Time limits for all checks that ask Windows: state of the system files (DISM), program updates (winget), file system check, driver list, Recall state. "Cancel" now takes effect during these steps. DISM, SFC and driver actions have a limit as well.
- One common point `SYS-SKIPPED` at the end names every skipped check and the reason. It replaces `CLN-WINSXS-INFO`. winget errors (e.g. no internet) no longer look like "everything up to date".
- Health score: protected startup programs (antivirus, drivers, cloud storage), harmless Windows events (DCOM 10016, trace sessions) and old device entries no longer cost points. Older checks are recalculated the same way.
- A stopped CPU fan is only reported from 75 °C (was 60 °C): many quiet coolers stop on purpose.
- BIOS age is only mentioned from 5 years (was 2). A disabled SysMain service is a note, not a warning.
- Command line menu: "Deep scan" is now [2], "Hardware" [8]. "Preview" showed the same as "Scan" and is only left as `-Mode Preview`.
- All German texts now address the user the same way ("du").

Removed
- `STA-APPROVED-ORPHAN` (state values of removed startup programs): pure registry cleaning without any effect.
- Debloat settings for the Copilot button and the Chat icon: current Windows versions no longer have them.
- Hints without an action: Storage Sense off, Copilot installed. "Antivirus turned off via policy" is now one finding instead of two.

Fixed
- Windows Disk Cleanup kept running in the background after its 60-minute limit.
- `CLN-WINCLEAN` deleted live kernel reports after 7 days instead of after `SystemDumpKeepDays` (30).
- "Drive optimization has not run" was also reported when Windows gave no answer.
- winget: names with special characters and shortened program IDs are read correctly.
- Tests: new `Test-Checks.ps1`.

## 1.17.0 – 2026-12-21
**New design: one color scheme for app, report and icon**
- App: new look with one blue accent color, a single type scale, even spacing and matching cards, buttons, badges and progress bars. Green, yellow and red are only used for ratings. The contrast of all texts meets WCAG 2.2 AA in the light and in the dark theme; the Windows contrast themes are still followed.
- App: the navigation is sorted by task (Overview, Recommendations, Debloat, Policies, History, Exclusions), Settings and Help are at the bottom. On the overview the key figures are directly below the health score, and "Why not 100?" is part of the score card. The questions on the Help page unfold one by one. All functions are still there.
- App: the window and the taskbar show the WinTidy icon instead of the PowerShell icon. All pages have the same width, and the content no longer moves when a scroll bar appears.
- Report: same colors as the app, rating tags with a background, logo in the header, numbers and their headings aligned.
- Fixed: the check could hang for many minutes at "storage space" while Windows was installing updates, because the analysis of the component store (`CLN-WINSXS`, DISM) waited for Windows without a time limit. The analysis is now skipped while Windows is installing updates (measured by the processor time of `TiWorker.exe`) and stopped after 3 minutes. "Cancel" takes effect during this step right away and also ends the DISM process WinTidy started, never any other one.
- New: if this analysis was skipped, stopped or failed, the app ("Good to know"), the report and the command line say so and why (`CLN-WINSXS-INFO`, info only, no effect on the health score).
- Fixed: a failed analysis was remembered for 7 days as "no cleanup recommended". Only valid results are stored now; result files of older versions are ignored, so the next check analyzes again.
- DISM is started by its full path.
- Fixed: small trend charts (app and report) cut off the lowest points when the lower limit was rounded to a whole number.
- Fixed: missing space in front of the explanations in brackets on the German settings page.
- Tests: `Test-Storage.ps1` covers the skipped, stopped, cancelled and failed analysis with own child processes instead of DISM.
- Tests: new `Test-Design.ps1` checks contrast, type scale, radii and that app and report use the same colors. New `tools/New-Screenshots.ps1` renders the pages of the app with demo data (README, design review).
- Repository: new README with screenshots, Code of Conduct.

## 1.16.0 – 2026-12-21
**Setup program and uninstaller**
- New: `WinTidy-Setup-v1.16.0.exe` installs WinTidy for all users to `C:\Program Files\WinTidy`, where only administrators can change the scripts, with Start menu entries for the app and the command line and an optional desktop shortcut. German and English, also unattended (`/VERYSILENT`). The portable ZIP stays available.
- New: uninstaller under "Installed apps". It removes the program completely, including files added by self-updates, and asks whether the stored data (checks, reports, exclusions, settings, undo backups) should go too; by default it stays (unattended: `/DELETEDATA`). Uninstalling does not undo optimizations.
- Self-updates also work for the installed copy; "Installed apps" then shows the new version.
- WinTidy has its own icon (setup, shortcuts).
- The setup is not code-signed, so Windows SmartScreen may show a warning. A `.sha256` file is attached to the release.
- Tests: new `Test-Installer.ps1` installs, starts, updates and removes WinTidy on the GitHub runner, for every push and before every release.

## 1.15.2 – 2026-12-21
**Fix: undoing an optimization ("Restore")**
- Fixed: the helper function that records each restored entry was named `R`, but `r` is a built-in PowerShell alias (`Invoke-History`), and aliases win over functions. Settings were reset on the command line, but every entry printed errors and the result said "0 restored"; if the error was caught further up, restoring stopped after the first entry. This affected all versions so far. The function has a new name; `Test-GuiApi.ps1` now checks a restore with several entries, one of them failing.
- If you undid an optimization with an older version: run "Restore" for that run again. Values that were changed since then are not overwritten; entries that were already reset are listed as "Changed since".
- Tests: new `Test-LoadOrder.ps1` (nothing is called before its definition while loading, no function is named like a built-in alias) and `Test-Analyzer.ps1` (PSScriptAnalyzer with `PSScriptAnalyzerSettings.psd1`), both also in the GitHub workflow. A few unused variables were removed.

## 1.15.1 – 2026-12-21
**Load-order fix, complete Windows support table, quieter task scan**
- Fixed: since 1.10.0 WinTidy called `Test-SafeDeleteRoot` while loading the configuration, before the function was defined. Every start printed three "not recognized" errors, and the driver installer folders (CLN-DRIVERINSTALL) were empty, so that rule never found anything. The function now sits above the configuration check. Tests: `Test-Rules.ps1` loads `WinTidy.ps1` in a fresh process and checks that no command-not-found error occurs and, on Windows, that the three default driver installer folders are kept.
- Changed: the end-of-support table for Windows Home and Pro (`WindowsSupportEnd`) now also has builds 19041 to 19044, 22000, 26300 (26H2) and 28000 (26H1), so these versions get the end-of-support warning too. `WinTidy.config.example.json` lists the same values.
- Fixed: the scheduled task check for own maintenance scripts (TSK-ANTIPATTERN) skips task actions without a program path (COM handler actions). It no longer passes an empty path to the path check, which printed "Illegal characters in path" errors during a scan.

## 1.15.0 – 2026-11-01
**Exclusions on their own page**
- App: the excluded points moved from the bottom of the *Recommendations* page to their own page **Exclusions** in the navigation (between *Policies* and *History*), so the recommendations only show what can be done. The navigation entry shows the number of exclusions as a badge; without exclusions the page explains how to exclude a point. The link "N excluded - not counted" on the overview opens the new page. "Include again" / "Include all again" work as before.
- No change to the engine, the stored exclusions (`ausnahmen.json`) or the command line.

## 1.14.0 – 2026-11-01
**Policies page: filter by tile, CSV export**
- App: the tiles on the *Policies* page are now filters. A click (or Enter/Space) on a tile with findings shows only that kind - or, for *Intune involved*, only the findings in which Intune takes part; a second click or "Show all" shows everything again. The selected tile is outlined, a line above the cards says "Showing only: ... (n of m)". The processing-time card stays visible for *Startup and sign-in* and *Processing time*. Tiles with 0 are not clickable.
- New: every policy analysis also writes `WinTidy-Richtlinien.csv` to the data folder - one row per finding, so findings can be cleaned up by script (e.g. with the GroupPolicy module) or sorted in Excel. Separator `;`, UTF-8 with BOM, every field quoted. Columns: `Computer`, `Time`, `Kind`, `Severity`, `Source`, `Check`, `Key`, `GpoIds`, `Gpos`, `Title`, `Text`, `Details`. `Kind`, `Severity`, `Source` and `Key` are the internal, language-independent values (as in the JSON); `Check` is the key prefix (`dup`, `conflict`, `multilink`, `noeffect`, `cse`, ...); `GpoIds` holds the GPO GUIDs for the checks that name GPOs (winner first). Details are one cell with one line per entry. Cells starting with `=`, `+` or `@` get a leading apostrophe so Excel never runs them as formulas.
- App: link "Export CSV ..." on the *Policies* page saves a copy wherever you want (always all findings, independent of the filter). Command line: `-Mode Policies` prints the path of the CSV.
- `Invoke-GuiPolicyScan` returns the additional field `Csv`.
- Tests: `Test-Policies.ps1` checks the CSV (header, BOM, one row per finding, GPO ids, multi-line details, formula protection, empty analysis).

## 1.13.0 – 2026-11-01
**Policy analysis for IT admins: GPOs and Intune**
- New: WinTidy analyzes the Group Policy and Intune/MDM policies of a company device and shows what acts twice, what conflicts and what slows down startup, sign-in and processing - for admins who want to tidy up their GPOs or Intune policies. Read-only: no policy is changed, no `gpupdate`.
- Sources: `gpresult /x` (settings with GPO and precedence), the Group Policy operational log (startup, sign-in, background refresh and every client-side extension, last `PolicyEventDays` days) and the PolicyManager (Intune/MDM).
- **Duplicates:** the same value in several GPOs (per GPO pair), GPOs linked more than once in the device's path, GPOs without own effect, GPO values blocked by `MDMWinsOverGP` / `IgnoreWindowsUpdateGroupPolicies`, MDM settings from several management sources.
- **Conflicts:** different values for the same setting (who wins with which value), GPO and Intune for the same Policy CSP setting, Windows Update / Microsoft Defender / Windows Hello configured from both sides.
- **Startup, sign-in and processing time:** computer policy at startup and user policy at sign-in (median, longest), background refresh and slow client-side extensions - each with the GPOs that use them. Limits: `PolicyStartWarnSec`/`PolicyStartCritSec` (15/45 s), `PolicyCseWarnMs`/`PolicyCseCritMs` (3/15 s).
- **Slowdown patterns:** "Always wait for the network", synchronous startup and logon scripts, unlimited script wait time, Folder Redirection and Software Installation (force synchronous processing), drive maps, loopback in merge mode, refresh interval below 30 minutes, "process even if the GPOs have not changed", long startup network wait, many GPOs or WMI filters, slow link.
- App: new page **Policies** (visible on domain/Intune/Entra/ConfigMgr devices and in expert mode) with tiles per kind, processing times and one card per finding (details can be copied). Command line: `-Mode Policies [-OpenReport]`, menu entry [P]. Own report `WinTidy-Richtlinien.html`; the raw gpresult data stays as `richtlinien-rsop.xml` in the data folder.
- The HTML reports share one style sheet (`Get-ReportCss`).
- New configuration keys `PolicyStartWarnSec`, `PolicyStartCritSec`, `PolicyCseWarnMs`, `PolicyCseCritMs`, `PolicyEventDays` (with minimum values; critical never below warning).
- New test `tests/Test-Policies.ps1` (also in the GitHub workflows).

## 1.12.0 – 2026-10-29
**Exclusions: accept points as they are**
- New: points WinTidy reports can be excluded - a single point, a whole check, or one deduction in the health score ("Why not 100?"). Excluded points are not shown, not changed (also not by `-Yes`) and not counted in the score. Typical use: a startup entry or a Defender exclusion you want, a firewall profile you switched off on purpose.
- Stored in `ausnahmen.json` in the data folder (written atomically; a damaged or newer file means "no exclusions" plus a warning, a copy `.defekt` is kept). Exclusions only ever reduce what WinTidy does.
- App: "Exclude" link per item, "Exclude this check" per card (with confirmation), "Accept" per deduction in "Why not 100?" (accepted ones are listed greyed with "Count again"), and a new card "Excluded points" on the recommendations page with "Include again" / "Include all again". The overview shows "N excluded - not counted". Works on the Debloat page too.
- Command line: `-Mode Exclusions` lists the exclusions; `-AddExclusion RULE-ID` or `SCORE:ID` and `-RemoveExclusion n|all` change them (everything is validated first, nothing is written on an error). New menu entry [E]. `-ExcludeRule` is unchanged (only for one run).
- Score: every view recomputes the score with the current exclusions (snapshots on disk are never rewritten); the report and the console show "Accepted (not counted)" and "Without exclusions the score would be N". Snapshots got the additional fields `Score.Ausgeschlossen`, `Score.WertOhneAusnahmen`, `Score.Abzuege[].Id`, `Befunde[].Schluessel` and `Befunde[].Ausgeschlossen`.
- Rules now report stable, language-independent keys for their items (`Schluessel`), so an exclusion survives a language change.
- Excluding a whole check only covers its own score deduction. Hiding the hints of "Security basics" (`SEC-CHECKS`) no longer removes the UAC, firewall, Windows Update or Secure Boot deductions from the score; only excluding the single point does.
- No active antivirus, Windows without security updates and critical hardware problems can never be excluded or accepted (`Get-ScoreFixedIds`): the app shows no "Accept" / "Exclude" for them, the command line and the storage refuse them, critical hardware points keep counting and stay visible. Reason: WinTidy never weakens security and never hides a dying drive.
- Hardware points and warning signs got stable, language-independent keys (snapshot fields `Hardware.Punkte[].Schluessel`, `Stabilitaet.Warnsignale[].Schluessel`, `Score.Abzuege[].Fest`), so an exclusion keeps matching when a temperature changes or the language is switched.
- After an exclusion or inclusion the app refreshes the "Health score over time" chart.
- New test `tests/Test-Exclusions.ps1` (also in the GitHub workflows).

## 1.11.1 – 2026-10-28
**Fix: trend charts in the app showed no line and no points**
- The charts "Did WinTidy help?", "Health score over time" and the start time chart on the history page only drew axes and the green optimization markers. PowerShell variable names are case-insensitive: the loop variable `$x` replaced the scaling scriptblock `$X`, so drawing stopped with an error (only visible in `WinTidy-App-Fehler.log`). Renamed to `$rx`.
- In the health score and start time charts the canvas height `$H` also replaced the parameter `$h`, so the optimization markers were silently skipped. Renamed to `$CanvH`.

## 1.11.0 – 2026-10-28
**Health score over time**
- History page in the app: new card "Health score over time" next to the key figure charts. One point per check on a fixed 0-100 scale, colored by rating (green from 85, yellow from 65, red below), dotted lines at the rating limits, green dashed lines for optimizations, tooltip per point and a short summary (first, latest, lowest and highest value).
- HTML report: new section "Health score over time" with the same chart (`New-ScoreSvg`).

## 1.10.0 – 2026-10-28
**Rule review: every rule challenged against the principles**

**Safer by default**
- Unattended mode fails closed: `-Yes -IncludeMedium` now only applies "Medium" items that the rule explicitly releases (reversible changes: broken services, `HeavyStartup` entries, cooling policy, Windows.old after the waiting time, hibernation file). Before, every Medium item ran - including all uninstallers, all program updates (effectively `winget upgrade --all`, which `TSK-ANTIPATTERN` itself warns about) and all ghost devices.
- `CLN-WINCLEAN` keeps the memory dumps of blue screens from the last `SystemDumpKeepDays` (30) days - `EVT-HEALTH` reports the blue screens, and the dumps are needed to find the cause.
- `SYS-GHOST` only offers devices that have not been connected for `GhostDeviceMinDays` (90) days; devices without a known date are not offered. A dock or audio interface that is only unplugged for a while keeps its settings.
- `CLN-ORPHANDIR` no longer deletes: folders are set aside (renamed in place to `<name>.WinTidy-removed-<date>`), "Restore" renames them back. New rule `CLN-QUARANTINE` deletes them after `QuarantineDays` (30) days.
- `APP-SIDEBYSIDE` marks older main versions (e.g. DaVinci Resolve 18 next to 19: "may be installed on purpose"); never preselected or unattended.

**Honest rules**
- `SYS-GAMEDVR` and `SEC-EXECPOLICY` are no longer preselected: background recording is off by default and the PowerShell policy is not a security boundary - "on" means someone chose it. Texts say so.
- `SYS-TRIM` only reports TRIM switched off; a weekly drive optimization that does not run is reported once by `SYS-MAINT` (now "Drive optimization does not run"), whose fix runs TRIM on the SSDs right away.
- `STA-HEAVY` matches `HeavyStartup` entries as whole words ("Teams" no longer hits TeamSpeak, "Zoom" not ZoomIt).
- The former rule `APP-BLOAT` is part of the Debloat page (Microsoft apps, nothing preselected); `BloatApps` now only adds further package names there.
- `SEC-HEALTH` no longer warns if BitLocker is only paused until the next restart (e.g. for a BIOS update) and resumes by itself.
- Health score: UAC off -8 and firewall off -10 (new snapshot fields `Sicherheit.UacAus`, `Sicherheit.FirewallProfileAus`); Secure Boot off -4 instead of -8, since WinTidy itself advises non-experts not to switch it on.

**New checks**
- `CLN-DRIVERINSTALL` (risk Medium): unpacked graphics driver installers (`DriverInstallerDirs`: `C:\AMD`, `C:\NVIDIA`, NVIDIA downloader) from `DriverInstallerMinMB` (200 MB), only if unchanged for 14 days.
- `CLN-PROFILE-ORPHAN` (info): folders under `C:\Users` that belong to no user account - only shown, never deleted.
- `SYS-REBOOT` (info): Windows waits for a restart to finish updates but has not been restarted for 7 days (warning); the fast-startup restart hint moved here from `HW-HINTS`.
- `SEC-CHECKS`: antivirus exclusions for whole drives, profile/Temp/Downloads folders, executable file types or system processes.
- `SYS-TWEAKS`: Windows Search service off, hosts file blocking Windows Update/Defender, Windows held at a version by policy (critical if that version is out of support).
- `HW-HINTS`: graphics driver older than `GpuDriverMaxAgeDays` (365).

**Configuration**
- No personal entries in the shipped defaults: `WingetExclude` and `BloatApps` are empty, `Luminar` and `Mobalytics` removed from `HeavyStartup`. Put programs you never want updated into `WinTidy.config.local.json`.
- New keys `SystemDumpKeepDays`, `QuarantineDays`, `GhostDeviceMinDays`, `DriverInstallerDirs`, `DriverInstallerMinMB`, `GpuDriverMaxAgeDays` (with minimum values in `Test-Config`).
- New `tests/Test-Rules.ps1`, also run by CI and the release workflow. Developer rules updated (`DEVELOPMENT.md` sections 1, 3g, 4, 6 and 13; `CLAUDE.md`).

## 1.9.0 – 2026-10-28
**Security check, Storage Sense, AI inventory, profiles, report for sharing**
- New info rule `SEC-HEALTH` (security health check, read-only): drive encryption of the system drive (BitLocker / device encryption: on, paused, off), security chip (TPM), memory integrity (core isolation) and the tamper protection of Microsoft Defender, each as a traffic light with a plain-language text. No changes to the health score. An encrypted drive that is off is only a warning on laptops; the tamper protection is not judged when another antivirus is active.
- New info rule `SYS-STORAGESENSE`: shows whether Windows Storage Sense is on and whether it deletes old files from the Downloads folder (with the number of days). Status only - WinTidy never changes it and never preselects anything in Downloads.
- New info rule `SYS-AI`: inventory of AI features - Copilot app installed or blocked by policy, Recall active / not active / blocked, AI analysis of activity blocked by policy. WinTidy only informs; there are deliberately no switches (removing Recall cannot be undone and policies for the whole PC are not part of the Debloat page).
- **Profiles:** the rule selection can be saved and loaded. `-Mode Rules -SavePreset mine.json` writes the selection (default selection, or `-Rule`/`-Preset`) as a small JSON file; `-Preset mine.json` (or the built-in `Safe` / `Standard`) uses it with `Scan`, `Preview`, `Apply` and `Rules`. Unknown rule IDs are ignored with a note, `-Rule` takes precedence, and the usual protections stay in place (risk levels, confirmations, company-PC filter, `-Yes` only runs risk Low).
- **Report for sharing:** `-Mode Report -Share` writes `WinTidy-Bericht-teilbar.html`: PC name, user name, profile folder name, domain and the data folder path are replaced by placeholders (also in tooltips); a note says so. `-Pdf` additionally creates a PDF with the headless Edge/Chrome if one is installed (otherwise a hint to print from the browser). **App:** new card "Share report" on the Settings page with a PDF option.
- New `tests/Test-Features.ps1` (rules with stubbed data sources, profile round trip and error cases, anonymizing, PDF fallback), also run by CI and the release workflow.
- Not included on purpose: a profile selector in the app and an interactive setup assistant (the command line has the profiles), switches for Recall/Copilot, changing Storage Sense settings, and a support package.

## 1.8.0 – 2026-10-28
**Did WinTidy help? - performance key figures with history**
- WinTidy no longer shows only the boot time. Eight key figures that Windows or WinTidy measure themselves and that a cleanup can really influence are compared before and after, and tracked over time: start time until ready, waiting time after the desktop appears, programs starting with Windows, background processes at idle, memory in use at idle, processor load at idle, drive activity at idle (new) and free space on the Windows drive.
- One clear answer: "WinTidy helped: 5 of 8 measured key figures improved ..." / mixed / no measurable change / no improvement. The baseline is the first "before" snapshot of an optimization, the current state is the latest snapshot.
- Honest numbers: every key figure has a noise tolerance (a change inside it counts as "unchanged"). Start times are only judged from starts **after** the optimization (at least 2 - a start right after it still shows the old state); until then they show "not measurable yet" together with a hint. Processor and drive values from a PC that was still busy are not counted as worse (marked "PC was busy while measuring").
- **App:** new card on the home page (headline, the key figures with before/now/rating, button to the trend), a trend card with one chart per key figure on the History page, and a line under the result of an optimization.
- **Report:** new sections "Did WinTidy help?" (verdict + table) and "Trend of the key figures" (one small chart per key figure, optimizations marked). **Command line:** the same table after Scan, Apply and Compare.
- Better idle measurement: WinTidy first waits (max. 8 s) until the processor has calmed down, takes 6 readings and uses the median, so a single spike or WinTidy's own work no longer distorts the value. It is taken first in the snapshot. New snapshot fields `Leerlauf.PlatteProzent`, `Leerlauf.PlatteOpsProSek`, `Leerlauf.Ruhig` (older snapshots work without them).
- The before/after table now has noise tolerances too (idle CPU, RAM, processes, threads, drive activity, start times) and two new rows (drive activity, waiting time after the desktop appears).
- Fix: the result tiles of the app (score, startup programs, processes, memory, ...) were looked up by German names and never matched the translated key figure names; they use the internal id now.
- New `Read-SnapshotHistory` (one pass over all snapshots: key figures per point in time, boots, effect), `Get-PerfEffect`, `Get-PerfDefs`; `Get-HistoryData`/`Get-HistoryLight` return `Perf`, `Effekt`, `Defs`, `Kopfzeile`; `Invoke-FixSelection` returns `Wirkung`.
- New `tests/Test-Perf.ps1` (median and calm detection, verdicts, tolerance, start times only after the optimization, old snapshots, history, report in English and German), also run by CI and the release workflow.

## 1.7.0 – 2026-10-26
**Storage**
- New rule `CLN-BROWSER` (risk Low, not preselected): empties large browser caches of Edge, Chrome, Brave, Vivaldi, Opera/Opera GX and Firefox (all profiles), from `BrowserCacheMinMB` (500 MB) per browser. Only the cache folders are emptied (`Cache`, `Code Cache`, `GPUCache`, shader caches, Firefox `cache2`) - you stay signed in; cookies, history, passwords, bookmarks and extensions are never touched. Skipped while the browser is still open; before deleting, WinTidy checks the browser folder, the folder names and links again.
- New rule `CLN-BIGFILES` (info only): shows the largest files (from `BigFileMinMB`, 1 GB) in Downloads, Desktop, Documents and Videos and how much space old files in Downloads (older than `DownloadsOldDays`, 90 days) take. WinTidy never deletes them. Links and OneDrive "online only" files are skipped.
- Before/after (app, console, report): additionally temp files, recycle bin, crash reports and browser caches in MB - measured by the snapshot (new field `Speicher.BrowserCacheBytes`).

**App and command line**
- Reminder to check again: if the last check is older than `CheckReminderDays` (30) days, the app shows a banner with **Check now** and the menu shows a hint. `0` switches it off. No scheduled task is created.
- New configuration keys `BrowserCacheMinMB`, `BigFileMinMB`, `DownloadsOldDays`, `CheckReminderDays`.

**Security and fixes (review)**
- Restore with administrator rights now also refuses a `-DataPath` folder that programs without admin rights could change (before, only the default data folder was checked).
- The launchers (`WinTidy.cmd`, `WinTidy App.cmd`) and the app start PowerShell, Explorer, Notepad and shutdown by their full Windows path, so a program with the same name in the WinTidy folder can no longer be started instead (also in the step that requests admin rights). `Test-Parse.ps1` checks this.
- Updates never contain `WinTidy.config.local.json`; a package with that file is refused (before, it would have overwritten the personal settings).
- Fix: the one-time move of data from older versions (`WinTidy-Daten`) checked the wrong path, so the note "data migrated" and the hint in the old folder never appeared.
- Release workflow: the tag name is passed as data instead of being pasted into the script, and must look like `vX.Y.Z`.

**Tests**
- New `tests/Test-Storage.ps1` (browser caches incl. links and refused paths, large-file overview, comparison, reminder), also run by CI and the release workflow. New checks for the Restore guard, full program paths and the update file list.

## 1.6.0 – 2026-10-25
**New page: Debloat**
- New page **Debloat** in the app (own check, own "Apply selected" button). It removes what Windows and PC makers put in your way: ads and suggestions, tracking, unneeded buttons and preinstalled apps. The selection was compiled with the help of [Win11Debloat](https://github.com/raphire/win11debloat) (MIT, see `THIRD-PARTY-NOTICES.md`) - but WinTidy only takes over what fits its principles: per-user settings from Windows Settings and Explorer options, removable Store apps. No policies for the whole PC, no services, no security features, no telemetry policies, no scripts from the internet.
- Four rules for **settings** (`DBL-ADS`, `DBL-PRIVACY`, `DBL-SHELL`, `DBL-COMFORT`), 24 settings in total. Only ads and suggestions are preselected; the rest is a matter of taste. Every change is written through `Set-RegValueWithUndo`, so it shows up under History and can be undone one by one. Settings that do not exist on the installed Windows build (e.g. Copilot button, Chat icon, "End task" in the taskbar) are not offered.
- Three rules for **apps**: advertising apps from third parties (`DBL-APPS-PROMO`), Microsoft apps (`DBL-APPS-MS`) and apps of PC makers (`DBL-APPS-OEM`, expert level, each app individually). A catalog of 112 known apps; only installed ones are shown, nothing is preselected, a note says that everything can be reinstalled from the Store. Apps are removed for the current user and from the Windows image. Windows components, the Store, Defender, App Installer and similar apps are on a never-remove list that is checked again when removing.
- Not offered on managed PCs, on Windows Server and when WinTidy runs under a different account than the one that is signed in (the settings would end up in the wrong profile).
- New optional rule fields `Seite` (page of the app) and `Vorwahl` (preselection of Low-risk rules). `Get-AllFindings` has a new parameter `-Page`; the normal check does not include the Debloat rules, and the findings of both pages stay available for `Invoke-FixSelection`. New `Invoke-GuiDebloatScan`. Command line: `-Rule DBL-ADS,...` works as for every other rule.
- New `tests/Test-Debloat.ps1` (catalog, allow-list, detection per Windows build, fix, app removal and refusal of dangerous names, page handling, contexts), also run by CI and the release workflow.
- Not taken over from Win11Debloat on purpose: removing Edge, OneDrive or Defender, disabling services, telemetry and Windows Update policies, Start menu layout files, changes for all users or the default profile, and running as a script from the internet.

## 1.5.0 – 2026-10-25
**Automatic updates (opt-in)**
- New setting **Update WinTidy automatically** (Settings, off by default). When it is on, the app checks GitHub for a new release at most once a day (`UpdateIntervalHours`), downloads it, verifies it and installs it. A banner offers **Restart now**; the new version is used after the next start. A button **Check for updates now** does the same on request and asks before installing.
- New command line mode `-Mode Update` (also **[U]** in the menu): shows the release notes, asks for confirmation (`-Yes` skips it) and installs.
- New configuration keys `UpdateEnabled` (`false` switches updates off completely, e.g. on managed PCs), `UpdateRepo` (default `nicoflbr/WinTidy`) and `UpdateIntervalHours` (default 24).
- Only official, published releases of the configured repository are installed (no pre-releases, no drafts), and only via HTTPS from GitHub hosts. The ZIP must match the SHA-256 checksum of the release (GitHub's digest of the asset and/or the new `WinTidy-vX.Y.Z.zip.sha256` file; at least one is required and they must agree). The package is checked before anything is touched: allowed file names and types only (no path tricks), size limits, PowerShell syntax of every script, and its version must equal the release tag and be newer than the installed one.
- Updating needs administrator rights and the protected data folder: the download is staged there, so that other programs cannot swap it between check and installation. It is blocked for git clones (use `git pull`), network drives, folders WinTidy cannot write to, and `-DataPath`.
- A copy of the replaced files is kept in the data folder (`update\backup\<version>`). Files are replaced one by one with a journal; if a step fails, or the PC loses power half way, the old files are put back (also at the next check). `WinTidy.config.json` is never overwritten if it exists, `WinTidy.config.local.json` is never touched, unchanged files are skipped.
- Release workflow: every release now also contains `WinTidy-vX.Y.Z.zip.sha256`.
- New `tests/Test-Update.ps1` (offline, with built ZIP packages): version parsing, allowed paths, blockers, checksum cases, zip-slip, forbidden files, syntax and version checks, tampering, rollback, journal repair. Runs in the CI on Windows PowerShell 5.1 and PowerShell 7.
- Note: WinTidy releases are not code-signed. The update is as trustworthy as the GitHub account and release it comes from (see `SECURITY.md`). Version 1.4.1 and older have no updater: install 1.5.0 manually once.

## 1.4.1 – 2026-10-25
- App: the number badge next to "Recommendations" was cut off in English. The sidebar is a bit wider and the badge is anchored on the right, so it is always fully visible.

## 1.4.0 – 2026-10-25
**English and German**
- WinTidy now speaks English and German: app, command line, HTML report and all messages. By default it follows Windows (German Windows → German, otherwise English).
- App: new setting **Language** (Same as Windows / Deutsch / English); WinTidy offers to restart so that the change takes effect. Saved together with the appearance in `%APPDATA%\WinTidy\app-einstellungen.json`.
- Command line: new parameter `-Language auto|en|de`. Prompts accept `y`/`yes` as well as `j`/`ja`.
- The texts are in English in the code; the German translation is in `lang\de.psd1`. `Test-Parse.ps1` checks that every text has a translation, that there are no unused or duplicate entries and that placeholders match.
- Internal values (rule categories, risk levels, status codes, snapshot fields, file names in the data folder) are unchanged, so existing data, history and undo keep working in both languages.

**Configuration**
- New optional `WinTidy.config.local.json` for personal settings of this PC. It is loaded after `WinTidy.config.json`, is not part of the repository and is never overwritten by an update – so a git clone or a new ZIP can be used directly as the installation.
- `WinTidy.config.beispiel.json` is now called `WinTidy.config.example.json`.

**Documentation**
- All documentation, code comments and tests are in English. `ANLEITUNG.md` is now `USAGE.md`, `ENTWICKLUNG.md` is now `DEVELOPMENT.md` (with a new section on languages). This changelog was translated.

## 1.3.4 – 2026-10-23
- Fix: the chosen appearance (light/dark/same as Windows) was never saved. Because of a typo, the file name contained an invisible control character (`\a`); Windows rejected the path. `Test-Parse.ps1` now reports control characters.
- Dark mode: the selected menu item in the sidebar was dark blue on dark blue. Own text color `NavSelFg` (light in dark mode).
- Hardware hints show a light bulb instead of a symbol that looked like an empty checkbox (nothing can be selected there).
- Version number of the engine on the level of the app (still showed 1.3.2).
- Prepared publication on GitHub: English `README.md`, user documentation now in `ANLEITUNG.md`, MIT license, `CONTRIBUTING.md`, `SECURITY.md`, templates for issues and pull requests, automatic tests (Windows PowerShell 5.1 and PowerShell 7) and a release workflow that publishes a ready ZIP for a tag `vX.Y.Z`.

## 1.3.3 – 2026-10-23
- Fix: the app did not start ("Unable to cast object of type PSObject to type Brush"). In PowerShell `New-Object` returns a wrapper object; stored as a resource, WPF cannot use it as a brush. Now the actual object (`.psobject.BaseObject`) is stored.

## 1.3.2 – 2026-10-23
- Fix dark mode: cards, sidebar and texts stayed light because WPF freezes brushes used by styles. Colors are now replaced as resources; elements created in code refer to the key via `Set-Brush` (SetResourceReference).
- Own checkboxes matching the design (incl. "partially selected"), radio buttons for the appearance, narrow scroll bars and tooltips – light and dark.

## 1.3.1 – 2026-10-23
- **App: dark mode.** Settings › Appearance: "Same as Windows" (default, follows Personalization › Colors even while the window is open), "Light" or "Dark". The title bar becomes dark too. The choice is saved per user in `%APPDATA%\WinTidy\app-einstellungen.json`. With an active Windows contrast theme its colors still apply.
- Colors in dark mode checked for readability (text ≥ 4.5:1, borders ≥ 3:1); own link color (`Link`) instead of the accent color.

## 1.3.0 – 2026-10-23
Result of four independent reviews (code, security, usability, domain logic).

**Security and privacy**
- Data folder protected under `%ProgramData%\WinTidy\<PC>` (only admins/SYSTEM can write), without admin rights under `%LOCALAPPDATA%`; old data is taken over. Before, programs without admin rights could manipulate backups that "Restore" applied with admin rights.
- Deleting no longer follows links (junctions/symlinks/OneDrive placeholders); protection list for drive root, Windows, profiles, programs. Age = modification **and** creation date.
- `C:\Temp` is no longer hard-coded (only via `ExtraTempPaths`).
- `CLN-WINOLD`: warns about personal files in `Windows.old\Users` and then preselects nothing; preselection only with a known age ≥ 10 days; the files for "Reset this PC" stay.
- Server/company PC lock in the command line too; detection fails closed and additionally covers Entra join and ConfigMgr.
- Restore: single-value undo (before/after) instead of `reg import` of whole keys, does not overwrite values changed since, only allow-listed paths; tasks are switched on again instead of re-registered from XML; unique run IDs.
- Configuration is validated (minimum ages, no system components in `BloatApps`, shadow copy target ≥ 3 %); tables are merged per sub-key.
- With admin rights: `PSModulePath` only system folders, `winget` only from the App Installer package, uninstall commands only from HKLM; reports are opened via Explorer (no browser with admin rights); HTML values consistently escaped.
- `cleanmgr`: leftover category flags are removed first; `SystemRestorePointCreationFrequency` is restored instead of deleted.
- Network paths (NAS/VPN) never count as "orphaned"; `\??\` service paths are checked correctly.
- Cooling test with a watchdog in the C# part, stop on overheating/heat throttling/power adapter unplugged, timeouts for all measurements, blocked on servers and in VMs.
- Preselection in the app: only permanent changes that are really safe. No longer preselected: recycle bins of old accounts, old drivers, Store apps, program updates, ghost devices; autostarts only from `HeavyStartup`. `ProtectedStartup` extended considerably (antivirus, VPN, backup, cloud, input devices), matching also via vendor/description of the file.

**Domain logic / false alarms**
- Drive state "Unknown" is no longer an alarm; Warning = warn, Unhealthy/Predictive Failure = crit. SMART prediction is now really assigned (operator precedence bug before).
- CPU temperature relative to the temperature limit of the CPU family (`CpuTjMax`); scan temperature as a median and only rated at idle; Tdie before Tctl.
- Event 37 counted as episodes, warning only on desktops with ≥ 3 in 7 days, otherwise a hint.
- NVIDIA: fan value interpreted as a target value, 0x20 (regulates at the temperature limit) is normal, throttle reasons only in 2 of 3 samples, limits of the card from `nvidia-smi -q`, idle/load distinction, PCIe link.
- Fans: fan stop at idle is not a defect, pumps at 100 % are normal, pump at 0 RPM only a warning, full speed only with a matching running fan. Fan reaction in the test per fan (without GPU/pump).
- Cooling test: EcoQoS switched off for the measurement, normal thread priority, firmware power limit evaluated, cancelled tests are not saved.
- `HW-COOLPOLICY` only with ACPI active cooling, no automatic preselection any more; `/setactive` only for the plan that is still active.
- `SYS-TRIM` only on a real problem (TRIM switched off or not run for > 14 days) instead of a permanent finding; `SYS-MAINT` detects switched-off drive optimization.
- `CLN-WINSXS` analysis at most every 7 days, not with a pending restart. `CLN-DRIVERSTORE` offers no packages that any (also unplugged) device uses. `SEC-CHECKS` considers third-party antivirus/firewall and legacy BIOS.
- Laptop detection via `PCSystemType`/chassis (a UPS does not count as a battery), battery operation via `BatteryStatus.PowerOnline`.
- Health score: snapshots in time don't count, free space with an absolute lower limit, error count max. −5, new: Windows without support −20, updates > 40 days −10, Windows Update off −15.

**New checks**
- Hardware: only one RAM module, monitor on the motherboard, graphics card with too narrow a link, missing graphics driver, devices with an error code, power plan limits processor/turbo off/minimum 100 %, Intel 13th/14th gen with microcode < 0x12F, LAN only 100 Mbit/s, several fan tools, tuning programs, memory diagnostic errors, WHEA 19/17, long uptime despite Fast Startup.
- Security: Windows without support/soon without support, no updates for > 40 days, Windows Update switched off, Secure Boot certificates 2023.
- `SYS-TWEAKS`: pagefile off, Prefetch off, SysMain off, Defender off by policy.
- `CLN-HIBERFIL`: shrink the hibernation file on desktops (reversible).

**App**
- Progress shows the area being checked instead of action words ("delete"); no "step x of y" for measurements and the cooling test.
- Plain-language texts for almost all findings (no registry paths/package names), display names for Store apps and device classes, toned-down hints on Secure Boot/BIOS/firewall.
- Red banner on imminent data loss (drive/RAM); own symbol and "Important:" for critical points; traffic light kept after an app restart; hardware card with headings, legend and "What to do?".
- Cooling test: battery/server/VM caught in advance, honest result if nothing was measurable, laptop hint.
- No more silent "nothing happens" during background work; check button only active after loading; history loads afterwards.
- Restore point prompt with "No" as default; "Nothing applied" instead of "Done!" with 0 changes; skipped items separated from errors (e.g. "driver is still in use", "uninstall cancelled").
- History shows "undone on …"; undo preview with understandable names.
- Group "Maintain Windows", improved contrast, screen reader names for the navigation, Esc cancels, new help questions.

**Follow-up review (fifth, independent agent)**
- Data folder: the content is checked too (owner, write permissions, no links) and reset if needed; if it is not safe, WinTidy blocks "Restore".
- Restore normalizes file paths (no `..`), registry paths with `..` are rejected; deleting checks the path chain for links immediately before.
- `SYS-GAMEDVR` only checks and switches background recording (`HistoricalCaptureEnabled`) – before, a false alarm on almost every PC.
- `CLN-HIBERFIL`: no preselection if hybrid sleep or hibernation via button is used; hint in the text.
- Red drive banner not for merely warm drives; area/rating in the snapshot, so that it is also right after an app restart.
- Small things: data takeover with `[ ]` in the path, LibreHardwareMonitor sensor "Distance to TjMax" ignored, script policy undo only after success, app autostarts fail closed, TRIM message only with an SSD, VM false alarms, Windows 10 Enterprise end of support, `-Rule A,B` via WinTidy.cmd, technical text in expert mode.

**Tests**
- `Test-Parse.ps1` additionally checks UTF-8 BOM, PS7 operators and typographic quotes. `Test-Hardware.ps1` and `Test-GuiApi.ps1` extended considerably (fan stop, pump, GPU reasons, drive states, TjMax, number formats, safety stop, cancel, SKIP, RP-FEHLT with System Protection, single-value undo, allow list, run IDs).

## 1.2.0 – 2026-10-23
**Hardware & cooling**
- New rule `HW-COOLING`: processor, graphics card and drive temperatures, fan speeds (stopped CPU fan → critical, full speed with a cool processor → fan curve too aggressive), throttling by firmware (event 37) and heat (ACPI thermal zones), NVIDIA throttle reasons via `nvidia-smi`, SSD wear, SMART warning, drive state, battery wear. Every point with level ok/warn/crit.
- Sensors from LibreHardwareMonitor/OpenHardwareMonitor (WMI) or HWiNFO (gadget registry) are read automatically if one of them is running.
- **Cooling test** (app: "Test cooling", CLI: `-Mode Hardware -CoolingTest [-Seconds n]`, menu [9]): full load on all cores with low priority, rates performance drop (only a problem together with heat/throttling), maximum temperature and fan reaction; measurement series under `kuehltest\`. Can be cancelled, not on battery.
- New rule `HW-COOLPOLICY` (Medium): cooling policy on AC from "passive" to "active" (only with ACPI thermal zones); undo via Restore.
- New rule `HW-DISPLAY`: refresh rate below what the monitor can do according to EDID.
- Snapshot: new sections `Hardware` and `Stabilitaet`; report: section "Hardware & cooling" incl. the last cooling test; comparison: warning signs and hardware irregularities.
- Score: critical hardware findings −5 (max. −10), irregularities −1 (max. −3).

**Engine**
- `CLN-WINOLD` (new, Medium, permanent): previous Windows version separated from `CLN-WINCLEAN`, preselected only after `WinOldMinAgeDays` (10) days. `CLN-WINCLEAN` no longer touches Windows.old.
- Fix: the "before" score was too high because warning signs only came from the findings – now every snapshot measures them itself (`Stabilitaet.Warnsignale`).
- Defender deduction only if no other antivirus is active (`Sicherheit.AndererVirenschutz`).
- Ghost devices: "Microsoft VHD Loopback Controller" and other virtual Microsoft devices excluded.
- `Get-WtContext`: server, company PC (domain/Intune), other account, restart pending, battery. Company PCs only see safe cleanup points; on servers changes are blocked.
- `Invoke-FixSelection`: restore point **before** any change (on failure status `RP-FEHLT`, nothing changed), cancel between steps, details per step, long steps skipped on battery, reports switched-on System Protection.
- `Invoke-Restore` returns a result (restored/errors/details), new `Get-RestorePreview`, `Get-HistoryLight`; runs know the number of reversible changes.
- Rules can specify `Dauer`, `Endgueltig`, `Einzeln`, `Umkehrbar` (for the app).
- Configuration: `WinTidy.config.json` only contains own deviations; all defaults in `WinTidy.config.beispiel.json`. Before, the shipped full copy hid new defaults.

**App**
- Hardware card with a traffic light per measurement point and a "Test cooling" button.
- Notice banners (without admin rights, server, company PC, other account, restart pending, battery), cancel button, error page instead of a crash, help page with FAQ, high contrast, "Why not 100?" for the score, result with details per step, prompt on a missing restore point, only one app instance at a time.

**Tests**
- New `tests/Test-Hardware.ps1`: rating of sensors, GPU, drives, battery, score and cooling test with synthetic values (platform independent). `Test-Report.ps1` checks the hardware section in the report. New `tests/Test-GuiApi.ps1`: interface to the app (restore point errors, cancel, battery, server/company PC, restore preview).

## 1.1.1 – 2026-10-21
- Ghost devices: virtual system adapters (WAN Miniport, Hyper-V, Bluetooth etc.) and software devices (`SWD\`, `ROOT\`) are no longer offered (new: `GhostDeviceExclude`)
- WinSxS: no new suggestion if the cleanup ran in the last 14 days (DISM otherwise permanently reports "recommended"); no misleading space estimate any more
- Fix: "Illegal characters in path" with unusual autostart command lines

## 1.1.0 – 2026-10-21
- **New: WinTidy App** (`WinTidy-App.ps1`, start via `WinTidy App.cmd`): graphical interface for non-IT users with overview (health score, key figures, hints), recommendations with traffic light and preselection, progress display with log, result with measured before/after, history with boot time chart, settings (undo, desktop shortcut, expert mode, thorough check)
- Engine loadable as a library, GUI API (`Invoke-GuiScan`, `Invoke-FixSelection`, `Get-HistoryData`, `Invoke-GuiRestore`), understandable texts for all rules
- Fix: `-RunId` for Restore was overwritten by the run ID
- Fix: the restore point no longer resets the shadow copy limit
- Fix: `TSK-ANTIPATTERN` ignores comments (no more false alarms on explanatory notes)
- `CLN-WINCLEAN` additionally empties the Delivery Optimization cache and old LiveKernelReports
- `SYS-MAINT` only reports real maintenance gaps (> 14 days)
- `HW-HINTS`: detects larger, barely used SSDs also behind RAID drivers and active RAID drivers without an array

## 1.0.0 – 2026-10-21
First version, created from an assessment and two optimization rounds on the first test PC.

- Modes: Menu, Scan, Preview, Apply, Compare, Report, Restore, Rules
- 28 rules in 9 areas (storage, startup, tasks, services, programs, system, security, hardware, stability)
- Snapshots as JSON, action log as JSONL, registry and task backups per run
- Health score with traceable deductions
- HTML report: score, boot time history with apply markers, before/after, findings, boot slowdowns, autostart, drives, cleanup balance, action log, snapshot history
- Risk levels Low/Medium/High/Info with `-Yes` / `-IncludeMedium`
- Restore point before every Apply (the 24-hour lock is lifted briefly)
- Tests: syntax/rule IDs, report from test data (platform independent)
