[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/Temperatures.ps1"

$result = New-PcokResult -Kind 'temperatures'
$result.temperatures = Get-PcokTemperatures -Result $result

$result | ConvertTo-Json -Depth 20
