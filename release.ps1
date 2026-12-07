<#
.SYNOPSIS
    Release Automation Script for Daeri (Optimized Minimal Android APK)
.DESCRIPTION
    Automates semantic versioning in pubspec.yaml, Flutter clean/build with
    safe size optimizations (arm64 targeting or split-per-abi, Dart obfuscation,
    split debug symbols, icon font tree-shaking, and R8 code/resource shrinking
    without altering Flutter assets), and APK archiving to releases/.
.EXAMPLE
    .\release.ps1 init
    .\release.ps1 patch
    .\release.ps1 minor
    .\release.ps1 major
    .\release.ps1 minor -Abi split
    .\release.ps1 minor -Abi universal
#>

param(
    [Parameter(Position = 0)]
    [string]$ReleaseType,

    [Parameter(Position = 1)]
    [ValidateSet("arm64", "split", "universal")]
    [string]$Abi = "arm64"
)

$ErrorActionPreference = "Stop"

# Ensure UTF-8 console output for symbols
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-Step($msg) {
    Write-Host "`n==> $msg" -ForegroundColor Cyan
}

function Write-Success($msg) {
    Write-Host "[OK] $msg" -ForegroundColor Green
}

function Write-Warn($msg) {
    Write-Host "[!] $msg" -ForegroundColor Yellow
}

function Write-Err($msg) {
    Write-Host "[ERROR] $msg" -ForegroundColor Red
}

# 1. Validate command
$validTypes = @("init", "patch", "minor", "major")
if ([string]::IsNullOrWhiteSpace($ReleaseType) -or ($validTypes -notcontains $ReleaseType.ToLower())) {
    Write-Err "Invalid or missing release command."
    Write-Host "Usage:" -ForegroundColor White
    Write-Host "  .\release.ps1 init                 # First release (1.0.0+1, minimal arm64 APK)"
    Write-Host "  .\release.ps1 patch                # Bug fixes (e.g. 1.0.0+1 -> 1.0.1+2)"
    Write-Host "  .\release.ps1 minor                # New features (e.g. 1.0.0+1 -> 1.1.0+2)"
    Write-Host "  .\release.ps1 major                # Breaking changes (e.g. 1.0.0+1 -> 2.0.0+2)"
    Write-Host "  .\release.ps1 minor -Abi split     # Build separate minimal APKs per ABI"
    Write-Host "  .\release.ps1 minor -Abi universal # Build universal multi-ABI APK"
    exit 1
}
$ReleaseType = $ReleaseType.ToLower()
$Abi = $Abi.ToLower()

# 2. Verify project structure and pubspec.yaml
$projectRoot = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($projectRoot)) {
    $projectRoot = (Get-Location).Path
}
Set-Location $projectRoot

$pubspecPath = Join-Path $projectRoot "pubspec.yaml"
$libDir = Join-Path $projectRoot "lib"
$androidDir = Join-Path $projectRoot "android"
$releasesDir = Join-Path $projectRoot "releases"
$apkOutDir = Join-Path $projectRoot "build\app\outputs\flutter-apk"
$builtApkPath = Join-Path $apkOutDir "app-release.apk"

if (-not (Test-Path $pubspecPath) -or -not (Test-Path $libDir) -or -not (Test-Path $androidDir)) {
    Write-Err "Invalid Flutter project structure. Run this script from the daeri project root."
    exit 1
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Err "'flutter' command not found in PATH. Please install Flutter SDK or add it to PATH."
    exit 1
}

# 3. Read and parse current version from pubspec.yaml
$originalPubspec = [System.IO.File]::ReadAllText($pubspecPath, [System.Text.UTF8Encoding]::new($false))
$versionPattern = '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?\s*$'
$match = [regex]::Match($originalPubspec, $versionPattern)

if (-not $match.Success) {
    Write-Err "Could not parse 'version:' field in pubspec.yaml. Expected format: MAJOR.MINOR.PATCH[+BUILD]"
    exit 1
}

$currentVersionName = $match.Groups[1].Value
$currentBuildStr = $match.Groups[2].Value
$hasBuildNumber = -not [string]::IsNullOrWhiteSpace($currentBuildStr)
$currentBuild = if ($hasBuildNumber) { [int]$currentBuildStr } else { 0 }
$currentDisplayVersion = if ($hasBuildNumber) { "$currentVersionName+$currentBuild" } else { $currentVersionName }

