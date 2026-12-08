[CmdletBinding()]
param(
    [ValidateSet('Create','Start','Stop','Restart','Remove','Up','Down')]
    [string]$Action = 'Start',
    [ValidateNotNullOrEmpty()]
    [string]$Machine = 'podman-machine-default',
    [ValidateNotNullOrEmpty()]
    [string]$Image = 'localhost/ai-dev-ide:1.0',
    [ValidateNotNullOrEmpty()]
    [string]$Name = 'ai-dev-ide',
    [ValidateRange(1, 65535)]
    [int]$HostPort = 6080,
    [ValidateNotNullOrEmpty()]
    [string]$WorkspacePath = 'workspace',
    [ValidateNotNullOrEmpty()]
    [string]$VolumeName = 'ai_dev_ide_home',
    [switch]$Build,
    [switch]$ForceRecreate,
    [switch]$NoContinueInWsl,
    [switch]$VscodeAutostart,
    [switch]$ClaudeCodeAutostart,
    [switch]$RemoveVolume,
    [switch]$RemoveImage,
    [ValidateRange(5, 300)]
    [int]$Timeout = 30
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'common-v1.0.ps1')
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Mode = Get-PodmanExecutionMode -Machine $Machine
$ContainerProjectRoot = Resolve-ContainerProjectRoot -Machine $Machine -ProjectRoot $ProjectRoot -Mode $Mode
$WorkspaceMount = if ($Mode -eq 'windows') { "${ContainerProjectRoot}\${WorkspacePath}:/workspace:rw" } else { "${ContainerProjectRoot}/${WorkspacePath}:/workspace:rw" }
$AntigravityAutostart = 'false'

function Get-State { $r=Invoke-PodmanOutput -Machine $Machine -Mode $Mode -PodmanArgs @('inspect',$Name,'--format','{{.State.Status}}'); if($r.ExitCode -ne 0){'missing'}else{$r.Text.Trim()} }
function Start-Target { $s=Get-State; if($s -eq 'missing'){throw "El contenedor '$Name' no existe."}; if($s -eq 'running'){return}; Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('start',$Name) | Out-Host; Start-Sleep 3; if((Get-State) -ne 'running'){Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('logs','--tail','80',$Name) | Out-Host; throw 'El contenedor no quedo ejecutandose.'} }
function Stop-Target { if((Get-State) -eq 'running'){Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('stop','-t',$Timeout.ToString(),$Name) | Out-Host} }
function New-Target {
    $ExistingState = Get-State
    if ($ExistingState -ne 'missing') {
        if (-not $ForceRecreate) {
            throw "El contenedor '$Name' ya existe (estado=$ExistingState). Use -ForceRecreate para reemplazarlo; el volumen '$VolumeName' se conservara."
        }
        Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('rm','-f',$Name) | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "No se pudo eliminar el contenedor existente '$Name' (exit=$LASTEXITCODE)."
        }
    }
    $v = Invoke-PodmanOutput -Machine $Machine -Mode $Mode -PodmanArgs @('volume','inspect',$VolumeName)
    if ($v.ExitCode -ne 0) {
        Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('volume','create',$VolumeName) | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "No se pudo crear el volumen '$VolumeName' (exit=$LASTEXITCODE)."
        }
    }

    $a = @(
        'create',
        '--name', $Name,
        '-p', "127.0.0.1:${HostPort}:$($DefaultConfig.ContainerPort)",
        '--shm-size', $DefaultConfig.ShmSize,
        '-e', "TZ=$($DefaultConfig.Tz)",
        '-e', "DISPLAY=$($DefaultConfig.Display)",
        '-e', "VNC_GEOMETRY=$($DefaultConfig.VncGeometry)",
        '-e', "VNC_DEPTH=$($DefaultConfig.VncDepth)",
        '-e', "ANTIGRAVITY_AUTOSTART=$AntigravityAutostart",
        '-e', "ANTIGRAVITY_CONTINUE_IN_WSL=$(if($NoContinueInWsl){'false'}else{'true'})",
        '-e', "VSCODE_AUTOSTART=$(if($VscodeAutostart){'true'}else{'false'})",
        '-e', "CLAUDE_CODE_AUTOSTART=$(if($ClaudeCodeAutostart){'true'}else{'false'})",
        '-v', "${VolumeName}:/home/developer",
        '-v', $WorkspaceMount,
        $Image
    )
    Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs $a | Out-Host
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo crear el contenedor '$Name' (exit=$LASTEXITCODE)."
    }
}
try {
    if ($Action -eq 'Create') {
        New-Target
    } elseif ($Action -eq 'Start') {
        Start-Target
    } elseif ($Action -eq 'Stop') {
        Stop-Target
    } elseif ($Action -eq 'Restart') {
        Stop-Target
        Start-Target
    } elseif ($Action -eq 'Remove') {
        Stop-Target
        if ((Get-State) -ne 'missing') {
            Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('rm','-f',$Name) | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "No se pudo eliminar el contenedor '$Name' (exit=$LASTEXITCODE)." }
        }
        if ($RemoveVolume) {
            Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('volume','rm',$VolumeName) | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "No se pudo eliminar el volumen '$VolumeName' (exit=$LASTEXITCODE)." }
        }
    } elseif ($Action -eq 'Up') {
        $ExistingState = Get-State
        if (-not $ForceRecreate -and $ExistingState -ne 'missing') {
            throw "El contenedor '$Name' ya existe (estado=$ExistingState). Use -ForceRecreate para reemplazarlo; el volumen '$VolumeName' se conservara."
        }
        if ($Build) {
            & (Join-Path $PSScriptRoot 'image-v1.0.ps1') -Action Build -Machine $Machine -Image $Image
            if ($LASTEXITCODE -ne 0) { throw "La construccion de la imagen fallo (exit=$LASTEXITCODE)." }
        }
        New-Target
        Start-Target
    } elseif ($Action -eq 'Down') {
        Stop-Target
        if ((Get-State) -ne 'missing') {
            Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('rm','-f',$Name) | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "No se pudo eliminar el contenedor '$Name' (exit=$LASTEXITCODE)." }
        }
        if ($RemoveVolume) {
            Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('volume','rm',$VolumeName) | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "No se pudo eliminar el volumen '$VolumeName' (exit=$LASTEXITCODE)." }
        }
        if ($RemoveImage) {
            Invoke-Podman -Machine $Machine -Mode $Mode -PodmanArgs @('rmi','-f',$Image) | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "No se pudo eliminar la imagen '$Image' (exit=$LASTEXITCODE)." }
        }
    }
} catch {
    Write-Error $_
    exit 1
}

exit 0
