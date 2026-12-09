Write-Host "=== DAERI RELEASE & CI/CD LAUNCHER ===" -ForegroundColor Cyan
Write-Host "[1] Push & Run CI Test (Analyze + Test)"
Write-Host "[2] Deploy OTA Patch (Shorebird)"
Write-Host "[3] Build Base Release APK (Git Tag + GitHub Releases)"

$pilihan = Read-Host "Pilih aksi (1/2/3)"

switch ($pilihan) {
    "1" {
        Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow

        $commitMsg = Read-Host "Masukkan pesan commit (tekan enter jika sudah commit)"

        if ($commitMsg -ne "") {
            git add .
            git commit -m "$commitMsg"
        }
        
        git push # Trigger ci.yml (karena on push)
        
        Write-Host "Selesai! Cek tab Actions di GitHub untuk melihat hasil test." -ForegroundColor Green
    }
    "2" {
        Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow

        $commitMsg = Read-Host "Masukkan pesan commit (tekan enter jika sudah commit)"

        if ($commitMsg -ne "") {
            git add .
            git commit -m "$commitMsg"
        }
        
        git push # Trigger ci.yml (karena on push)

        # Pastikan nama file di .github/workflows/ sama persis (ota_patch.yml atau ota-patch.yml)
        gh workflow run ota_patch.yml 

        Write-Host "Selesai! Update OTA sedang diproses oleh GitHub Actions." -ForegroundColor Green
    }
    "3" {
        Write-Host "=== PERSIAPAN BASE RELEASE BARU ===" -ForegroundColor Cyan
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

            # Timpa versi lama di pubspec.yaml menggunakan variabel $vers yang benar
            $newPubspec = $pubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $vers"
            Set-Content "pubspec.yaml" $newPubspec -NoNewline
            
            git add .
            git commit -m "chore: release ver v$newVer"
            git tag -a "v$newVer" -m "Release v$newVer"
            git push origin HEAD --follow-tags

            Write-Host "Tag v$newVer terkirim! Cek tab Actions di GitHub untuk memantau build APK." -ForegroundColor Green
        } else {
            Write-Host "Format versi tidak ditemukan di pubspec.yaml!" -ForegroundColor Red
        }
    }
    default {
        Write-Host "Pilihan tidak valid." -ForegroundColor Red
    }
}