$parts = $currentVersionName.Split('.')
$major = [int]$parts[0]
$minor = [int]$parts[1]
$patch = [int]$parts[2]

# 4. Calculate new version based on release type
$existingReleases = @()
if (Test-Path $releasesDir) {
    $existingReleases = Get-ChildItem -Path $releasesDir -Filter "daeri-v*.apk" -File
}

switch ($ReleaseType) {
    "init" {
        $initApkPath = Join-Path $releasesDir "daeri-v1.0.0+1.apk"
        if ((Test-Path $initApkPath) -or ($existingReleases.Count -gt 0)) {
            Write-Err "Initial release has already been created in 'releases/'."
            Write-Warn "Please use 'patch', 'minor', or 'major' for subsequent releases."
            exit 1
        }
        if ($currentBuild -gt 1 -or $major -gt 1 -or $minor -gt 0 -or $patch -gt 0) {
            Write-Err "Current version ($currentDisplayVersion) is already past initial release."
            Write-Warn "Please use 'patch', 'minor', or 'major' for subsequent releases."
            exit 1
        }
        $newMajor = 1
        $newMinor = 0
        $newPatch = 0
        $newBuild = 1
    }
    "patch" {
        $newMajor = $major
        $newMinor = $minor
        $newPatch = $patch + 1
        $newBuild = $currentBuild + 1
    }
    "minor" {
        $newMajor = $major
        $newMinor = $minor + 1
        $newPatch = 0
        $newBuild = $currentBuild + 1
    }
    "major" {
        $newMajor = $major + 1
        $newMinor = 0
        $newPatch = 0
        $newBuild = $currentBuild + 1
    }
}

if ($ReleaseType -ne "init" -and $newBuild -le $currentBuild) {
    Write-Err "Safety check failed: New build number ($newBuild) must be greater than current ($currentBuild)."
    exit 1
}

$newVersionName = "$newMajor.$newMinor.$newPatch"
$newFullVersion = "$newVersionName+$newBuild"
$symbolsDir = Join-Path $projectRoot "build\app\outputs\symbols\v$newVersionName"
$targetApkName = "daeri-v$newVersionName.apk"
$targetApkPath = Join-Path $releasesDir $targetApkName

if ($Abi -ne "split" -and (Test-Path $targetApkPath)) {
    Write-Err "Release APK already exists: $targetApkPath"
    Write-Warn "Refusing to overwrite existing release artifact."
    exit 1
}

# 5-6. Display release summary
Write-Host ""
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "         Daeri Release Automation       " -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "  Release Type    : $($ReleaseType.ToUpper())"
Write-Host "  ABI Target      : $Abi"
Write-Host "  Current Version : $currentDisplayVersion"
Write-Host "  New Version     : $newFullVersion" -ForegroundColor Green
Write-Host "  Optimizations   : R8 minify + shrinkResources, obfuscate, split-debug-info, tree-shake-icons"
if ($Abi -eq "split") {
    Write-Host "  Target APKs     : releases\daeri-v$newVersionName-<abi>.apk"
} else {
    Write-Host "  Target APK      : releases\$targetApkName"
}
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""

# 7. Ask developer confirmation before modifying any files
$confirm = Read-Host "Proceed with release? (y/N)"
if ($confirm -notin @("y", "Y", "yes", "YES")) {
    Write-Warn "Release cancelled by user. No files were modified."
    exit 0
}

# 8-14. Update pubspec.yaml, build, verify, and copy APK(s) with rollback on failure
$pubspecModified = $false

