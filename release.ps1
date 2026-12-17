function Invoke-PreflightCheck {
    Write-Host ""
    Write-Host "[Pre-flight] Menjalankan flutter analyze..." -ForegroundColor Cyan
    flutter analyze
    if ($LASTEXITCODE -ne 0) {
        Write-Host "GAGAL: flutter analyze menemukan masalah. Perbaiki dulu sebelum push/release." -ForegroundColor Red
        exit 1
    }

    Write-Host "[Pre-flight] Menjalankan flutter test..." -ForegroundColor Cyan
    flutter test
    if ($LASTEXITCODE -ne 0) {
        Write-Host "GAGAL: ada unit/widget test yang gagal. Perbaiki dulu sebelum push/release." -ForegroundColor Red
        exit 1
    }

    Write-Host "[Pre-flight] Analyze & semua test LULUS!" -ForegroundColor Green
    Write-Host ""
}

function Invoke-OptionalCommit {
    $commitMsg = Read-Host "Masukkan pesan commit (tekan enter jika sudah commit)"
    if ($commitMsg -ne "") {
        git add .
        git commit -m "$commitMsg"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: git commit gagal atau tidak ada perubahan untuk di-commit." -ForegroundColor Red
            exit 1
        }
    }
}

Write-Host "=== DAERI RELEASE & CI/CD LAUNCHER ===" -ForegroundColor Cyan
Write-Host "[1] Verify Local + Push & Run CI (Analyze + Test)"
Write-Host "[2] Verify Local + Deploy OTA Patch (Shorebird Android)"
Write-Host "[3] Verify Local + Build Base Release APK (Shorebird + GitHub Releases)"

$pilihan = Read-Host "Pilih aksi (1/2/3)"

switch ($pilihan) {
    "1" {
        Invoke-PreflightCheck
        Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow
        Invoke-OptionalCommit

        git push
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: git push gagal." -ForegroundColor Red
            exit 1
        }

        Write-Host "Selesai! Cek tab Actions di GitHub untuk melihat hasil CI." -ForegroundColor Green
    }
    "2" {
        Write-Host "=== DEPLOY SHOREBIRD OTA PATCH (ANDROID) ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        $modeInput = (Read-Host "Mode deploy? (remote = GitHub Actions [default] / local = Shorebird CLI PC)").Trim().ToLower()
        $mode = if ($modeInput -eq "local") { "local" } else { "remote" }

        $targetVer = (Read-Host "Target release version Shorebird (kosongkan untuk 'latest')").Trim()
        if ([string]::IsNullOrWhiteSpace($targetVer)) { $targetVer = "latest" }

        $allowNative = ((Read-Host "Izinkan native diffs? (y/N)").Trim().ToLower() -eq "y")
        $allowAssets = ((Read-Host "Izinkan asset diffs? (y/N)").Trim().ToLower() -eq "y")

        if ($mode -eq "remote") {
            Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow
            Invoke-OptionalCommit

            git push
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push gagal. OTA patch dibatalkan." -ForegroundColor Red
                exit 1
            }
        }

        $patchParams = @{
            Mode = $mode
            ReleaseVersion = $targetVer
            SkipPreflight = $true
        }
        if ($allowNative) { $patchParams["AllowNativeDiffs"] = $true }
        if ($allowAssets) { $patchParams["AllowAssetDiffs"] = $true }

        & ".\scripts\shorebird_patch.ps1" @patchParams
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: deploy Shorebird OTA patch gagal." -ForegroundColor Red
            exit 1
        }
    }
    "3" {
        Write-Host "=== PERSIAPAN BASE RELEASE BARU (SHOREBIRD ANDROID) ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        $pubspec = Get-Content "pubspec.yaml" -Raw
        if ($pubspec -match 'version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)') {
            $major = [int]$Matches[1]
            $minor = [int]$Matches[2]
            $patch = [int]$Matches[3]
            $build = [int]$Matches[4] + 1

            Write-Host "Versi saat ini: $major.$minor.$patch+$($Matches[4])"
            $type = (Read-Host "Pilih kenaikan versi (major / minor / patch)").Trim().ToLower()

            if ($type -eq "major") { $major++; $minor = 0; $patch = 0 }
            elseif ($type -eq "minor") { $minor++; $patch = 0 }
            else { $patch++ }

            $newVer = "$major.$minor.$patch"
            $vers = "$newVer+$build"

            $existingTag = git tag -l "v$newVer"
            if (-not [string]::IsNullOrWhiteSpace($existingTag)) {
                Write-Host "GAGAL: Tag v$newVer sudah ada di repo! Pilih kenaikan versi lain atau cek git tag." -ForegroundColor Red
                exit 1
            }

            Write-Host "Versi baru akan menjadi: $vers (tag v$newVer)" -ForegroundColor Yellow

            $newPubspec = $pubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $vers"
            Set-Content "pubspec.yaml" $newPubspec -NoNewline

            git add .
            git commit -m "chore: release ver v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git commit release gagal." -ForegroundColor Red
                exit 1
            }

            git tag -a "v$newVer" -m "Release v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git tag v$newVer gagal dibuat." -ForegroundColor Red
                exit 1
            }

            git push origin HEAD
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push commit gagal." -ForegroundColor Red
                exit 1
            }

            git push origin "v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push tag v$newVer gagal." -ForegroundColor Red
                exit 1
            }

            Write-Host "Tag v$newVer terkirim! Cek tab Actions di GitHub untuk memantau Shorebird Base APK." -ForegroundColor Green
        }
        else {
            Write-Host "Format versi tidak ditemukan di pubspec.yaml!" -ForegroundColor Red
            exit 1
        }
    }
    default {
        Write-Host "Pilihan tidak valid." -ForegroundColor Red
    }
}
