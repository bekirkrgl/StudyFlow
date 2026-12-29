$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$base='http://localhost:5080/api'
function Test-Status([string]$path,[int]$expected,[hashtable]$headers=@{},[string]$body=''){
  $argsHttp=@{Uri=$base+$path; Headers=$headers; UseBasicParsing=$true; ErrorAction='Stop'; TimeoutSec=15}
  if ($body) { $argsHttp.Method='Post'; $argsHttp.Body=$body; $argsHttp.ContentType='application/json' }
  try { $code=[int](Invoke-WebRequest @argsHttp).StatusCode }
  catch {
    if(!$_.Exception.Response){throw 'Sunucuya ulasilamadi. API terminalini kontrol et.'}
    $code=[int]$_.Exception.Response.StatusCode
  }
  if($code -ne $expected){throw "$path beklenen $expected alinan $code"}
  Write-Host "OK $path HTTP $code"
}
Test-Status '/courses' 401
$mail=Read-Host 'Student test e-postasi'
$pass=Read-Host 'Student test parolasi' -AsSecureString
try {
  $payload=@{email=$mail; password=[System.Net.NetworkCredential]::new('', $pass).Password} | ConvertTo-Json
  $session=Invoke-RestMethod -Uri "$base/auth/login" -Method Post -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($payload))
  if($session.role -ne 'Student' -or !$session.token){throw 'Student hesabi kullan.'}
  $h=@{Authorization="Bearer $($session.token)"}
  foreach($path in '/auth/me','/courses','/tasks','/study-plans','/study-sessions','/statistics/summary'){
    Test-Status $path 200 $h
  }
  Test-Status '/admin/users' 403 $h
  Test-Status '/admin/categories' 403 $h
  Test-Status '/courses' 400 $h '{"name":"   "}'
  Test-Status '/study-plans' 400 $h '{"title":"Test","plannedDate":"2026-12-20","startTime":"16:00:00","endTime":"15:00:00"}'
  Write-Host 'API kontrolleri tamamlandi.'
} finally {
  Remove-Variable payload,pass,h,session -ErrorAction SilentlyContinue
}
