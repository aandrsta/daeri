param(
    [ValidateSet("remote", "local")]
    [string]$Mode = "remote",
    [string]$ReleaseVersion = "latest",
    [switch]$AllowNativeDiffs,
    [switch]$AllowAssetDiffs,
    [switch]$SkipPreflight
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    if (-not (Test-Path (Join-Path $repoRoot "shorebird.yaml"))) {
        throw "shorebird.yaml not found at repo root. Cannot deploy OTA patch."
    }

    if (-not $SkipPreflight) {
        Write-Host ""
        Write-Host "[Pre-flight] Menjalankan flutter analyze..." -ForegroundColor Cyan
        flutter analyze
        if ($LASTEXITCODE -ne 0) {
            throw "flutter analyze menemukan masalah. Perbaiki dulu sebelum deploy OTA patch."
        }

        Write-Host "[Pre-flight] Menjalankan flutter test..." -ForegroundColor Cyan
        flutter test
        if ($LASTEXITCODE -ne 0) {
            throw "Ada unit/widget test yang gagal. Perbaiki dulu sebelum deploy OTA patch."
        }
        Write-Host "[Pre-flight] Analyze & semua test LULUS!" -ForegroundColor Green
    }

    if ([string]::IsNullOrWhiteSpace($ReleaseVersion)) {
        $ReleaseVersion = "latest"
    }

    if ($Mode -eq "remote") {
        $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
        if (-not $ghCmd) {
            throw "GitHub CLI (gh) tidak ditemukan. Install gh atau jalankan dengan -Mode local."
        }

        $argsList = @(
            "workflow", "run", "ota_patch.yml",
            "-f", "release_version=$ReleaseVersion",
            "-f", "allow_native_diffs=$($AllowNativeDiffs.IsPresent.ToString().ToLower())",
            "-f", "allow_asset_diffs=$($AllowAssetDiffs.IsPresent.ToString().ToLower())"
        )

        Write-Host "[Shorebird Remote] Memicu GitHub Actions ota_patch.yml (release_version=$ReleaseVersion)..." -ForegroundColor Cyan
        & gh @argsList
        if ($LASTEXITCODE -ne 0) {
            throw "Gagal memicu workflow ota_patch.yml. Cek 'gh auth status' dan koneksi."
        }

        Write-Host "Selesai! OTA Patch sedang diverifikasi & diproses oleh GitHub Actions." -ForegroundColor Green
    } else {
        $sbCmd = Get-Command shorebird -ErrorAction SilentlyContinue
        if (-not $sbCmd) {
            throw "Shorebird CLI tidak ditemukan di PATH. Install Shorebird atau gunakan -Mode remote."
        }
        if (-not (Test-Path (Join-Path $repoRoot "android\key.properties"))) {
            throw "android/key.properties tidak ditemukan. Diperlukan untuk menandatangani patch lokal."
        }

        $sbArgs = @(
            "patch", "android",
            "--track=stable",
            "--release-version=$ReleaseVersion"
        )
        if ($AllowNativeDiffs.IsPresent) {
            $sbArgs += "--allow-native-diffs"
        }
        if ($AllowAssetDiffs.IsPresent) {
            $sbArgs += "--allow-asset-diffs"
        }
        $sbArgs += @("--", "--no-tree-shake-icons")

        Write-Host "[Shorebird Local] Menjalankan: shorebird $($sbArgs -join ' ')" -ForegroundColor Cyan
        & shorebird @sbArgs
        if ($LASTEXITCODE -ne 0) {
            throw "shorebird patch android gagal."
        }

        Write-Host "Selesai! OTA Patch berhasil diunggah langsung dari mesin lokal." -ForegroundColor Green
    }
} finally {
    Pop-Location
}
