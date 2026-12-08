Set-StrictMode -Version Latest

$script:DefaultConfig = @{
    Machine           = 'podman-machine-default'
    Image             = 'localhost/ai-dev-ide:1.0'
    Name              = 'ai-dev-ide'
    HostPort          = 6080
    ContainerPort     = 6080
    VolumeName        = 'ai_dev_ide_home'
    Dockerfile        = 'Containerfile'
    WorkspacePath     = 'workspace'
    DiagnosticsOutput = 'logs\logs-v1.0'
    SmokeProject      = 'qa-smoke'
    ShmSize           = '1g'
    Tz                = 'America/Santiago'
    Display           = ':1'
    VncGeometry       = '1600x900'
    VncDepth          = '24'
}

function Get-WslDistroNames {
    $CommandOutput = & wsl.exe -l -q 2>&1
    $ExitCode = $LASTEXITCODE

    if ($ExitCode -ne 0) {
        return @()
    }

    return @(
        $CommandOutput |
        ForEach-Object { "$_".Trim([char]0).Trim() } |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    )
}

function Test-WindowsPodmanAvailable {
    if (-not (Get-Command podman -ErrorAction SilentlyContinue)) {
        return $false
    }

    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & podman version *> $null
        $ExitCode = $LASTEXITCODE
    } catch {
        $ExitCode = 1
    } finally {
        $ErrorActionPreference = $PreviousErrorActionPreference
    }

    return ($ExitCode -eq 0)
}

function Get-PodmanExecutionMode {
    param([Parameter(Mandatory = $true)][string]$Machine)

    if (Test-WindowsPodmanAvailable) {
        return "windows"
    }

    $Distros = Get-WslDistroNames
    if ($Distros -contains $Machine) {
        return "wsl"
    }

    if ($Distros.Count -eq 0) {
        throw @"
No se pudo usar podman remoto desde Windows y tampoco hay distribuciones WSL visibles.
Si `podman system connection list` funciona en otra shell del host, esta sesion no puede reutilizar esa configuracion.
Revise el acceso a containers.conf o ejecute los scripts desde una shell donde Podman remoto ya responda.
"@
    }

    $Available = $Distros -join ", "
    throw "No se pudo usar podman remoto desde Windows y la distro WSL '$Machine' no existe. Disponibles: $Available"
}

function Assert-WslMachineAvailable {
    param([Parameter(Mandatory = $true)][string]$Machine)

    $Distros = Get-WslDistroNames

    if ($Distros.Count -eq 0) {
        throw @"
No hay distribuciones WSL instaladas o visibles para este usuario.
Este proyecto v1.0 requiere una distro operativa con Podman.
Instale o restaure la distro esperada y reintente.
"@
    }

    if ($Distros -notcontains $Machine) {
        $Available = $Distros -join ", "
        throw "La distro WSL '$Machine' no existe. Disponibles: $Available"
    }
}

function Resolve-WslProjectRoot {
    param(
        [Parameter(Mandatory = $true)][string]$Machine,
        [Parameter(Mandatory = $true)][string]$ProjectRoot
    )

    Assert-WslMachineAvailable -Machine $Machine

    $WslProjectRoot = ((& wsl.exe --distribution $Machine --exec wslpath -a -u $ProjectRoot 2>&1) | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($WslProjectRoot)) {
        throw "No se pudo convertir la ruta del proyecto a ruta WSL: $ProjectRoot"
    }

    return $WslProjectRoot
}

function Resolve-ContainerProjectRoot {
    param(
        [Parameter(Mandatory = $true)][string]$Machine,
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [string]$Mode
    )

    if ([string]::IsNullOrWhiteSpace($Mode)) {
        $Mode = Get-PodmanExecutionMode -Machine $Machine
    }

    if ($Mode -eq "windows") {
        return $ProjectRoot
    }

    if ($Mode -eq "wsl") {
        return Resolve-WslProjectRoot -Machine $Machine -ProjectRoot $ProjectRoot
    }

    throw "Modo Podman no soportado: $Mode"
}

function Invoke-Podman {
    param(
        [Parameter(Mandatory = $true)][string]$Machine,
        [Parameter(Mandatory = $true)][string[]]$PodmanArgs,
        [string]$Mode
    )

    if ([string]::IsNullOrWhiteSpace($Mode)) {
        $Mode = Get-PodmanExecutionMode -Machine $Machine
    }

    if ($Mode -eq "windows") {
        & podman @PodmanArgs
        return
    }

    if ($Mode -eq "wsl") {
        Assert-WslMachineAvailable -Machine $Machine
        & wsl.exe --distribution $Machine --exec podman --cgroup-manager=cgroupfs @PodmanArgs
        return
    }

    throw "Modo Podman no soportado: $Mode"
}

function Invoke-PodmanFromProjectRoot {
    param(
        [Parameter(Mandatory = $true)][string]$Machine,
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][string[]]$PodmanArgs,
        [string]$Mode
    )

    if ([string]::IsNullOrWhiteSpace($Mode)) {
        $Mode = Get-PodmanExecutionMode -Machine $Machine
    }

    if ($Mode -eq "windows") {
        Push-Location $ProjectRoot
        try {
            & podman @PodmanArgs
        } finally {
            Pop-Location
        }
        return
    }

    if ($Mode -eq "wsl") {
        $WslProjectRoot = Resolve-WslProjectRoot -Machine $Machine -ProjectRoot $ProjectRoot
        & wsl.exe --distribution $Machine --cd $WslProjectRoot --exec podman --cgroup-manager=cgroupfs @PodmanArgs
        return
    }

    throw "Modo Podman no soportado: $Mode"
}

function Invoke-PodmanOutput {
    param(
        [Parameter(Mandatory = $true)][string]$Machine,
        [Parameter(Mandatory = $true)][string[]]$PodmanArgs,
        [string]$Mode
    )

    if ([string]::IsNullOrWhiteSpace($Mode)) {
        $Mode = Get-PodmanExecutionMode -Machine $Machine
    }

    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        if ($Mode -eq "windows") {
            $Output = & podman @PodmanArgs 2>&1
        } elseif ($Mode -eq "wsl") {
            Assert-WslMachineAvailable -Machine $Machine
            $Output = & wsl.exe --distribution $Machine --exec podman --cgroup-manager=cgroupfs @PodmanArgs 2>&1
        } else {
            throw "Modo Podman no soportado: $Mode"
        }
        $ExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $PreviousErrorActionPreference
    }

    $CleanLines = @($Output | ForEach-Object { "$_" })

    return [pscustomobject]@{
        ExitCode = $ExitCode
        Text = (($CleanLines -join [Environment]::NewLine).Trim())
    }
}
