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
Write-Host "[2] Verify Local + Deploy OTA Patch (Shorebird)"
Write-Host "[3] Verify Local + Build Base Release APK & Windows (Git Tag + GitHub Releases)"
Write-Host "[4] Verify Local + Build Windows Desktop Release (.zip lokal)"

$pilihan = Read-Host "Pilih aksi (1/2/3/4)"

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
        Invoke-PreflightCheck
        Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow
        Invoke-OptionalCommit

        git push
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: git push gagal. OTA patch dibatalkan." -ForegroundColor Red
            exit 1
        }

        gh workflow run ota_patch.yml
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: tidak bisa memicu workflow ota_patch.yml." -ForegroundColor Red
            exit 1
        }

        Write-Host "Selesai! OTA Patch sedang diverifikasi & diproses oleh GitHub Actions." -ForegroundColor Green
    }
    "3" {
        Write-Host "=== PERSIAPAN BASE RELEASE BARU ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        $pubspec = Get-Content "pubspec.yaml" -Raw
        if ($pubspec -match 'version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)') {
            $major = [int]$Matches[1]
            $minor = [int]$Matches[2]
            $patch = [int]$Matches[3]
            $build = [int]$Matches[4] + 1

            Write-Host "Versi saat ini: $major.$minor.$patch+$($Matches[4])"
            $type = Read-Host "Pilih kenaikan versi (major / minor / patch)"

            if ($type -eq "major") { $major++; $minor = 0; $patch = 0 }
            elseif ($type -eq "minor") { $minor++; $patch = 0 }
            else { $patch++ }

            $newVer = "$major.$minor.$patch"
            $vers = "$newVer+$build"
            Write-Host "Versi baru akan menjadi: $vers" -ForegroundColor Yellow

            $newPubspec = $pubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $vers"
            Set-Content "pubspec.yaml" $newPubspec -NoNewline

            git add .
            git commit -m "chore: release ver v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git commit release gagal." -ForegroundColor Red
                exit 1
            }

            git tag -a "v$newVer" -m "Release v$newVer"
            git push origin HEAD --follow-tags
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push tag gagal." -ForegroundColor Red
                exit 1
            }

            Write-Host "Tag v$newVer terkirim! Cek tab Actions di GitHub untuk memantau verify & build APK." -ForegroundColor Green
        }
        else {
            Write-Host "Format versi tidak ditemukan di pubspec.yaml!" -ForegroundColor Red
            exit 1
        }
    }
    "4" {
        Write-Host "=== BUILD WINDOWS DESKTOP RELEASE ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        $pubspec = Get-Content "pubspec.yaml" -Raw
        $verTag = "dev"
        if ($pubspec -match 'version:\s*(\d+\.\d+\.\d+)') {
            $verTag = "v$($Matches[1])"
        }

        Write-Host "[Build] Menjalankan flutter build windows --release..." -ForegroundColor Cyan
        flutter build windows --release --no-tree-shake-icons
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: flutter build windows --release gagal." -ForegroundColor Red
            exit 1
        }

        if (-not (Test-Path "releases")) {
            New-Item -ItemType Directory -Path "releases" | Out-Null
        }
        $zipPath = "releases\daeri-$verTag-windows-x64.zip"
        & ".\scripts\package_windows_zip.ps1" -OutputZip $zipPath
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: packaging Windows ZIP gagal." -ForegroundColor Red
            exit 1
        }
        Write-Host "Selesai! Build Windows siap di $zipPath" -ForegroundColor Green
    }
    default {
        Write-Host "Pilihan tidak valid." -ForegroundColor Red
    }
}
