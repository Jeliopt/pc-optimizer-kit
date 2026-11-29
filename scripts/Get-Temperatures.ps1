[CmdletBinding()]
param(
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/Temperatures.ps1"

$result = New-PcokResult -Kind 'temperatures'
$result.temperatures = Get-PcokTemperatures -Result $result

if (-not [string]::IsNullOrWhiteSpace($OutputPath)) {
    $target = if ([IO.Path]::IsPathRooted($OutputPath)) { $OutputPath } else { Join-Path (Get-Location) $OutputPath }
    Write-PcokJson -InputObject $result -Path ([IO.Path]::GetFullPath($target)) | Out-Null
    return
}

$json = $result | ConvertTo-Json -Depth 20
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
[Console]::Out.Write($json)
