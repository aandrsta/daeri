param(
    [string]$ReleaseDir = "build\windows\x64\runner\Release",
    [string]$OutputZip = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    if ([string]::IsNullOrWhiteSpace($OutputZip)) {
        $pubspec = Get-Content "pubspec.yaml" -Raw
        $verTag = "dev"
        if ($pubspec -match 'version:\s*(\d+\.\d+\.\d+)') {
            $verTag = "v$($Matches[1])"
        }
        if (-not (Test-Path "releases")) {
            New-Item -ItemType Directory -Path "releases" | Out-Null
        }
        $OutputZip = Join-Path $repoRoot "releases\daeri-$verTag-windows-x64.zip"
    } elseif (-not [System.IO.Path]::IsPathRooted($OutputZip)) {
        $OutputZip = Join-Path $repoRoot $OutputZip
    }

    $fullReleaseDir = if ([System.IO.Path]::IsPathRooted($ReleaseDir)) {
        $ReleaseDir
    } else {
        Join-Path $repoRoot $ReleaseDir
    }

    if (-not (Test-Path (Join-Path $fullReleaseDir "daeri.exe"))) {
        throw "Release build not found at $fullReleaseDir. Run 'flutter build windows --release' first."
    }

    # Prepare clean portable staging layout:
    #   daeri/
    #     daeri.exe   (native Win32 launcher with Daeri icon)
    #     bin/        (all DLLs, data/, and real Flutter daeri.exe)
    $stageRoot = Join-Path $repoRoot "build\windows\portable_stage"
    $appRoot = Join-Path $stageRoot "daeri"
    $binDir = Join-Path $appRoot "bin"
    $objDir = Join-Path $stageRoot "_obj"

    if (Test-Path $stageRoot) {
        Remove-Item $stageRoot -Recurse -Force
    }
    New-Item -ItemType Directory -Path $binDir -Force | Out-Null
    New-Item -ItemType Directory -Path $objDir -Force | Out-Null

    Copy-Item -Path (Join-Path $fullReleaseDir "*") -Destination $binDir -Recurse -Force

    # Locate Visual Studio Build Tools / VS installation via vswhere
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) {
        throw "vswhere.exe not found; cannot compile native Windows launcher."
    }
    $vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if ([string]::IsNullOrWhiteSpace($vsPath)) {
        throw "Visual Studio C++ x64 build tools not found."
    }
    $vcvars = Join-Path $vsPath "VC\Auxiliary\Build\vcvars64.bat"
    if (-not (Test-Path $vcvars)) {
        throw "vcvars64.bat not found at $vcvars."
    }

    $launcherCpp = Join-Path $repoRoot "windows\launcher\daeri_launcher.cpp"
    $launcherRc = Join-Path $repoRoot "windows\launcher\launcher.rc"
    $launcherRes = Join-Path $objDir "launcher.res"
    $launcherOut = Join-Path $appRoot "daeri.exe"
    $launcherDir = Join-Path $repoRoot "windows\launcher"

    $buildCmd = "call `"$vcvars`" >nul && rc /nologo /I `"$launcherDir`" /fo `"$launcherRes`" `"$launcherRc`" && cl /nologo /O2 /MT /EHsc /DUNICODE /D_UNICODE /Fo`"$objDir\\`" `"$launcherCpp`" `"$launcherRes`" user32.lib /link /SUBSYSTEM:WINDOWS /OUT:`"$launcherOut`""
    & cmd.exe /c $buildCmd
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $launcherOut)) {
        throw "Failed to compile native daeri.exe launcher."
    }

    # Remove temporary build objects before zipping
    Remove-Item $objDir -Recurse -Force

    # Create clean ZIP containing single top-level `daeri/` folder
    $outDir = Split-Path -Parent $OutputZip
    if (-not (Test-Path $outDir)) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }
    if (Test-Path $OutputZip) {
        Remove-Item $OutputZip -Force
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::CreateFromDirectory(
        $stageRoot,
        $OutputZip,
        [System.IO.Compression.CompressionLevel]::Optimal,
        $false
    )

    Remove-Item $stageRoot -Recurse -Force

    $zipInfo = Get-Item $OutputZip
    $sizeMb = [math]::Round($zipInfo.Length / 1MB, 2)
    Write-Host "Clean Windows portable ZIP created: $OutputZip ($sizeMb MB)" -ForegroundColor Green
} finally {
    Pop-Location
}
