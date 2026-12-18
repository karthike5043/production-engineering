[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$PackageId,

    [string]$Version,
    [switch]$Apply
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if (-not $winget) {
    throw 'winget.exe is not installed or is not on PATH. Do not install a package manager on a server without approval.'
}

$arguments = @('upgrade', '--id', $PackageId, '--exact')
if ($Version) {
    $arguments += @('--version', $Version)
}

if (-not $Apply) {
    Write-Output "Previewing the exact package ID '$PackageId'. No upgrade will be applied."
    & $winget.Source @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "winget preview failed with exit code $LASTEXITCODE."
    }
    return
}

$arguments += '--interactive'
$description = "Interactively upgrade exact WinGet package '$PackageId'"
if ($Version) {
    $description += " to version '$Version'"
}

if ($PSCmdlet.ShouldProcess($env:COMPUTERNAME, $description)) {
    & $winget.Source @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "winget upgrade failed with exit code $LASTEXITCODE. Review the package installer output."
    }
}
