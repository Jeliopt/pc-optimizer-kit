Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:PcokUtf8NoBom = [Text.UTF8Encoding]::new($false)

function Get-PcokTimestamp {
    (Get-Date).ToString('yyyy-MM-dd_HH-mm-ss')
}

function Resolve-PcokOutputPath {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Root
    )
    $target = if ([IO.Path]::IsPathRooted($Path)) { $Path } else { Join-Path $Root $Path }
    New-Item -ItemType Directory -Force -Path $target | Out-Null
    [IO.Path]::GetFullPath($target)
}

function Write-PcokJson {
    param(
        [Parameter(Mandatory)][object]$InputObject,
        [Parameter(Mandatory)][string]$Path
    )
    $parent = Split-Path -Parent $Path
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    $json = $InputObject | ConvertTo-Json -Depth 20
    [IO.File]::WriteAllText($Path, $json, $script:PcokUtf8NoBom)
    Get-Item -LiteralPath $Path
}

function Write-PcokMarkdown {
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$Path
    )
    $parent = Split-Path -Parent $Path
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    [IO.File]::WriteAllText($Path, $Content, $script:PcokUtf8NoBom)
    Get-Item -LiteralPath $Path
}

function Get-PcokAdminState {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function New-PcokResult {
    param([Parameter(Mandatory)][string]$Kind)
    [ordered]@{
        schemaVersion = '1.0'
        kind          = $Kind
        generatedAt   = (Get-Date).ToString('o')
        toolVersion   = '0.1.0'
        errors        = @()
        notes         = @()
    }
}

function Add-PcokError {
    param(
        [Parameter(Mandatory)][object]$Result,
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Message
    )
    $Result.errors += [ordered]@{ source = $Source; message = $Message }
}
