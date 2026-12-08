[CmdletBinding()]
param(
    [ValidateSet('Status','Logs','Diagnostics','Export')]
    [string]$Action = 'Status',
    [ValidateNotNullOrEmpty()]
    [string]$Machine = 'podman-machine-default',
    [ValidateNotNullOrEmpty()]
    [string]$Name = 'ai-dev-ide',
    [ValidateRange(1, 65535)]
    [int]$HostPort = 6080,
    [ValidateSet('all','recent','follow')]
    [string]$Mode = 'all',
    [ValidateRange(1, 100000)]
    [int]$TailLines = 50,
    [ValidateNotNullOrEmpty()]
    [string]$Output = 'logs\logs-v1.0'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'common-v1.0.ps1')
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$PodmanMode = Get-PodmanExecutionMode -Machine $Machine

if ($Action -eq 'Status') {
    $StatusFailures = 0

    $PsResult = Invoke-PodmanOutput -Machine $Machine -Mode $PodmanMode -PodmanArgs @('ps','-a','--filter',"name=^${Name}$")
    if (-not [string]::IsNullOrWhiteSpace($PsResult.Text)) { Write-Output $PsResult.Text }
    if ($PsResult.ExitCode -ne 0) { $StatusFailures++ }

    $InspectResult = Invoke-PodmanOutput -Machine $Machine -Mode $PodmanMode -PodmanArgs @('inspect',$Name,'--format','status={{.State.Status}} running={{.State.Running}} ports={{json .NetworkSettings.Ports}}')
    if (-not [string]::IsNullOrWhiteSpace($InspectResult.Text)) { Write-Output $InspectResult.Text }
    if ($InspectResult.ExitCode -ne 0) { $StatusFailures++ }

    try {
        $StatusCode = (Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:${HostPort}/vnc.html" -TimeoutSec 10).StatusCode
        Write-Output $StatusCode
        if ($StatusCode -ne 200) {
            $StatusFailures++
        }
    } catch {
        $StatusFailures++
        Write-Host "noVNC ERROR: $($_.Exception.Message)"
    }

    if ($StatusFailures -gt 0) {
        exit 1
    }
    exit 0
}

if ($Action -eq 'Logs') {
    if ($Mode -eq 'follow') {
        Invoke-Podman -Machine $Machine -Mode $PodmanMode -PodmanArgs @('logs','-f',$Name)
    } else {
        Invoke-Podman -Machine $Machine -Mode $PodmanMode -PodmanArgs @('logs','--tail',$TailLines.ToString(),$Name)
    }
    exit $LASTEXITCODE
}

$OutputDirectory = if ([System.IO.Path]::IsPathRooted($Output)) { $Output } else { Join-Path $ProjectRoot $Output }
if (-not (Test-Path -LiteralPath $OutputDirectory -PathType Container)) {
    New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
}
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$Items = @(
    @('podman-ps.txt', @('ps','-a','--filter',"name=^${Name}$")),
    @('podman-inspect.txt', @('inspect',$Name)),
    @('podman-logs.txt', @('logs','--tail','300',$Name)),
    @('validate-environment.txt', @('exec',$Name,'validate-environment-v1.0')),
    @('validate-connectivity.txt', @('exec',$Name,'validate-connectivity-v1.0'))
)
$CaptureFailures = 0
$CaptureStatus = [System.Collections.Generic.List[string]]::new()

foreach ($Item in $Items) {
    $Path = Join-Path $OutputDirectory $Item[0]
    try {
        $Capture = Invoke-PodmanOutput -Machine $Machine -Mode $PodmanMode -PodmanArgs $Item[1]
        $Capture.Text | Out-File -Encoding utf8 -FilePath $Path
        if ($Capture.ExitCode -eq 0) {
            $CaptureStatus.Add("OK $($Item[0])")
        } else {
            $CaptureFailures++
            $CaptureStatus.Add("FAIL $($Item[0]) exit=$($Capture.ExitCode)")
        }
    } catch {
        $CaptureFailures++
        $ErrorText = $_.Exception.Message
        $CaptureStatus.Add("FAIL $($Item[0]) error=$ErrorText")
        try {
            $ErrorText | Out-File -Encoding utf8 -FilePath $Path
        } catch {
            Write-Warning "No se pudo escribir $($Item[0]): $($_.Exception.Message)"
        }
    }
}

$StatusPath = Join-Path $OutputDirectory 'diagnostics-status.txt'
try {
    $CaptureStatus | Out-File -Encoding utf8 -FilePath $StatusPath
} catch {
    $CaptureFailures++
    Write-Error "No se pudo guardar el estado del diagnostico: $($_.Exception.Message)"
}

Write-Host "Diagnostico: $OutputDirectory"
if ($CaptureFailures -gt 0) {
    Write-Error "Diagnostico parcial: $CaptureFailures captura(s) fallaron. Revise $StatusPath."
    exit 1
}
Write-Host 'Diagnostico completo.'
exit 0
