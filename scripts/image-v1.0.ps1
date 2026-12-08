[CmdletBinding()]
param(
    [ValidateSet('Build', 'Remove')]
    [string]$Action = 'Build',
    [ValidateNotNullOrEmpty()]
    [string]$Machine = 'podman-machine-default',
    [ValidateNotNullOrEmpty()]
    [string]$Image = 'localhost/ai-dev-ide:1.0',
    [ValidateNotNullOrEmpty()]
    [string]$Dockerfile = 'Containerfile',
    [switch]$NoCache,
    [switch]$PullAlways,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'common-v1.0.ps1')

$Mode = Get-PodmanExecutionMode -Machine $Machine
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

if ($Action -eq 'Remove') {
    if (-not $Force) {
        throw 'Eliminar una imagen requiere -Force.'
    }

    Invoke-Podman `
        -Machine $Machine `
        -Mode $Mode `
        -PodmanArgs @('rmi', '-f', $Image) |
        Out-Host

    exit $LASTEXITCODE
}

$BuildArgs = @('build', '-t', $Image, '-f', $Dockerfile)

if ($NoCache) {
    $BuildArgs += '--no-cache'
}

if ($PullAlways) {
    $BuildArgs += '--pull=always'
}

$BuildArgs += '.'

Invoke-PodmanFromProjectRoot `
    -Machine $Machine `
    -Mode $Mode `
    -ProjectRoot $ProjectRoot `
    -PodmanArgs $BuildArgs

exit $LASTEXITCODE
