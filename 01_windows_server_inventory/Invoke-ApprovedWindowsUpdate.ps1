[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [string[]]$KBArticleID,
    [switch]$Apply
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($env:OS -ne 'Windows_NT') {
    throw 'Run this update workflow on the Windows Server you intend to patch.'
}
if ($Apply) {
    $currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal($currentIdentity)
    if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Applying updates requires an elevated PowerShell session.'
    }
}
if ($Apply -and -not $KBArticleID) {
    throw 'Apply requires one or more explicit KBArticleID values. Run without -Apply to preview available updates.'
}

$requestedKbs = @()
foreach ($id in $KBArticleID) {
    if ($id -notmatch '^\s*(?:KB)?(\d+)\s*$') {
        throw "Invalid KB article ID '$id'. Use a value such as KB5031234."
    }
    $requestedKbs += "KB$($Matches[1])"
}

$session = New-Object -ComObject Microsoft.Update.Session
$searcher = $session.CreateUpdateSearcher()
$searchResult = $searcher.Search('IsInstalled=0 and IsHidden=0 and Type=''Software''')
$available = @()
for ($index = 0; $index -lt $searchResult.Updates.Count; $index++) {
    $update = $searchResult.Updates.Item($index)
    $kbIds = @($update.KBArticleIDs | ForEach-Object { "KB$_" })
    $available += [pscustomobject]@{
        Update = $update
        Title = $update.Title
        KBArticleIDs = $kbIds
        IsDownloaded = [bool]$update.IsDownloaded
        EulaAccepted = [bool]$update.EulaAccepted
    }
}

$selected = if ($requestedKbs.Count -gt 0) {
    @($available | Where-Object {
        $candidateKbs = $_.KBArticleIDs
        @($requestedKbs | Where-Object { $candidateKbs -contains $_ }).Count -gt 0
    })
} else {
    $available
}

if ($selected.Count -eq 0) {
    Write-Output 'No matching updates were found from the configured Windows Update/WSUS source.'
    return
}

$selected | Select-Object Title, @{Name = 'KBArticleIDs'; Expression = { $_.KBArticleIDs -join ', ' }}, IsDownloaded, EulaAccepted | Format-Table -AutoSize

if (-not $Apply) {
    Write-Output 'Preview only. No updates were downloaded or installed. Specify reviewed KB IDs and -Apply to proceed.'
    return
}

$matchedKbs = @($selected | ForEach-Object { $_.KBArticleIDs } | Sort-Object -Unique)
$unmatchedKbs = @($requestedKbs | Where-Object { $matchedKbs -notcontains $_ })
if ($unmatchedKbs.Count -gt 0) {
    throw "The requested KB ID(s) were not returned by the configured source: $($unmatchedKbs -join ', '). Nothing was installed."
}
if (@($selected | Where-Object { -not $_.EulaAccepted }).Count -gt 0) {
    throw 'At least one selected update has an unaccepted EULA. Review and accept vendor terms through your approved update process; this script will not accept them for you.'
}

$updateTitles = @($selected | ForEach-Object Title)
$action = "Download and install $($updateTitles.Count) explicitly selected update(s): $($updateTitles -join '; ')"
if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, $action)) {
    return
}

$updateCollection = New-Object -ComObject Microsoft.Update.UpdateColl
foreach ($item in $selected) {
    [void]$updateCollection.Add($item.Update)
}

$downloader = $session.CreateUpdateDownloader()
$downloader.Updates = $updateCollection
$downloadResult = $downloader.Download()
if ([int]$downloadResult.ResultCode -notin @(2, 3)) {
    throw "Windows Update download failed with result code $($downloadResult.ResultCode). Nothing was installed."
}
for ($index = 0; $index -lt $updateCollection.Count; $index++) {
    if (-not $updateCollection.Item($index).IsDownloaded) {
        throw "Update '$($updateCollection.Item($index).Title)' did not download. Installation was stopped."
    }
}

$installer = $session.CreateUpdateInstaller()
$installer.Updates = $updateCollection
$installationResult = $installer.Install()
$perUpdateResults = @()
for ($index = 0; $index -lt $updateCollection.Count; $index++) {
    $itemResult = $installationResult.GetUpdateResult($index)
    $perUpdateResults += [pscustomobject]@{
        Title = $updateCollection.Item($index).Title
        ResultCode = $itemResult.ResultCode
        HResult = ('0x' + $itemResult.HResult.ToString('X8'))
    }
}
$perUpdateResults | Format-Table -AutoSize
if (@($perUpdateResults | Where-Object { $_.ResultCode -notin @(2, 3) }).Count -gt 0) {
    throw 'One or more selected updates failed. Review the result codes above and Windows Update history.'
}

if ($installationResult.RebootRequired) {
    Write-Warning 'Windows reports that a restart is required. This script will not restart the server.'
} else {
    Write-Output 'Windows Update did not request a restart.'
}
