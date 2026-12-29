param([string]$Api='http://10.0.2.2:5080')
$ErrorActionPreference='Stop'
if($Api -notin 'http://10.0.2.2:5080','http://127.0.0.1:5080'){ throw 'Yalnizca yerel demo adresi kullan.' }
$root=Split-Path $PSScriptRoot -Parent
Push-Location "$root\studyflow_mobile"
try {
  flutter pub get
  if ($LASTEXITCODE -ne 0) {throw 'pub get'}
  flutter analyze
  if ($LASTEXITCODE -ne 0) {throw 'analyze'}
  flutter test
  if ($LASTEXITCODE -ne 0) {throw 'test'}
  flutter build apk --debug "--dart-define=API_BASE_URL=$Api"
  if ($LASTEXITCODE -ne 0) {throw 'APK derlenemedi'}
  $folder=Join-Path $HOME ('Downloads\StudyFlow-Demo-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
  New-Item -ItemType Directory -Path $folder | Out-Null
  $apk=Join-Path $folder 'StudyFlow-Test.apk'
  Copy-Item -LiteralPath 'build\app\outputs\flutter-apk\app-debug.apk' -Destination $apk
  $hash=(Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash
  "$hash  StudyFlow-Test.apk" | Set-Content -Encoding ASCII -Path "$apk.sha256"
  Write-Host "APK: $apk"
  Write-Host "SHA256: $hash"
} finally { Pop-Location }
