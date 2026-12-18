# Project 1: Windows Server Inventory and Approved Patching

This project collects a local Windows Server inventory and demonstrates cautious OS/application update workflows. It is intentionally split into three scripts:

- `Get-WindowsServerInventory.ps1` reads operating-system, hardware, firmware, storage, security, service, and recent update information. It writes JSON locally.
- `Invoke-ApprovedWindowsUpdate.ps1` previews updates from the server's configured Windows Update or WSUS source. Installation requires `-Apply` and explicit KB IDs.
- `Update-ApprovedWingetPackage.ps1` previews or interactively upgrades one exact WinGet package ID. It never runs `winget upgrade --all`.

These scripts are for learning and lab use first. Run them on a test server before considering any production environment. The update scripts do not reboot automatically. OS patches, application packages, drivers, BIOS, and RAID firmware are separate change types; this project does not flash firmware.

## Inventory fields

The collector reports Windows edition/version/build and last boot, manufacturer/model, CPU and memory totals, BIOS and baseboard versions, disk model/firmware/capacity, fixed volumes, adapter names/status/link speed, recent hotfixes, automatic services that are not running, pending-reboot indicators, TPM, Secure Boot, and BitLocker status when the corresponding Windows commands are available.

It does not use `Win32_Product`, which can trigger Windows Installer consistency checks. It does not collect usernames, passwords, private keys, or IP/MAC addresses by default. Use `-IncludeNetworkAddresses` only when you need those addresses in the local report. `-IncludeInstalledSoftware` adds an uninstall-registry inventory.

## Run on a Windows Server

Open PowerShell in this project folder and run:

```powershell
.\Get-WindowsServerInventory.ps1
```

Optional details:

```powershell
.\Get-WindowsServerInventory.ps1 -IncludeInstalledSoftware
.\Get-WindowsServerInventory.ps1 -IncludeNetworkAddresses
```

The report is written under `output/`. That directory is ignored by Git because the report contains details about the machine. Run locally on the server you want to inspect. Standard-user access may omit some optional TPM, BitLocker, or security fields; an administrator session can collect more of them.

## Preview Windows Server updates

This searches the server's configured update source. It does not change Windows Update policy or install anything:

```powershell
.\Invoke-ApprovedWindowsUpdate.ps1
```

Review a specific update by KB number:

```powershell
.\Invoke-ApprovedWindowsUpdate.ps1 -KBArticleID KB5031234
```

Installation requires an explicit KB selection and the `-Apply` switch. `-WhatIf` is also supported:

```powershell
.\Invoke-ApprovedWindowsUpdate.ps1 -KBArticleID KB5031234 -Apply -WhatIf
.\Invoke-ApprovedWindowsUpdate.ps1 -KBArticleID KB5031234 -Apply
```

The final command asks PowerShell to confirm the proposed change, downloads and installs only the selected update, and reports whether a restart is required. It never restarts the server. Use an approved maintenance window, backup, workload drain/failover plan, and recovery procedure before applying patches.

This script is a learning example using Microsoft's Windows Update Agent (WUA) API. Microsoft notes that WUA-managed updates do not appear in the Windows Settings update history and warns against running WUA API operations alongside the default Windows Update orchestrator without planning for conflicts. In a real environment, follow the organization's patch-management owner and use one approved update workflow.

## Preview or upgrade one WinGet application

WinGet is available on Windows Server 2025 with App Installer; it is not included on Windows Server 2022 or earlier. Use this only on a supported server where your organization approves WinGet and the package source/ID.

Preview an exact package:

```powershell
.\Update-ApprovedWingetPackage.ps1 -PackageId Microsoft.PowerToys
```

Apply the interactive update only after review:

```powershell
.\Update-ApprovedWingetPackage.ps1 -PackageId Microsoft.PowerToys -Apply -WhatIf
.\Update-ApprovedWingetPackage.ps1 -PackageId Microsoft.PowerToys -Apply
```

Replace the example ID with the approved package ID for your environment. The script will not accept package agreements automatically; review any vendor prompts yourself. It does not reboot the server.

## Learning notes

- Inventory first: understand what is installed before planning a change.
- `-KBArticleID` is the update selection; `-Apply` opts into making a change; `-WhatIf` previews PowerShell's `ShouldProcess` action.
- Windows Update and WinGet update different things. Windows Update handles OS/vendor-serviced updates from the configured source. WinGet updates only packages known to its configured sources.
- BIOS, BMC, drive, and RAID controller firmware are not ordinary application updates. Check vendor compatibility and use a separate change plan.

## References

- [Microsoft Windows Update Agent API](https://learn.microsoft.com/en-us/windows/win32/wua_sdk/portal-client)
- [Microsoft guidance for searching, downloading, and installing updates with WUA](https://learn.microsoft.com/en-us/windows/win32/wua_sdk/searching--downloading--and-installing-updates)
- [Microsoft WinGet support and requirements](https://learn.microsoft.com/en-us/windows/package-manager/winget)
- [Microsoft WinGet `upgrade` options](https://learn.microsoft.com/en-us/windows/package-manager/winget/upgrade)

