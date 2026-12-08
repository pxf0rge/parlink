# Smoke regression — Phase 6 admin APIs
# Usage: powershell -File tools/smoke_admin_phase6.ps1

$ErrorActionPreference = 'Stop'
$base = $env:PARLINK_API_BASE
if (-not $base) { $base = 'http://127.0.0.1/parlink_backend' }

$phone = if ($env:PARLINK_ADMIN_PHONE) { $env:PARLINK_ADMIN_PHONE } else { '09121111111' }

Write-Host "API=$base phone=$phone"

$send = Invoke-RestMethod -Uri "$base/api/auth/otp/send" -Method POST -ContentType 'application/json' -Body (@{phoneNumber=$phone;purpose='login'} | ConvertTo-Json)
if (-not $send.devOtpCode) { throw 'No devOtpCode — enable expose_code only in local, or set code manually' }
$verify = Invoke-RestMethod -Uri "$base/api/auth/otp/verify" -Method POST -ContentType 'application/json' -Body (@{phoneNumber=$phone;code="$($send.devOtpCode)";purpose='login'} | ConvertTo-Json)
if ($verify.user.role -ne 'admin') { throw "Not admin role: $($verify.user.role)" }
$h = @{ Authorization = "Bearer $($verify.accessToken)" }

$gets = @(
  '/api/admin/me',
  '/api/admin/dashboard/summary',
  '/api/admin/users?perPage=1',
  '/api/admin/representatives?perPage=1',
  '/api/admin/suggestions?perPage=1',
  '/api/admin/network/rooms',
  '/api/admin/network/messages?perPage=1',
  '/api/admin/support/requests?perPage=1',
  '/api/admin/rep-posts?perPage=1',
  '/api/admin/hot-topics',
  '/api/admin/home-cms',
  '/api/admin/media?perPage=1',
  '/api/admin/media-posts?perPage=1',
  '/api/admin/media-interviews?perPage=1',
  '/api/admin/laws?perPage=1',
  '/api/admin/laws/sync-runs',
  '/api/admin/law-game/analytics',
  '/api/admin/law-game/tree',
  '/api/admin/audit-logs?perPage=1',
  '/api/admin/security/overview'
)

$ok = 0
foreach ($path in $gets) {
  $r = Invoke-RestMethod -Uri ($base + $path) -Headers $h
  if ($r.success -eq $false) { throw "FAIL $path" }
  Write-Host "OK $path"
  $ok++
}

# permission: non-admin must 403
$citPhone = '09120000001'
try {
  $s2 = Invoke-RestMethod -Uri "$base/api/auth/otp/send" -Method POST -ContentType 'application/json' -Body (@{phoneNumber=$citPhone;purpose='login'} | ConvertTo-Json)
  $v2 = Invoke-RestMethod -Uri "$base/api/auth/otp/verify" -Method POST -ContentType 'application/json' -Body (@{phoneNumber=$citPhone;code="$($s2.devOtpCode)";purpose='login'} | ConvertTo-Json)
  try {
    Invoke-RestMethod -Uri "$base/api/admin/me" -Headers @{ Authorization = "Bearer $($v2.accessToken)" }
    throw 'Citizen unexpectedly allowed'
  } catch {
    $code = $_.Exception.Response.StatusCode.value__
    if ($code -ne 403) { throw "Expected 403 got $code" }
    Write-Host "OK citizen_forbidden=403"
  }
} catch {
  if ($_.Exception.Message -match 'Expected 403|unexpectedly') { throw }
  Write-Host "SKIP citizen_forbidden ($($_.Exception.Message))"
}

Write-Host "PHASE6_SMOKE_OK routes=$ok"