try {
    # Update version line in pubspec.yaml (preserving other config)
    Write-Step "Updating pubspec.yaml to version: $newFullVersion"
    $updatedPubspec = [regex]::Replace(
        $originalPubspec,
        $versionPattern,
        "version: $newFullVersion",
        1
    )
    [System.IO.File]::WriteAllText($pubspecPath, $updatedPubspec, [System.Text.UTF8Encoding]::new($false))
    $pubspecModified = $true
    Write-Success "Updated pubspec.yaml"

    # Run flutter clean
    Write-Step "Running flutter clean..."
    & flutter clean
    if ($LASTEXITCODE -ne 0) {
        throw "flutter clean failed with exit code $LASTEXITCODE"
    }

    # Run flutter pub get
    Write-Step "Running flutter pub get..."
    & flutter pub get
    if ($LASTEXITCODE -ne 0) {
        throw "flutter pub get failed with exit code $LASTEXITCODE"
    }

    # Ensure symbols directory exists for split debug info
    if (-not (Test-Path $symbolsDir)) {
        New-Item -ItemType Directory -Path $symbolsDir -Force | Out-Null
    }

    # Build minimal Android release APK without modifying Flutter assets
    $buildArgs = @(
        "build", "apk",
        "--release",
        "--obfuscate",
        "--split-debug-info=$symbolsDir",
        "--tree-shake-icons"
    )

    switch ($Abi) {
        "arm64" {
            $buildArgs += @("--target-platform", "android-arm64")
            Write-Step "Building minimal Android ARM64 release APK..."
        }
        "split" {
            $buildArgs += @("--split-per-abi")
            Write-Step "Building split-per-ABI minimal Android release APKs..."
        }
        "universal" {
            Write-Step "Building universal Android release APK..."
        }
    }

    & flutter @buildArgs
    if ($LASTEXITCODE -ne 0) {
        throw "flutter build apk failed with exit code $LASTEXITCODE"
    }

    # Ensure releases/ directory exists
    if (-not (Test-Path $releasesDir)) {
        New-Item -ItemType Directory -Path $releasesDir | Out-Null
    }

    $archivedFiles = @()

    if ($Abi -eq "split") {
        $splitMap = @(
            @{ Source = "app-arm64-v8a-release.apk"; Target = "daeri-v$newVersionName-arm64-v8a.apk" },
            @{ Source = "app-armeabi-v7a-release.apk"; Target = "daeri-v$newVersionName-armeabi-v7a.apk" },
            @{ Source = "app-x86_64-release.apk"; Target = "daeri-v$newVersionName-x86_64.apk" }
        )
        foreach ($entry in $splitMap) {
            $src = Join-Path $apkOutDir $entry.Source
            $dst = Join-Path $releasesDir $entry.Target
            if (-not (Test-Path $src)) {
                Write-Warn "Skipping missing split APK: $($entry.Source)"
                continue
            }
            if (Test-Path $dst) {
                throw "Target APK already exists at $dst. Aborting copy."
            }
            Write-Step "Archiving APK to releases\$($entry.Target)..."
            Copy-Item -Path $src -Destination $dst -ErrorAction Stop
            $archivedFiles += $dst
        }
        if ($archivedFiles.Count -eq 0) {
            throw "Build reported success, but no split APKs were found in: $apkOutDir"
        }
    } else {
        # Verify APK exists
        if (-not (Test-Path $builtApkPath)) {
            throw "Build reported success, but APK was not found at: $builtApkPath"
        }

        # Final guard against overwrite
        if (Test-Path $targetApkPath) {
            throw "Target APK already exists at $targetApkPath. Aborting copy."
        }

        Write-Step "Archiving APK to releases\$targetApkName..."
        Copy-Item -Path $builtApkPath -Destination $targetApkPath -ErrorAction Stop

        if (-not (Test-Path $targetApkPath)) {
            throw "Failed to verify copied APK at $targetApkPath"
        }
        $archivedFiles += $targetApkPath
    }

    # 15. Display final success summary
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "        Release Build Succeeded!        " -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  Version      : $newVersionName"
    Write-Host "  Build Number : $newBuild"
    Write-Host "  ABI Mode     : $Abi"
    foreach ($file in $archivedFiles) {
        $sizeMB = [math]::Round((Get-Item $file).Length / 1MB, 2)
        $relName = Split-Path $file -Leaf
        Write-Host "  APK File     : releases\$relName ($sizeMB MB)"
    }
    Write-Host "  Debug Symbols: $symbolsDir"
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next step (for Auto-Update Checker):" -ForegroundColor Cyan
    Write-Host "  Upload the APK from releases\ to GitHub Releases (aandrsta/daeri)"
    Write-Host "  with release tag: v$newVersionName"
    Write-Host ""
}
catch {
    Write-Err "Release failed: $_"
    if ($pubspecModified) {
        Write-Warn "Rolling back pubspec.yaml to previous version ($currentDisplayVersion)..."
        [System.IO.File]::WriteAllText($pubspecPath, $originalPubspec, [System.Text.UTF8Encoding]::new($false))
        Write-Success "Rollback complete. pubspec.yaml restored."
    }
    exit 1
}
