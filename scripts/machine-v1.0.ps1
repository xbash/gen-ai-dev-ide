[CmdletBinding()]
param(
    [ValidateSet('Ensure', 'Start', 'Stop', 'Status', 'Recreate')]
    [string]$Action = 'Ensure',
    [ValidateNotNullOrEmpty()]
    [string]$Machine = 'podman-machine-default',
    [ValidateRange(512, 65536)]
    [int]$MemoryMb = 4096,
    [ValidateRange(10, 500)]
    [int]$DiskSizeGb = 50,
    [ValidateRange(0, 64)]
    [int]$Cpus = 0
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Get-Command podman -ErrorAction SilentlyContinue)) {
    throw 'No se encontro el ejecutable podman en PATH.'
}

function Test-MachineExists {
    param([Parameter(Mandatory = $true)][string]$Name)

    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & podman machine inspect $Name *> $null
        $ExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $PreviousErrorActionPreference
    }

    return ($ExitCode -eq 0)
}

function Start-Machine {
    param([Parameter(Mandatory = $true)][string]$Name)

    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $Output = & podman machine start $Name 2>&1
        $ExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $PreviousErrorActionPreference
    }

    $OutputText = ($Output | Out-String)
    if ($OutputText -match 'already running') {
        Write-Host "Podman machine '$Name' is already running; continuing." -ForegroundColor Green
        $global:LASTEXITCODE = 0
        return
    }

    if ($Output) {
        $Output | ForEach-Object { Write-Host $_ }
    }

    if ($ExitCode -ne 0) {
        throw "podman machine start failed with exit code $ExitCode"
    }
}

$exists = Test-MachineExists -Name $Machine

if ($Action -eq 'Status') {
    & podman machine inspect $Machine
    exit $LASTEXITCODE
}

if ($Action -eq 'Stop') {
    & podman machine stop $Machine
    exit $LASTEXITCODE
}

if ($Action -eq 'Recreate' -and $exists) {
    & podman machine rm -f $Machine | Out-Host
    if ($LASTEXITCODE -ne 0) {
        throw "podman machine rm failed with exit code $LASTEXITCODE"
    }
    $exists = $false
}

if (-not $exists) {
    $InitArgs = @('machine', 'init', '--now', '--memory', $MemoryMb.ToString(), '--disk-size', $DiskSizeGb.ToString())
    if ($Cpus) {
        $InitArgs += @('--cpus', $Cpus.ToString())
    }

    $InitArgs += $Machine
    & podman @InitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "podman machine init failed with exit code $LASTEXITCODE"
    }
} else {
    Start-Machine -Name $Machine
}

$global:LASTEXITCODE = 0
