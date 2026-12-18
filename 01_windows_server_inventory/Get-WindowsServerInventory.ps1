[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'output'),
    [switch]$IncludeInstalledSoftware,
    [switch]$IncludeNetworkAddresses
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($env:OS -ne 'Windows_NT') {
    throw 'Run this inventory script on the Windows Server you want to inspect.'
}

$computer = Get-CimInstance -ClassName Win32_ComputerSystem
$operatingSystem = Get-CimInstance -ClassName Win32_OperatingSystem
$bios = Get-CimInstance -ClassName Win32_BIOS
$baseboard = Get-CimInstance -ClassName Win32_BaseBoard
$processors = @(Get-CimInstance -ClassName Win32_Processor)
$physicalDisks = @(Get-CimInstance -ClassName Win32_DiskDrive)
$fixedVolumes = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType=3')
$lastBootUtc = $operatingSystem.LastBootUpTime.ToUniversalTime()

$networkAdapters = @()
if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
    $networkAdapters = @(
        Get-NetAdapter -ErrorAction SilentlyContinue |
            Select-Object Name, InterfaceDescription, Status, LinkSpeed
    )
}
if ($IncludeNetworkAddresses) {
    if (-not (Get-Command Get-NetIPConfiguration -ErrorAction SilentlyContinue)) {
        throw 'The NetTCPIP module is required for -IncludeNetworkAddresses.'
    }
    $networkAdapters = @(
        Get-NetIPConfiguration -ErrorAction SilentlyContinue | ForEach-Object {
            [pscustomobject]@{
                Name = $_.InterfaceAlias
                IPv4 = @($_.IPv4Address | ForEach-Object IPAddress)
                IPv6 = @($_.IPv6Address | ForEach-Object IPAddress)
                MacAddress = $_.NetAdapter.MacAddress
            }
        }
    )
}

$secureBoot = 'Unavailable'
try {
    $secureBoot = if (Confirm-SecureBootUEFI) { 'Enabled' } else { 'Disabled' }
} catch {
    # Secure Boot can be unavailable on legacy BIOS, unsupported systems, or restricted sessions.
}

$tpm = $null
try {
    if (Get-Command Get-Tpm -ErrorAction SilentlyContinue) {
        $tpm = Get-Tpm | Select-Object TpmPresent, TpmReady, TpmEnabled, TpmActivated, ManufacturerIdTxt, ManufacturerVersion
    }
} catch {
    $tpm = [pscustomobject]@{ Status = 'Unavailable' }
}

$bitLocker = @()
try {
    if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) {
        $bitLocker = @(
            Get-BitLockerVolume | Select-Object MountPoint, VolumeType, ProtectionStatus, EncryptionMethod
        )
    }
} catch {
    $bitLocker = @([pscustomobject]@{ Status = 'Unavailable' })
}

$pendingFileRename = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' `
    -Name PendingFileRenameOperations -ErrorAction SilentlyContinue
$hasPendingFileRename = $false
if ($null -ne $pendingFileRename) {
    $hasPendingFileRename = $null -ne $pendingFileRename.PendingFileRenameOperations
}
$pendingReboot = @(
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'),
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'),
    $hasPendingFileRename
) -contains $true

$automaticServicesNotRunning = @(
    Get-CimInstance -ClassName Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" |
        Select-Object Name, DisplayName, State, StartMode
)
$recentHotfixes = @(
    Get-HotFix -ErrorAction SilentlyContinue |
        Sort-Object InstalledOn -Descending |
        Select-Object -First 40 HotFixID, Description, InstalledOn
)

$installedSoftware = @()
if ($IncludeInstalledSoftware) {
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $installedSoftware = @(
        Get-ItemProperty -Path $uninstallKeys -ErrorAction SilentlyContinue |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_.DisplayName) } |
            Sort-Object DisplayName -Unique |
            Select-Object DisplayName, DisplayVersion, Publisher, InstallDate
    )
}

$inventory = [ordered]@{
    schemaVersion = '1.0'
    generatedAtUtc = (Get-Date).ToUniversalTime().ToString('o')
    computer = [ordered]@{
        name = $computer.Name
        manufacturer = $computer.Manufacturer
        model = $computer.Model
        domainJoined = ($computer.PartOfDomain -eq $true)
        domainRole = $computer.DomainRole
    }
    operatingSystem = [ordered]@{
        caption = $operatingSystem.Caption
        version = $operatingSystem.Version
        buildNumber = $operatingSystem.BuildNumber
        architecture = $operatingSystem.OSArchitecture
        installDateUtc = $operatingSystem.InstallDate.ToUniversalTime().ToString('o')
        lastBootUtc = $lastBootUtc.ToString('o')
        uptimeHours = [math]::Round(((Get-Date).ToUniversalTime() - $lastBootUtc).TotalHours, 1)
        pendingReboot = $pendingReboot
    }
    firmware = [ordered]@{
        biosManufacturer = $bios.Manufacturer
        biosVersion = @($bios.BIOSVersion)
        biosReleaseDate = $bios.ReleaseDate
        systemFamily = $computer.SystemFamily
        baseboardManufacturer = $baseboard.Manufacturer
        baseboardProduct = $baseboard.Product
        baseboardVersion = $baseboard.Version
    }
    processors = @($processors | Select-Object Name, Manufacturer, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed)
    memory = [ordered]@{
        installedBytes = [int64](($computer.TotalPhysicalMemory))
        installedGiB = [math]::Round(($computer.TotalPhysicalMemory / 1GB), 2)
    }
    physicalDisks = @($physicalDisks | Select-Object Model, FirmwareRevision, InterfaceType, MediaType, Size)
    fixedVolumes = @($fixedVolumes | Select-Object DeviceID, FileSystem, Size, FreeSpace, VolumeName)
    networkAdapters = $networkAdapters
    security = [ordered]@{
        secureBoot = $secureBoot
        tpm = $tpm
        bitLockerVolumes = $bitLocker
    }
    automaticServicesNotRunning = $automaticServicesNotRunning
    recentHotfixes = $recentHotfixes
    installedSoftware = $installedSoftware
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$timestamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
$safeComputerName = $computer.Name -replace '[^A-Za-z0-9._-]', '_'
$reportPath = Join-Path $OutputDirectory "windows-inventory-$safeComputerName-$timestamp.json"
$inventory | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding UTF8
Write-Output "Inventory written locally to: $reportPath"
