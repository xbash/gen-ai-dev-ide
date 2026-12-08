[CmdletBinding()]
param(
    [ValidateSet('All','Workspace','Connectivity')]
    [string]$Action = 'All',
    [ValidateNotNullOrEmpty()]
    [string]$Machine = 'podman-machine-default',
    [ValidateNotNullOrEmpty()]
    [string]$Image = 'localhost/ai-dev-ide:1.0',
    [ValidateNotNullOrEmpty()]
    [string]$Name = 'ai-dev-ide',
    [ValidateRange(1, 65535)]
    [int]$HostPort = 6080,
    [switch]$Build,
    [switch]$SkipConnectivity,
    [switch]$AllowFailures,
    [ValidatePattern('^(?!\.\.?$)[A-Za-z0-9._-]+$')]
    [string]$Project = 'qa-smoke'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'common-v1.0.ps1')
$Mode = Get-PodmanExecutionMode -Machine $Machine

if ($Build) {
    & (Join-Path $PSScriptRoot 'image-v1.0.ps1') -Action Build -Machine $Machine -Image $Image
    if ($LASTEXITCODE -ne 0) {
        throw "La construccion de la imagen fallo (exit=$LASTEXITCODE); se cancela la validacion."
    }
}

if ($Action -in @('All', 'Workspace')) {
    Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('exec', $Name, 'bash', '-lc', 'cd -- "$1" && ./run-smoke.sh', '_', "/workspace/$Project")
    if ($LASTEXITCODE -ne 0) {
        throw "El smoke test fallo (exit=$LASTEXITCODE)."
    }
}

if ($Action -in @('All', 'Connectivity') -and -not $SkipConnectivity) {
    $Connectivity = Invoke-PodmanOutput -Machine $Machine -Mode $Mode -PodmanArgs @('exec', $Name, 'validate-connectivity-v1.0')
    if (-not [string]::IsNullOrWhiteSpace($Connectivity.Text)) {
        Write-Output $Connectivity.Text
    }
    if ($Connectivity.ExitCode -ne 0 -and -not $AllowFailures) {
        exit $Connectivity.ExitCode
    }
}

if ($Action -eq 'All') {
    try {
        $Response = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:${HostPort}/vnc.html" -TimeoutSec 10
        if ($Response.StatusCode -ne 200) {
            throw 'noVNC no respondio HTTP 200'
        }
    } catch {
        Write-Error $_
        exit 1
    }
    Write-Host 'VALIDATE_ALL_OK'
}

exit 0
