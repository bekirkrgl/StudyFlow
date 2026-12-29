param([Parameter(Mandatory=$true)][string]$Device,[Parameter(Mandatory=$true)][string]$Apk)
$ErrorActionPreference='Stop'
$adb=Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if($Device -notmatch '^emulator-[0-9]+$'){throw 'Yeni emulator kimligini gir.'}
if((Get-FileHash -LiteralPath $Apk).Hash -ne ((Get-Content -LiteralPath "$Apk.sha256" -Raw) -split '\s+')[0]){throw 'Dosya dogrulanamadi.'}
$state=& $adb -s $Device shell getprop sys.boot_completed
if ($LASTEXITCODE -ne 0 -or "$state".Trim() -ne '1'){throw 'Emulator hazir degil.'}
$root=Split-Path $PSScriptRoot -Parent
$gradle=Get-Content -LiteralPath "$root\studyflow_mobile\android\app\build.gradle.kts" -Raw
if ($gradle -notmatch 'applicationId\s*=\s*"([a-zA-Z0-9_.]+)"'){throw 'Uygulama kimligi bulunamadi.'}
$id=$Matches[1]
$packages=& $adb -s $Device shell pm list packages
if($LASTEXITCODE -ne 0 -or !$packages){throw 'Paket listesi alinamadi.'}
if($packages -contains "package:$id"){throw 'Bu cihazda uygulama zaten var. Yeni emulator sec. Veri silinmedi.'}
& $adb -s $Device install $Apk
if($LASTEXITCODE -ne 0){throw 'Kurulum basarisiz.'}
& $adb -s $Device shell am start -W -n "$id/.MainActivity"
if($LASTEXITCODE -ne 0){throw 'Uygulama acilamadi.'}
Write-Host 'Giris ekranini, ogrenci ve admin senaryolarini elle kontrol et.'
