<div align="center">

<img src="docs/images/logo.svg" width="88" height="88" alt="WinTidy logo">

# WinTidy

**PC care with proof for Windows 10 and 11.**<br>
Measures first, explains every suggestion, asks before it changes anything, and shows you what it achieved.

[![Latest release](https://img.shields.io/github/v/release/nicoflbr/WinTidy?color=2563EB&label=release)](https://github.com/nicoflbr/WinTidy/releases/latest)
[![Tests](https://github.com/nicoflbr/WinTidy/actions/workflows/tests.yml/badge.svg?branch=main)](https://github.com/nicoflbr/WinTidy/actions/workflows/tests.yml)
[![Windows 10 and 11](https://img.shields.io/badge/Windows-10%20%7C%2011-2563EB)](#requirements)
[![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-2563EB)](#requirements)
[![License: MIT](https://img.shields.io/github/license/nicoflbr/WinTidy?color=2563EB)](LICENSE)

[**Download**](https://github.com/nicoflbr/WinTidy/releases/latest) · [User guide](USAGE.md) · [Changelog](CHANGELOG.md) · [Developer guide](DEVELOPMENT.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/home-dark.png">
  <img src="docs/images/home-light.png" width="860" alt="WinTidy overview: health score 91 of 100, key figures and the before/after result">
</picture>

</div>

## Why WinTidy

- **Evidence instead of promises.** WinTidy measures start time, memory, drive activity and more before and after. The card *Did WinTidy help?* also tells you when nothing improved.
- **You decide.** Checking changes nothing. Every suggestion comes with a plain-language explanation and a risk level, and only safe points are preselected.
- **Undo built in.** Settings are recorded one by one before they change and can be put back individually. A restore point is created as well.
- **No snake oil.** No registry "cleaners". WinTidy never turns off Defender, Windows Update, UAC or the firewall.
- **For everyone and for IT pros.** A friendly app in English and German, light and dark, plus a scriptable command line and a read-only policy analysis for admins.

## Get started

1. Download `WinTidy-Setup-v….exe` from the [latest release](https://github.com/nicoflbr/WinTidy/releases/latest) and run it.
2. Start **WinTidy** from the Start menu.
3. Click **Check now**. This only measures; nothing is changed.

> [!NOTE]
> The setup is not code-signed, so Windows SmartScreen may show a warning (**More info → Run anyway**). You can compare the file with the `.sha256` file of the release first. To remove WinTidy, use **Settings → Apps → Installed apps**.

<details>
<summary><b>Portable version without installation</b></summary>

1. Download the ZIP of the [latest release](https://github.com/nicoflbr/WinTidy/releases/latest).
2. Windows marks downloaded files as "from the internet". To avoid security prompts, right-click the ZIP → **Properties** → tick **Unblock** *before* extracting. Alternatively, run this in PowerShell inside the extracted folder:
   ```powershell
   Get-ChildItem -Recurse | Unblock-File
   ```
3. Extract it anywhere, for example to a USB stick, double-click **`WinTidy App.cmd`** and confirm the Windows admin prompt.

</details>

## A look at the app

<table>
  <tr>
    <td width="50%">
      <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/recs-dark.png"><img src="docs/images/recs-light.png" alt="Recommendations with risk levels and a selection"></picture>
      <p align="center"><b>Recommendations</b><br>Explained in plain language, rated by risk</p>
    </td>
    <td width="50%">
      <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/history-dark.png"><img src="docs/images/history-light.png" alt="History with trend charts for the key figures"></picture>
      <p align="center"><b>History</b><br>Trends, with every optimization marked</p>
    </td>
  </tr>
  <tr>
    <td>
      <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/debloat-dark.png"><img src="docs/images/debloat-light.png" alt="Debloat page with ads, suggestions and preinstalled apps"></picture>
      <p align="center"><b>Debloat</b><br>Ads, suggestions and preinstalled apps</p>
    </td>
    <td>
      <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/policies-dark.png"><img src="docs/images/policies-light.png" alt="Policy analysis with conflicts and duplicates"></picture>
      <p align="center"><b>Policies</b><br>GPO and Intune analysis for IT admins</p>
    </td>
  </tr>
</table>

<sub>The screenshots show made-up demo data.</sub>

## What it checks

| Area | Examples |
|---|---|
| **Storage** | Temp files by age, Windows Disk Cleanup, `Windows.old` (only after 10 days), WinSxS cleanup, crash dumps, old recycle-bin items, unused driver packages, hibernation file size on desktops, large browser caches (cache folders only, never cookies or sign-ins), an overview of large and old personal files, Linux/Docker disks, phone backups and package caches (shown only, never deleted) |
| **Startup** | Broken startup entries, active startup programs ranked by their *measured* boot delay |
| **Tasks and services** | Scheduled tasks and services pointing to missing files, harmful patterns in home-made "maintenance" scripts |
| **Apps** | Side-by-side duplicate versions, outdated programs (via winget) |
| **Debloat** (own page) | Ads and suggestions in Windows, tracking and personalisation, taskbar and Start clutter, advertising, Microsoft and PC-maker Store apps. Per user, settings can be undone, nothing machine-wide |
| **System** | Ghost devices, restore-point storage, SSD TRIM, stuck maintenance, DISM/SFC health, file system errors, Game Bar background recording |
| **Hardware and cooling** | CPU/GPU temperatures, fan behavior, throttling, drive health and wear (SMART), WHEA and memory errors, battery wear, refresh rate, single-channel RAM, XMP/EXPO, PCIe link width, power plan limits, Intel 13th/14th gen microcode |
| **Security and stability** | Windows support status (including Windows 10 with Extended Security Updates) and update age, Secure Boot, antivirus and firewall (including third-party), UAC, SMB 1.0, readable auto-logon passwords, recovery environment, whether a backup is recognizable, risky "tweaks" (pagefile, SmartScreen or driver block list off), event log warnings |

A built-in **cooling test** loads the CPU for about a minute and checks whether performance drops because of heat, whether the CPU reaches its limit and whether the fans react. It stops on its own on overheating, heavy throttling, or when a laptop is unplugged.

**Exclusions:** if a finding is how you want it, exclude it. WinTidy then stops showing it, never changes it and does not count it in the health score. You can include it again at any time.

<details>
<summary><b>Policy analysis for IT admins (GPO and Intune)</b></summary>

On company devices (or in expert mode) the app has the page *Policies*; on the command line it is `-Mode Policies`. It reads the applied Group Policy (`gpresult`), the Group Policy operational log and the Intune/MDM PolicyManager of the device and reports:

- **Duplicates:** the same setting with the same value in several GPOs, GPOs linked more than once in the device's path, and GPOs without an effect of their own.
- **Conflicts:** different values for the same setting (who wins with which value, who loses), GPO against Intune for the same policy (with and without `MDMWinsOverGP`), Windows Update, Defender and Windows Hello configured from both sides.
- **Slow startup, sign-in and processing:** computer policy at startup, user policy at sign-in and background refresh (median of the last 30 days), the slowest client-side extensions and the GPOs that use them.
- **Slowdown patterns:** "Always wait for the network", synchronous scripts, unlimited script wait time, Folder Redirection and Software Installation, drive maps, loopback in merge mode, very short refresh intervals, "process even if unchanged", many GPOs or WMI filters, slow link.

It writes a report (`WinTidy-Richtlinien.html`) and a CSV for scripts and Excel (`WinTidy-Richtlinien.csv`) and never changes a policy: the cleanup happens in the GPO or in Intune. Duplicates between Intune profiles are only visible in the Intune admin center.

</details>

## Safety

| Risk level | In the app | Unattended on the command line |
|---|---|---|
| **Safe** | preselected where it makes sense | applied with `-Yes` |
| **Check briefly** | you decide | only with `-IncludeMedium`, and only reversible points |
| **Experts only** | you decide for each entry | never |

- **Restore point** before changes. If System Protection is off on the system drive, WinTidy turns it on and tells you so.
- **Undo per value.** Registry values, service start types, scheduled tasks and power settings are recorded before they change. *Restore* puts back exactly those values and skips any value that was changed since.
- **Careful deletion.** WinTidy never follows junctions, symlinks or OneDrive placeholders, protects system folders and never deletes anything in Documents, Pictures, Downloads or on the Desktop. Deleted files cannot be brought back.
- **Protected data folder.** Reports and backups are stored in `%ProgramData%\WinTidy\<PC>`, where only administrators can write.
- **Verified updates, off by default.** Official GitHub releases only, over HTTPS, with checksum and package check, backup and automatic rollback. Releases are not code-signed, see [SECURITY.md](SECURITY.md).
- **Knows where it runs.** On Windows Server it only checks. On managed devices (domain, Entra, Intune, ConfigMgr) it offers only safe cleanup and information.
- **Hands off hardware.** It measures cooling but never changes fan curves or BIOS settings, and it never force-removes drivers.

## Command line

```powershell
.\WinTidy.ps1 -Mode Scan -OpenReport      # measure and open the HTML report, changes nothing
.\WinTidy.ps1 -Mode Preview               # show what Apply would do
.\WinTidy.ps1 -Mode Apply                 # interactive, asks per rule and item
.\WinTidy.ps1 -Mode Apply -Yes            # unattended, low-risk rules only
.\WinTidy.ps1 -Mode Restore               # undo a run
```

`WinTidy.cmd` asks for admin rights and passes all parameters through. Each run writes a transcript, an action log, before/after snapshots and an HTML report.

<details>
<summary><b>More commands</b></summary>

```powershell
.\WinTidy.ps1 -Mode Apply -Rule STA-HEAVY,DBL-APPS-MS   # only these rules
.\WinTidy.ps1 -Mode Restore -RunId 20261021-183100      # undo a certain run
.\WinTidy.ps1 -Mode Rules                               # list all rules with risk level
.\WinTidy.ps1 -Mode Rules -SavePreset mine.json         # save the rule selection as a profile
.\WinTidy.ps1 -Mode Apply -Preset mine.json             # use a profile (or the built-in Safe / Standard)
.\WinTidy.ps1 -Mode Exclusions                          # list the points you excluded
.\WinTidy.ps1 -Mode Hardware -CoolingTest               # cooling test under load
.\WinTidy.ps1 -Mode Policies -OpenReport                # GPO/Intune analysis, changes nothing
.\WinTidy.ps1 -Mode Report -Share -Pdf                  # report without PC name, user name and paths, plus PDF
.\WinTidy.ps1 -Mode Update                              # check for a new version and install it
.\WinTidy.ps1 -Mode Scan -Language de                   # German output and report
```

</details>

To adapt WinTidy to a device, put only the keys you want to change into `WinTidy.config.local.json`. All keys and their defaults are listed in [`WinTidy.config.example.json`](WinTidy.config.example.json), details are in the [user guide](USAGE.md).

## Requirements

- Windows 10 (2004 or later) or Windows 11
- Windows PowerShell 5.1 (built in), no other dependencies
- Admin rights for applying changes and for a complete scan

Optional: [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) (0.9.5 or later) or HWiNFO running in the background provides CPU temperature and all fan speeds. NVIDIA GPUs are read via `nvidia-smi`.

## Contributing

Bug reports, rule ideas and pull requests are welcome in English or German. Start with [CONTRIBUTING.md](CONTRIBUTING.md); the architecture, the rule contract, the design system and the tests are described in [DEVELOPMENT.md](DEVELOPMENT.md). Please follow the [Code of Conduct](CODE_OF_CONDUCT.md) and report security issues privately as described in [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE). The selection on the Debloat page was compiled with the help of [Win11Debloat](https://github.com/raphire/win11debloat) (MIT), see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

WinTidy changes system settings and deletes files. It creates a restore point and backups first, but you use it at your own risk.
